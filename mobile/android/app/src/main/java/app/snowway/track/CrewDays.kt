package app.snowway.track

import android.content.Context
import app.snowway.ui.Analytics
import app.snowway.ui.Server
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonPrimitive
import java.time.Instant
import java.time.ZoneId

// Shares a day's totals with your crews (resort, date, times, vertical, runs, top speed: never the route) and gets
// back who you rode with. Sent again when the day is opened, so friends who save their day later show up.
// Same as the iPhone app's CrewDays.
object CrewDays {
    private var prefs: android.content.SharedPreferences? = null
    fun init(context: Context) { prefs = context.getSharedPreferences("snowway", Context.MODE_PRIVATE) }
    val sharing get() = prefs?.getBoolean("shareDaysWithCrews", true) ?: true

    // null when it couldn't reach any crew (no signal): the day stays unshared and is tried again later.
    suspend fun share(day: SkiDay): List<String>? {
        if (!sharing) return null
        // A day from a friend's tag has the friend's numbers: it already counts in that one crew.
        if (day.taggedBy != null) return day.rodeWith ?: emptyList()
        val tokens = Server.crewTokens()
        if (tokens.isEmpty()) return emptyList()
        val fields = listOf(
            "day_id" to day.id, "started_at" to iso(day.start), "ended_at" to iso(day.end),
            "skied_on" to Instant.ofEpochMilli((day.start * 1000).toLong()).atZone(ZoneId.systemDefault()).toLocalDate().toString(),
            "resort_slug" to (day.resortSlug ?: ""), "sport" to day.sport,
            "vertical_m" to "${kotlin.math.round(day.verticalM).toInt()}", "runs" to "${day.runCount}", "top_speed_ms" to "%.1f".format(java.util.Locale.US, day.topSpeedMS),
        )
        val names = mutableListOf<String>(); var reached = false
        for (t in tokens) {
            val r = Server.post("/crew/$t/days", fields)
            if (!r.ok) continue
            reached = true
            r.json?.get("rode_with")?.let { arr -> runCatching { arr.jsonArray.map { it.jsonPrimitive.content } }.getOrNull() }
                ?.forEach { if (it !in names) names += it }
        }
        if (reached) Analytics.capture("ski_day_shared", mapOf("crews" to tokens.size, "rode_with" to names.size))
        return if (reached) names else null
    }

    // Shares and saves who you rode with on the day. Returns the names, or null if no crew was reachable.
    suspend fun shareAndSave(day: SkiDay): List<String>? {
        val rode = share(day) ?: return null
        val current = SkiDayStore.all().firstOrNull { it.id == day.id } ?: day
        SkiDayStore.save(current.copy(rodeWith = rode, sharedWithCrews = true))
        return rode
    }

    // Days from the last two weeks that never reached the crews (ended with no signal): try again.
    suspend fun retryUnshared() {
        if (!sharing) return
        val since = System.currentTimeMillis() / 1000.0 - 14 * 86_400
        for (d in SkiDayStore.all()) if (d.sharedWithCrews != true && d.start > since) shareAndSave(d)
    }

    private fun iso(t: Double) = Instant.ofEpochMilli((t * 1000).toLong()).toString()
}
