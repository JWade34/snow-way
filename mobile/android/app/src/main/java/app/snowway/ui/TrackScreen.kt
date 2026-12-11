package app.snowway.ui

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.activity.compose.BackHandler
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import app.snowway.track.*
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import java.io.File
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.util.Locale
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min

// Track: record a ski day with the phone in a pocket, then every day you've recorded, season by season.
// Same screen as the iPhone app's Track tab.
@Composable
fun TrackScreen() {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    var days by remember { mutableStateOf(SkiDayStore.all()) }
    var showing by remember { mutableStateOf<SkiDay?>(null) }
    var sport by remember { mutableStateOf(TrackRecorder.savedSport) }
    var problem by remember { mutableStateOf<String?>(null) }
    var confirmEnd by remember { mutableStateOf(false) }
    var asking by remember { mutableStateOf(false) }

    LaunchedEffect(Unit) { CrewDays.retryUnshared(); days = SkiDayStore.all() }

    // The day that just ended opens on its own.
    val last = TrackRecorder.lastDay
    var justEnded by remember { mutableStateOf(false) }
    LaunchedEffect(last) { if (last != null) { days = SkiDayStore.all(); showing = last; justEnded = last.runs.size >= 3; TrackRecorder.lastDay = null } }

    fun begin() {
        problem = null
        TrackRecorder.start(context, sport)
    }
    val ask = rememberLauncherForActivityResult(ActivityResultContracts.RequestMultiplePermissions()) { result ->
        asking = false
        Prefs.askedLocation = true
        if (result.values.any { it }) begin()
        else problem = "Location is off for SnowWay. Turn it on in Settings to record."
    }
    fun start() {
        if (PhoneLocation.allowed(context) && TrackRecorder.explained) { begin(); return }
        asking = true
    }

    showing?.let { day ->
        DayDetail(day, close = { showing = null; days = SkiDayStore.all(); if (justEnded) { justEnded = false; AppReview.ask("ski_day") } }, deleted = { SkiDayStore.delete(day); days = SkiDayStore.all(); showing = null })
        return
    }

    Box(Modifier.fillMaxSize().background(Brand.ink)) {
        Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(horizontal = 16.dp)) {
            Text("Track", Modifier.padding(top = 12.dp, bottom = 16.dp), fontSize = 34.sp, fontWeight = FontWeight.Black)
            if (TrackRecorder.state == TrackRecorder.State.Idle) StartCard(sport, { sport = it; TrackRecorder.saveSport(it) }, ::start)
            else LiveCard(finishing = TrackRecorder.state == TrackRecorder.State.Finishing) { confirmEnd = true }
            problem?.let { p ->
                Text(p, Modifier.padding(top = 10.dp).clickable {
                    context.startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:${context.packageName}")))
                }, color = Brand.amber, fontSize = 13.sp, fontWeight = FontWeight.SemiBold)
            }
            Spacer(Modifier.height(22.dp))
            if (days.isEmpty()) {
                SectionLabel("Your days")
                Text("Your ski days show here: runs, vertical and top speed for each one, season by season.", color = Brand.label, fontSize = 15.sp)
            } else {
                Lifetime(days)
                Spacer(Modifier.height(22.dp))
                Seasons(days) { showing = it }
            }
            Spacer(Modifier.height(40.dp))
        }
    }

    if (asking) TrackPermission(onContinue = {
        TrackRecorder.explained = true
        if (PhoneLocation.allowed(context)) { asking = false; begin(); return@TrackPermission }
        val perms = arrayOf(Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION)
        ask.launch(if (Build.VERSION.SDK_INT >= 33 && !Push.allowed(context)) perms + Manifest.permission.POST_NOTIFICATIONS else perms)
    }, close = { asking = false })

    if (confirmEnd) AlertDialog(
        onDismissRequest = { confirmEnd = false },
        title = { Text("End your ski day?") },
        text = { Text("It saves to your days on this phone.") },
        confirmButton = { TextButton({ confirmEnd = false; scope.launch { TrackRecorder.stop(context) } }) { Text("End and save", color = Brand.snow) } },
        dismissButton = { TextButton({ confirmEnd = false }) { Text("Keep recording", color = Color.White) } },
        containerColor = Brand.card,
    )

    // Debug builds: SNOWWAY_REPLAY plays a made-up Alta day in fast.
    val activity = context as? android.app.Activity
    LaunchedEffect(Unit) {
        if (app.snowway.BuildConfig.DEBUG && activity?.intent?.getBooleanExtra("SNOWWAY_REPLAY", false) == true) {
            activity.intent.removeExtra("SNOWWAY_REPLAY")
            TrackRecorder.replayDemo(activity.intent.getIntExtra("SNOWWAY_LAPS", 4))
        }
    }
}

