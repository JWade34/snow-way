package app.snowway.ui

import android.webkit.CookieManager
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.withContext
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.jsonPrimitive
import java.io.File
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder

// Requests that act as you: crews, trips and ride tags. The app keeps one cookie jar, the web view's (the same one
// the 1.0.2 app used, so crews joined there are still yours). Each request carries those cookies, and any cookie a
// reply sets (joining a crew sets crew_<token>) goes back into it.
object Server {
    class Reply(val code: Int, val body: String) {
        val ok get() = code in 200..299
        val json: JsonObject? get() = runCatching { Api.json.parseToJsonElement(body) as JsonObject }.getOrNull()
        val error: String? get() = json?.get("error")?.jsonPrimitive?.content
    }

    private val jar get() = CookieManager.getInstance()

    // The crews this phone is in: a crew_<token> cookie for each.
    fun crewTokens(): List<String> =
        jar.getCookie(Api.BASE).orEmpty().split(';').map { it.trim().substringBefore('=') }
            .filter { it.startsWith("crew_") }.map { it.removePrefix("crew_") }
            .filter { it.matches(Regex("[a-z0-9]{8}")) }.distinct().sorted()

    fun forgetCrew(token: String) {
        // Expire it for the path the server set it on (the site root).
        jar.setCookie(Api.BASE, "crew_$token=; Max-Age=0; Path=/")
        jar.flush()
    }

    // A read. Retries like Api.get; the last good answer is saved as `saveAs` and returned when offline.
    suspend fun get(path: String, query: List<Pair<String, String>> = emptyList(), saveAs: String? = null): Reply = withContext(Dispatchers.IO) {
        var last: Reply? = null
        for (attempt in 0 until 3) {
            if (attempt > 0) delay(600L * attempt)
            val r = send("GET", path + qs(query), null)
            if (r != null && r.ok) { saveAs?.let { runCatching { File(Api.cacheDir, "$it.json").writeText(r.body) } }; return@withContext r }
            last = r
            if (r != null && r.code < 500) break // a real "no": trying again won't help
        }
        saved(saveAs)?.let { return@withContext Reply(200, it) }
        last ?: Reply(0, "")
    }

    // An action (join, answer, make a trip): sent once. A retry after a timeout could do it twice; the person can tap again.
    suspend fun post(path: String, fields: List<Pair<String, String>>, method: String = "POST"): Reply = withContext(Dispatchers.IO) {
        send(method, path, qs(fields).removePrefix("?")) ?: Reply(0, "")
    }

    fun saved(name: String?): String? = name?.let { runCatching { File(Api.cacheDir, "$it.json").readText() }.getOrNull() }

    private fun qs(items: List<Pair<String, String>>) =
        if (items.isEmpty()) "" else "?" + items.joinToString("&") { (k, v) -> "${URLEncoder.encode(k, "UTF-8")}=${URLEncoder.encode(v, "UTF-8")}" }

    private fun send(method: String, pathAndQuery: String, form: String?): Reply? = runCatching {
        val c = URL(Api.BASE + pathAndQuery).openConnection() as HttpURLConnection
        c.requestMethod = method
        c.connectTimeout = 15000; c.readTimeout = 15000
        c.instanceFollowRedirects = false
        c.setRequestProperty("Accept", "application/json")
        c.setRequestProperty("X-SnowWay-Native", "1")
        c.setRequestProperty("User-Agent", Api.USER_AGENT)
        jar.getCookie(Api.BASE)?.let { c.setRequestProperty("Cookie", it) }
        if (form != null) {
            c.doOutput = true
            c.setRequestProperty("Content-Type", "application/x-www-form-urlencoded")
            c.outputStream.use { it.write(form.toByteArray()) }
        }
        val code = c.responseCode
        c.headerFields["Set-Cookie"]?.forEach { jar.setCookie(Api.BASE, it) }
        jar.flush()
        val text = (if (code < 400) c.inputStream else c.errorStream)?.bufferedReader()?.use { it.readText() }.orEmpty()
        Reply(code, text)
    }.getOrNull()
}
