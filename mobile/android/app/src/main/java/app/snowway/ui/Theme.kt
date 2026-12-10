package app.snowway.ui

import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color

// The same colors as the website and the iPhone app (Tailwind slate and cyan).
object Brand {
    val ink = Color(0xFF0F172A)    // slate-900
    val card = Color(0xFF1E293B)   // slate-800
    val line = Color(0xFF334155)   // slate-700
    val snow = Color(0xFF22D3EE)   // cyan-400
    val ice = Color(0xFFA5F3FC)    // cyan-200
    val amber = Color(0xFFFBBF24)  // amber-400
    val muted = Color(0xFF94A3B8)  // slate-400
    val label = Color(0xFFCBD5E1)  // slate-300
}

@Composable
fun SnowWayTheme(content: @Composable () -> Unit) {
    MaterialTheme(
        colorScheme = darkColorScheme(
            primary = Brand.snow, onPrimary = Brand.ink, secondary = Brand.ice,
            background = Brand.ink, onBackground = Color.White,
            surface = Brand.ink, onSurface = Color.White, surfaceVariant = Brand.card, onSurfaceVariant = Brand.label,
            surfaceContainer = Brand.card, outline = Brand.line,
        ),
        content = content,
    )
}