@Composable
private fun StartCard(sport: String, pick: (String) -> Unit, start: () -> Unit) {
    Column(Modifier.fillMaxWidth().glassCard(24.dp).padding(18.dp), verticalArrangement = Arrangement.spacedBy(16.dp)) {
        Text("Record your day", fontSize = 22.sp, fontWeight = FontWeight.Bold)
        Text("Runs, vertical and top speed, counted for you. Phone in your pocket, screen off.", color = Brand.label, fontSize = 15.sp)
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            for ((key, label) in listOf("ski" to "Ski", "snowboard" to "Snowboard")) {
                val on = sport == key
                Row(Modifier.clip(CircleShape).background(if (on) Color.White else Color.White.copy(alpha = 0.08f))
                    .border(1.dp, if (on) Color.Transparent else Color.White.copy(alpha = 0.14f), CircleShape)
                    .clickable { pick(key) }.padding(horizontal = 14.dp, vertical = 9.dp),
                    verticalAlignment = Alignment.CenterVertically) {
                    Icon(if (key == "ski") Icons.Default.DownhillSkiing else Icons.Default.Snowboarding, null, Modifier.size(18.dp), tint = if (on) Brand.ink else Color.White)
                    Text(label, Modifier.padding(start = 6.dp), color = if (on) Brand.ink else Color.White, fontSize = 15.sp, fontWeight = FontWeight.SemiBold)
                }
            }
        }
        Button(start, Modifier.fillMaxWidth().height(52.dp), shape = RoundedCornerShape(16.dp),
            colors = ButtonDefaults.buttonColors(containerColor = Color.White, contentColor = Brand.ink)) {
            Icon(Icons.Default.FiberManualRecord, null, Modifier.size(18.dp), tint = Color(0xFFEF4444))
            Text("Start ${if (sport == "ski") "ski" else "snowboard"} day", Modifier.padding(start = 8.dp), fontSize = 17.sp, fontWeight = FontWeight.Bold)
        }
    }
}

@Composable
private fun LiveCard(finishing: Boolean, end: () -> Unit) {
    val s = TrackRecorder.stats
    var tick by remember { mutableLongStateOf(System.currentTimeMillis()) }
    LaunchedEffect(Unit) { while (true) { delay(1000); tick = System.currentTimeMillis() } }
    val pulse by rememberInfiniteTransition(label = "dot").animateFloat(1f, 0.3f,
        infiniteRepeatable(tween(900), RepeatMode.Reverse), label = "dot")
    val now = when (TrackRecorder.now) {
        Segmenter.Kind.Run -> "On a run"; Segmenter.Kind.Lift -> "On a lift"; Segmenter.Kind.LiftLine -> "In line"
        Segmenter.Kind.Transport -> "Driving"; Segmenter.Kind.Idle -> if (s == null) "Recording" else "Stopped"
    }
    Column(Modifier.fillMaxWidth().glassCard(24.dp).padding(18.dp), verticalArrangement = Arrangement.spacedBy(18.dp)) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Box(Modifier.size(9.dp).alpha(pulse).background(Brand.snow, CircleShape))
            Text(now, Modifier.padding(start = 8.dp), color = Brand.ice, fontSize = 15.sp, fontWeight = FontWeight.SemiBold)
            TrackRecorder.resort?.let { Text(" · ${it.first}", color = Brand.label, fontSize = 15.sp, fontWeight = FontWeight.SemiBold, maxLines = 1, overflow = TextOverflow.Ellipsis, modifier = Modifier.weight(1f, false)) }
            Spacer(Modifier.weight(1f))
            val secs = ((tick / 1000.0) - TrackRecorder.startedAt).toLong().coerceAtLeast(0)
            Text("%d:%02d:%02d".format(secs / 3600, secs / 60 % 60, secs % 60), color = Brand.label, fontSize = 15.sp, fontWeight = FontWeight.SemiBold)
        }
        Column {
            Row(verticalAlignment = Alignment.Bottom) {
                Text(Units.verticalNumber(s?.vertical ?: 0.0), fontSize = 72.sp, fontWeight = FontWeight.Black, lineHeight = 72.sp,
                    style = LocalTextStyle.current.copy(brush = Brush.verticalGradient(listOf(Color.White, Brand.ice, Brand.snow))))
                Text(Units.verticalUnit, Modifier.padding(start = 6.dp, bottom = 12.dp), color = Brand.label, fontSize = 20.sp, fontWeight = FontWeight.Bold)
            }
            Text("vertical today", fontSize = 15.sp, fontWeight = FontWeight.SemiBold)
            val moved = buildList {
                add("${Units.distance(TrackRecorder.movedM)} moved")
                TrackRecorder.elevationM?.let { add("${Units.vertical(it)} elevation") }
            }.joinToString(" · ")
            Text(moved, Modifier.padding(top = 4.dp), color = Brand.label, fontSize = 13.sp, fontWeight = FontWeight.SemiBold)
        }
        DayMap(TrackRecorder.paths, TrackRecorder.resortMap, Modifier.fillMaxWidth().height(230.dp))
        Row(Modifier.fillMaxWidth().glassCard(18.dp).padding(vertical = 12.dp)) {
            val runs = s?.runs ?: 0; val lifts = s?.lifts ?: 0
            LiveStat("$runs", if (runs == 1) "Run" else "Runs")
            LiveStat(Units.speedNumber(s?.topSpeed ?: 0.0), "Top ${Units.speedUnit}")
            LiveStat("$lifts", if (lifts == 1) "Lift" else "Lifts")
            LiveStat(Units.duration(s?.timeInLines ?: 0.0), "In line")
        }
        OutlinedButton(end, Modifier.fillMaxWidth().height(50.dp), enabled = !finishing, shape = RoundedCornerShape(16.dp),
            border = androidx.compose.foundation.BorderStroke(1.dp, Color.White.copy(alpha = 0.2f)),
            colors = ButtonDefaults.outlinedButtonColors(containerColor = Color.White.copy(alpha = 0.08f), contentColor = Color.White)) {
            if (finishing) CircularProgressIndicator(Modifier.size(20.dp), color = Color.White, strokeWidth = 2.dp)
            else { Icon(Icons.Default.Stop, null); Text("End day", Modifier.padding(start = 6.dp), fontSize = 17.sp, fontWeight = FontWeight.Bold) }
        }
    }
}

