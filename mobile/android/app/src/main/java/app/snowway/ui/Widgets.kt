package app.snowway.ui

import android.content.Context
import android.content.Intent
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.DpSize
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.glance.*
import androidx.glance.action.clickable
import androidx.glance.appwidget.*
import androidx.glance.appwidget.action.actionStartActivity
import androidx.glance.layout.*
import androidx.glance.text.FontWeight
import androidx.glance.text.Text
import androidx.glance.text.TextStyle
import androidx.glance.unit.ColorProvider
import app.snowway.track.SkiDayStore
import app.snowway.track.Units
import java.time.Instant
import java.time.ZoneId

// Home screen widgets, like the iPhone app's: "Powder Now" (the snowiest resorts on your pass, next 7 days) and
// "My Season" (your ski days and vertical this season). Both refresh about every hour and when you leave the app.
private val ink = Color(0xFF0F172A)
private val sky = Color(0xFF16304F)
private val snow = Color(0xFF22D3EE)
private val label = Color(0xFFCBD5E1)
private val muted = Color(0xFF94A3B8)
private fun c(color: Color) = ColorProvider(color)

private fun open(context: Context, path: String) = actionStartActivity(Intent(context, NativeActivity::class.java)
    .setFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP).putExtra("url", path))

object Widgets {
    // Called when the app goes to the background: a new pass or a new ski day shows on the home screen right away.
    suspend fun refresh(context: Context) {
        runCatching { PowderWidget().updateAll(context) }
        runCatching { SeasonWidget().updateAll(context) }
    }
}

class PowderWidget : GlanceAppWidget() {
    override val sizeMode = SizeMode.Responsive(setOf(DpSize(120.dp, 120.dp), DpSize(250.dp, 120.dp), DpSize(250.dp, 250.dp)))

    override suspend fun provideGlance(context: Context, id: GlanceId) {
        Api.init(context); Prefs.init(context)
        val pass = Prefs.pass
        val rows = runCatching { Api.powder(pass, limit = 6).resorts }.getOrNull()
            ?: runCatching { Api.json.decodeFromString(PowderFeed.serializer(), java.io.File(Api.cacheDir, "powder-${pass ?: "all"}.json").readText()).resorts }.getOrNull()
            ?: emptyList()
        val passName = Prefs.passes.firstOrNull { it.first == pass && pass != null }?.second
        provideContent { PowderContent(context, rows, passName) }
    }
}

@Composable
private fun PowderContent(context: Context, rows: List<PowderRow>, passName: String?) {
    val size = LocalSize.current
    val count = when { size.height >= 240.dp -> 5; size.width >= 240.dp -> 3; else -> 1 }
    val top = rows.firstOrNull()
    Column(GlanceModifier.fillMaxSize().background(c(sky)).cornerRadius(22.dp).padding(14.dp)
        .clickable(open(context, if (count == 1 && top != null) "/resorts/${top.slug}" else "/"))) {
        Text(if (passName != null) "$passName powder" else "Most snow", style = TextStyle(color = c(muted), fontSize = 11.sp, fontWeight = FontWeight.Bold))
        Text("next 7 days", style = TextStyle(color = c(muted), fontSize = 11.sp))
        Spacer(GlanceModifier.height(6.dp))
        when {
            top == null -> Text("Open SnowWay for the forecast", style = TextStyle(color = c(label), fontSize = 13.sp))
            count == 1 -> {
                Spacer(GlanceModifier.defaultWeight())
                Text("${top.week}″", style = TextStyle(color = c(snow), fontSize = 40.sp, fontWeight = FontWeight.Bold))
                Text(top.name, style = TextStyle(color = c(Color.White), fontSize = 15.sp, fontWeight = FontWeight.Bold), maxLines = 1)
                Text(top.region, style = TextStyle(color = c(label), fontSize = 11.sp), maxLines = 1)
            }
            else -> rows.take(count).forEachIndexed { i, r ->
                Row(GlanceModifier.fillMaxWidth().padding(vertical = 5.dp).clickable(open(context, "/resorts/${r.slug}")), verticalAlignment = Alignment.CenterVertically) {
                    Text("${i + 1}", GlanceModifier.width(18.dp), style = TextStyle(color = c(muted), fontSize = 13.sp, fontWeight = FontWeight.Bold))
                    Column(GlanceModifier.defaultWeight()) {
                        Text(r.name, style = TextStyle(color = c(Color.White), fontSize = 14.sp, fontWeight = FontWeight.Bold), maxLines = 1)
                        Text(r.region, style = TextStyle(color = c(muted), fontSize = 11.sp), maxLines = 1)
                    }
                    Text("${r.week}″", style = TextStyle(color = c(snow), fontSize = 18.sp, fontWeight = FontWeight.Bold))
                }
            }
        }
    }
}

class SeasonWidget : GlanceAppWidget() {
    override val sizeMode = SizeMode.Responsive(setOf(DpSize(120.dp, 120.dp), DpSize(250.dp, 120.dp)))

    override suspend fun provideGlance(context: Context, id: GlanceId) {
        SkiDayStore.init(context)
        val now = Instant.now().atZone(ZoneId.systemDefault())
        val seasonStart = (if (now.monthValue >= 8) now.year else now.year - 1)
        val days = SkiDayStore.all().filter {
            val d = Instant.ofEpochMilli((it.start * 1000).toLong()).atZone(ZoneId.systemDefault())
            (if (d.monthValue >= 8) d.year else d.year - 1) == seasonStart
        }
        val label = "$seasonStart/${"%02d".format((seasonStart + 1) % 100)}"
        provideContent { SeasonContent(context, label, days.size, days.sumOf { it.verticalM }, days.mapNotNull { it.resort }.distinct().size) }
    }
}

@Composable
private fun SeasonContent(context: Context, season: String, days: Int, verticalM: Double, mountains: Int) {
    val wide = LocalSize.current.width >= 240.dp
    Column(GlanceModifier.fillMaxSize().background(c(ink)).cornerRadius(22.dp).padding(14.dp).clickable(open(context, "/ski"))) {
        Text("$season season", style = TextStyle(color = c(muted), fontSize = 11.sp, fontWeight = FontWeight.Bold))
        Spacer(GlanceModifier.defaultWeight())
        if (days == 0) {
            Text("No ski days yet", style = TextStyle(color = c(Color.White), fontSize = 15.sp, fontWeight = FontWeight.Bold))
            Text("Tap to start one", style = TextStyle(color = c(snow), fontSize = 12.sp))
        } else Row(verticalAlignment = Alignment.Bottom) {
            Column(GlanceModifier.defaultWeight()) {
                Text(Units.shortVertical(verticalM), style = TextStyle(color = c(snow), fontSize = 28.sp, fontWeight = FontWeight.Bold), maxLines = 1)
                Text("$days ${if (days == 1) "day" else "days"}", style = TextStyle(color = c(Color.White), fontSize = 14.sp, fontWeight = FontWeight.Bold))
            }
            if (wide) Column {
                Text("$mountains", style = TextStyle(color = c(Color.White), fontSize = 22.sp, fontWeight = FontWeight.Bold))
                Text(if (mountains == 1) "mountain" else "mountains", style = TextStyle(color = c(muted), fontSize = 11.sp))
            }
        }
    }
}

class PowderWidgetReceiver : GlanceAppWidgetReceiver() { override val glanceAppWidget: GlanceAppWidget = PowderWidget() }
class SeasonWidgetReceiver : GlanceAppWidgetReceiver() { override val glanceAppWidget: GlanceAppWidget = SeasonWidget() }
