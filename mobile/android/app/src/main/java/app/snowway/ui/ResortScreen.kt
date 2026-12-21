package app.snowway.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.ui.draw.clip
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.automirrored.filled.MenuBook
import androidx.compose.material.icons.automirrored.filled.OpenInNew
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.material3.pulltorefresh.PullToRefreshBox
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.launch
import java.net.URLEncoder
import java.time.LocalDate
import java.time.OffsetDateTime
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.time.format.TextStyle as DayStyle
import java.util.Locale

// One resort's forecast, native, the same screen as the iPhone app: the week's total up top, 14 days of snow you
// can touch, hour by hour, day by day, the snow report, and the ways to go (rooms, a trip, flights, gear).
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun ResortScreen(slug: String, back: () -> Unit, openWeb: (String) -> Unit) {
    var f by remember { mutableStateOf(Api.saved("forecast-$slug") { Api.json.decodeFromString(ResortForecast.serializer(), it) }) }
    var failed by remember { mutableStateOf(false) }
    var refreshing by remember { mutableStateOf(false) }
    var summit by remember { mutableStateOf(false) }
    var selected by remember { mutableStateOf<Int?>(null) }
    var scrubbed by remember { mutableStateOf(false) }
    var gear by remember { mutableStateOf(false) }
    val context = LocalContext.current
    val scope = rememberCoroutineScope()

    suspend fun load() {
        runCatching { Api.forecast(slug) }
            .onSuccess { f = it; failed = false }
            .onFailure { if (f == null) failed = true }
    }
    LaunchedEffect(slug) {
        load()
        f?.let { Analytics.screen("resort", mapOf("resort" to it.slug, "week_in" to (it.next7DaysIn ?: 0), "storm_card" to (it.stormStay != null))) }
    }
    LaunchedEffect(selected) {
        if (selected != null && !scrubbed) { scrubbed = true; Analytics.capture("chart_scrubbed", mapOf("resort" to slug, "screen" to "resort")) }
    }

    val mood = f?.mood ?: Mood.Cloudy
    Box(Modifier.fillMaxSize().background(Brand.ink)) {
        Box(Modifier.fillMaxWidth().height(560.dp).background(Brush.verticalGradient(listOf(mood.top, mood.top.copy(alpha = 0.55f), Brand.ink))))
        PullToRefreshBox(refreshing, { scope.launch { refreshing = true; load(); refreshing = false } }, Modifier.fillMaxSize()) {
            Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(horizontal = 16.dp)) {
                Row(Modifier.fillMaxWidth().padding(vertical = 4.dp), verticalAlignment = Alignment.CenterVertically) {
                    IconButton(back) { Icon(Icons.AutoMirrored.Filled.ArrowBack, "Back") }
                    Spacer(Modifier.weight(1f))
                    f?.let { r ->
                        IconButton({
                            Analytics.capture("resort_shared", mapOf("resort" to r.slug))
                            Share.text(context, shareLine(r), "${Api.BASE}/resorts/${r.slug}")
                        }) { Icon(Icons.Default.Share, "Share ${r.name}'s forecast") }
                    }
                }
                val r = f
                when {
                    r != null -> Body(r, summit, { summit = it }, selected, { selected = it }, openWeb, { gear = true })
                    failed -> Column(Modifier.fillMaxWidth().padding(top = 40.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                        Text("Can't load this forecast right now.", fontWeight = FontWeight.SemiBold)
                        TextButton({ scope.launch { load() } }) { Text("Try again", color = Brand.snow) }
                    }
                    else -> LoadingBlock(Modifier.padding(top = 20.dp))
                }
                Spacer(Modifier.height(32.dp))
            }
        }
    }
    val r = f
    val g = r?.gear
    if (gear && r != null && g != null) GearSheet(r, g, openWeb) { gear = false }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun ColumnScope.Body(f: ResortForecast, summit: Boolean, setSummit: (Boolean) -> Unit, selected: Int?, select: (Int?) -> Unit,
                             openWeb: (String) -> Unit, showGear: () -> Unit) {
    val context = LocalContext.current
    Text(f.name, fontSize = 32.sp, fontWeight = FontWeight.Bold, lineHeight = 36.sp)
    // Region, passes, open or not.
    Row(Modifier.padding(top = 4.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        Text(f.region, color = Brand.label, fontSize = 14.sp)
        f.passes.forEach { Text(it, Modifier.background(Color.White.copy(alpha = 0.1f), RoundedCornerShape(50)).padding(horizontal = 8.dp, vertical = 2.dp), fontSize = 11.sp, fontWeight = FontWeight.Bold) }
        f.status?.let { Text(it, color = if (it == "Open") Color(0xFF4ADE80) else Brand.label, fontSize = 12.sp, fontWeight = FontWeight.Bold) }
    }
    Spacer(Modifier.height(14.dp))
    Headline(f, summit, selected)
    Spacer(Modifier.height(18.dp))

    // 14 days of snow, mid-mountain or summit. Touch to see a day.
    val days = f.days.take(14).map { it.date to (if (summit) it.summitIn ?: it.snowIn else it.snowIn) }
    SnowChart(days, Modifier.fillMaxWidth(), height = 190.dp, selected = selected, onSelect = select)
    Row(Modifier.fillMaxWidth().padding(top = 10.dp), verticalAlignment = Alignment.CenterVertically) {
        Text(if (summit) "Summit${f.summitFt?.let { " · ${"%,d".format(it)} ft" } ?: ""}" else "Mid-mountain${f.midFt?.let { " · ${"%,d".format(it)} ft" } ?: ""}",
            Modifier.weight(1f), color = Brand.label, fontSize = 13.sp)
        if (f.hasSummit) {
            val colors = SegmentedButtonDefaults.colors(activeContainerColor = Color.White, activeContentColor = Brand.ink,
                inactiveContainerColor = Color.White.copy(alpha = 0.08f), inactiveContentColor = Color.White,
                activeBorderColor = Color.White.copy(alpha = 0.2f), inactiveBorderColor = Color.White.copy(alpha = 0.2f))
            SingleChoiceSegmentedButtonRow(Modifier.width(170.dp)) {
                SegmentedButton(!summit, { setSummit(false) }, SegmentedButtonDefaults.itemShape(0, 2), colors = colors, icon = {}) { Text("Mid") }
                SegmentedButton(summit, { setSummit(true) }, SegmentedButtonDefaults.itemShape(1, 2), colors = colors, icon = {}) { Text("Summit") }
            }
        }
    }
    Spacer(Modifier.height(18.dp))

    // The other numbers, quiet, in one strip.
    Row(Modifier.fillMaxWidth().glassCard(20.dp).padding(vertical = 14.dp)) {
        Fact(f.next3DaysIn ?: 0, "Next 3 days"); Fact(f.next14DaysIn ?: 0, "14 days"); Fact(f.last48hIn ?: 0, "Last 48 hrs")
        f.tempF?.let { Fact(null, "Now", "$it°") }
    }
    Spacer(Modifier.height(18.dp))

    // Rooms (with the storm's dates when there is one) and a trip here with the crew.
    f.stormStay?.let { s ->
        LaunchedEffect(f.slug) { Analytics.capture("storm_stay_shown", mapOf("resort" to f.slug)) }
        StormStayCard(f.name, s) { openWeb(stayPath(f, "storm_card")) }
        Spacer(Modifier.height(10.dp))
    }
    // Most people already know where they're going (Justin 12/20): a trip here gets its own full-width row, and opens
    // the Plan tab set to this resort, asking for the dates.
    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
        GlassButton("Start a trip here", Icons.Filled.EventAvailable, Modifier.fillMaxWidth()) {
            Analytics.capture("plan_tapped", mapOf("resort" to f.slug, "from" to "resort"))
            openWeb("/plan?where=" + URLEncoder.encode(f.name, "UTF-8"))
        }
        if (f.stormStay == null) GlassButton("Places to stay", Icons.Filled.Hotel, Modifier.fillMaxWidth()) { openWeb(stayPath(f, "resort")) }
    }
    Spacer(Modifier.height(10.dp))
    ResortAlert(f)
    Spacer(Modifier.height(18.dp))
    Hourly(f)
    DayList(f, summit)
    Spacer(Modifier.height(18.dp))
    SnowReport(f)
    f.airport?.let { to ->
        Spacer(Modifier.height(18.dp))
        Row(Modifier.fillMaxWidth().glassCard(22.dp).padding(16.dp), verticalAlignment = Alignment.CenterVertically) {
            Icon(Icons.Filled.Flight, null, Modifier.size(26.dp))
            Column(Modifier.weight(1f).padding(horizontal = 12.dp)) {
                Text("Fly into $to", fontWeight = FontWeight.SemiBold)
                Text(if (f.stormStay != null) "Flights on the storm dates" else "Flights this week", color = Brand.label, fontSize = 13.sp)
            }
            OutlinedButton({
                Analytics.capture("flights_tapped", mapOf("resort" to f.slug))
                Browser.open(context, flightsUrl(to, f))
            }) { Text("Flights", color = Color.White, fontWeight = FontWeight.SemiBold) }
        }
    }
    Spacer(Modifier.height(18.dp))
    // What to bring for this week's weather, in a sheet.
    Row(Modifier.fillMaxWidth().glassCard(22.dp).clickable { if (f.gear != null) showGear() else openWeb("/resorts/${f.slug}") }.padding(16.dp),
        verticalAlignment = Alignment.CenterVertically) {
        Icon(Icons.Filled.Backpack, null, Modifier.size(26.dp))
        Column(Modifier.weight(1f).padding(horizontal = 12.dp)) {
            Text("Gear for this week", fontWeight = FontWeight.SemiBold)
            Text(f.gear?.sets?.firstOrNull()?.title ?: "What to bring this week", color = Brand.label, fontSize = 13.sp, maxLines = 1, overflow = TextOverflow.Ellipsis)
        }
        Icon(Icons.Filled.ChevronRight, null, tint = Brand.muted)
    }
    updatedLine(f.updatedAt)?.let { Text(it, Modifier.fillMaxWidth().padding(top = 14.dp), color = Brand.muted, fontSize = 12.sp, textAlign = TextAlign.Center) }
}

// The week's total, or the day under your finger.
@Composable
private fun Headline(f: ResortForecast, summit: Boolean, selected: Int?) {
    val day = selected?.let { f.days.getOrNull(it) }
    val week = if (summit) Math.round(f.days.take(7).sumOf { it.summitIn ?: it.snowIn }).toInt() else f.next7DaysIn ?: 0
    val big = TextStyle(fontSize = 96.sp, fontWeight = FontWeight.Black, letterSpacing = (-2).sp, lineHeight = 100.sp,
        brush = Brush.verticalGradient(listOf(Color.White, Brand.ice, Brand.snow)))
    Column(Modifier.semantics(mergeDescendants = true) {}) {
        if (day != null) {
            val v = if (summit) day.summitIn ?: day.snowIn else day.snowIn
            Text(inchesText(v), style = big, maxLines = 1)
            Text(runCatching { LocalDate.parse(day.date).format(DateTimeFormatter.ofPattern("EEEE, MMM d", Locale.US)) }.getOrDefault(day.date),
                fontSize = 20.sp, fontWeight = FontWeight.Bold)
            Text(listOfNotNull(day.sky, day.highF?.let { "$it° / ${day.lowF ?: it}°" }, day.windMph?.let { "wind $it mph" }).joinToString(" · "),
                color = Brand.label, fontSize = 14.sp)
        } else {
            Text("$week″", style = big, maxLines = 1)
            Text("next 7 days${if (summit) " at the summit" else ""}", fontSize = 20.sp, fontWeight = FontWeight.Bold)
            Text(timing(f, week), color = Brand.label, fontSize = 14.sp, fontWeight = FontWeight.Medium)
        }
    }
}

// The verdict plus when it lands: "Call in sick? Snow starts Tuesday around 2 PM."
private fun timing(f: ResortForecast, week: Int): String {
    val verdict = when {
        week >= 24 -> "Call in sick?"
        week >= 12 -> "Powder day incoming."
        week >= 6 -> "Fresh snow on the way."
        week >= 1 -> "A little fresh snow."
        else -> "Bluebird week ahead."
    }
    val start = f.snowStartsAt?.let { runCatching { OffsetDateTime.parse(it).atZoneSameInstant(ZoneId.systemDefault()) }.getOrNull() }
    val now = java.time.ZonedDateTime.now()
    val more = when {
        f.snowingNow == true -> "Snowing now."
        start != null && start.isAfter(now) -> {
            val d = when (start.toLocalDate()) {
                now.toLocalDate() -> "today"
                now.toLocalDate().plusDays(1) -> "tomorrow"
                else -> start.dayOfWeek.getDisplayName(DayStyle.FULL, Locale.US)
            }
            "Snow starts $d around ${start.format(DateTimeFormatter.ofPattern("h a", Locale.US))}."
        }
        else -> f.days.take(7).maxByOrNull { it.snowIn }?.takeIf { it.snowIn >= 1 }?.let {
            "Biggest day ${LocalDate.parse(it.date).dayOfWeek.getDisplayName(DayStyle.FULL, Locale.US)}, ${inchesText(it.snowIn)}."
        }
    }
    return listOfNotNull(verdict, more).joinToString(" ")
}

private fun shareLine(f: ResortForecast): String {
    val week = f.next7DaysIn ?: 0
    return if (week > 0) "${f.name}: $week″ of snow in the next 7 days. Who's in?" else "Watching ${f.name} for the next storm."
}

// Our places-to-stay page, with the storm's dates when there is one, tagged with where the tap came from.
private fun stayPath(f: ResortForecast, from: String): String {
    Analytics.capture("stay_tapped", mapOf("resort" to f.slug, "from" to from, "storm_dates" to (f.stormStay != null)))
    val dates = f.stormStay?.let { "&checkin=${it.checkin}&checkout=${it.checkout}" } ?: ""
    return "/resorts/${f.slug}/stay?utm_campaign=$from$dates"
}

// The same search the resort page links: storm dates when there is a storm, else 2 to 5 days out.
private fun flightsUrl(to: String, f: ResortForecast): String {
    val depart = f.stormStay?.checkin ?: LocalDate.now().plusDays(2).toString()
    val back = f.stormStay?.checkout ?: LocalDate.now().plusDays(5).toString()
    return "https://www.kayak.com/flights/$to/$depart/$back?sort=bestflight_a"
}

private fun updatedLine(stamp: String?): String? {
    val t = stamp?.let { runCatching { OffsetDateTime.parse(it) }.getOrNull() } ?: return null
    val mins = java.time.Duration.between(t.toInstant(), java.time.Instant.now()).toMinutes()
    return when {
        mins < 2 -> "Updated just now"
        mins < 60 -> "Updated $mins min ago"
        mins < 48 * 60 -> "Updated ${mins / 60} hr ago"
        else -> "Updated ${mins / 1440} days ago"
    }
}

@Composable
private fun RowScope.Fact(inches: Int?, title: String, text: String? = null) {
    Column(Modifier.weight(1f).semantics(mergeDescendants = true) {}, horizontalAlignment = Alignment.CenterHorizontally) {
        Text(text ?: "$inches″", color = if (inches != null && inches > 0) Brand.snow else Color.White, fontWeight = FontWeight.Bold, fontSize = 20.sp)
        Text(title, color = Brand.label, fontSize = 11.sp, fontWeight = FontWeight.SemiBold, maxLines = 1)
    }
}

@Composable
private fun GlassButton(title: String, icon: ImageVector, modifier: Modifier = Modifier, onClick: () -> Unit) {
    Row(modifier.glassCard(16.dp).clickable(onClick = onClick).padding(vertical = 14.dp, horizontal = 10.dp),
        horizontalArrangement = Arrangement.Center, verticalAlignment = Alignment.CenterVertically) {
        Icon(icon, null, Modifier.size(18.dp))
        Spacer(Modifier.width(8.dp))
        Text(title, fontWeight = FontWeight.SemiBold, fontSize = 14.sp, maxLines = 1)
    }
}

// A storm is coming: rooms for the storm's nights, one tap.
@Composable
private fun StormStayCard(resort: String, s: ResortForecast.StormStay, open: () -> Unit) {
    val today = LocalDate.now()
    fun day(x: String) = runCatching { LocalDate.parse(x) }.getOrDefault(today)
    val peak = day(s.peak)
    val whenText = when (peak) { today -> "today"; today.plusDays(1) -> "tomorrow"; else -> peak.dayOfWeek.getDisplayName(DayStyle.FULL, Locale.US) }
    val a = day(s.checkin); val b = day(s.checkout)
    val first = if (a == today) "tonight" else a.dayOfWeek.getDisplayName(DayStyle.SHORT, Locale.US)
    Row(Modifier.fillMaxWidth().glassCard(20.dp).border(1.5.dp, Brand.ice.copy(alpha = 0.4f), RoundedCornerShape(20.dp)).clickable(onClick = open).padding(14.dp),
        verticalAlignment = Alignment.CenterVertically) {
        Box(Modifier.size(44.dp).background(Color.White, RoundedCornerShape(12.dp)), contentAlignment = Alignment.Center) {
            Icon(Icons.Filled.Hotel, null, tint = Brand.ink)
        }
        Column(Modifier.weight(1f).padding(horizontal = 14.dp)) {
            Text("Storm peaks $whenText.", fontWeight = FontWeight.Bold, fontSize = 15.sp)
            Text("Rooms near $resort, $first to ${b.dayOfWeek.getDisplayName(DayStyle.SHORT, Locale.US)}", color = Brand.label, fontSize = 14.sp)
        }
        Icon(Icons.Filled.ChevronRight, null, tint = Brand.label)
    }
}

// Mid-mountain, 3 hours at a time, on the resort's own clock: the next 3 days free, all 14 with Plus.
@Composable
private fun ColumnScope.Hourly(f: ResortForecast) {
    val blocks = if (Plus.active) f.hoursAhead else f.hoursAhead.take(Plus.FREE_HOURLY_BLOCKS)
    val more = !Plus.active && f.hoursAhead.size > Plus.FREE_HOURLY_BLOCKS
    if (blocks.isEmpty()) return
    Column(Modifier.fillMaxWidth().glassCard(22.dp).padding(vertical = 14.dp)) {
        Row(Modifier.fillMaxWidth().padding(horizontal = 16.dp), verticalAlignment = Alignment.Bottom) {
            SectionLabel("Hour by hour", Modifier.weight(1f))
            Text("Mid-mountain, resort time", color = Brand.muted, fontSize = 11.sp, modifier = Modifier.padding(bottom = 8.dp))
        }
        LazyRow(contentPadding = PaddingValues(horizontal = 12.dp), horizontalArrangement = Arrangement.spacedBy(4.dp)) {
            itemsIndexed(blocks) { i, h ->
                val newDay = i == 0 || blocks[i - 1].t.take(10) != h.t.take(10)
                HourColumn(h, if (!newDay) null else if (i == 0) "Today" else weekdayLetter(h.t.take(10)), i == 0)
            }
            // The rest of the two weeks: the way to Plus at the end of the row.
            if (more) item {
                Column(Modifier.padding(start = 8.dp).width(120.dp).heightIn(min = 120.dp).clip(RoundedCornerShape(16.dp)).background(Brand.snow.copy(alpha = 0.14f))
                    .clickable { Plus.gate("forecast_hourly") }.padding(12.dp), verticalArrangement = Arrangement.Center) {
                    Icon(Icons.Default.Lock, null, Modifier.size(18.dp), tint = Brand.snow)
                    Text("11 more days", Modifier.padding(top = 6.dp), fontWeight = FontWeight.Bold, fontSize = 14.sp)
                    Text("hour by hour with Plus", color = Brand.label, fontSize = 12.sp)
                }
            }
        }
    }
    Spacer(Modifier.height(18.dp))
}

@Composable
private fun HourColumn(h: ResortForecast.Hour, dayLabel: String?, first: Boolean) {
    val (icon, tint) = Sky.icon(h.sky, h.snowIn * 8) // 3 hours, so a day's worth of snow reads the same
    val time = runCatching { java.time.LocalDateTime.parse(h.t).format(DateTimeFormatter.ofPattern("h a", Locale.US)) }.getOrDefault("")
    Column(Modifier.width(58.dp).background(if (first) Color.White.copy(alpha = 0.08f) else Color.Transparent, RoundedCornerShape(14.dp)).padding(vertical = 8.dp)
        .semantics(mergeDescendants = true) {}, horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(6.dp)) {
        Text(dayLabel?.uppercase() ?: " ", fontSize = 10.sp, fontWeight = FontWeight.Black)
        Text(if (first) "Now" else time, color = Brand.label, fontSize = 12.sp, fontWeight = FontWeight.SemiBold)
        Icon(icon, h.sky, Modifier.size(22.dp), tint = tint)
        Text(h.tempF?.let { "$it°" } ?: "–", fontWeight = FontWeight.SemiBold, fontSize = 14.sp)
        Text(if (h.snowIn > 0) inchesText(h.snowIn) else if (h.rain) "rain" else "–", color = if (h.snowIn > 0) Brand.snow else Brand.muted, fontWeight = FontWeight.Bold, fontSize = 14.sp)
        Text(h.windMph?.let { "$it mph" } ?: "", color = Brand.muted, fontSize = 10.sp, maxLines = 1)
    }
}

@Composable
private fun DayList(f: ResortForecast, summit: Boolean) {
    val days = f.days.take(10)
    Column(Modifier.fillMaxWidth().glassCard(22.dp).padding(16.dp)) {
        SectionLabel("Day by day")
        days.forEachIndexed { i, d ->
            val v = if (summit) d.summitIn ?: d.snowIn else d.snowIn
            val (icon, tint) = Sky.icon(d.sky, v)
            Row(Modifier.fillMaxWidth().padding(vertical = 10.dp).semantics(mergeDescendants = true) {
                contentDescription = "${if (i == 0) "Today" else weekdayLetter(d.date)}: ${if (v > 0) "${inchesText(v)} of snow" else "no snow"}. ${d.sky ?: ""}. High ${d.highF ?: 0}, low ${d.lowF ?: 0}."
            }, verticalAlignment = Alignment.CenterVertically) {
                Text(if (i == 0) "Today" else weekdayLetter(d.date), Modifier.width(60.dp), fontWeight = FontWeight.SemiBold)
                Icon(icon, null, Modifier.size(24.dp), tint = tint)
                Text(if (v > 0) inchesText(v) else "–", Modifier.padding(start = 14.dp).weight(1f), color = if (v > 0) Brand.snow else Brand.muted, fontWeight = FontWeight.Bold, fontSize = 20.sp)
                if (d.highF != null && d.lowF != null) {
                    Text("${d.lowF}°", color = Brand.muted); Spacer(Modifier.width(10.dp)); Text("${d.highF}°")
                }
            }
            if (i < days.size - 1) HorizontalDivider(color = Color.White.copy(alpha = 0.1f))
        }
    }
}

// The snow report: new snow, snow on the ground at the nearest station, right now, and the resort's own pages.
@Composable
private fun SnowReport(f: ResortForecast) {
    val r = f.report ?: return
    val context = LocalContext.current
    data class Tile(val value: String, val title: String, val detail: String? = null, val snow: Boolean = false)
    val tiles = listOfNotNull(
        Tile(inchesText(r.last24hIn ?: 0.0), "New snow, 24 hrs", snow = (r.last24hIn ?: 0.0) > 0),
        r.last7DaysIn?.let { Tile(inchesText(it), "Past 7 days", snow = it > 0) },
        r.depthIn?.let { Tile("$it″", "On the ground", r.depthStation?.let { s -> "$s station" }) },
        r.season?.let { Tile(f.status ?: "", it) },
        r.windMph?.let { Tile("$it mph", "Wind now", r.sky) },
        f.summitFt?.let { Tile("${"%,d".format(it)}′", "Summit", r.baseFt?.let { b -> "Base ${"%,d".format(b)}′" }) },
    )
    Column(Modifier.fillMaxWidth().glassCard(22.dp).padding(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
        SectionLabel("Snow report", Modifier.padding(bottom = 0.dp))
        tiles.chunked(2).forEach { row ->
            Row(Modifier.fillMaxWidth().height(IntrinsicSize.Min), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                row.forEach { t ->
                    Column(Modifier.weight(1f).fillMaxHeight().background(Color.White.copy(alpha = 0.06f), RoundedCornerShape(16.dp)).padding(12.dp)
                        .semantics(mergeDescendants = true) {}) {
                        Text(t.value, color = if (t.snow) Brand.snow else Color.White, fontWeight = FontWeight.Bold, fontSize = 24.sp, maxLines = 1)
                        Text(t.title, color = Brand.label, fontSize = 12.sp, fontWeight = FontWeight.SemiBold)
                        t.detail?.let { Text(it, color = Brand.muted, fontSize = 11.sp) }
                    }
                }
            }
        }
        val links = listOfNotNull(
            r.webcamsUrl?.let { Triple("Webcams", Icons.Filled.Videocam, it) to "webcams_tapped" },
            r.trailMapUrl?.let { Triple("Trail map", Icons.Filled.Map, it) to "trail_map_tapped" },
            r.officialUrl?.let { Triple("Official", Icons.AutoMirrored.Filled.OpenInNew, it) to "official_report_tapped" },
        )
        if (links.isNotEmpty()) {
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                links.forEach { (link, event) ->
                    Column(Modifier.weight(1f).background(Color.White.copy(alpha = 0.08f), RoundedCornerShape(16.dp))
                        .border(1.dp, Color.White.copy(alpha = 0.12f), RoundedCornerShape(16.dp))
                        .clickable { Analytics.capture(event, mapOf("resort" to f.slug)); Browser.open(context, link.third) }
                        .padding(vertical = 12.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                        Icon(link.second, null)
                        Text(link.first, fontSize = 13.sp, fontWeight = FontWeight.SemiBold, modifier = Modifier.padding(top = 6.dp))
                    }
                }
            }
        }
        Text("Modeled at mid-mountain${f.midFt?.let { " (${"%,d".format(it)} ft)" } ?: ""} from Open-Meteo. Snow on the ground is natural snow at one station, not the groomed base. Lifts open and base depth are on the official report.",
            color = Brand.muted, fontSize = 11.sp)
    }
}

// Gear for this week, matched to the forecast. Each item opens the shop in a Custom Tab (the affiliate link still
// counts); the guide opens in the app. The disclosure is always on screen.
@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun GearSheet(f: ResortForecast, gear: ResortForecast.Gear, openWeb: (String) -> Unit, dismiss: () -> Unit) {
    val context = LocalContext.current
    LaunchedEffect(Unit) { Analytics.screen("gear", mapOf("resort" to f.slug)) }
    ModalBottomSheet(dismiss, containerColor = Brand.ink) {
        Column(Modifier.verticalScroll(rememberScrollState()).padding(horizontal = 16.dp).padding(bottom = 32.dp), verticalArrangement = Arrangement.spacedBy(14.dp)) {
            Text("Gear for ${f.name}", fontSize = 22.sp, fontWeight = FontWeight.Bold)
            Text(gear.note, color = Brand.label, fontSize = 14.sp)
            gear.sets.forEach { set ->
                Text(set.title, fontWeight = FontWeight.Bold, fontSize = 17.sp)
                Column(Modifier.fillMaxWidth().glassCard(18.dp)) {
                    set.items.forEachIndexed { i, item ->
                        Row(Modifier.fillMaxWidth().clickable {
                            Analytics.capture("gear_tapped", mapOf("resort" to f.slug, "item" to item.label, "from" to "gear_sheet"))
                            Browser.open(context, item.url)
                        }.padding(horizontal = 16.dp, vertical = 13.dp), verticalAlignment = Alignment.CenterVertically) {
                            Text(item.label.replaceFirstChar { it.uppercase() }, Modifier.weight(1f))
                            Icon(Icons.AutoMirrored.Filled.OpenInNew, null, Modifier.size(16.dp), tint = Brand.muted)
                        }
                        if (i < set.items.size - 1) HorizontalDivider(Modifier.padding(start = 16.dp), color = Color.White.copy(alpha = 0.1f))
                    }
                }
                set.guide?.let { g ->
                    TextButton({ dismiss(); openWeb(g.path) }) {
                        Icon(Icons.AutoMirrored.Filled.MenuBook, null, tint = Brand.snow); Spacer(Modifier.width(6.dp)); Text(g.label, color = Brand.snow)
                    }
                }
            }
            Text("Shopping links may earn SnowWay a commission.", color = Brand.muted, fontSize = 12.sp)
        }
    }
}

// "Get Mt. Baker powder alerts", or, once on, a clear done state with Turn off (same as the iPhone app).
@Composable
private fun ResortAlert(f: ResortForecast) {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    val id = f.id ?: return
    var on by remember(id) { mutableStateOf(Push.savedCopy()?.alerts?.any { it.resortId == id } ?: false) }
    var busy by remember { mutableStateOf(false) }
    var failed by remember { mutableStateOf(false) }
    var blocked by remember { mutableStateOf(false) }
    LaunchedEffect(id) { if (Push.token != null) Push.settings()?.let { s -> on = s.alerts.any { it.resortId == id } } }

    fun turnOn() = scope.launch {
        // A 4th resort: Plus follows every resort.
        if (!Plus.active && (Push.savedCopy()?.alerts?.count { it.resortId != null } ?: 0) >= Plus.FREE_RESORT_ALERTS) { Plus.gate("alerts_limit"); return@launch }
        busy = true; failed = false
        if (Push.enable(id)) { on = true; Analytics.capture("alert_turned_on", mapOf("resort" to f.slug, "from" to "resort")) }
        else { blocked = Push.blocked(context); failed = !blocked } // never a tap that does nothing
        busy = false
    }
    val ask = androidx.activity.compose.rememberLauncherForActivityResult(androidx.activity.result.contract.ActivityResultContracts.RequestPermission()) { granted ->
        Prefs.askedAlerts = true
        if (granted) turnOn() else blocked = true
    }
    fun tap() {
        if (busy) return
        if (on) scope.launch {
            busy = true; failed = false
            if (Push.disable(id)) { on = false; Analytics.capture("alert_turned_off", mapOf("resort" to f.slug, "from" to "resort")) } else failed = true
            busy = false
        }
        else if (Push.allowed(context)) turnOn()
        else if (android.os.Build.VERSION.SDK_INT >= 33 && !Prefs.askedAlerts) ask.launch(android.Manifest.permission.POST_NOTIFICATIONS)
        else blocked = true
    }

    if (on) {
        Row(Modifier.fillMaxWidth().glassCard(18.dp).border(1.5.dp, Brand.ice.copy(alpha = 0.5f), RoundedCornerShape(18.dp)).padding(14.dp),
            verticalAlignment = Alignment.CenterVertically) {
            Box(Modifier.size(40.dp).background(Brand.ice, androidx.compose.foundation.shape.CircleShape), contentAlignment = Alignment.Center) {
                Icon(Icons.Default.NotificationsActive, null, tint = Brand.ink)
            }
            Column(Modifier.weight(1f).padding(horizontal = 12.dp)) {
                Text("Powder alerts on", fontWeight = FontWeight.Bold, fontSize = 17.sp)
                Text("We'll tell you when a big storm lines up at ${f.name}.", color = Brand.label, fontSize = 14.sp)
            }
            if (busy) CircularProgressIndicator(Modifier.size(20.dp), color = Color.White, strokeWidth = 2.dp)
            else TextButton(::tap) { Text("Turn off", color = Brand.label, fontWeight = FontWeight.SemiBold) }
        }
    } else {
        Button(::tap, Modifier.fillMaxWidth().height(52.dp), enabled = !busy, shape = RoundedCornerShape(14.dp),
            colors = ButtonDefaults.buttonColors(containerColor = Color.White, contentColor = Brand.ink, disabledContainerColor = Color.White.copy(alpha = 0.6f))) {
            if (busy) CircularProgressIndicator(Modifier.size(18.dp), color = Brand.ink, strokeWidth = 2.dp)
            else { Icon(Icons.Default.NotificationAdd, null, Modifier.size(20.dp)); Spacer(Modifier.width(8.dp)); Text("Get ${f.name} powder alerts", fontWeight = FontWeight.Bold) }
        }
    }
    if (failed) Text("That didn't go through. Check your connection and try again.", Modifier.fillMaxWidth().padding(top = 8.dp),
        color = Brand.amber, fontSize = 13.sp, fontWeight = FontWeight.SemiBold, textAlign = TextAlign.Center)
    if (blocked) TextButton({ openNotificationSettings(context) }, Modifier.fillMaxWidth()) {
        Text("Notifications are off for SnowWay. Open Settings", color = Brand.amber, fontSize = 13.sp, fontWeight = FontWeight.SemiBold)
    }
}