@Composable
private fun RowScope.LiveStat(value: String, label: String) {
    Column(Modifier.weight(1f), horizontalAlignment = Alignment.CenterHorizontally) {
        Text(value, fontSize = 22.sp, fontWeight = FontWeight.Bold, maxLines = 1)
        Text(label, color = Brand.label, fontSize = 12.sp, fontWeight = FontWeight.SemiBold, maxLines = 1)
    }
}

// Your skiing like a trophy case: days, vertical, mountains and lift rides, all time.
@Composable
private fun Lifetime(days: List<SkiDay>) {
    val places = days.mapNotNull { it.resort }.toSet().size
    val lifts = days.sumOf { it.lifts }
    Row(Modifier.fillMaxWidth().glassCard(22.dp).padding(vertical = 16.dp), verticalAlignment = Alignment.CenterVertically) {
        LogStat("${days.size}", if (days.size == 1) "day" else "days")
        Divider()
        LogStat(Units.shortVertical(days.sumOf { it.verticalM }), "vertical")
        Divider()
        LogStat("$places", if (places == 1) "mountain" else "mountains")
        Divider()
        LogStat("$lifts", if (lifts == 1) "lift ride" else "lift rides")
    }
}

@Composable private fun Divider() = Box(Modifier.width(1.dp).height(34.dp).background(Color.White.copy(alpha = 0.15f)))

@Composable
private fun RowScope.LogStat(value: String, label: String) {
    Column(Modifier.weight(1f), horizontalAlignment = Alignment.CenterHorizontally) {
        Text(value, fontSize = 20.sp, fontWeight = FontWeight.Bold, maxLines = 1)
        Text(label, color = Brand.label, fontSize = 12.sp, fontWeight = FontWeight.SemiBold, maxLines = 1)
    }
}

private val zone get() = ZoneId.systemDefault()
private fun date(t: Double) = Instant.ofEpochMilli((t * 1000).toLong()).atZone(zone)

// Seasons run August to July ("2026/27 season"), newest first, each with its bars and its days.
@Composable
private fun Seasons(days: List<SkiDay>, open: (SkiDay) -> Unit) {
    val seasons = days.groupBy { val d = date(it.start); if (d.monthValue >= 8) d.year else d.year - 1 }.toSortedMap(compareByDescending { it })
    // Free opens your last 7 days; older ones stay saved and open with Plus.
    val locked = if (Plus.active) emptySet() else days.sortedByDescending { it.start }.drop(Plus.FREE_DAYS).map { it.id }.toSet()
    Column(verticalArrangement = Arrangement.spacedBy(22.dp)) {
        if (locked.isNotEmpty()) Text("Free keeps your last ${Plus.FREE_DAYS} ski days. Plus keeps every season.", color = Brand.muted, fontSize = 13.sp)
        for ((year, list) in seasons) {
            Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Row(verticalAlignment = Alignment.Bottom) {
                    Text("$year/${"%02d".format((year + 1) % 100)} Season", Modifier.weight(1f), fontSize = 20.sp, fontWeight = FontWeight.Bold)
                    Text("${list.size} ${if (list.size == 1) "day" else "days"} · ${Units.shortVertical(list.sumOf { it.verticalM })}", color = Brand.label, fontSize = 14.sp, fontWeight = FontWeight.SemiBold)
                }
                if (list.size > 1) SeasonBars(list.reversed())
                Column(Modifier.fillMaxWidth().glassCard(20.dp)) {
                    list.forEachIndexed { i, day ->
                        val isLocked = day.id in locked
                        DayRow(day, isLocked) { if (isLocked) Plus.gate("season_day") else open(day) }
                        if (i < list.size - 1) Box(Modifier.padding(start = 72.dp).fillMaxWidth().height(1.dp).background(Color.White.copy(alpha = 0.1f)))
                    }
                }
            }
        }
    }
}

private val palette = listOf(Brand.snow, Color(0xFFFFB84D), Color(0xFF8CD973), Color(0xFFF280B3), Color(0xFFB399FF), Brand.ice)

