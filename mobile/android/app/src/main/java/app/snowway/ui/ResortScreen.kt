package app.snowway.ui

import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.Share
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

// One resort's forecast: the week's total, day by day at mid-mountain or the summit, and the snow report.
@Composable
fun ResortScreen(slug: String, back: () -> Unit, openWeb: (String) -> Unit) {
    var f by remember { mutableStateOf(Api.saved("forecast-$slug") { Api.json.decodeFromString(ResortForecast.serializer(), it) }) }
    var summit by remember { mutableStateOf(false) }
    val context = LocalContext.current
    LaunchedEffect(slug) {
        Analytics.capture("resort_viewed", mapOf("slug" to slug))
        runCatching { Api.forecast(slug) }.onSuccess { f = it }
    }
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(horizontal = 16.dp)) {
        Row(Modifier.fillMaxWidth().padding(vertical = 4.dp), verticalAlignment = Alignment.CenterVertically) {
            IconButton(back) { Icon(Icons.AutoMirrored.Filled.ArrowBack, "Back") }
            Spacer(Modifier.weight(1f))
            IconButton({ Share.text(context, "${f?.name ?: "This resort"} on SnowWay", "${Api.BASE}/resorts/$slug") }) { Icon(Icons.Default.Share, "Share") }
        }
        val r = f
        if (r == null) { LoadingBlock(); return@Column }
        Text(r.name, fontSize = 32.sp, fontWeight = FontWeight.Bold)
        Text(r.region, color = Brand.muted)
        Spacer(Modifier.height(12.dp))
        SnowNumber(r.next7DaysIn ?: 0, 84)
        Text("next 7 days", fontWeight = FontWeight.SemiBold, fontSize = 18.sp)
        Spacer(Modifier.height(18.dp))
        val week = r.days.take(14).map { it.date to (if (summit) it.summitIn ?: it.snowIn else it.snowIn) }
        SnowChart(week, Modifier.fillMaxWidth(), height = 150.dp)
        if (r.hasSummit) {
            SingleChoiceSegmentedButtonRow(Modifier.padding(top = 12.dp)) {
                SegmentedButton(!summit, { summit = false }, SegmentedButtonDefaults.itemShape(0, 2)) { Text("Mid") }
                SegmentedButton(summit, { summit = true }, SegmentedButtonDefaults.itemShape(1, 2)) { Text("Summit") }
            }
        }
        Spacer(Modifier.height(16.dp))
        Row(Modifier.fillMaxWidth().glassCard(18.dp).padding(vertical = 14.dp)) {
            Stat("${r.next3DaysIn ?: 0}″", "Next 3 days"); Stat("${r.next14DaysIn ?: 0}″", "14 days")
            Stat("${r.last48hIn ?: 0}″", "Last 48 hrs"); Stat(r.tempF?.let { "$it°" } ?: "–", "Now")
        }
        Spacer(Modifier.height(16.dp))
        SectionLabel("Day by day")
        Column(Modifier.fillMaxWidth().glassCard(18.dp).padding(horizontal = 14.dp)) {
            r.days.take(7).forEach { d ->
                Row(Modifier.fillMaxWidth().padding(vertical = 10.dp), verticalAlignment = Alignment.CenterVertically) {
                    Text(weekdayLetter(d.date), Modifier.width(48.dp), fontWeight = FontWeight.SemiBold)
                    Text("${"%.0f".format(if (summit) d.summitIn ?: d.snowIn else d.snowIn)}″", Modifier.weight(1f), color = Brand.snow, fontWeight = FontWeight.Bold)
                    Text(listOfNotNull(d.lowF?.let { "$it°" }, d.highF?.let { "$it°" }).joinToString(" / "), color = Brand.muted)
                }
            }
        }
        Spacer(Modifier.height(16.dp))
        Button({ openWeb("/resorts/$slug") }, Modifier.fillMaxWidth(), colors = ButtonDefaults.buttonColors(containerColor = androidx.compose.ui.graphics.Color.White, contentColor = Brand.ink)) {
            Text("Full forecast, webcams and places to stay", fontWeight = FontWeight.SemiBold)
        }
        Spacer(Modifier.height(32.dp))
    }
}

@Composable
private fun RowScope.Stat(value: String, label: String) {
    Column(Modifier.weight(1f), horizontalAlignment = Alignment.CenterHorizontally) {
        Text(value, color = Brand.snow, fontWeight = FontWeight.Bold, fontSize = 20.sp)
        Text(label, color = Brand.muted, fontSize = 11.sp)
    }
}
