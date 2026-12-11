package app.snowway.ui

import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import app.snowway.R
import com.google.firebase.messaging.FirebaseMessaging
import com.google.firebase.messaging.FirebaseMessagingService
import com.google.firebase.messaging.RemoteMessage
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withContext
import kotlinx.coroutines.withTimeoutOrNull
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.*
import java.io.File
import java.net.HttpURLConnection
import java.net.URL
import kotlin.coroutines.resume

// Powder alerts from the native screens, like the iPhone app's NativeAlerts: this phone's Firebase token, saved on
// snowway.app with the same /push_subscriptions endpoint the website uses (platform "android", the native header).
// The 1.0.2 app registered the same token from the web view, so people who update keep their alerts.
object Push {
    @Serializable
    data class Followed(
        @SerialName("resort_id") val resortId: Int? = null,
        @SerialName("crew_token") val crewToken: String? = null,
        @SerialName("threshold_inches") val thresholdInches: Int? = null,
        val overnight: Boolean? = null,
        val label: String = "",
    ) {
        val id get() = crewToken?.let { "crew:$it" } ?: "resort:${resortId ?: "all"}"
        val isAnywhere get() = resortId == null && crewToken == null
    }

    @Serializable
    data class Settings(val deals: Boolean = false, val weekly: Boolean = false, val alerts: List<Followed> = emptyList())

    @Serializable
    data class InboxItem(val id: Int, val title: String, val body: String? = null, val url: String? = null, val at: String, val seen: Boolean = false)

    @Serializable
    private data class Inbox(val items: List<InboxItem> = emptyList())

    private lateinit var prefs: android.content.SharedPreferences
    private lateinit var app: Context

    fun init(context: Context) {
        app = context.applicationContext
        prefs = context.getSharedPreferences("snowway", Context.MODE_PRIVATE)
        createChannels(context)
    }

    // The token is saved when Firebase hands it over; null until the first time we ask.
    val token: String? get() = prefs.getString("fcmToken", null)