// One bar per day in order, as tall as its vertical, colored by mountain (your home mountain keeps the first color).
@Composable
private fun SeasonBars(days: List<SkiDay>) {
    val counts = days.groupingBy { it.resort ?: "Other" }.eachCount()
    val mountains = counts.keys.sortedWith(compareByDescending<String> { counts[it] }.thenBy { it })
    fun color(d: SkiDay): Color { val i = mountains.indexOf(d.resort ?: "Other"); return if (i < palette.size - 1) palette[i] else palette.last().copy(alpha = 0.6f) }
    val tallest = max(1.0, days.maxOf { it.verticalM })
    Column(Modifier.fillMaxWidth().glassCard(20.dp).padding(14.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
        Row(Modifier.fillMaxWidth().height(64.dp), horizontalArrangement = Arrangement.spacedBy(if (days.size > 40) 2.dp else 4.dp), verticalAlignment = Alignment.Bottom) {
            for (d in days) Box(Modifier.weight(1f, fill = false).widthIn(max = 22.dp).fillMaxWidth()
                .height(max(4.0, 64 * d.verticalM / tallest).dp).background(color(d), RoundedCornerShape(3.dp)))
        }
        Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            mountains.take(palette.size - 1).forEachIndexed { i, name ->
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Box(Modifier.size(8.dp).background(palette[i], CircleShape))
                    Text(name, Modifier.padding(start = 5.dp), color = Brand.label, fontSize = 12.sp, fontWeight = FontWeight.SemiBold, maxLines = 1)
                }
            }
        }
    }
}

@Composable
private fun DayRow(day: SkiDay, locked: Boolean = false, onClick: () -> Unit) {
    Row(Modifier.fillMaxWidth().clickable(onClick = onClick).padding(14.dp), verticalAlignment = Alignment.CenterVertically) {
        Box(Modifier.size(44.dp).background(Color.White.copy(alpha = 0.08f), RoundedCornerShape(12.dp)), contentAlignment = Alignment.Center) {
            Icon(if (day.sport == "snowboard") Icons.Default.Snowboarding else Icons.Default.DownhillSkiing, null, tint = Brand.snow)
        }
        Column(Modifier.weight(1f).padding(horizontal = 14.dp)) {
            Text(day.resort ?: date(day.start).format(DateTimeFormatter.ofPattern("EEEE", Locale.US)), fontSize = 16.sp, fontWeight = FontWeight.SemiBold, maxLines = 1)
            Text(date(day.start).format(DateTimeFormatter.ofPattern("MMM d, yyyy", Locale.US)), color = Brand.label, fontSize = 13.sp)
        }
        if (locked) Row(verticalAlignment = Alignment.CenterVertically) {
            Icon(Icons.Default.Lock, null, Modifier.size(14.dp), tint = Brand.snow)
            Text("Plus", Modifier.padding(start = 4.dp), color = Brand.snow, fontSize = 13.sp, fontWeight = FontWeight.Bold)
        } else Column(horizontalAlignment = Alignment.End) {
            Text(Units.vertical(day.verticalM), fontSize = 15.sp, fontWeight = FontWeight.Bold)
            Text("${day.runCount} ${if (day.runCount == 1) "run" else "runs"}", color = Brand.label, fontSize = 13.sp)
        }
    }
}

// Before Android asks for location: one screen that says why, then one Continue (Play's prominent disclosure).
@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun TrackPermission(onContinue: () -> Unit, close: () -> Unit) {
    ModalBottomSheet(close, sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true), containerColor = Brand.card) {
        Column(Modifier.padding(horizontal = 22.dp).padding(bottom = 28.dp), verticalArrangement = Arrangement.spacedBy(14.dp)) {
            Icon(Icons.Default.DownhillSkiing, null, Modifier.size(40.dp), tint = Brand.snow)
            Text("Count your runs for you", fontSize = 24.sp, fontWeight = FontWeight.Bold)
            Text("SnowWay uses your location while you record a day, including with the screen off, to count runs, lifts, vertical and top speed. " +
                "A notification shows the whole time it's recording. It stops when you end the day.", color = Brand.label, fontSize = 15.sp)
            Text("Your days stay on this phone.", color = Brand.label, fontSize = 15.sp)
            Button(onContinue, Modifier.fillMaxWidth().height(52.dp), shape = RoundedCornerShape(16.dp),
                colors = ButtonDefaults.buttonColors(containerColor = Color.White, contentColor = Brand.ink)) {
                Text("Continue", fontSize = 17.sp, fontWeight = FontWeight.Bold)
            }
        }
    }
}

