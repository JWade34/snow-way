package app.snowway.ui

import android.content.Intent
import android.provider.CalendarContract
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.automirrored.filled.Help
import androidx.compose.material.icons.automirrored.filled.Message
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.material3.pulltorefresh.PullToRefreshBox
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.platform.LocalClipboardManager
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import app.snowway.track.Units
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import java.io.File
import java.time.LocalDate
import java.time.ZoneOffset
import java.time.format.TextStyle as DayStyle
import java.util.Locale

// One trip, native, like the iPhone app: the snow for your dates and the countdown, who's in, I'm in / Maybe (big
// until you answer, then one line), the next step (get the crew in, or book a place for everyone), places to stay and
// flights through our stay page (so the bookings earn), and add to calendar.
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun TripScreen(token: String, back: () -> Unit, open: (String) -> Unit) {
    val saveName = "trip-$token"
    val scope = rememberCoroutineScope()
    val haptics = LocalHapticFeedback.current
    var page by remember { mutableStateOf(Server.saved(saveName)?.let { decodeTrip(it) }) }
    var failed by remember { mutableStateOf(false) }
    var gone by remember { mutableStateOf(false) } // cancelled, or the link is wrong
    var refreshing by remember { mutableStateOf(false) }
    var changing by remember { mutableStateOf(false) }
    var answering by remember { mutableStateOf<String?>(null) }
    var cancelling by remember { mutableStateOf(false) }
    var confirmCancel by remember { mutableStateOf(false) }
    var problem by remember { mutableStateOf<Pair<String, String>?>(null) } // title, message

    suspend fun load() {
        val r = Server.get("/trip/$token")
        if (r.code == 404 || r.code == 410) { // not a connection problem: the trip isn't there any more
            page = null; gone = true; failed = false
            runCatching { File(Api.cacheDir, "$saveName.json").delete() }
            return
        }
        val p = if (r.ok) decodeTrip(r.body) else null
        if (p == null) { if (page == null) failed = true; return }
        page = p; failed = false
        runCatching { File(Api.cacheDir, "$saveName.json").writeText(r.body) }
    }

    fun answer(status: String) {
        if (answering != null) return
        answering = status
        haptics.performHapticFeedback(HapticFeedbackType.TextHandleMove)
        scope.launch {
            // The reply sets the crew cookie for someone new to the crew; Server keeps it, so the page knows it's you.
            val r = Server.post("/trip/$token/rsvp", listOf("status" to status))
            Analytics.capture("trip_rsvp", mapOf("answer" to status, "from" to "native"))
            if (r.ok) { load(); changing = false; PlanRequests.tripsChanged++ }
            else problem = "That didn't go through" to (r.error ?: "Check your connection and try again.")
            answering = null
        }
    }

    fun cancel() {
        if (cancelling) return
        cancelling = true
        scope.launch {
            val r = Server.post("/trip/$token", emptyList(), method = "DELETE")
            cancelling = false
            if (r.ok) {
                Analytics.capture("trip_cancelled", mapOf("from" to "native"))
                runCatching { File(Api.cacheDir, "$saveName.json").delete() }
                PlanRequests.tripsChanged++
                back()
            } else problem = "That didn't go through" to "The trip is still on. Check your connection and try again."
        }
    }

    LaunchedEffect(token) { Analytics.screen("trip"); load() }

    val mood = if (page == null) Mood.Cloudy else Mood.Bluebird // planning, not powder (Justin 12/20), like the Plan tab

    Box(Modifier.fillMaxSize().background(Brand.ink)) {
        Box(Modifier.fillMaxWidth().height(480.dp).background(Brush.verticalGradient(listOf(mood.top, mood.top.copy(alpha = 0.55f), Brand.ink))))
        PullToRefreshBox(refreshing, { scope.launch { refreshing = true; load(); refreshing = false } }, Modifier.fillMaxSize()) {
            Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(horizontal = 16.dp)) {
                IconButton(back, Modifier.padding(vertical = 4.dp)) { Icon(Icons.AutoMirrored.Filled.ArrowBack, "Back") }
                val p = page
                when {
                    p != null -> Column(verticalArrangement = Arrangement.spacedBy(20.dp)) {
                        Hero(p)
                        p.recap?.let { Recap(p, it) }
                        if (justMe(p) && !changing) {
                            // Just you: planning comes first, and the invite sits under it with one quiet line.
                            PlanTheTrip(p, open)
                            Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                                Text("Just you so far. Send the link and friends can join.", color = Brand.label, fontSize = 14.sp)
                                NextStep(p, { scope.launch { load() } }) { openStay(p, open) }
                            }
                        } else {
                            WhosIn(p)
                            if (p.status == null || changing) Ask(p, answering, ::answer)
                            NextStep(p, { scope.launch { load() } }) { openStay(p, open) }
                            if (p.status != null && !changing && !justMe(p)) AnsweredLine(p) { changing = true }
                            PlanTheTrip(p, open)
                        }
                        Links(p, open, cancelling) { confirmCancel = true }
                    }
                    gone -> Column(Modifier.fillMaxWidth().padding(top = 80.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                        Icon(Icons.Filled.EventBusy, null, Modifier.size(44.dp), tint = Brand.label)
                        Text("This trip was cancelled", Modifier.padding(top = 14.dp), fontSize = 22.sp, fontWeight = FontWeight.Bold)
                        Text("The crew is still there. Plan a new trip any time.", Modifier.padding(top = 8.dp), color = Brand.label, textAlign = TextAlign.Center)
                        Box(Modifier.padding(top = 18.dp).width(160.dp)) { PrimaryButton("Back", null, onClick = back) }
                    }
                    failed -> Column(Modifier.fillMaxWidth().padding(top = 40.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                        Text("Can't load this trip right now.", fontWeight = FontWeight.SemiBold)
                        TextButton({ scope.launch { load() } }) { Text("Try again", color = Brand.snow) }
                    }
                    else -> LoadingBlock(Modifier.padding(top = 20.dp).height(220.dp))
                }
                Spacer(Modifier.height(40.dp))
            }
        }
    }

    if (confirmCancel) AlertDialog(
        { confirmCancel = false },
        confirmButton = { TextButton({ confirmCancel = false; cancel() }) { Text("Cancel the trip", color = Color(0xFFF87171), fontWeight = FontWeight.Bold) } },
        dismissButton = { TextButton({ confirmCancel = false }) { Text("Keep it", color = Color.White) } },
        title = { Text("Cancel this trip?") },
        text = { Text("The crew stays. Everyone in the crew can still see the snow.") },
        containerColor = Brand.card,
    )
    problem?.let { (title, message) ->
        AlertDialog({ problem = null }, confirmButton = { TextButton({ problem = null }) { Text("OK", color = Color.White) } },
            title = { Text(title) }, text = { Text(message) }, containerColor = Brand.card)
    }
}