    fun allowed(context: Context) = Build.VERSION.SDK_INT < 33 ||
        ContextCompat.checkSelfPermission(context, Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED

    // Notifications switched off for the app (asked and refused, or turned off in Android settings).
    fun blocked(context: Context) = !NotificationManagerCompat.from(context).areNotificationsEnabled() && (Build.VERSION.SDK_INT < 33 || Prefs.askedAlerts)

    suspend fun ensureToken(): String? {
        token?.let { return it }
        val t = withTimeoutOrNull(10_000) {
            suspendCancellableCoroutine<String?> { cont ->
                FirebaseMessaging.getInstance().token
                    .addOnSuccessListener { if (cont.isActive) cont.resume(it) }
                    .addOnFailureListener { if (cont.isActive) cont.resume(null) }
            }
        }
        if (t != null) prefs.edit().putString("fcmToken", t).apply()
        return t
    }

    // resortId and crewToken null: "biggest storms anywhere". Needs notification permission first (the caller asks).
    // threshold and overnight are Plus settings on one resort's alert (your own inches, the 5 AM overnight total).
    suspend fun enable(resortId: Int?, crewToken: String? = null, threshold: Int? = null, overnight: Boolean? = null): Boolean {
        if (!allowed(app)) return false
        val t = ensureToken() ?: return false
        val body = buildJsonObject {
            put("platform", "android"); putJsonObject("subscription") { put("endpoint", t) }
            put("page_path", "/native"); put("standalone", false)
            resortId?.let { put("resort_id", it) }; crewToken?.let { put("crew_token", it) }
            threshold?.let { put("threshold_inches", it) }; overnight?.let { put("overnight", it) }
        }
        val ok = send("POST", "/push_subscriptions", body) != null
        // A new powder alert someone just turned on (not a Plus tweak, not a crew's automatic one): a good moment to ask.
        if (ok && crewToken == null && threshold == null && overnight == null) withContext(Dispatchers.Main) { AppReview.ask("alert_on", afterMs = 2000) }
        // The first alert also turns on the Thursday Powder Report (once a week, easy to switch off on Alerts).
        // Gear sales stay off until someone chooses them.
        if (ok && !prefs.getBoolean("alertDefaultsApplied", false)) {
            prefs.edit().putBoolean("alertDefaultsApplied", true).apply()
            set("weekly", true)
        }
        return ok
    }

    suspend fun disable(resortId: Int?, crewToken: String? = null): Boolean {
        val t = token ?: return false
        return send("DELETE", "/push_subscriptions", buildJsonObject {
            put("endpoint", t); resortId?.let { put("resort_id", it) }; crewToken?.let { put("crew_token", it) }
        }) != null
    }

    // What this phone gets. null: couldn't reach the server (say so, don't show "nothing on").
    suspend fun settings(): Settings? {
        val t = token ?: return Settings()
        val (code, text) = request("PATCH", "/push_subscriptions/settings", buildJsonObject { put("endpoint", t) }) ?: return null
        if (code == 404) return Settings()
        if (code != 200) return null
        return runCatching { Api.json.decodeFromString(Settings.serializer(), text) }.getOrNull()?.also {
            prefs.edit().putInt("resortAlertCount", it.alerts.count { a -> a.resortId != null }).apply()
            saveCopy(it)
        }
    }

    // The Thursday Powder Report ("weekly") or gear sales ("deals"), for every alert this phone follows.
    suspend fun set(setting: String, on: Boolean): Boolean {
        val t = token ?: return false
        return request("PATCH", "/push_subscriptions/settings", buildJsonObject { put("endpoint", t); put(setting, on) })?.first == 200
    }

    // The notifications this phone got in the last 14 days. null: couldn't ask (keep what's on screen).
    suspend fun inbox(): List<InboxItem>? {
        val t = token ?: return emptyList()
        val text = send("POST", "/app_notifications", buildJsonObject { put("endpoint", t) }) ?: return null
        return runCatching { Api.json.decodeFromString(Inbox.serializer(), text).items }.getOrNull()
    }

    // ids null: every alert.
    suspend fun markSeen(ids: List<Int>? = null) {
        val t = token ?: return
        send("POST", "/app_notifications/seen", buildJsonObject { put("endpoint", t); ids?.let { put("ids", JsonArray(it.map(::JsonPrimitive))) } })
    }

    // Removes alerts from the list (ids null: all of them). Settings don't change.
    suspend fun clear(ids: List<Int>?) {
        val t = token ?: return
        send("POST", "/app_notifications/clear", buildJsonObject { put("endpoint", t); ids?.let { put("ids", JsonArray(it.map(::JsonPrimitive))) } })
    }

    // The last settings, on screen at once next time.
    fun savedCopy(): Settings? = runCatching { Api.json.decodeFromString(Settings.serializer(), File(Api.cacheDir, "alerts.json").readText()) }.getOrNull()
    private fun saveCopy(s: Settings) { runCatching { File(Api.cacheDir, "alerts.json").writeText(Api.json.encodeToString(Settings.serializer(), s)) } }

    private suspend fun send(method: String, path: String, body: JsonObject): String? =
        request(method, path, body)?.takeIf { it.first in 200..299 }?.second

    private suspend fun request(method: String, path: String, body: JsonObject): Pair<Int, String>? = withContext(Dispatchers.IO) {
        runCatching {
            val c = URL(Api.BASE + path).openConnection() as HttpURLConnection
            c.requestMethod = method
            c.connectTimeout = 15000; c.readTimeout = 15000
            c.doOutput = true
            c.setRequestProperty("Content-Type", "application/json")
            c.setRequestProperty("Accept", "application/json")
            c.setRequestProperty("X-SnowWay-Native", "1")
            c.setRequestProperty("User-Agent", Api.USER_AGENT)
            c.outputStream.use { it.write(body.toString().toByteArray()) }
            val code = c.responseCode
            val text = (if (code in 200..299) c.inputStream else c.errorStream)?.bufferedReader()?.use { it.readText() }.orEmpty()
            code to text
        }.getOrNull()
    }

    // Notification channels: people can mute or change each kind in Android settings. Fcm::CHANNELS (server) names them.
    private fun createChannels(context: Context) {
        if (Build.VERSION.SDK_INT < 26) return
        val m = context.getSystemService(NotificationManager::class.java) ?: return
        fun ch(id: String, name: String, about: String, importance: Int) = NotificationChannel(id, name, importance).apply { description = about }
        m.createNotificationChannel(ch("powder", "Powder alerts", "Big storms at the resorts you follow, and your crews' alerts.", NotificationManager.IMPORTANCE_HIGH))
        m.createNotificationChannel(ch("weekly", "Thursday Powder Report", "The week's 3 snowiest resorts, once a week.", NotificationManager.IMPORTANCE_DEFAULT))
        m.createNotificationChannel(ch("deals", "Gear sales", "A few big ski gear sales a season.", NotificationManager.IMPORTANCE_LOW))
    }

}

// Firebase hands pushes here only while the app is open (in the background Android shows them itself, and a tap
// opens NativeActivity with the "url" extra). Open: show it the same way, so an alert is never silently dropped.
class PushService : FirebaseMessagingService() {
    override fun onNewToken(token: String) {
        getSharedPreferences("snowway", Context.MODE_PRIVATE).edit().putString("fcmToken", token).apply()
    }

    override fun onMessageReceived(message: RemoteMessage) {
        val n = message.notification ?: return
        val url = message.data["url"]
        val open = Intent(this, NativeActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            if (url != null) putExtra("url", url)
        }
        val tap = PendingIntent.getActivity(this, (url ?: "").hashCode(), open, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        val channel = n.channelId ?: "powder"
        val built = NotificationCompat.Builder(this, channel)
            .setSmallIcon(R.drawable.ic_stat_snowway)
            .setColor(0xFF22D3EE.toInt())
            .setContentTitle(n.title).setContentText(n.body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(n.body))
            .setAutoCancel(true).setContentIntent(tap)
            .build()
        if (Push.allowed(this)) runCatching { NotificationManagerCompat.from(this).notify(n.tag ?: channel, 0, built) }
    }
}