// The day on a map: the resort's trails and lifts faint underneath, then your runs in cyan and lifts in white.
// Drawn from the saved points, so it works with no signal and no map tiles.
@Composable
fun DayMap(paths: List<SkiPath>, resort: ResortTrailMap?, modifier: Modifier = Modifier) {
    Box(modifier.clip(RoundedCornerShape(18.dp)).background(Color(0xFF0B1324))) {
        val pts = paths.flatMap { it.points }
        if (pts.size < 2) {
            Text("Your route shows here as you move.", Modifier.align(Alignment.Center), color = Brand.muted, fontSize = 13.sp)
            return@Box
        }
        Canvas(Modifier.fillMaxSize().padding(14.dp)) {
            var loLat = pts.minOf { it[0] }; var hiLat = pts.maxOf { it[0] }
            var loLng = pts.minOf { it[1] }; var hiLng = pts.maxOf { it[1] }
            val k = cos(Math.toRadians((loLat + hiLat) / 2))
            // At least about 400 m across, so a short day isn't blown up into noise.
            val minSpan = 0.0036
            if (hiLat - loLat < minSpan) { val c = (hiLat + loLat) / 2; loLat = c - minSpan / 2; hiLat = c + minSpan / 2 }
            if ((hiLng - loLng) * k < minSpan) { val c = (hiLng + loLng) / 2; loLng = c - minSpan / k / 2; hiLng = c + minSpan / k / 2 }
            val scale = min(size.width / ((hiLng - loLng) * k), size.height / (hiLat - loLat))
            val ox = (size.width - (hiLng - loLng) * k * scale) / 2; val oy = (size.height - (hiLat - loLat) * scale) / 2
            fun p(lat: Double, lng: Double) = Offset((ox + (lng - loLng) * k * scale).toFloat(), (oy + (hiLat - lat) * scale).toFloat())
            fun line(points: List<List<Double>>, color: Color, width: Float, dash: Boolean = false) {
                if (points.size < 2) return
                val path = Path().apply { moveTo(p(points[0][0], points[0][1]).x, p(points[0][0], points[0][1]).y); for (q in points.drop(1)) p(q[0], q[1]).let { lineTo(it.x, it.y) } }
                drawPath(path, color, style = Stroke(width, cap = StrokeCap.Round, join = StrokeJoin.Round,
                    pathEffect = if (dash) androidx.compose.ui.graphics.PathEffect.dashPathEffect(floatArrayOf(10f, 8f)) else null))
            }
            resort?.let { m ->
                for (r in m.runs) line(r.points, trailColor(r.difficulty).copy(alpha = 0.22f), 2.5f)
                for (l in m.lifts) line(l.points, Color.White.copy(alpha = 0.18f), 2f, dash = true)
            }
            for (path in paths) when (path.kind) {
                "run" -> line(path.points, Brand.snow, 7f)
                "lift" -> line(path.points, Color.White.copy(alpha = 0.85f), 4f, dash = true)
                "transport" -> {}
                else -> line(path.points, Color.White.copy(alpha = 0.35f), 3f)
            }
            pts.last().let { drawCircle(Color.White, 8f, p(it[0], it[1])); drawCircle(Brand.snow, 5f, p(it[0], it[1])) }
        }
    }
}

private fun trailColor(d: String?) = when (d) {
    "novice", "easy" -> Color(0xFF4ADE80)
    "intermediate" -> Color(0xFF60A5FA)
    "advanced", "expert", "freeride", "extreme" -> Color.White
    else -> Brand.muted
}

