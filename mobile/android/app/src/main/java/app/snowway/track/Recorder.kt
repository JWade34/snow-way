package app.snowway.track

import android.annotation.SuppressLint
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import android.os.IBinder
import android.os.Looper
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableDoubleStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import app.snowway.R
import app.snowway.ui.Analytics
import app.snowway.ui.Api
import app.snowway.ui.NativeActivity
import com.google.android.gms.location.*
import kotlinx.coroutines.*
import kotlinx.serialization.Serializable
import java.io.File
import java.io.FileWriter
import java.util.Locale
import java.util.UUID

// A ski or snowboard day, saved on the phone. The numbers are the segmenter's (same as the iPhone app's SkiDay).
@Serializable
data class SkiDay(
    val id: String,
    val sport: String,             // "ski" or "snowboard"
    val start: Double,             // seconds since 1970
    val end: Double,
    val resort: String? = null,
    val resortSlug: String? = null,
    val runs: List<Run> = emptyList(),
    val lifts: Int = 0,
    val verticalM: Double = 0.0,
    val topSpeedMS: Double = 0.0,
    val skiDistanceM: Double = 0.0,
    val timeOnRunsS: Double = 0.0,
    val timeOnLiftsS: Double = 0.0,
    val timeInLinesS: Double = 0.0,
    val paths: List<SkiPath> = emptyList(), // the day as colored pieces, for the map
    val movedM: Double? = null,
    val peakElevationM: Double? = null,
    val timeline: List<Block> = emptyList(),
    val rodeWith: List<String>? = null,       // crew members who skied the same resort at the same time
    val sharedWithCrews: Boolean? = null,     // its totals reached your crews (retried until they do)
    val tags: List<Tag>? = null,              // friends you tagged by text (snowway.app/r/…)
    val taggedBy: String? = null,             // added from a friend's tag: their numbers, not recorded on this phone
    val taggedRuns: Int? = null,              // that friend's run count (no runs of its own)
    val tagToken: String? = null,             // the tag it came from, so opening the link again never adds it twice
) {
    @Serializable
    data class Tag(val name: String, val token: String, val joined: Boolean? = null, val joinedName: String? = null)
    val runCount get() = taggedRuns ?: runs.size
    @Serializable
    data class Run(val start: Double, val end: Double, val verticalM: Double, val topSpeedMS: Double, val distanceM: Double,
                   val name: String? = null, val difficulty: String? = null, val lift: String? = null)
    @Serializable
    data class Block(val kind: String, val start: Double, val end: Double)
    val sportLabel get() = if (sport == "snowboard") "Snowboard" else "Ski"
}

@Serializable
data class SkiPath(val kind: String, val points: List<List<Double>>)

// Feet and mph in the US, meters and km/h elsewhere.
object Units {
    val imperial get() = Locale.getDefault().country in setOf("US", "LR", "MM")
    fun vertical(m: Double) = if (imperial) "%,d ft".format((m * 3.28084).toInt()) else "%,d m".format(m.toInt())
    fun verticalNumber(m: Double) = "%,d".format((if (imperial) m * 3.28084 else m).toInt())
    val verticalUnit get() = if (imperial) "ft" else "m"
    fun speed(ms: Double) = "${speedNumber(ms)} $speedUnit"
    fun speedNumber(ms: Double) = "${Math.round(if (imperial) ms * 2.23694 else ms * 3.6)}"
    val speedUnit get() = if (imperial) "mph" else "km/h"
    fun shortVertical(m: Double): String {
        val v = if (imperial) m * 3.28084 else m
        return if (v < 10_000) "%,d %s".format(v.toInt(), verticalUnit) else "%.1fK %s".format(v / 1000, verticalUnit)
    }
    fun distance(m: Double) = if (imperial) "%.1f mi".format(m / 1609.34) else "%.1f km".format(m / 1000)
    fun duration(s: Double): String { val m = (s / 60).toInt(); return if (m >= 60) "${m / 60}h ${m % 60}m" else "${m}m" }
}

// The days on this phone: one JSON file, next to each day's raw recording, in the app's private files.
object SkiDayStore {
    lateinit var folder: File
    fun init(context: Context) { folder = File(context.filesDir, "tracking").apply { mkdirs() } }
    private val file get() = File(folder, "days.json")
    fun rawLog(id: String) = File(folder, "$id.swlog")