private fun decodeTrip(body: String): TripPage? = runCatching { Api.json.decodeFromString(TripPage.serializer(), body) }.getOrNull()

// Lodging and flights for the dates and group size, on our stay page (Stay22 turns those into paid links there).
private fun openStay(p: TripPage, open: (String) -> Unit) {
    Analytics.capture("stay_tapped", mapOf("resort" to p.resort.slug, "from" to "trip", "storm_dates" to false))
    open(p.stayPath.replace("utm_source=ios_app", "utm_source=android_app").ifEmpty { "/resorts/${p.resort.slug}/stay" })
}

// The snow for your dates and how long until you go.
@Composable
@OptIn(ExperimentalLayoutApi::class)
private fun Hero(p: TripPage) {
    Column(Modifier.fillMaxWidth().glassCard(26.dp).padding(20.dp)) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text(p.dates.uppercase(), Modifier.weight(1f), color = Brand.label, fontSize = 12.sp, fontWeight = FontWeight.Black,
                letterSpacing = 1.2.sp, maxLines = 1, overflow = TextOverflow.Ellipsis)
            Text(p.countdown, Modifier.padding(start = 8.dp).background(Color.White, RoundedCornerShape(50)).padding(horizontal = 10.dp, vertical = 5.dp),
                color = Brand.ink, fontSize = 12.sp, fontWeight = FontWeight.Black)
        }
        Text(p.crew.name, Modifier.padding(top = 10.dp), fontSize = 34.sp, fontWeight = FontWeight.Black, lineHeight = 38.sp, maxLines = 2, overflow = TextOverflow.Ellipsis)
        // Getting there and what it costs, then the snow as one plain line (the same as the Plan tab's trip card).
        FlowRow(Modifier.padding(top = 12.dp), horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            tripFacts(p).forEach { (icon, text) ->
                Row(Modifier.background(Color.White.copy(alpha = 0.12f), RoundedCornerShape(50)).padding(horizontal = 10.dp, vertical = 6.dp),
                    verticalAlignment = Alignment.CenterVertically) {
                    Icon(icon, null, Modifier.size(15.dp))
                    Text(text, Modifier.padding(start = 5.dp), fontSize = 13.sp, fontWeight = FontWeight.SemiBold)
                }
            }
        }
        Text(tripSnowLine(p), Modifier.padding(top = 10.dp), color = Brand.label, fontSize = 13.sp)
    }
}