// The day, after it ends (and from Your days): the big numbers, the map, every run, and share.
@Composable
private fun DayDetail(day: SkiDay, close: () -> Unit, deleted: () -> Unit) {
    val context = LocalContext.current
    var map by remember { mutableStateOf<ResortTrailMap?>(null) }
    var confirmDelete by remember { mutableStateOf(false) }
    var rodeWith by remember { mutableStateOf(day.rodeWith.orEmpty()) }
    var tags by remember { mutableStateOf(day.tags.orEmpty()) }
    var tagging by remember { mutableStateOf(false) }
    LaunchedEffect(day.id) { Analytics.screen("ski_day"); day.resortSlug?.let { map = ResortTrailMap.load(it) } }
    LaunchedEffect(day.id) {
        // Tags the friends hadn't opened: have they now?
        val waiting = tags.filter { it.joined != true }.map { it.token }
        RideTagApi.status(waiting)?.let { status ->
            val updated = tags.map { t -> status[t.token]?.takeIf { it.first && t.joined != true }?.let { t.copy(joined = true, joinedName = it.second) } ?: t }
            if (updated != tags) { tags = updated; SkiDayStore.save((SkiDayStore.all().firstOrNull { it.id == day.id } ?: day).copy(tags = updated)) }
        }
        // Who you rode with: friends may have saved their day since this one.
        CrewDays.shareAndSave(day)?.let { rodeWith = it }
    }
    BackHandler(onBack = close)
    Box(Modifier.fillMaxSize().background(Brand.ink)) {
        Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(16.dp), verticalArrangement = Arrangement.spacedBy(20.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Spacer(Modifier.weight(1f))
                TextButton(close) { Text("Done", color = Color.White, fontSize = 17.sp, fontWeight = FontWeight.SemiBold) }
            }
            Column {
                Text(day.resort ?: "${day.sportLabel} day", fontSize = 32.sp, fontWeight = FontWeight.Black, lineHeight = 36.sp)
                Text(date(day.start).format(DateTimeFormatter.ofPattern("EEEE, MMMM d", Locale.US)) + " · " + day.sportLabel, color = Brand.label, fontSize = 15.sp)
            }
            if (day.paths.isNotEmpty()) DayMap(day.paths, map, Modifier.fillMaxWidth().height(340.dp))
            Row(verticalAlignment = Alignment.Bottom) {
                Text(Units.verticalNumber(day.verticalM), fontSize = 60.sp, fontWeight = FontWeight.Black, lineHeight = 60.sp,
                    style = LocalTextStyle.current.copy(brush = Brush.verticalGradient(listOf(Color.White, Brand.ice, Brand.snow))))
                Text("${Units.verticalUnit} down", Modifier.padding(start = 6.dp, bottom = 10.dp), color = Brand.label, fontSize = 20.sp, fontWeight = FontWeight.Bold)
            }
            Row(Modifier.fillMaxWidth().glassCard(18.dp).padding(vertical = 12.dp)) {
                LiveStat("${day.runCount}", if (day.runCount == 1) "Run" else "Runs")
                LiveStat("${day.lifts}", if (day.lifts == 1) "Lift" else "Lifts")
                LiveStat(Units.distance(day.skiDistanceM), "On runs")
                LiveStat(Units.duration(day.end - day.start), "Day")
            }
            val tallest = day.runs.maxByOrNull { it.verticalM }
            if (day.taggedBy == null) Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    Tile(Units.speed(day.topSpeedMS), "Top speed", null, Modifier.weight(1f))
                    Tile(tallest?.let { Units.vertical(it.verticalM) } ?: "–", "Tallest run", tallest?.name, Modifier.weight(1f))
                }
                Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    Tile(day.peakElevationM?.let { Units.vertical(it) } ?: "–", "Highest point", null, Modifier.weight(1f))
                    Tile(day.runs.maxOfOrNull { it.distanceM }?.let { Units.distance(it) } ?: "–", "Longest run", null, Modifier.weight(1f))
                }
            }
            if (day.timeline.isNotEmpty()) Timeline(day)
            if (day.runs.isNotEmpty()) Column {
                SectionLabel("Runs")
                Column(Modifier.fillMaxWidth().glassCard(18.dp)) {
                    day.runs.forEachIndexed { i, run ->
                        Row(Modifier.padding(horizontal = 14.dp, vertical = 11.dp), verticalAlignment = Alignment.CenterVertically) {
                            TrailBadge(run.difficulty, i + 1)
                            Column(Modifier.weight(1f).padding(horizontal = 10.dp)) {
                                Text(run.name ?: "Run ${i + 1}", fontSize = 16.sp, fontWeight = FontWeight.SemiBold, maxLines = 1, overflow = TextOverflow.Ellipsis)
                                Text(listOfNotNull(date(run.start).format(DateTimeFormatter.ofPattern("h:mm a", Locale.US)), run.lift?.let { "from $it" }).joinToString(" · "),
                                    color = Brand.label, fontSize = 13.sp, maxLines = 1, overflow = TextOverflow.Ellipsis)
                            }
                            Text(Units.vertical(run.verticalM), fontSize = 15.sp, fontWeight = FontWeight.SemiBold)
                            Text(Units.speed(run.topSpeedMS), Modifier.width(72.dp), color = Brand.label, fontSize = 15.sp, textAlign = androidx.compose.ui.text.style.TextAlign.End)
                        }
                        if (i < day.runs.size - 1) Box(Modifier.padding(start = 50.dp).fillMaxWidth().height(1.dp).background(Color.White.copy(alpha = 0.08f)))
                    }
                }
            }
            RodeWithCard(day, rodeWith, tags) { tagging = true }
            OutlinedButton({ shareDay(context, day, map) }, Modifier.fillMaxWidth().height(50.dp), shape = RoundedCornerShape(16.dp),
                border = androidx.compose.foundation.BorderStroke(1.dp, Color.White.copy(alpha = 0.2f)),
                colors = ButtonDefaults.outlinedButtonColors(containerColor = Color.White.copy(alpha = 0.08f), contentColor = Color.White)) {
                Icon(Icons.Default.Share, null); Text("Share your day", Modifier.padding(start = 8.dp), fontSize = 17.sp, fontWeight = FontWeight.Bold)
            }
            TextButton({ confirmDelete = true }, Modifier.fillMaxWidth()) { Text("Delete this day", color = Color(0xFFF87171), fontSize = 13.sp) }
            Spacer(Modifier.height(20.dp))
        }
    }
    if (tagging) TagFriendSheet(day, close = { tagging = false }) { tag ->
        tags = tags.filter { it.token != tag.token } + tag
        SkiDayStore.save((SkiDayStore.all().firstOrNull { it.id == day.id } ?: day).copy(tags = tags))
    }
    if (confirmDelete) AlertDialog(
        onDismissRequest = { confirmDelete = false },
        title = { Text("Delete this day?") },
        text = { Text("It's removed from SnowWay on this phone.") },
        confirmButton = { TextButton({ confirmDelete = false; deleted() }) { Text("Delete", color = Color(0xFFF87171)) } },
        dismissButton = { TextButton({ confirmDelete = false }) { Text("Cancel", color = Color.White) } },
        containerColor = Brand.card,
    )
}

