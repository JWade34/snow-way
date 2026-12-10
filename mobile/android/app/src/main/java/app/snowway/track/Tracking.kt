package app.snowway.track

import kotlin.math.*

// The tracking engine, ported line for line from the iPhone app's TrackingKit (Segmenter.swift, TrailNamer.swift),
// so both apps count runs, lifts and vertical the same way. Change one, change the other.

// One reading, about once a second: where the phone is, how fast, and the barometer's altitude.
data class Sample(
    val time: Double,                 // seconds since 1970
    val lat: Double,
    val lng: Double,
    val horizontalAccuracy: Double = 5.0, // meters; negative means no fix
    val gpsAltitude: Double,          // meters above sea level
    val speed: Double = -1.0,         // m/s; negative means unknown
    val speedAccuracy: Double = -1.0, // m/s; negative means unknown
    val course: Double = -1.0,
    val baroAltitude: Double = Double.NaN, // meters relative to the day's start; NaN when there is none
    val motion: Motion = Motion.Unknown,
) {
    enum class Motion { Unknown, Stationary, Walking, Running, Automotive, Cycling }
    val hasBarometer get() = !baroAltitude.isNaN()
    val hasGoodFix get() = horizontalAccuracy >= 0 && horizontalAccuracy < 30

    // One line in the day's raw log (written as samples come in, so a crash loses seconds, not the day).
    fun line() = "$time,$lat,$lng,$horizontalAccuracy,$gpsAltitude,$speed,$speedAccuracy,$course,$baroAltitude,${motion.ordinal}"

    companion object {
        fun parse(line: String): Sample? = runCatching {
            val p = line.split(',')
            Sample(p[0].toDouble(), p[1].toDouble(), p[2].toDouble(), p[3].toDouble(), p[4].toDouble(), p[5].toDouble(),
                p[6].toDouble(), p[7].toDouble(), p[8].toDouble(), Motion.entries[p[9].toInt()])
        }.getOrNull()
    }
}

// Distance on the ground between two points (haversine), in meters.
fun groundDistance(aLat: Double, aLng: Double, bLat: Double, bLng: Double): Double {
    val r = 6_371_000.0
    val dLat = (bLat - aLat) * PI / 180; val dLng = (bLng - aLng) * PI / 180
    val h = sin(dLat / 2).pow(2) + cos(aLat * PI / 180) * cos(bLat * PI / 180) * sin(dLng / 2).pow(2)
    return 2 * r * asin(min(1.0, sqrt(h)))
}

// Turns a day of samples into runs, lifts, lift lines and the rest. The same code runs live (on everything so far,
// every few seconds) and once more when the day ends, so the live screen and the saved day never disagree on method.
object Segmenter {
    class Tuning {
        var runDownSpeed = -0.3; var runMinMove = 1.5; var liftUpSpeed = 0.25; var liftMaxSpeed = 9.0
        var transportSpeed = 25.0; var minRunDrop = 30.0; var minRunTime = 30.0; var minLiftClimb = 25.0
        var minLiftTime = 60.0; var maxPauseInRun = 180.0; var verticalWindow = 20.0; var maxSpeed = 40.0
    }

    enum class Kind(val raw: String) { Run("run"), Lift("lift"), LiftLine("liftLine"), Idle("idle"), Transport("transport") }

    data class Segment(
        var kind: Kind, var start: Int, var end: Int, var startTime: Double, var endTime: Double,
        var vertical: Double = 0.0, var distance: Double = 0.0, var topSpeed: Double = 0.0,
    ) { val duration get() = endTime - startTime }

    class Result(val segments: List<Segment>, val altitude: List<Double>, val speed: List<Double>) {
        val runs get() = segments.filter { it.kind == Kind.Run }
        val lifts get() = segments.filter { it.kind == Kind.Lift }
    }