private fun tripFacts(p: TripPage): List<Pair<ImageVector, String>> = buildList {
    p.resort.airport?.let { code -> add(Icons.Filled.Flight to (p.airportName?.let { "Fly $code, $it" } ?: "Fly $code")) }
    p.opening?.let { add(Icons.Filled.CalendarMonth to it) }
}

private fun tripSnowLine(p: TripPage): String {
    if (p.forecast) {
        val v = p.forecastInches
        return if (v != null && v > 0) "Snow forecast for your dates: $v″ of new snow." else "No new snow in the forecast for your dates yet."
    }
    val from = runCatching { LocalDate.parse(p.forecastFrom) }.getOrNull()
        ?.let { " The live forecast starts ${it.month.getDisplayName(DayStyle.SHORT, Locale.US)} ${it.dayOfMonth}." } ?: ""
    val pct = p.oddsPercent
    val month = p.oddsMonth
    return if (pct != null && month != null) "In $month, $pct% of days here get 1″ or more of new snow.$from"
    else "The snow forecast shows here 14 days before your trip.$from"
}

// Only you in the crew so far: "You said: I'm in" says nothing new, so it waits until others join.
private fun justMe(p: TripPage) = p.goingMe == true && others(p).isEmpty() && (p.goingUnnamed ?: 0) == 0 && p.waiting.isEmpty()

// The trip's leaderboard: each person's vertical, days, runs and top speed in the trip dates, and one tap to the chat.
@Composable
private fun Recap(p: TripPage, r: TripRecap) {
    val context = LocalContext.current
    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text(r.title, Modifier.weight(1f), fontSize = 20.sp, fontWeight = FontWeight.Bold)
            Text("${Units.vertical(r.totalVerticalM)} together", color = Brand.snow, fontSize = 14.sp, fontWeight = FontWeight.SemiBold)
        }
        Column(Modifier.fillMaxWidth().glassCard(20.dp)) {
            r.rows.forEachIndexed { i, row ->
                Row(Modifier.fillMaxWidth().semantics(mergeDescendants = true) {}.padding(horizontal = 14.dp, vertical = 11.dp), verticalAlignment = Alignment.CenterVertically) {
                    Text("${i + 1}", Modifier.width(24.dp), color = if (i == 0) Brand.snow else Brand.muted, fontSize = 15.sp, fontWeight = FontWeight.Bold)
                    Column(Modifier.weight(1f).padding(start = 12.dp)) {
                        Text(if (row.me) "${row.name} (you)" else row.name, fontWeight = FontWeight.SemiBold, maxLines = 1, overflow = TextOverflow.Ellipsis)
                        Text("${row.days} ${if (row.days == 1) "day" else "days"} · ${row.runs} runs · ${Units.speed(row.topSpeedMs)} top", color = Brand.label, fontSize = 12.sp)
                    }
                    Text(Units.vertical(row.verticalM), fontSize = 17.sp, fontWeight = FontWeight.Bold)
                }
                if (i < r.rows.size - 1) HorizontalDivider(Modifier.padding(start = 50.dp), color = Color.White.copy(alpha = 0.08f))
            }
        }
        PrimaryButton("Send to the group chat", Icons.AutoMirrored.Filled.Message) {
            Analytics.capture("trip_recap_shared", mapOf("people" to r.rows.size))
            Share.text(context, recapLine(p, r), p.shareUrl.ifEmpty { p.url })
        }
    }
}

// "Vail, Jan 15 to 18: 3 of us skied 41,200 ft of vertical. Sam led with 16,400 ft." In this phone's units.
private fun recapLine(p: TripPage, r: TripRecap): String {
    val who = if (r.rows.size == 1) "1 of us" else "${r.rows.size} of us"
    val lead = r.rows.firstOrNull()?.let { " ${it.name} led with ${Units.vertical(it.verticalM)}." } ?: ""
    return "${p.resort.name}, ${p.dates}: $who skied ${Units.vertical(r.totalVerticalM)} of vertical.${if (r.rows.size > 1) lead else ""}"
}