@Composable
private fun Tile(value: String, title: String, detail: String?, modifier: Modifier) {
    Column(modifier.glassCard(18.dp).padding(14.dp)) {
        Text(title, color = Brand.label, fontSize = 13.sp, fontWeight = FontWeight.SemiBold)
        Text(value, fontSize = 22.sp, fontWeight = FontWeight.Bold, maxLines = 1)
        if (detail != null) Text(detail, color = Brand.muted, fontSize = 12.sp, maxLines = 1, overflow = TextOverflow.Ellipsis)
    }
}

// The trail sign: green circle, blue square, black diamond (the run number inside when it's unknown).
@Composable
private fun TrailBadge(difficulty: String?, number: Int) {
    Box(Modifier.size(28.dp), contentAlignment = Alignment.Center) {
        when (difficulty) {
            "novice", "easy" -> Box(Modifier.size(18.dp).background(Color(0xFF22C55E), CircleShape))
            "intermediate" -> Box(Modifier.size(17.dp).background(Color(0xFF3B82F6), RoundedCornerShape(2.dp)))
            "advanced", "expert", "freeride", "extreme" -> Box(Modifier.size(15.dp).rotate(45f).background(Color.Black).border(1.dp, Color.White.copy(alpha = 0.6f)))
            else -> Box(Modifier.size(26.dp).background(Color.White.copy(alpha = 0.1f), CircleShape), contentAlignment = Alignment.Center) {
                Text("$number", fontSize = 12.sp, fontWeight = FontWeight.Bold)
            }
        }
    }
}


// The day in order as one bar: runs, lifts, lines and the rest, then the time in each.
@Composable
private fun Timeline(day: SkiDay) {
    val blocks = day.timeline.filter { it.kind != "transport" }
    if (blocks.isEmpty()) return
    val t0 = blocks.first().start; val span = max(1.0, blocks.last().end - t0)
    fun tint(kind: String) = when (kind) { "run" -> Brand.snow; "lift" -> Color.White; "liftLine" -> Brand.amber; else -> Color.White.copy(alpha = 0.15f) }
    Column(Modifier.fillMaxWidth().glassCard(20.dp).padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
        SectionLabel("Your day")
        Canvas(Modifier.fillMaxWidth().height(22.dp).clip(RoundedCornerShape(6.dp))) {
            for (b in blocks) {
                val x = ((b.start - t0) / span * size.width).toFloat(); val w = max(1.5f, ((b.end - b.start) / span * size.width).toFloat())
                drawRect(tint(b.kind), Offset(x, 0f), androidx.compose.ui.geometry.Size(w, size.height))
            }
        }
        Row {
            Text(date(blocks.first().start).format(DateTimeFormatter.ofPattern("h:mm a", Locale.US)), Modifier.weight(1f), color = Brand.muted, fontSize = 12.sp)
            Text(date(blocks.last().end).format(DateTimeFormatter.ofPattern("h:mm a", Locale.US)), color = Brand.muted, fontSize = 12.sp)
        }
        Row(Modifier.fillMaxWidth()) {
            Part("Runs", day.timeOnRunsS, Brand.snow)
            Part("Lifts", day.timeOnLiftsS, Color.White)
            Part("In line", day.timeInLinesS, Brand.amber)
        }
    }
}

@Composable
private fun RowScope.Part(label: String, seconds: Double, tint: Color) {
    Row(Modifier.weight(1f), verticalAlignment = Alignment.CenterVertically) {
        Box(Modifier.size(8.dp).background(tint, CircleShape))
        Text("$label ${Units.duration(seconds)}", Modifier.padding(start = 6.dp), color = Brand.label, fontSize = 13.sp, fontWeight = FontWeight.SemiBold)
    }
}

// Share: a picture of the day (route, vertical, runs, top speed) plus a line with the link.
private fun shareDay(context: Context, day: SkiDay, map: ResortTrailMap?) {
    Analytics.capture("ski_day_share", mapOf("picture" to true))
    val text = "${Units.vertical(day.verticalM)} at ${day.resort ?: "the mountain"}. Tracked with SnowWay https://snowway.app/app?utm_source=share&utm_campaign=ski_day"
    val file = runCatching { ShareCard.render(context, day, map) }.getOrNull()
    val send = Intent(Intent.ACTION_SEND).putExtra(Intent.EXTRA_TEXT, text)
    if (file != null) {
        val uri = FileProvider.getUriForFile(context, "${context.packageName}.fileprovider", file)
        send.setType("image/png").putExtra(Intent.EXTRA_STREAM, uri).addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
    } else send.setType("text/plain")
    context.startActivity(Intent.createChooser(send, "Share your day"))
}