    fun all(): List<SkiDay> = runCatching {
        Api.json.decodeFromString(kotlinx.serialization.builtins.ListSerializer(SkiDay.serializer()), file.readText())
    }.getOrDefault(emptyList()).sortedByDescending { it.start }

    @Synchronized fun save(day: SkiDay) = write(all().filter { it.id != day.id } + day)

    @Synchronized fun delete(day: SkiDay) {
        write(all().filter { it.id != day.id })
        rawLog(day.id).delete()
    }

    private fun write(days: List<SkiDay>) {
        val tmp = File(folder, "days.json.tmp")
        tmp.writeText(Api.json.encodeToString(kotlinx.serialization.builtins.ListSerializer(SkiDay.serializer()), days))
        tmp.renameTo(file)
    }
}

// A resort's lifts and trails from OpenStreetMap (snowway.app/api/app/resorts/<slug>/map), kept on the phone so the
// map and run names work with no signal on the mountain.
@Serializable
data class ResortTrailMap(val lifts: List<Line> = emptyList(), val runs: List<Line> = emptyList()) {
    @Serializable
    data class Line(val name: String? = null, val type: String? = null, val difficulty: String? = null, val points: List<List<Double>> = emptyList())

    val trailLines get() = runs.map { TrailLine(it.name, it.difficulty, it.points.map { p -> p[0] to p[1] }) }
    val liftLines get() = lifts.map { TrailLine(it.name, it.type, it.points.map { p -> p[0] to p[1] }) }

    companion object {
        private fun file(slug: String) = File(File(SkiDayStore.folder, "maps").apply { mkdirs() }, "$slug.json")
        fun cached(slug: String) = runCatching { Api.json.decodeFromString(serializer(), file(slug).readText()) }.getOrNull()

        // The copy on the phone if it's under a week old, else a fresh one (falling back to the old copy offline).
        suspend fun load(slug: String): ResortTrailMap? {
            val f = file(slug)
            if (f.exists() && System.currentTimeMillis() - f.lastModified() < 7 * 86_400_000L) cached(slug)?.let { return it }
            return runCatching {
                val text = Api.get("/api/app/resorts/$slug/map", emptyList(), null)
                Api.json.decodeFromString(serializer(), text).also { f.writeText(text) }
            }.onFailure { android.util.Log.w("track", "trail map $slug: $it") }.getOrNull() ?: cached(slug)
        }
    }
}

// Records a day: GPS and the barometer about once a second, written to disk as they come (a crash or a dead battery
// loses seconds, not the day), and measured live with the same code that measures the saved day. A foreground
// service keeps it running in a pocket with the screen off; only "while using the app" location is needed.
object TrackRecorder {
    enum class State { Idle, Recording, Finishing }

    var state by mutableStateOf(State.Idle); private set
    var sport by mutableStateOf("ski"); private set
    var startedAt by mutableDoubleStateOf(0.0); private set
    var stats by mutableStateOf<DayStats?>(null); private set
    var now by mutableStateOf(Segmenter.Kind.Idle); private set
    var paths by mutableStateOf<List<SkiPath>>(emptyList()); private set
    var movedM by mutableDoubleStateOf(0.0); private set
    var elevationM by mutableStateOf<Double?>(null); private set
    var resort by mutableStateOf<Pair<String, String>?>(null); private set // name, slug
    var resortMap by mutableStateOf<ResortTrailMap?>(null); private set
    var lastDay by mutableStateOf<SkiDay?>(null)

