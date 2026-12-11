package app.snowway.ui

import android.app.Activity
import android.content.Context
import android.os.Handler
import android.os.Looper
import com.google.android.play.core.review.ReviewManagerFactory
import java.lang.ref.WeakReference

// The Google Play rating ask, after a happy moment: closing the summary of a ski day that just ended (3+ runs), a
// powder alert's resort still open 10 seconds after the tap, or turning on a new powder alert. Google decides whether
// to show it and limits how often. Ours: not before the 3rd time the app opens, at most once every 60 days.
object AppReview {
    private const val GAP_MS = 60L * 24 * 60 * 60 * 1000
    private var current: WeakReference<Activity>? = null
    private var resumed = false

    fun opened(context: Context) {
        val p = prefs(context)
        p.edit().putInt("sessions", p.getInt("sessions", 0) + 1).apply()
    }
    fun resumed(activity: Activity) { current = WeakReference(activity); resumed = true }
    fun paused() { resumed = false }

    fun ask(from: String, afterMs: Long = 600) {
        val activity = current?.get() ?: return
        val p = prefs(activity)
        if (p.getInt("sessions", 0) < 3 || System.currentTimeMillis() - p.getLong("askedAt", 0) < GAP_MS) return
        Handler(Looper.getMainLooper()).postDelayed({
            val a = current?.get() ?: return@postDelayed
            if (!resumed || a.isFinishing) return@postDelayed
            val manager = ReviewManagerFactory.create(a)
            manager.requestReviewFlow().addOnSuccessListener { info ->
                p.edit().putLong("askedAt", System.currentTimeMillis()).apply()
                manager.launchReviewFlow(a, info)
                Analytics.capture("review_asked", mapOf("from" to from))
            }
        }, afterMs)
    }

    private fun prefs(context: Context) = context.getSharedPreferences("snowway_review", Context.MODE_PRIVATE)
}