// The share picture, drawn with plain Android graphics: 1080x1350, dark, the route on top, the numbers below.
object ShareCard {
    fun render(context: Context, day: SkiDay, map: ResortTrailMap?): File {
        val w = 1080; val h = 1350
        val bmp = android.graphics.Bitmap.createBitmap(w, h, android.graphics.Bitmap.Config.ARGB_8888)
        val c = android.graphics.Canvas(bmp)
        val paint = android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG)
        paint.shader = android.graphics.LinearGradient(0f, 0f, 0f, h.toFloat(), 0xFF0F172A.toInt(), 0xFF0B2540.toInt(), android.graphics.Shader.TileMode.CLAMP)
        c.drawRect(0f, 0f, w.toFloat(), h.toFloat(), paint); paint.shader = null

        // The route, in the top 760 px.
        val pts = day.paths.filter { it.kind != "transport" }.flatMap { it.points }
        if (pts.size > 1) {
            val box = android.graphics.RectF(80f, 80f, w - 80f, 760f)
            val loLat = pts.minOf { it[0] }; val hiLat = pts.maxOf { it[0] }; val loLng = pts.minOf { it[1] }; val hiLng = pts.maxOf { it[1] }
            val k = cos(Math.toRadians((loLat + hiLat) / 2))
            val sx = max(1e-6, (hiLng - loLng) * k); val sy = max(1e-6, hiLat - loLat)
            val scale = min(box.width() / sx, box.height() / sy)
            val ox = box.left + (box.width() - sx * scale) / 2; val oy = box.top + (box.height() - sy * scale) / 2
            fun x(lng: Double) = (ox + (lng - loLng) * k * scale).toFloat()
            fun y(lat: Double) = (oy + (hiLat - lat) * scale).toFloat()
            paint.style = android.graphics.Paint.Style.STROKE; paint.strokeCap = android.graphics.Paint.Cap.ROUND; paint.strokeJoin = android.graphics.Paint.Join.ROUND
            fun draw(points: List<List<Double>>, color: Int, width: Float, dash: Boolean = false) {
                if (points.size < 2) return
                val p = android.graphics.Path(); p.moveTo(x(points[0][1]), y(points[0][0])); for (q in points.drop(1)) p.lineTo(x(q[1]), y(q[0]))
                paint.color = color; paint.strokeWidth = width
                paint.pathEffect = if (dash) android.graphics.DashPathEffect(floatArrayOf(18f, 14f), 0f) else null
                c.drawPath(p, paint)
            }
            c.save(); c.clipRect(0f, 0f, w.toFloat(), 800f) // the trails stay above the numbers
            map?.runs?.forEach { draw(it.points, Color.White.copy(alpha = 0.10f).toArgb(), 3f) }
            c.restore()
            for (p in day.paths) when (p.kind) {
                "run" -> draw(p.points, Brand.snow.toArgb(), 12f)
                "lift" -> draw(p.points, Color.White.copy(alpha = 0.8f).toArgb(), 6f, dash = true)
            }
            paint.pathEffect = null; paint.style = android.graphics.Paint.Style.FILL
        }

        fun text(s: String, x: Float, y: Float, size: Float, color: Int, bold: Boolean = true, right: Boolean = false) {
            paint.textSize = size; paint.color = color
            paint.typeface = android.graphics.Typeface.create(android.graphics.Typeface.DEFAULT, if (bold) android.graphics.Typeface.BOLD else android.graphics.Typeface.NORMAL)
            paint.textAlign = if (right) android.graphics.Paint.Align.RIGHT else android.graphics.Paint.Align.LEFT
            c.drawText(s, x, y, paint)
        }
        val label = Brand.label.toArgb()
        text(day.resort ?: "${day.sportLabel} day", 80f, 860f, 64f, android.graphics.Color.WHITE)
        text(date(day.start).format(DateTimeFormatter.ofPattern("EEEE, MMMM d", Locale.US)), 80f, 920f, 38f, label, bold = false)
        text(Units.verticalNumber(day.verticalM), 80f, 1080f, 150f, Brand.snow.toArgb())
        paint.textSize = 150f
        val numberWidth = paint.measureText(Units.verticalNumber(day.verticalM))
        text("${Units.verticalUnit} down", 100f + numberWidth, 1080f, 46f, label)
        text("${day.runs.size} runs", 80f, 1180f, 46f, android.graphics.Color.WHITE)
        text("top ${Units.speed(day.topSpeedMS)}", 420f, 1180f, 46f, android.graphics.Color.WHITE)
        text("${day.lifts} lifts", w - 80f, 1180f, 46f, android.graphics.Color.WHITE, right = true)
        text("SnowWay", 80f, 1280f, 40f, Brand.snow.toArgb())
        text("snowway.app", w - 80f, 1280f, 36f, label, bold = false, right = true)

        val dir = File(context.cacheDir, "share").apply { mkdirs() }
        val file = File(dir, "snowway-day.png")
        file.outputStream().use { bmp.compress(android.graphics.Bitmap.CompressFormat.PNG, 100, it) }
        return file
    }
}