    private val samples = mutableListOf<Sample>()
    private var writer: FileWriter? = null
    private var dayId = ""
    private var lastMeasure = 0L
    private var lookingUp = false
    private var lookAgainAt = 0L
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main)
    private lateinit var prefs: android.content.SharedPreferences

    fun init(context: Context) {
        SkiDayStore.init(context)
        CrewDays.init(context)
        prefs = context.getSharedPreferences("snowway", Context.MODE_PRIVATE)
        resumeIfInterrupted(context)
    }

    val savedSport get() = prefs.getString("trackSport", "ski") ?: "ski"
    fun saveSport(s: String) = prefs.edit().putString("trackSport", s).apply()
    // Whether the "count your runs" explainer has been shown (once, before the first day).
    var explained: Boolean
        get() = prefs.getBoolean("trackExplained", false)
        set(v) { prefs.edit().putBoolean("trackExplained", v).apply() }

    fun start(context: Context, sport: String) {
        if (state != State.Idle) return
        this.sport = sport
        dayId = UUID.randomUUID().toString()
        samples.clear(); stats = null; movedM = 0.0; elevationM = null; resort = null; resortMap = null; paths = emptyList()
        now = Segmenter.Kind.Idle
        startedAt = System.currentTimeMillis() / 1000.0
        writer = FileWriter(SkiDayStore.rawLog(dayId), true)
        prefs.edit().putString("trackActive", dayId).putString("trackSport", sport).putLong("trackStartMs", (startedAt * 1000).toLong()).apply()
        state = State.Recording
        ContextCompat.startForegroundService(context, Intent(context, TrackService::class.java))
        Analytics.capture("ski_day_started", mapOf("sport" to sport))
    }

    // The app was closed mid-day (the system, a crash, a reboot): pick the same day back up from its raw log.
    private fun resumeIfInterrupted(context: Context) {
        val id = prefs.getString("trackActive", null) ?: return
        val log = SkiDayStore.rawLog(id)
        if (!log.exists()) { prefs.edit().remove("trackActive").apply(); return }
        dayId = id
        sport = savedSport
        startedAt = prefs.getLong("trackStartMs", 0L).takeIf { it > 0 }?.let { it / 1000.0 } ?: (System.currentTimeMillis() / 1000.0)
        samples.clear(); samples += log.readLines().mapNotNull { Sample.parse(it) }
        writer = FileWriter(log, true)
        state = State.Recording
        measure(force = true)
        runCatching { ContextCompat.startForegroundService(context, Intent(context, TrackService::class.java)) }
    }

    // From the service, on the main thread.
    fun add(s: Sample) {
        if (state != State.Recording) return
        samples += s
        runCatching { writer?.write(s.line() + "\n"); writer?.flush() }
        measure()
    }

    // The live numbers: the whole day so far through the segmenter, every 5 seconds.
    fun measure(force: Boolean = false) {
        val t = System.currentTimeMillis()
        if ((!force && t - lastMeasure < 5000) || samples.size <= 2) return
        lastMeasure = t
        val r = Segmenter.segment(samples)
        stats = DayStats(r, samples)
        now = r.segments.lastOrNull()?.kind ?: Segmenter.Kind.Idle
        paths = paths(r, samples)
        movedM = moved(samples, r)
        val recent = samples.takeLast(10).filter { it.hasGoodFix }.map { it.gpsAltitude }.sorted()
        if (recent.isNotEmpty()) elevationM = recent[recent.size / 2]
        if (resort == null && !lookingUp && t > lookAgainAt) samples.lastOrNull { it.hasGoodFix }?.let { findResort(it.lat, it.lng) }
    }

    // Which mountain you're at (nearest within 20 miles), and its trail map. Tries again a minute later if not yet.
    private fun findResort(lat: Double, lng: Double) {
        lookingUp = true
        scope.launch {
            val near = runCatching { Api.powder(null, lat, lng, nearest = true, limit = 1).resorts.firstOrNull() }.getOrNull()
            if (near != null && (near.miles ?: 99) <= 20 && state == State.Recording) {
                resort = near.name to near.slug
                resortMap = ResortTrailMap.load(near.slug)
            } else lookAgainAt = System.currentTimeMillis() + 60_000
            lookingUp = false
        }
    }

    // Ends the day: the final measure, then save it on the phone.
    suspend fun stop(context: Context) {
        if (state != State.Recording) return
        state = State.Finishing
        context.stopService(Intent(context, TrackService::class.java))
        runCatching { writer?.close() }; writer = null
        prefs.edit().remove("trackActive").apply()
        val day = withContext(Dispatchers.Default) {
            val r = Segmenter.segment(samples)
            val s = DayStats(r, samples)
            var name = resort?.first; var slug = resort?.second
            // On the mountain the signal can be weak: wait at most a few seconds, then save the day without them.
            if (slug == null) samples.lastOrNull { it.hasGoodFix }?.let { fix ->
                withTimeoutOrNull(8000) { runCatching { Api.powder(null, fix.lat, fix.lng, nearest = true, limit = 1).resorts.firstOrNull() }.getOrNull() }
                    ?.takeIf { (it.miles ?: 99) <= 20 }?.let { name = it.name; slug = it.slug }
            }
            val map = resortMap ?: slug?.let { s -> ResortTrailMap.cached(s) ?: withTimeoutOrNull(8000) { ResortTrailMap.load(s) } }
            SkiDay(
                id = dayId, sport = sport, start = startedAt, end = maxOf(System.currentTimeMillis() / 1000.0, samples.lastOrNull()?.time ?: 0.0),
                resort = name, resortSlug = slug, runs = namedRuns(r, samples, map), lifts = s.lifts, verticalM = s.vertical,
                topSpeedMS = s.topSpeed, skiDistanceM = s.skiDistance, timeOnRunsS = s.timeOnRuns, timeOnLiftsS = s.timeOnLifts,
                timeInLinesS = s.timeInLines, paths = paths(r, samples), movedM = moved(samples, r), peakElevationM = peak(samples),
                timeline = r.segments.map { SkiDay.Block(it.kind.raw, it.startTime, it.endTime) },
            ).also { Analytics.capture("ski_day_ended", mapOf("sport" to sport, "runs" to s.runs, "minutes" to (s.dayLength / 60).toInt())) }
        }
        SkiDayStore.save(day)
        lastDay = day
        scope.launch { CrewDays.shareAndSave(day) }
        samples.clear(); stats = null
        state = State.Idle
    }

    val notificationText: String get() {
        val s = stats
        return if (s == null) "Recording. Phone in your pocket is fine."
        else "${s.runs} ${if (s.runs == 1) "run" else "runs"} · ${Units.vertical(s.vertical)} · top ${Units.speed(s.topSpeed)}"
    }

    // Names each run (the trail you spent most of it on) and the lift you rode before it.
    fun namedRuns(r: Segmenter.Result, samples: List<Sample>, map: ResortTrailMap?): List<SkiDay.Run> {
        val trails = map?.trailLines.orEmpty(); val lifts = map?.liftLines.orEmpty()
        fun track(s: Segmenter.Segment): List<Pair<Double, Double>> {
            val step = maxOf(1, (s.end - s.start) / 60)
            return (s.start..s.end step step).map { samples[it] }.filter { it.hasGoodFix }.map { it.lat to it.lng }
        }
        var lastLift: String? = null
        val out = mutableListOf<SkiDay.Run>()
        for (seg in r.segments) {
            if (seg.kind == Segmenter.Kind.Lift) lastLift = if (lifts.isEmpty()) null else TrailNamer.name(track(seg), lifts, reach = 30.0)?.name
            if (seg.kind != Segmenter.Kind.Run) continue
            val match = if (trails.isEmpty()) null else TrailNamer.name(track(seg), trails)
            out += SkiDay.Run(seg.startTime, seg.endTime, seg.vertical, seg.topSpeed, seg.distance, match?.name, match?.detail, lastLift)
            lastLift = null
        }
        return out
    }

    // The day's high point from GPS altitude (a 9-sample median, so one bad reading can't set it).
    fun peak(samples: List<Sample>): Double? {
        val alts = samples.filter { it.hasGoodFix }.map { it.gpsAltitude }
        if (alts.size < 9) return alts.maxOrNull()
        return Segmenter.median(alts, 4).maxOrNull()
    }

    // Distance moved: only steps of 15 m or more from the last counted point; time in a car doesn't count.
    fun moved(samples: List<Sample>, r: Segmenter.Result): Double {
        val driving = BooleanArray(samples.size)
        for (seg in r.segments) if (seg.kind == Segmenter.Kind.Transport) for (i in seg.start..seg.end) driving[i] = true
        var total = 0.0; var anchor: Sample? = null
        samples.forEachIndexed { i, s ->
            if (!s.hasGoodFix) return@forEachIndexed
            if (driving[i]) { anchor = null; return@forEachIndexed }
            val a = anchor
            if (a == null) { anchor = s; return@forEachIndexed }
            val d = groundDistance(a.lat, a.lng, s.lat, s.lng)
            // A jump faster than 50 m/s is a stale or bad fix (a phone's first fix can be miles off), not movement.
            if (s.time > a.time && d / (s.time - a.time) > 50) { anchor = s; return@forEachIndexed }
            if (d >= 15) { total += d; anchor = s }
        }
        return total
    }

    // The day as colored pieces for the map, about one point every 3 seconds (only good GPS fixes).
    fun paths(r: Segmenter.Result, samples: List<Sample>): List<SkiPath> = r.segments.map { seg ->
        SkiPath(seg.kind.raw, (seg.start..seg.end step 3).map { samples[it] }.filter { it.hasGoodFix }.map { listOf(it.lat, it.lng) })
    }.filter { it.points.size > 1 }

    // Debug builds: a made-up day of laps plays in fast, for testing without a mountain.
    fun replayDemo(laps: Int = 4) {
        if (state != State.Idle) return
        sport = "ski"; dayId = UUID.randomUUID().toString(); startedAt = System.currentTimeMillis() / 1000.0
        samples.clear(); stats = null; resort = null; resortMap = null; paths = emptyList()
        state = State.Recording
        // Shifted to end now, so the timer and the saved day show how long the laps really take.
        val made = DemoDay.make(laps)
        val shift = System.currentTimeMillis() / 1000.0 - made.last().time
        val day = made.map { it.copy(time = it.time + shift) }
        startedAt = day.first().time
        scope.launch {
            resort = "Alta" to "alta"
            launch { resortMap = ResortTrailMap.load("alta") }
            for (chunk in day.chunked(30)) {
                if (state != State.Recording) return@launch
                samples += chunk; measure(force = true); delay(33)
            }
        }
    }
}