// Who's in, without you (older servers send only the full list).
private fun others(p: TripPage) = p.goingOthers ?: p.going

// "Just you so far", "You and Sam are in", "Sam and 1 more are in", "1 person is in", "Nobody's in yet".
private fun goingLine(p: TripPage): String {
    val names = others(p).toMutableList()
    val unnamed = p.goingUnnamed ?: 0
    if (unnamed > 0) names += if (names.isEmpty() && p.goingMe != true) "$unnamed ${if (unnamed == 1) "person" else "people"}" else "$unnamed more"
    if (p.goingMe == true) return if (names.isEmpty()) "Just you so far" else "You and ${andList(names)} are in"
    if (names.isEmpty()) return "Nobody's in yet"
    val solo = names.size == 1 && !(unnamed > 1 && others(p).isEmpty())
    return "${andList(names)} ${if (solo) "is" else "are"} in"
}

@Composable
private fun WhosIn(p: TripPage) {
    Row(Modifier.fillMaxWidth().semantics(mergeDescendants = true) {}, verticalAlignment = Alignment.CenterVertically) {
        Row(horizontalArrangement = Arrangement.spacedBy((-8).dp)) {
            if (p.goingMe == true) Avatar(Color.White) { Icon(Icons.Filled.Person, null, Modifier.size(20.dp), tint = Brand.ink) }
            repeat(minOf(p.goingUnnamed ?: 0, 3)) { Avatar(Brand.ice) { Icon(Icons.Filled.Person, null, Modifier.size(18.dp), tint = Brand.ink) } }
            others(p).take(5).forEach { name ->
                Avatar(Brand.ice) { Text(name.take(1).uppercase(), color = Brand.ink, fontSize = 16.sp, fontWeight = FontWeight.Black) }
            }
        }
        Column(Modifier.weight(1f).padding(start = 12.dp)) {
            Text(goingLine(p), fontSize = 17.sp, fontWeight = FontWeight.SemiBold)
            if (p.waiting.isNotEmpty()) Text("Waiting on ${andList(p.waiting)}", color = Brand.label, fontSize = 14.sp)
        }
    }
}

@Composable
private fun Avatar(fill: Color, content: @Composable () -> Unit) {
    Box(Modifier.size(38.dp).border(3.dp, Brand.ink, CircleShape).padding(1.dp).background(fill, CircleShape), contentAlignment = Alignment.Center) { content() }
}

// Not answered (or changing): the question, big.
@Composable
private fun Ask(p: TripPage, answering: String?, answer: (String) -> Unit) {
    Column(Modifier.fillMaxWidth().glassCard(22.dp).padding(18.dp)) {
        Text("Coming on this trip?", fontSize = 20.sp, fontWeight = FontWeight.Bold)
        Row(Modifier.fillMaxWidth().padding(top = 12.dp), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            p.statuses.forEach { o ->
                val primary = o.key == "in"
                Row(Modifier.weight(1f).clip(RoundedCornerShape(50)).background(if (primary) Color.White else Color.White.copy(alpha = 0.1f))
                    .clickable(enabled = answering == null) { answer(o.key) }.padding(vertical = 12.dp, horizontal = 6.dp),
                    horizontalArrangement = Arrangement.Center, verticalAlignment = Alignment.CenterVertically) {
                    if (answering == o.key) {
                        CircularProgressIndicator(Modifier.size(14.dp), color = if (primary) Brand.ink else Color.White, strokeWidth = 2.dp)
                        Spacer(Modifier.width(6.dp))
                    }
                    Text(o.label, color = if (primary) Brand.ink else Color.White, fontSize = 14.sp, fontWeight = FontWeight.SemiBold,
                        maxLines = 1, overflow = TextOverflow.Ellipsis)
                }
            }
        }
    }
}