    fun segment(samples: List<Sample>, t: Tuning = Tuning()): Result {
        val n = samples.size
        if (n <= 2) return Result(emptyList(), samples.map { it.gpsAltitude }, samples.map { max(it.speed, 0.0) })
        val alt = filteredAltitude(samples)
        val spd = filteredSpeed(samples, t.maxSpeed)
        val vs = verticalSpeed(samples, alt, t.verticalWindow)

        var label = Array(n) { i ->
            when {
                samples[i].motion == Sample.Motion.Automotive || spd[i] > t.transportSpeed -> Kind.Transport
                vs[i] < t.runDownSpeed && spd[i] > t.runMinMove -> Kind.Run
                vs[i] > t.liftUpSpeed && spd[i] < t.liftMaxSpeed -> Kind.Lift
                else -> Kind.Idle
            }
        }
        label = absorbBlips(label, samples, 15.0)
        var segs = makeSegments(label, samples, alt, spd)
        segs = mergePauses(segs, Kind.Run, t.maxPauseInRun)
        segs = mergePauses(segs, Kind.Lift, 60.0)
        segs = recompute(segs, samples, alt, spd)

        segs = segs.map { s ->
            val c = s.copy()
            if (c.kind == Kind.Run && (c.vertical < t.minRunDrop || c.duration < t.minRunTime)) c.kind = Kind.Idle
            if (c.kind == Kind.Lift && (c.vertical < t.minLiftClimb || c.duration < t.minLiftTime)) c.kind = Kind.Idle
            c
        }
        segs = mergeSameKind(segs)
        segs = mergePauses(segs, Kind.Run, t.maxPauseInRun)
        segs = recompute(segs, samples, alt, spd)

        // The idle stretch right before a lift, if it barely moved, is the lift line.
        for (i in segs.indices) {
            if (segs[i].kind == Kind.Idle && i + 1 < segs.size && segs[i + 1].kind == Kind.Lift) {
                val a = samples[segs[i].start]; val b = samples[segs[i].end]
                if (groundDistance(a.lat, a.lng, b.lat, b.lng) < 150 && segs[i].duration < 30 * 60) segs[i].kind = Kind.LiftLine
            }
        }
        return Result(segs, alt, spd)
    }

    private fun filteredAltitude(samples: List<Sample>): List<Double> {
        val useBaro = samples.count { it.hasBarometer } > samples.size / 2
        val raw = samples.map { if (useBaro && it.hasBarometer) it.baroAltitude else it.gpsAltitude }
        return median(raw, if (useBaro) 2 else 4)
    }

    private fun filteredSpeed(samples: List<Sample>, cap: Double): List<Double> {
        val out = DoubleArray(samples.size)
        for (i in samples.indices) {
            val s = samples[i]
            if (s.speed >= 0 && (s.speedAccuracy < 0 || s.speedAccuracy < 1.5) && s.hasGoodFix) out[i] = s.speed
            else if (i > 0) {
                val p = samples[i - 1]; val dt = s.time - p.time
                out[i] = if (dt > 0) groundDistance(p.lat, p.lng, s.lat, s.lng) / dt else 0.0
            }
            if (out[i] > cap) out[i] = if (i > 0) out[i - 1] else 0.0
        }
        return median(out.toList(), 1)
    }

    private fun verticalSpeed(samples: List<Sample>, alt: List<Double>, window: Double): List<Double> {
        val out = DoubleArray(samples.size)
        var lo = 0; var hi = 0
        for (i in samples.indices) {
            while (samples[i].time - samples[lo].time > window / 2) lo++
            while (hi + 1 < samples.size && samples[hi + 1].time - samples[i].time <= window / 2) hi++
            val dt = samples[hi].time - samples[lo].time
            out[i] = if (dt > 0) (alt[hi] - alt[lo]) / dt else 0.0
        }
        return out.toList()
    }

    fun median(v: List<Double>, radius: Int): List<Double> {
        if (radius <= 0) return v
        return v.indices.map { i ->
            val w = v.subList(max(0, i - radius), min(v.size - 1, i + radius) + 1).sorted()
            w[w.size / 2]
        }
    }

    private fun absorbBlips(label: Array<Kind>, samples: List<Sample>, shorterThan: Double): Array<Kind> {
        val out = label.copyOf()
        var i = 0
        while (i < out.size) {
            var j = i
            while (j + 1 < out.size && out[j + 1] == out[i]) j++
            if (samples[j].time - samples[i].time < shorterThan) {
                val before = if (i > 0) out[i - 1] else null
                val after = if (j + 1 < out.size) out[j + 1] else null
                val fill = before ?: after
                if (fill != null && (before == null || after == null || before == after)) for (k in i..j) out[k] = fill
            }
            i = j + 1
        }
        return out
    }

    private fun makeSegments(label: Array<Kind>, samples: List<Sample>, alt: List<Double>, spd: List<Double>): List<Segment> {
        val segs = mutableListOf<Segment>()
        var i = 0
        while (i < label.size) {
            var j = i
            while (j + 1 < label.size && label[j + 1] == label[i]) j++
            segs += Segment(label[i], i, j, samples[i].time, samples[j].time)
            i = j + 1
        }
        return recompute(segs, samples, alt, spd)
    }

    private fun mergePauses(segs: List<Segment>, kind: Kind, maxGap: Double): List<Segment> {
        val out = mutableListOf<Segment>()
        for (s in segs) {
            if (s.kind == kind && out.size >= 2 && out[out.size - 1].kind == Kind.Idle && out[out.size - 2].kind == kind &&
                out[out.size - 1].duration <= maxGap) {
                out.removeAt(out.size - 1)
                out[out.size - 1] = out[out.size - 1].copy(end = s.end, endTime = s.endTime)
            } else out += s.copy()
        }
        return mergeSameKind(out)
    }