// Keeps the recording going with the screen off: GPS once a second, the barometer, and a notification with the
// day so far (Android requires one for a foreground service; it also takes you back to the Track tab).
class TrackService : Service(), SensorEventListener {
    private lateinit var client: FusedLocationProviderClient
    private var sensors: SensorManager? = null
    private var baseAltitude = Double.NaN
    private var baro = Double.NaN
    private var ticker: Job? = null

    private val callback = object : LocationCallback() {
        override fun onLocationResult(result: LocationResult) {
            for (l in result.locations) {
                TrackRecorder.add(Sample(
                    time = l.time / 1000.0, lat = l.latitude, lng = l.longitude,
                    horizontalAccuracy = if (l.hasAccuracy()) l.accuracy.toDouble() else -1.0,
                    gpsAltitude = if (l.hasAltitude()) l.altitude else 0.0,
                    speed = if (l.hasSpeed()) l.speed.toDouble() else -1.0,
                    speedAccuracy = if (Build.VERSION.SDK_INT >= 26 && l.hasSpeedAccuracy()) l.speedAccuracyMetersPerSecond.toDouble() else -1.0,
                    course = if (l.hasBearing()) l.bearing.toDouble() else -1.0,
                    baroAltitude = baro,
                ))
            }
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    @SuppressLint("MissingPermission")
    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val n = notification()
        if (Build.VERSION.SDK_INT >= 29) startForeground(ID, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION) else startForeground(ID, n)
        if (TrackRecorder.state == TrackRecorder.State.Idle) { stopSelf(); return START_NOT_STICKY }
        client = LocationServices.getFusedLocationProviderClient(this)
        val request = LocationRequest.Builder(Priority.PRIORITY_HIGH_ACCURACY, 1000).setMinUpdateIntervalMillis(1000).setWaitForAccurateLocation(false).build()
        runCatching { client.requestLocationUpdates(request, callback, Looper.getMainLooper()) }
        sensors = getSystemService(SensorManager::class.java)
        sensors?.getDefaultSensor(Sensor.TYPE_PRESSURE)?.let { sensors?.registerListener(this, it, SensorManager.SENSOR_DELAY_NORMAL) }
        ticker?.cancel()
        ticker = CoroutineScope(Dispatchers.Main).launch {
            while (isActive) { delay(15_000); getSystemService(NotificationManager::class.java)?.notify(ID, notification()) }
        }
        return START_STICKY
    }

    // The barometer's altitude, relative to the day's first reading (precise for changes, which is all we need).
    override fun onSensorChanged(e: SensorEvent) {
        val a = SensorManager.getAltitude(SensorManager.PRESSURE_STANDARD_ATMOSPHERE, e.values[0]).toDouble()
        if (baseAltitude.isNaN()) baseAltitude = a
        baro = a - baseAltitude
    }
    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}

