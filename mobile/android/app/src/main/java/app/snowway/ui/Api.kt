package app.snowway.ui

import android.content.Context
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.withContext
import kotlinx.serialization.json.Json
import java.io.File
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder

// Every native screen's request to snowway.app. A copy of each answer is kept on the phone, so a screen shows at
// once (and on the mountain with no signal), then refreshes. Phones drop requests all the time: 3 tries.
object Api {
    const val BASE = "https://snowway.app"
    val json = Json { ignoreUnknownKeys = true; coerceInputValues = true }
    lateinit var cacheDir: File

    fun init(context: Context) { cacheDir = File(context.filesDir, "feeds").apply { mkdirs() } }

    suspend fun powder(pass: String?, lat: Double? = null, lng: Double? = null, nearest: Boolean = false, limit: Int = 40): PowderFeed {
        val q = mutableListOf("limit" to "$limit", "daily" to "1")
        if (pass != null) q += "pass" to pass
        if (lat != null && lng != null) { q += "lat" to "$lat"; q += "lng" to "$lng"; q += "miles" to "300" }
        if (nearest) q += "nearest" to "1"
        val key = if (lat == null) "powder-${pass ?: "all"}" else null
        return json.decodeFromString(PowderFeed.serializer(), get("/api/app/powder", q, key))
    }

    suspend fun forecast(slug: String): ResortForecast =
        json.decodeFromString(ResortForecast.serializer(), get("/api/app/resorts/$slug/forecast", emptyList(), "forecast-$slug"))

    suspend fun search(query: String): List<PowderRow> =
        json.decodeFromString(ResortList.serializer(), get("/api/app/resorts", listOf("q" to query), null)).resorts

    // The saved copy, if there is one (shown while the fresh answer loads).
    fun <T> saved(key: String, decode: (String) -> T): T? =
        runCatching { decode(File(cacheDir, "$key.json").readText()) }.getOrNull()

    suspend fun get(path: String, query: List<Pair<String, String>>, saveAs: String?): String = withContext(Dispatchers.IO) {
        val qs = query.joinToString("&") { (k, v) -> "$k=${URLEncoder.encode(v, "UTF-8")}" }
        val url = URL(BASE + path + if (qs.isEmpty()) "" else "?$qs")
        var last: Exception? = null
        repeat(3) { attempt ->
            try {
                val c = url.openConnection() as HttpURLConnection
                c.connectTimeout = 15000; c.readTimeout = 15000
                c.setRequestProperty("Accept", "application/json")
                c.setRequestProperty("User-Agent", "SnowWayApp/2.0 (Android)")
                val code = c.responseCode
                if (code != 200) throw java.io.IOException("HTTP $code")
                val body = c.inputStream.bufferedReader().use { it.readText() }
                if (saveAs != null) runCatching { File(cacheDir, "$saveAs.json").writeText(body) }
                return@withContext body
            } catch (e: Exception) {
                last = e
                delay(600L * (attempt + 1))
            }
        }
        if (saveAs != null) File(cacheDir, "$saveAs.json").takeIf { it.exists() }?.let { return@withContext it.readText() }
        throw last ?: java.io.IOException("No connection")
    }
}
