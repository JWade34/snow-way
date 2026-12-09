package app.snowway.ui

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import java.time.LocalDate
import java.time.format.TextStyle as DayStyle
import java.util.Locale

// A frosted card, like the iPhone app's glass cards.
fun Modifier.glassCard(radius: Dp = 22.dp) = this
    .background(Brush.verticalGradient(listOf(Color.White.copy(alpha = 0.09f), Color.White.copy(alpha = 0.04f))), RoundedCornerShape(radius))
    .border(1.dp, Color.White.copy(alpha = 0.10f), RoundedCornerShape(radius))

// Big snow numbers: 47″ in cyan.
@Composable
fun SnowNumber(inches: Int, size: Int = 56, color: Color = Brand.snow) {
    Text("$inches″", style = TextStyle(fontSize = size.sp, fontWeight = FontWeight.Black, color = color, letterSpacing = (-1).sp))
}

// Seven little bars, one per day: how the week's snow is spread out. Zero days show as a dot.
@Composable
fun SnowBars(values: List<Double>, modifier: Modifier = Modifier, height: Dp = 22.dp, barWidth: Dp = 4.dp) {
    val top = maxOf(values.maxOrNull() ?: 0.0, 1.0)
    Canvas(modifier.width(barWidth * values.size * 1.7f).height(height)) {
        val w = barWidth.toPx(); val gap = w * 0.7f
        values.forEachIndexed { i, v ->
            val h = if (v <= 0.05) w else maxOf((v / top).toFloat() * size.height, w)
            drawRoundRect(if (v <= 0.05) Brand.line else Brand.snow, Offset(i * (w + gap), size.height - h), Size(w, h), CornerRadius(w / 2))
        }
    }
}

// The day-by-day snow chart, with the weekday under each bar.
@Composable
fun SnowChart(days: List<Pair<String, Double>>, modifier: Modifier = Modifier, height: Dp = 110.dp) {
    val top = maxOf(days.maxOfOrNull { it.second } ?: 0.0, 1.0)
    Column(modifier) {
        Canvas(Modifier.fillMaxWidth().height(height)) {
            val n = days.size.coerceAtLeast(1); val slot = size.width / n; val w = slot * 0.62f
            days.forEachIndexed { i, (_, v) ->
                val h = if (v <= 0.05) 3f else maxOf((v / top).toFloat() * size.height, 6f)
                drawRoundRect(
                    Brush.verticalGradient(listOf(Brand.ice, Brand.snow), startY = size.height - h, endY = size.height),
                    Offset(i * slot + (slot - w) / 2, size.height - h), Size(w, h), CornerRadius(6f))
            }
        }
        Row(Modifier.fillMaxWidth().padding(top = 4.dp)) {
            days.forEach { (date, _) ->
                Text(weekdayLetter(date), Modifier.weight(1f), color = Brand.muted, fontSize = 11.sp, textAlign = androidx.compose.ui.text.style.TextAlign.Center)
            }
        }
    }
}

fun weekdayLetter(date: String) = runCatching { LocalDate.parse(date).dayOfWeek.getDisplayName(DayStyle.SHORT, Locale.US).take(3) }.getOrDefault("")

@Composable
fun SectionLabel(text: String, modifier: Modifier = Modifier) {
    Text(text.uppercase(), modifier.padding(bottom = 8.dp), color = Brand.muted, fontSize = 12.sp, fontWeight = FontWeight.Bold, letterSpacing = 1.sp)
}

@Composable
fun LoadingBlock(modifier: Modifier = Modifier) {
    Box(modifier.fillMaxWidth().height(160.dp).glassCard(), contentAlignment = Alignment.Center) {
        androidx.compose.material3.CircularProgressIndicator(color = Brand.snow, strokeWidth = 2.dp, modifier = Modifier.size(28.dp))
    }
}