    override fun onDestroy() {
        ticker?.cancel()
        runCatching { client.removeLocationUpdates(callback) }
        sensors?.unregisterListener(this)
        super.onDestroy()
    }

    private fun notification(): Notification {
        val m = getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= 26 && m?.getNotificationChannel(CHANNEL) == null) {
            m?.createNotificationChannel(NotificationChannel(CHANNEL, "Ski day recording", NotificationManager.IMPORTANCE_LOW).apply {
                description = "Shows while SnowWay records your ski day."
            })
        }
        val open = PendingIntent.getActivity(this, 7, Intent(this, NativeActivity::class.java).putExtra("url", "/ski")
            .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP), PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        return NotificationCompat.Builder(this, CHANNEL)
            .setSmallIcon(R.drawable.ic_stat_snowway).setColor(0xFF22D3EE.toInt())
            .setContentTitle(if (TrackRecorder.sport == "snowboard") "Recording your snowboard day" else "Recording your ski day")
            .setContentText(TrackRecorder.notificationText)
            .setOngoing(true).setOnlyAlertOnce(true).setContentIntent(open)
            .setCategory(NotificationCompat.CATEGORY_WORKOUT)
            .setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE) // show it the moment the day starts (Android 12+ waits 10 s otherwise)
            .build()
    }

    companion object { private const val ID = 4242; private const val CHANNEL = "tracking" }
}

