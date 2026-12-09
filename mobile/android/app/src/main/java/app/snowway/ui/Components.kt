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
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.runtime.getValue
import androidx.compose.runtime.setValue
import androidx.compose.ui.input.pointer.pointerInput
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

// The day-by-day snow chart, with the weekday under each bar. Touch or drag across it to see one day.
@Composable
fun SnowChart(days: List<Pair<String, Double>>, modifier: Modifier = Modifier, height: Dp = 110.dp,
              selected: Int? = null, onSelect: ((Int?) -> Unit)? = null) {
    val top = maxOf(days.maxOfOrNull { it.second } ?: 0.0, 1.0)
    val haptics = androidx.compose.ui.platform.LocalHapticFeedback.current
    var widthPx by androidx.compose.runtime.remember { androidx.compose.runtime.mutableFloatStateOf(1f) }
    fun indexAt(x: Float) = (x / (widthPx / days.size.coerceAtLeast(1))).toInt().coerceIn(0, (days.size - 1).coerceAtLeast(0))
    var touch = Modifier.fillMaxWidth().height(height)
    if (onSelect != null && days.isNotEmpty()) {
        touch = touch.pointerInput(days) {
            widthPx = size.width.toFloat()
            awaitEachGesture {
                val down = awaitFirstDown()
                var last = indexAt(down.position.x)
                onSelect(last); haptics.performHapticFeedback(androidx.compose.ui.hapticfeedback.HapticFeedbackType.TextHandleMove)
                while (true) {
                    val event = awaitPointerEvent()
                    val change = event.changes.firstOrNull() ?: break
                    if (!change.pressed) break
                    val i = indexAt(change.position.x)
                    if (i != last) { last = i; onSelect(i); haptics.performHapticFeedback(androidx.compose.ui.hapticfeedback.HapticFeedbackType.TextHandleMove) }
                    change.consume()
                }
                onSelect(null)
            }
        }
    }
    Column(modifier) {
        Canvas(touch) {
            val n = days.size.coerceAtLeast(1); val slot = size.width / n; val w = slot * 0.62f
            days.forEachIndexed { i, (_, v) ->
                val h = if (v <= 0.05) 3f else maxOf((v / top).toFloat() * size.height, 6f)
                val dim = selected != null && selected != i
                drawRoundRect(
                    Brush.verticalGradient(listOf(Brand.ice, Brand.snow), startY = size.height - h, endY = size.height),
                    Offset(i * slot + (slot - w) / 2, size.height - h), Size(w, h), CornerRadius(6f), alpha = if (dim) 0.35f else 1f)
            }
        }
        Row(Modifier.fillMaxWidth().padding(top = 4.dp)) {
            days.forEachIndexed { i, (date, _) ->
                Text(weekdayLetter(date), Modifier.weight(1f), color = if (selected == i) Color.White else Brand.muted, fontSize = 11.sp,
                    textAlign = androidx.compose.ui.text.style.TextAlign.Center)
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
