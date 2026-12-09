package app.snowway.ui

import android.content.Context
import app.snowway.BuildConfig
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.buildJsonObject
import kotlinx.serialization.json.put
import java.net.HttpURLConnection
import java.net.URL
import java.time.Instant
import java.util.UUID

// What people do on the native screens, sent to the same PostHog project as the website and the iPhone app (the
// public project key). Never an email or anything typed. Debug builds only log, so tests never mix into the numbers.
object Analytics {
    private const val KEY = "phc_cxKYFUzslK5k1Ie8ULHQQSjS4SqFxKz20vfsXJmGpyn"
    private lateinit var prefs: android.content.SharedPreferences
    private val io = CoroutineScope(Dispatchers.IO)

    fun init(context: Context) { prefs = context.getSharedPreferences("snowway", Context.MODE_PRIVATE) }

    val installId: String get() = prefs.getString("installId", null) ?: UUID.randomUUID().toString().also { prefs.edit().putString("installId", it).apply() }

    fun capture(event: String, props: Map<String, Any> = emptyMap()) {
        if (BuildConfig.DEBUG) { android.util.Log.d("analytics", "$event $props"); return }
        val body = buildJsonObject {
            put("api_key", KEY); put("event", event); put("distinct_id", installId); put("timestamp", Instant.now().toString())
            put("properties", buildJsonObject {
                props.forEach { (k, v) ->
                    put(k, when (v) { is Number -> JsonPrimitive(v); is Boolean -> JsonPrimitive(v); else -> JsonPrimitive(v.toString()) })
                }
                put("platform", "android_native"); put("plus", Plus.active); put("\$os", "Android"); put("\$lib", "snowway-android")
                put("app_version", BuildConfig.VERSION_NAME); put("pass", Prefs.pass ?: "all")
            })
        }.toString()
        io.launch {
            runCatching {
                val c = URL("https://us.i.posthog.com/i/v0/e/").openConnection() as HttpURLConnection
                c.requestMethod = "POST"; c.doOutput = true; c.connectTimeout = 10000
                c.setRequestProperty("Content-Type", "application/json")
                c.outputStream.use { it.write(body.toByteArray()) }
                c.responseCode
            }
        }
    }

    fun screen(name: String, props: Map<String, Any> = emptyMap()) = capture("app_screen", props + ("screen" to name))
}

object Share {
    fun text(context: Context, text: String, url: String) {
        val send = android.content.Intent(android.content.Intent.ACTION_SEND).apply { type = "text/plain"; putExtra(android.content.Intent.EXTRA_TEXT, "$text $url") }
        context.startActivity(android.content.Intent.createChooser(send, null))
    }
}