// A made-up day for testing anywhere: laps on real Alta geometry (Collins up, Mambo or Spring Valley down), with
// GPS noise. Same as the iPhone app's DemoDay, so the runs come out named "from Collins".
object DemoDay {
    private val collins = listOf(40.58089 to -111.63797, 40.57254 to -111.63175)
    private val mambo = listOf(40.5718 to -111.6316, 40.57174 to -111.63228, 40.57185 to -111.63242, 40.57299 to -111.63262,
        40.57305 to -111.63273, 40.57306 to -111.63292, 40.57296 to -111.63354, 40.57261 to -111.63412, 40.57242 to -111.63468,
        40.57247 to -111.63489, 40.57486 to -111.63607, 40.57599 to -111.63652, 40.5764 to -111.6368, 40.57679 to -111.63732,
        40.57731 to -111.63783, 40.5778 to -111.63805, 40.58086 to -111.63812)
    private val springValley = listOf(40.57254 to -111.63432, 40.57298 to -111.63464, 40.57375 to -111.63469,
        40.57481 to -111.63525, 40.57696 to -111.63591, 40.57746 to -111.63615, 40.57844 to -111.63621, 40.5789 to -111.63662,
        40.57906 to -111.63718, 40.58014 to -111.63772, 40.58069 to -111.63812)

    fun make(laps: Int): List<Sample> {
        val out = mutableListOf<Sample>()
        var t = System.currentTimeMillis() / 1000.0; var alt = 0.0
        var here = collins[0]
        val rnd = java.util.Random(7)
        fun r(a: Double) = (rnd.nextDouble() * 2 - 1) * a
        fun sample(p: Pair<Double, Double>, speed: Double, m: Sample.Motion) {
            out += Sample(t, p.first + r(0.00003), p.second + r(0.00003), 6.0, 2600 + alt + r(6.0), speed + r(0.3), 0.8,
                baroAltitude = alt + r(0.3), motion = m)
        }
        fun stay(seconds: Int, m: Sample.Motion) = repeat(seconds) { t += 1; sample(here, 0.2, m) }
        fun follow(line: List<Pair<Double, Double>>, speed: Double, vertical: Double) {
            val legs = line.zipWithNext { a, b -> groundDistance(a.first, a.second, b.first, b.second) }
            val total = legs.sum(); val seconds = (total / speed).toInt()
            for (k in 1..seconds) {
                t += 1; alt += vertical / seconds
                var d = total * k / seconds; var i = 0
                while (i < legs.size - 1 && d > legs[i]) { d -= legs[i]; i++ }
                val f = if (legs[i] > 0) minOf(1.0, d / legs[i]) else 1.0
                here = (line[i].first + (line[i + 1].first - line[i].first) * f) to (line[i].second + (line[i + 1].second - line[i].second) * f)
                sample(here, speed, Sample.Motion.Unknown)
            }
        }
        for (i in 0 until laps) {
            stay(150, Sample.Motion.Stationary)
            follow(collins, 4.5, 380.0)
            stay(40, Sample.Motion.Walking)
            follow(if (i % 2 == 0) mambo else springValley, 10.0 + i, -380.0)
            here = collins[0]
        }
        return out
    }
}
