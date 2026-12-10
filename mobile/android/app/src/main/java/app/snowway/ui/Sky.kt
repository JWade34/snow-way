package app.snowway.ui

import android.content.Context
import android.net.Uri
import androidx.browser.customtabs.CustomTabColorSchemeParams
import androidx.browser.customtabs.CustomTabsIntent
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.graphics.vector.ImageVector

// The sky behind a resort, from its forecast (same colors as the iPhone app).
enum class Mood(val top: Color) {
    Storm(Color(74, 88, 110)),
    Snowing(Color(34, 66, 100)),
    Bluebird(Color(22, 96, 176)),
    Cloudy(Color(58, 66, 80)),
}

object Sky {
    // An icon for the sky ("Heavy snow", "Partly cloudy"), plus its color.
    fun icon(sky: String?, snow: Double): Pair<ImageVector, Color> {
        val s = sky.orEmpty().lowercase()
        return when {
            "thunder" in s -> Icons.Filled.Thunderstorm to Brand.amber
            "snow" in s || snow >= 0.5 -> Icons.Filled.AcUnit to Brand.snow
            "rain" in s || "drizzle" in s || "shower" in s -> Icons.Filled.WaterDrop to Color(0xFF60A5FA)
            "fog" in s -> Icons.Filled.Cloud to Brand.muted
            "clear" in s || "sunny" in s -> Icons.Filled.WbSunny to Color(0xFFFBBF24)
            "partly" in s || "mainly" in s -> Icons.Filled.WbCloudy to Color(0xFFE2E8F0)
            else -> Icons.Filled.Cloud to Color(0xFFCBD5E1)
        }
    }
}

// 5.0 -> 5″, 0.4 -> 0.4″ (small amounts keep the decimal, like the iPhone app).
fun inchesText(v: Double): String = if (v >= 1 || v == 0.0) "${Math.round(v)}″" else "${"%.1f".format(v)}″"

// Outside pages (the resort's webcams, flights, shops) in a Chrome Custom Tab: the app stays underneath.
object Browser {
    fun open(context: Context, url: String) {
        val colors = CustomTabColorSchemeParams.Builder().setToolbarColor(Brand.ink.toArgb()).build()
        runCatching {
            CustomTabsIntent.Builder().setDefaultColorSchemeParams(colors).setShowTitle(true).build()
                .launchUrl(context, Uri.parse(url))
        }
    }
}
