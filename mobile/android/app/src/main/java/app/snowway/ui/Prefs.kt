package app.snowway.ui

import android.content.Context
import android.content.SharedPreferences

// What the app remembers on this phone: the pass, whether the welcome was seen.
object Prefs {
    private lateinit var p: SharedPreferences
    fun init(context: Context) { p = context.getSharedPreferences("snowway", Context.MODE_PRIVATE) }

    // "epic", "ikon", "indy", "mountain_collective", or null for every resort.
    var pass: String?
        get() = p.getString("pass", null)
        set(v) = p.edit().putString("pass", v).apply()

    // The Plan tab's "Where": the place you're headed, kept between launches ("" = not picked yet).
    var planPlace: String
        get() = p.getString("planPlace", "") ?: ""
        set(v) = p.edit().putString("planPlace", v).apply()

    var welcomed: Boolean
        get() = p.getBoolean("welcomed", false)
        set(v) = p.edit().putBoolean("welcomed", v).apply()

    // Android lets an app ask again after "Don't allow", but asking on every launch is spam: the welcome asks once.
    var askedLocation: Boolean
        get() = p.getBoolean("askedLocation", false)
        set(v) = p.edit().putBoolean("askedLocation", v).apply()

    // Near me measured from a place you picked (a ski town or a resort) instead of the phone: "name|lat|lng".
    var nearHome: String?
        get() = p.getString("nearHome", null)
        set(v) = p.edit().putString("nearHome", v).apply()

    var askedAlerts: Boolean
        get() = p.getBoolean("askedAlerts", false)
        set(v) = p.edit().putBoolean("askedAlerts", v).apply()

    // Your first name, as you gave it to a crew or a ride tag (asked once, then filled in).
    var myName: String
        get() = p.getString("myName", "") ?: ""
        set(v) = p.edit().putString("myName", v.trim().take(30)).apply()

    val passes = listOf(null to "All resorts", "epic" to "Epic", "ikon" to "Ikon", "indy" to "Indy", "mountain_collective" to "Mountain Collective")
    fun passName(key: String?) = passes.firstOrNull { it.first == key }?.second ?: "All resorts"
}