@Composable
private fun AnsweredLine(p: TripPage, change: () -> Unit) {
    val label = p.statuses.firstOrNull { it.key == p.status }?.label.orEmpty()
    Row(Modifier.fillMaxWidth().glassCard(18.dp).padding(start = 14.dp, end = 4.dp, top = 4.dp, bottom = 4.dp), verticalAlignment = Alignment.CenterVertically) {
        Icon(when (p.status) { "in" -> Icons.Filled.CheckCircle; "maybe" -> Icons.AutoMirrored.Filled.Help; else -> Icons.Filled.Cancel }, null, Modifier.size(20.dp))
        Text("You said: $label", Modifier.weight(1f).padding(start = 8.dp), fontSize = 14.sp, fontWeight = FontWeight.SemiBold)
        TextButton(change) { Text("Change", color = Brand.label, fontWeight = FontWeight.SemiBold) }
    }
}

// The one thing to do next: get the crew in, or book a place for everyone. No name for you in the crew yet (and
// you made the trip or you're in): "Who's coming?" sits above the invite, saved before it's sent.
@Composable
private fun NextStep(p: TripPage, named: () -> Unit, stay: () -> Unit) {
    val context = LocalContext.current
    val clipboard = LocalClipboardManager.current
    val haptics = LocalHapticFeedback.current
    val scope = rememberCoroutineScope()
    var copied by remember { mutableStateOf(false) }
    var name by remember { mutableStateOf(Prefs.myName) }
    var saving by remember { mutableStateOf(false) }
    LaunchedEffect(copied) { if (copied) { delay(2000); copied = false } }
    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
        if (p.waiting.isNotEmpty() || p.going.size < 2) {
            val askName = p.askName && (p.creator || p.goingMe == true || p.status == "in")
            if (askName) WhosComing(name, { name = it }, Modifier.padding(bottom = 4.dp))
            PrimaryButton(if (p.waiting.isEmpty()) "Invite the crew" else "Get ${andList(p.waiting.take(2))} in", Icons.AutoMirrored.Filled.Message,
                busy = saving, enabled = !saving) {
                Analytics.capture("trip_share_tapped", mapOf("from" to "trip"))
                val url = p.shareUrl.ifEmpty { "https://snowway.app/trip/${p.token}" }
                val typed = name.trim()
                if (!askName || typed.isEmpty()) { Share.text(context, p.shareText, url, "trip_share_sent", "trip_page"); return@PrimaryButton }
                saving = true
                scope.launch {
                    val saved = saveTripName(p.token, typed)
                    saving = false
                    if (saved != null) Prefs.myName = typed
                    Share.text(context, saved?.shareText?.ifEmpty { null } ?: p.shareText, url, "trip_share_sent", "trip_page")
                    if (saved != null) named()
                }
            }
        } else {
            PrimaryButton("Book a place for ${p.adults}", Icons.Filled.Hotel, onClick = stay)
        }
        TextButton({
            clipboard.setText(AnnotatedString(p.shareUrl.ifEmpty { p.url }))
            copied = true
            haptics.performHapticFeedback(HapticFeedbackType.LongPress)
        }, Modifier.align(Alignment.CenterHorizontally)) {
            Icon(if (copied) Icons.Filled.Check else Icons.Filled.Link, null, Modifier.size(18.dp), tint = Brand.label)
            Text(if (copied) "Copied" else "Copy trip link", Modifier.padding(start = 6.dp), color = Brand.label, fontWeight = FontWeight.SemiBold)
        }
    }
}

// The trip checklist, like the Plan tab's: lodging and flights for the dates and group size on our stay page (Stay22
// turns those into paid links there), then the pages that price and pack the trip (gear links live on those pages).
@Composable
private fun PlanTheTrip(p: TripPage, open: (String) -> Unit) {
    data class Item(val icon: ImageVector, val title: String, val detail: String?, val path: String, val key: String)
    val rows = buildList {
        add(Item(Icons.Filled.Hotel, "Places to stay${if (p.resort.airport != null) " and flights" else ""}", p.dates, "", "stay"))
        p.liftTicketsPath?.let { add(Item(Icons.Filled.ConfirmationNumber, "Lift ticket prices", p.liftTicketLine, it, "lift_tickets")) }
        p.whereToStayPath?.let { add(Item(Icons.Filled.Map, "Best areas to stay", PlanRows.WHERE_TO_STAY, it, "where_to_stay")) }
        add(Item(Icons.Filled.Luggage, "Ski trip packing list", PlanRows.PACKING, "/guides/ski-trip-packing-list", "packing_list"))
        add(Item(Icons.Filled.AcUnit, "What to wear skiing", PlanRows.WEAR, "/guides/what-to-wear-skiing", "what_to_wear"))
        add(Item(Icons.Filled.Star, "Gear reviewers like", PlanRows.GEAR, p.gearPath ?: "/guides/best-heated-socks", "gear"))
    }
    Column(Modifier.fillMaxWidth().glassCard(22.dp).padding(horizontal = 16.dp, vertical = 12.dp)) {
        Text("PLAN THE TRIP", Modifier.padding(bottom = 4.dp), color = Brand.label, fontSize = 11.sp, fontWeight = FontWeight.Black)
        rows.forEachIndexed { i, r ->
            PlanRow(r.icon, r.title, r.detail, first = i == 0) {
                if (r.key == "stay") openStay(p, open) else {
                    Analytics.capture("plan_link_tapped", mapOf("resort" to p.resort.slug, "from" to "trip", "link" to r.key))
                    open(r.path)
                }
            }
            if (i in 1 until rows.size - 1) HorizontalDivider(color = Color.White.copy(alpha = 0.1f))
        }
    }
}

