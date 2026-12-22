package app.snowway.ui

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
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

    // For a capture from outside the app's screens (a broadcast after the share sheet): the app's process may have
    // started for it alone, so set up what capture reads first.
    fun ensure(context: Context) {
        if (::prefs.isInitialized) return
        init(context); Prefs.init(context)
    }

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

// The share sheet. With sentEvent, the chosen app (Messages, WhatsApp...) is reported to analytics once picked, so we
// count shares that went somewhere, not just taps on Share.
object Share {
    fun text(context: Context, text: String, url: String, sentEvent: String? = null, from: String? = null) {
        val send = Intent(Intent.ACTION_SEND).apply { type = "text/plain"; putExtra(Intent.EXTRA_TEXT, "$text $url") }
        val chooser = if (sentEvent == null) Intent.createChooser(send, null) else {
            val picked = Intent(context, ShareSentReceiver::class.java).putExtra("event", sentEvent).putExtra("from", from.orEmpty())
            // Mutable: the system adds the chosen app to this intent (Android 12+ asks for it by name).
            val flags = PendingIntent.FLAG_UPDATE_CURRENT or (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) PendingIntent.FLAG_MUTABLE else 0)
            val pending = PendingIntent.getBroadcast(context, "$sentEvent|$from".hashCode(), picked, flags)
            Intent.createChooser(send, null, pending.intentSender)
        }
        context.startActivity(chooser)
    }
}

// Told which app a share went to (Intent.EXTRA_CHOSEN_COMPONENT). Not exported: only the system's share sheet sends it.
class ShareSentReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val event = intent.getStringExtra("event") ?: return
        val chosen = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) intent.getParcelableExtra(Intent.EXTRA_CHOSEN_COMPONENT, ComponentName::class.java)
            else @Suppress("DEPRECATION") intent.getParcelableExtra(Intent.EXTRA_CHOSEN_COMPONENT)
        Analytics.ensure(context.applicationContext)
        Analytics.capture(event, mapOf("from" to intent.getStringExtra("from").orEmpty(), "target" to (chosen?.packageName ?: "unknown")))
    }
}