    private fun mergeSameKind(segs: List<Segment>): List<Segment> {
        val out = mutableListOf<Segment>()
        for (s in segs) {
            val last = out.lastOrNull()
            if (last != null && last.kind == s.kind) out[out.size - 1] = last.copy(end = s.end, endTime = s.endTime)
            else out += s.copy()
        }
        return out
    }

    private fun recompute(segs: List<Segment>, samples: List<Sample>, alt: List<Double>, spd: List<Double>): List<Segment> = segs.map { s0 ->
        val s = s0.copy()
        var down = 0.0; var up = 0.0; var dist = 0.0; var top = 0.0
        if (s.end > s.start) for (k in s.start + 1..s.end) {
            val d = alt[k] - alt[k - 1]
            if (d < 0) down -= d else up += d
            dist += groundDistance(samples[k - 1].lat, samples[k - 1].lng, samples[k].lat, samples[k].lng)
        }
        for (k in s.start..s.end) top = max(top, spd[k])
        // Net change, so altitude noise inside a segment doesn't add up into fake vertical.
        val net = alt[s.end] - alt[s.start]
        s.vertical = when (s.kind) { Kind.Lift -> max(net, 0.0); Kind.Run -> max(-net, 0.0); else -> min(down, up) }
        s.distance = dist
        s.topSpeed = if (s.kind == Kind.Run) top else 0.0
        s
    }
}

// The day's totals, as shown on the live screen.
class DayStats(r: Segmenter.Result, samples: List<Sample>) {
    val runs = r.runs.size
    val lifts = r.lifts.size
    val vertical = r.runs.sumOf { it.vertical }
    val topSpeed = r.runs.maxOfOrNull { it.topSpeed } ?: 0.0
    val skiDistance = r.runs.sumOf { it.distance }
    val timeOnRuns = r.runs.sumOf { it.duration }
    val timeOnLifts = r.lifts.sumOf { it.duration }
    val timeInLines = r.segments.filter { it.kind == Segmenter.Kind.LiftLine }.sumOf { it.duration }
    val dayLength = (samples.lastOrNull()?.time ?: 0.0) - (samples.firstOrNull()?.time ?: 0.0)
}

// Names what you rode: each run and lift is matched to the resort's mapped trails and lifts (OpenStreetMap). Every
// point votes for the nearest mapped line within `reach` meters; the most votes wins if it got `share` of the points.
class TrailLine(val name: String?, val detail: String?, val points: List<Pair<Double, Double>>)

object TrailNamer {
    data class Match(val name: String, val detail: String?)

    fun name(track: List<Pair<Double, Double>>, lines: List<TrailLine>, reach: Double = 40.0, share: Double = 0.35): Match? {
        if (track.isEmpty()) return null
        val named = lines.filter { !it.name.isNullOrEmpty() && it.points.size > 1 }
        if (named.isEmpty()) return null
        val pad = reach / 111_000 * 2
        val loLat = track.minOf { it.first } - pad; val loLng = track.minOf { it.second } - pad * 2
        val hiLat = track.maxOf { it.first } + pad; val hiLng = track.maxOf { it.second } + pad * 2
        val near = named.filter { l ->
            l.points.maxOf { it.first } >= loLat && l.points.minOf { it.first } <= hiLat &&
                l.points.maxOf { it.second } >= loLng && l.points.minOf { it.second } <= hiLng
        }
        if (near.isEmpty()) return null
        val votes = mutableMapOf<String, Int>(); val detail = mutableMapOf<String, String>()
        for (p in track) {
            var best = reach; var winner: TrailLine? = null
            for (l in near) { val d = distance(p, l.points); if (d < best) { best = d; winner = l } }
            val n = winner?.name ?: continue
            votes[n] = (votes[n] ?: 0) + 1
            if (detail[n] == null) winner.detail?.let { detail[n] = it }
        }
        val top = votes.entries.maxWithOrNull(compareBy<Map.Entry<String, Int>> { it.value }.thenByDescending { it.key }) ?: return null
        if (top.value < share * track.size) return null
        return Match(top.key, detail[top.key])
    }

    // Meters from a point to the nearest spot on a polyline (flat-earth math, fine at trail scale).
    private fun distance(p: Pair<Double, Double>, line: List<Pair<Double, Double>>): Double {
        val kx = 111_320 * cos(p.first * PI / 180); val ky = 110_540.0
        var best = Double.POSITIVE_INFINITY
        for (i in 1 until line.size) {
            val ax = (line[i - 1].second - p.second) * kx; val ay = (line[i - 1].first - p.first) * ky
            val bx = (line[i].second - p.second) * kx; val by = (line[i].first - p.first) * ky
            val dx = bx - ax; val dy = by - ay
            val len2 = dx * dx + dy * dy
            val t = if (len2 > 0) max(0.0, min(1.0, -(ax * dx + ay * dy) / len2)) else 0.0
            val x = ax + t * dx; val y = ay + t * dy
            best = min(best, sqrt(x * x + y * y))
        }
        return best
    }
}