@Composable
private fun Links(p: TripPage, open: (String) -> Unit, cancelling: Boolean, askCancel: () -> Unit) {
    val context = LocalContext.current
    Column(Modifier.fillMaxWidth().padding(top = 4.dp), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(14.dp)) {
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            GlassAction("Add to calendar", Icons.Filled.EventAvailable, Modifier.weight(1f)) { addToCalendar(context, p) }
            GlassAction("Forecast", Icons.Filled.AcUnit, Modifier.weight(1f)) { open("/resorts/${p.resort.slug}") }
        }
        TextButton({ open("/crew/${p.crew.token}") }) {
            Icon(Icons.Filled.Groups, null, Modifier.size(18.dp), tint = Brand.label)
            Text("${p.crew.name} crew", Modifier.padding(start = 6.dp), color = Brand.label, fontWeight = FontWeight.SemiBold)
        }
        if (p.creator) TextButton(askCancel, enabled = !cancelling) {
            Text(if (cancelling) "Cancelling..." else "Cancel this trip", color = Brand.muted, fontSize = 13.sp, fontWeight = FontWeight.SemiBold)
        }
    }
}

@Composable
private fun GlassAction(title: String, icon: ImageVector, modifier: Modifier = Modifier, onClick: () -> Unit) {
    Row(modifier.clip(RoundedCornerShape(16.dp)).glassCard(16.dp).clickable(onClick = onClick).padding(vertical = 14.dp, horizontal = 10.dp),
        horizontalArrangement = Arrangement.Center, verticalAlignment = Alignment.CenterVertically) {
        Icon(icon, null, Modifier.size(18.dp))
        Spacer(Modifier.width(8.dp))
        Text(title, fontWeight = FontWeight.SemiBold, fontSize = 14.sp, maxLines = 1)
    }
}

// An all-day event for the trip dates in the phone's calendar app. No calendar app: the .ics file from snowway.app.
private fun addToCalendar(context: android.content.Context, p: TripPage) {
    Analytics.capture("trip_calendar_tapped", mapOf("resort" to p.resort.slug))
    val start = p.startsOn?.let { runCatching { LocalDate.parse(it) }.getOrNull() }
    val end = p.endsOn?.let { runCatching { LocalDate.parse(it) }.getOrNull() }
    if (start != null && end != null) {
        val url = p.url.ifEmpty { "https://snowway.app/trip/${p.token}" }
        val insert = Intent(Intent.ACTION_INSERT).setData(CalendarContract.Events.CONTENT_URI)
            .putExtra(CalendarContract.Events.TITLE, "${p.title.ifEmpty { "${p.resort.name} trip" }} (${p.crew.name})")
            .putExtra(CalendarContract.EXTRA_EVENT_ALL_DAY, true)
            .putExtra(CalendarContract.EXTRA_EVENT_BEGIN_TIME, start.atStartOfDay(ZoneOffset.UTC).toInstant().toEpochMilli())
            .putExtra(CalendarContract.EXTRA_EVENT_END_TIME, end.plusDays(1).atStartOfDay(ZoneOffset.UTC).toInstant().toEpochMilli())
            .putExtra(CalendarContract.Events.EVENT_LOCATION, p.resort.name)
            .putExtra(CalendarContract.Events.DESCRIPTION, "Snow, who's in and places to stay: $url")
        if (runCatching { context.startActivity(insert) }.isSuccess) return
    }
    if (p.calendarUrl.isNotEmpty()) Browser.open(context, p.calendarUrl)
}
