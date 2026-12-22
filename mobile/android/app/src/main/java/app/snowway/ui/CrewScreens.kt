package app.snowway.ui

import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import androidx.activity.compose.BackHandler
import androidx.compose.animation.animateContentSize
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material.icons.automirrored.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.compose.LocalLifecycleOwner
import androidx.lifecycle.repeatOnLifecycle
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import java.time.LocalDate
import java.time.format.DateTimeFormatter
import java.util.UUID

// The Crew tab and one crew, native: same screens as the iPhone app (CrewsView, CrewDetailView, NewCrewView).

object Crews {
    // "Start a crew" asked from elsewhere (a /crew/new link): the Crew tab opens the sheet when it shows.
    var pendingNew by mutableStateOf(false)

    // The crews this phone is in, as cards. null when in a crew but the list couldn't load (never "Start a crew"
    // just because the network failed).
    suspend fun load(): List<CrewSummary>? {
        val tokens = Server.crewTokens()
        if (tokens.isEmpty()) return emptyList()
        val r = Server.get("/api/app/crews", listOf("tokens" to tokens.joinToString(",")), saveAs = "crews")
        return if (r.ok) runCatching { Api.json.decodeFromString(CrewList.serializer(), r.body).crews }.getOrNull() else null
    }
    fun saved(): List<CrewSummary>? = Server.saved("crews")?.let { runCatching { Api.json.decodeFromString(CrewList.serializer(), it).crews }.getOrNull() }
        ?.filter { it.token in Server.crewTokens() }

    suspend fun page(token: String): CrewPage? {
        val r = Server.get("/crew/$token", saveAs = "crew-$token")
        return if (r.ok) runCatching { Api.json.decodeFromString(CrewPage.serializer(), r.body) }.getOrNull() else null
    }
    fun savedPage(token: String) = Server.saved("crew-$token")?.let { runCatching { Api.json.decodeFromString(CrewPage.serializer(), it) }.getOrNull() }

    // A one-time claim link: the server sets this phone's crew cookie (as on the website).
    suspend fun claim(path: String) { Server.get(path) }
}

private fun moodOf(week: Int, three: Int, today: Double) = when {
    week >= 12 -> Mood.Storm
    three > 0 || today > 0 -> Mood.Snowing
    week > 0 -> Mood.Cloudy
    else -> Mood.Bluebird
}

private fun shareInvite(context: Context, line: String, url: String, from: String) {
    Analytics.capture("crew_share_tapped", mapOf("from" to from))
    Share.text(context, line, url, "crew_invite_sent", from)
}

@Composable
private fun WhiteButton(text: String, icon: ImageVector?, modifier: Modifier = Modifier, enabled: Boolean = true, busy: Boolean = false, onClick: () -> Unit) {
    Button(onClick, modifier.fillMaxWidth().height(52.dp), enabled = enabled && !busy, shape = RoundedCornerShape(16.dp),
        colors = ButtonDefaults.buttonColors(containerColor = Color.White, contentColor = Brand.ink, disabledContainerColor = Color.White.copy(alpha = 0.4f), disabledContentColor = Brand.ink)) {
        if (busy) CircularProgressIndicator(Modifier.size(18.dp), color = Brand.ink, strokeWidth = 2.dp)
        else icon?.let { Icon(it, null, Modifier.size(20.dp)) }
        Text(text, Modifier.padding(start = 8.dp), fontSize = 17.sp, fontWeight = FontWeight.Bold)
    }
}

@Composable
private fun GlassButton(text: String, icon: ImageVector?, modifier: Modifier = Modifier, onClick: () -> Unit) {
    OutlinedButton(onClick, modifier.fillMaxWidth().height(46.dp), shape = RoundedCornerShape(14.dp),
        border = androidx.compose.foundation.BorderStroke(1.dp, Color.White.copy(alpha = 0.18f)),
        colors = ButtonDefaults.outlinedButtonColors(containerColor = Color.White.copy(alpha = 0.08f), contentColor = Color.White)) {
        icon?.let { Icon(it, null, Modifier.size(18.dp)) }
        Text(text, Modifier.padding(start = 8.dp), fontSize = 15.sp, fontWeight = FontWeight.SemiBold)
    }
}

@Composable
private fun BigInches(inches: Int, label: String, size: Int = 54) {
    Column(horizontalAlignment = Alignment.End) {
        Text("$inches″", fontSize = size.sp, fontWeight = FontWeight.Black, lineHeight = size.sp,
            style = LocalTextStyle.current.copy(brush = Brush.verticalGradient(listOf(Color.White, Brand.ice, Brand.snow))))
        Text(label, color = Brand.label, fontSize = 11.sp, fontWeight = FontWeight.SemiBold)
    }
}

// MARK: The Crew tab

@Composable
fun CrewsScreen(open: (String) -> Unit) {
    val context = LocalContext.current
    var crews by remember { mutableStateOf(Crews.saved()) }
    var loaded by remember { mutableStateOf(crews != null) }
    var failed by remember { mutableStateOf(false) }
    var creating by remember { mutableStateOf(Crews.pendingNew) }
    var pasteMiss by remember { mutableStateOf(false) }
    val scope = rememberCoroutineScope()
    val lifecycle = LocalLifecycleOwner.current.lifecycle

    suspend fun reload() {
        val fresh = Crews.load()
        if (fresh != null) { crews = fresh; failed = false } else if (crews.isNullOrEmpty()) failed = true
        loaded = true
    }
    // Every time the tab shows (a crew joined on a web page, or left, changes the list).
    LaunchedEffect(Unit) { lifecycle.repeatOnLifecycle(Lifecycle.State.RESUMED) { reload() } }
    LaunchedEffect(Crews.pendingNew) { if (Crews.pendingNew) { Crews.pendingNew = false; creating = true } }

    Column(Modifier.fillMaxSize().background(Brand.ink).verticalScroll(rememberScrollState()).padding(horizontal = 16.dp)) {
        Row(Modifier.padding(top = 12.dp, bottom = 16.dp), verticalAlignment = Alignment.CenterVertically) {
            Text("Crew", Modifier.weight(1f), fontSize = 34.sp, fontWeight = FontWeight.Black)
            if (!crews.isNullOrEmpty()) IconButton({ creating = true }, Modifier.size(40.dp).background(Color.White.copy(alpha = 0.1f), CircleShape)) {
                Icon(Icons.Default.Add, "Start a crew", tint = Color.White)
            }
        }
        val list = crews
        when {
            !loaded -> { LoadingBlock(); Spacer(Modifier.height(16.dp)); LoadingBlock() }
            list.isNullOrEmpty() && failed -> Column(Modifier.fillMaxWidth().padding(top = 40.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                Icon(Icons.Default.WifiOff, null, Modifier.size(40.dp), tint = Brand.muted)
                Text("Waiting for a connection to load your crews.", Modifier.padding(top = 12.dp), color = Brand.label, textAlign = TextAlign.Center)
                TextButton({ scope.launch { reload() } }) { Text("Try again", color = Brand.snow) }
            }
            list.isNullOrEmpty() -> Column(Modifier.fillMaxWidth().padding(top = 40.dp), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(16.dp)) {
                Icon(Icons.Default.Groups, null, Modifier.size(60.dp), tint = Brand.snow)
                Text("Ski trip with friends?", fontSize = 28.sp, fontWeight = FontWeight.Black, textAlign = TextAlign.Center)
                Text("One link for the group chat: where you're going, the snow for your dates, who's in, and a leaderboard on the mountain.",
                    color = Brand.muted, fontSize = 16.sp, textAlign = TextAlign.Center)
                WhiteButton("Start a crew", Icons.Default.Add) { creating = true }
                // Got an invite: paste the copied link and the crew opens.
                Text("Got a crew invite?", Modifier.padding(top = 8.dp), color = Brand.muted, fontSize = 14.sp)
                GlassButton("Paste the invite link", Icons.Default.ContentPaste, Modifier.widthIn(max = 280.dp)) {
                    val text = (context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager).primaryClip?.getItemAt(0)?.coerceToText(context)?.toString().orEmpty()
                    val path = invitePath(text)
                    if (path != null) { pasteMiss = false; Analytics.capture("invite_pasted", mapOf("from" to "crew_tab")); open(path) } else pasteMiss = true
                }
                if (pasteMiss) Text("No invite link copied. Tap the link in your texts instead.", color = Brand.amber, fontSize = 13.sp, textAlign = TextAlign.Center)
            }
            else -> Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
                for (c in list) CrewCard(c, open)
                TextButton({ creating = true }, Modifier.align(Alignment.CenterHorizontally)) {
                    Icon(Icons.Default.AddCircle, null, tint = Color.White); Text("Start another crew", Modifier.padding(start = 8.dp), color = Color.White, fontSize = 17.sp, fontWeight = FontWeight.Bold)
                }
            }
        }
        Spacer(Modifier.height(40.dp))
    }

    if (creating) NewCrewSheet(close = { token ->
        creating = false
        if (token != null) scope.launch { delay(800); reload() }
    }, open = open)
}

@Composable
private fun CrewCard(crew: CrewSummary, open: (String) -> Unit) {
    val context = LocalContext.current
    val pick = crew.pick
    val bigWeek = (pick?.next7DaysIn ?: 0) >= 12
    val mood = pick?.let { moodOf(it.next7DaysIn, it.next3DaysIn, it.dailyIn?.firstOrNull() ?: 0.0) } ?: Mood.Cloudy
    Column(Modifier.fillMaxWidth().clip(RoundedCornerShape(26.dp))
        .background(Brush.verticalGradient(listOf(mood.top, mood.top.copy(alpha = 0.55f), Brand.card)))
        .border(1.dp, Color.White.copy(alpha = 0.14f), RoundedCornerShape(26.dp)).padding(18.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp)) {
        Column(Modifier.fillMaxWidth().clickable { open("/crew/${crew.token}") }, verticalArrangement = Arrangement.spacedBy(14.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(crew.name, Modifier.weight(1f), fontSize = 22.sp, fontWeight = FontWeight.Bold)
                Faces(crew.members.map { it.name })
                Icon(Icons.Default.ChevronRight, null, tint = Brand.label)
            }
            if (pick != null) {
                Row(verticalAlignment = Alignment.Bottom) {
                    Column(Modifier.weight(1f)) {
                        val label = if (crew.home != null) "our mountain" else "this week's pick"
                        Text((if (bigWeek) "Storm on $label" else label.replaceFirstChar { it.uppercase() }).uppercase(), color = Brand.label, fontSize = 11.sp, fontWeight = FontWeight.Bold, letterSpacing = 0.5.sp)
                        Text(pick.name, fontSize = 20.sp, fontWeight = FontWeight.Bold)
                        Text(pick.region, color = Brand.label, fontSize = 14.sp)
                    }
                    BigInches(pick.next7DaysIn, "next 7 days")
                }
                pick.dailyIn?.let { SnowBars(it, Modifier.fillMaxWidth(), height = 34.dp, barWidth = 9.dp) }
            }
        }
        crew.nextTrip?.let { t ->
            Row(Modifier.fillMaxWidth().clip(RoundedCornerShape(14.dp)).background(Color.White.copy(alpha = 0.08f)).clickable { open("/trip/${t.token}") }.padding(10.dp),
                verticalAlignment = Alignment.CenterVertically) {
                Box(Modifier.size(30.dp).background(Color.White, CircleShape), contentAlignment = Alignment.Center) { Icon(Icons.Default.DownhillSkiing, null, Modifier.size(18.dp), tint = Brand.ink) }
                Column(Modifier.weight(1f).padding(horizontal = 10.dp)) {
                    Text("${t.resort}, ${t.dates}", fontSize = 14.sp, fontWeight = FontWeight.SemiBold, maxLines = 1, overflow = TextOverflow.Ellipsis)
                    Text("${t.countdown} · ${t.going} in", color = Brand.label, fontSize = 12.sp)
                }
                Icon(Icons.Default.ChevronRight, null, tint = Brand.label)
            }
        }
        WhiteButton(if (crew.members.size < 2) "Invite your crew" else "Share to group chat", Icons.AutoMirrored.Filled.Message) {
            shareInvite(context, crew.inviteLine(), crew.url, "crew_card")
        }
    }
}

// Everyone in the crew, as overlapping initials.
@Composable
private fun Faces(names: List<String>, size: Int = 28, me: Int = -1) {
    Row(horizontalArrangement = Arrangement.spacedBy((-8).dp)) {
        names.take(5).forEachIndexed { i, n ->
            Box(Modifier.size(size.dp).background(if (i == me) Color.White else Brand.ice, CircleShape).border(2.dp, Brand.ink.copy(alpha = 0.9f), CircleShape),
                contentAlignment = Alignment.Center) {
                Text(n.take(1).uppercase(), color = Brand.ink, fontSize = (size * 0.45).sp, fontWeight = FontWeight.Black)
            }
        }
        if (names.size > 5) Box(Modifier.size(size.dp).background(Color.White.copy(alpha = 0.2f), CircleShape), contentAlignment = Alignment.Center) {
            Text("+${names.size - 5}", fontSize = 10.sp, fontWeight = FontWeight.Black)
        }
    }
}

// MARK: Start a crew

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun NewCrewSheet(close: (String?) -> Unit, open: (String) -> Unit) {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    var crewName by remember { mutableStateOf("") }
    var myName by remember { mutableStateOf(Prefs.myName) }
    var pass by remember { mutableStateOf(Prefs.pass ?: "none") }
    var home by remember { mutableStateOf<PowderRow?>(null) }
    var query by remember { mutableStateOf("") }
    var results by remember { mutableStateOf<List<PowderRow>>(emptyList()) }
    var hasDates by remember { mutableStateOf(false) }
    var startsOn by remember { mutableStateOf(LocalDate.now().plusDays(14)) }
    var endsOn by remember { mutableStateOf(LocalDate.now().plusDays(17)) }
    var picking by remember { mutableStateOf<String?>(null) } // "from" or "to"
    var working by remember { mutableStateOf(false) }
    var problem by remember { mutableStateOf<String?>(null) }
    var made by remember { mutableStateOf<CrewMade?>(null) }
    val tapKey = remember { UUID.randomUUID().toString() } // one per sheet: a double tap gets back the crew it made
    val focus = androidx.compose.ui.platform.LocalFocusManager.current
    LaunchedEffect(Unit) { Analytics.screen("new_crew") }
    LaunchedEffect(query) {
        if (query.trim().length < 2) { results = emptyList(); return@LaunchedEffect }
        delay(250); results = runCatching { Api.search(query.trim()) }.getOrDefault(emptyList())
    }

    fun create() {
        if (working) return
        working = true; problem = null
        scope.launch {
            val fields = mutableListOf("name" to crewName.trim(), "member_name" to myName.trim(), "pass" to pass, "idem" to tapKey)
            home?.let { fields += "resort_slug" to it.slug }
            if (home != null && hasDates) { fields += "starts_on" to startsOn.toString(); fields += "ends_on" to endsOn.toString() }
            val r = Server.post("/crew", fields)
            working = false
            val m = if (r.ok) runCatching { Api.json.decodeFromString(CrewMade.serializer(), r.body) }.getOrNull() else null
            if (m == null) { problem = r.error ?: "That didn't go through. Check your connection and try again."; return@launch }
            Prefs.myName = myName
            if (m.claimPath.isNotEmpty()) Crews.claim(m.claimPath) // remembered on this phone, as on the website
            Analytics.capture("crew_created", mapOf("from" to "native", "pass" to pass, "home" to (home?.slug ?: ""), "trip" to (home != null && hasDates)))
            // Alerts already on: this crew's storm alerts are on too (switch them off on the Alerts screen).
            if (Push.allowed(context) && Push.token != null) Push.enable(null, m.token)
            made = m
        }
    }

    ModalBottomSheet({ close(made?.token) }, sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true), containerColor = Brand.ink) {
        val m = made
        Column(Modifier.fillMaxWidth().verticalScroll(rememberScrollState()).padding(horizontal = 18.dp).padding(bottom = 30.dp), verticalArrangement = Arrangement.spacedBy(20.dp)) {
            if (m != null) {
                Column(Modifier.fillMaxWidth().padding(top = 20.dp), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(16.dp)) {
                    Icon(Icons.Default.Groups, null, Modifier.size(50.dp), tint = Color.White)
                    Text("${m.name} is ready", fontSize = 30.sp, fontWeight = FontWeight.Black, textAlign = TextAlign.Center)
                    Text("Send the link to your group chat. Friends tap it to join and say if they're in. No app or account needed.",
                        color = Brand.label, fontSize = 18.sp, textAlign = TextAlign.Center)
                    WhiteButton("Share to group chat", Icons.AutoMirrored.Filled.Message) { shareInvite(context, m.inviteText.replace(m.url, "").trim(), m.url, "new_crew") }
                    TextButton({ close(m.token); open("/crew/${m.token}") }) { Text("Open the crew page", color = Color.White, fontWeight = FontWeight.SemiBold) }
                }
                return@Column
            }
            Text("Start a crew", fontSize = 28.sp, fontWeight = FontWeight.Black)
            Text("One link for the group chat: where you're going, the snow for your dates, who's in, and a leaderboard on the mountain.", color = Brand.label, fontSize = 15.sp)
            Labeled("Crew name") { Field(crewName, { crewName = it.take(40) }, "Dawn Patrol") }
            Labeled("Your first name") { Field(myName, { myName = it.take(30) }, "Sam") }
            Labeled("Where are you headed? (optional)") {
                val h = home
                if (h != null) Row(Modifier.fillMaxWidth().glassCard(16.dp).padding(14.dp), verticalAlignment = Alignment.CenterVertically) {
                    Column(Modifier.weight(1f)) { Text(h.name, fontWeight = FontWeight.SemiBold); Text(h.region, color = Brand.label, fontSize = 13.sp) }
                    TextButton({ home = null; query = "" }) { Text("Change", color = Color.White) }
                } else {
                    Field(query, { query = it }, "Search resorts")
                    for (r in results.take(5)) Row(Modifier.fillMaxWidth().clickable { home = r; query = ""; focus.clearFocus() }.padding(horizontal = 16.dp, vertical = 10.dp)) {
                        Text(r.name, Modifier.weight(1f)); Text(r.region, color = Brand.label, fontSize = 13.sp)
                    }
                }
            }
            if (home != null) Column(Modifier.fillMaxWidth().glassCard(16.dp).padding(14.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text("We know our dates", Modifier.weight(1f), fontWeight = FontWeight.SemiBold)
                    Switch(hasDates, { hasDates = it }, colors = SwitchDefaults.colors(checkedTrackColor = Brand.snow, checkedThumbColor = Color.White))
                }
                if (hasDates) {
                    DateRow("From", startsOn) { picking = "from" }
                    DateRow("To", endsOn) { picking = "to" }
                } else Text("Without dates, it's your crew's home mountain. You can plan a trip later.", color = Brand.label, fontSize = 13.sp)
            }
            Labeled("Your pass (if you have one)") {
                @OptIn(ExperimentalLayoutApi::class)
                FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    for ((key, label) in listOf("epic" to "Epic", "ikon" to "Ikon", "indy" to "Indy", "mountain_collective" to "Mountain Collective", "none" to "No pass")) {
                        val on = pass == key
                        Text(label, Modifier.clip(CircleShape).background(if (on) Color.White else Color.White.copy(alpha = 0.08f))
                            .border(1.dp, if (on) Color.Transparent else Color.White.copy(alpha = 0.12f), CircleShape)
                            .clickable { pass = key }.padding(horizontal = 14.dp, vertical = 8.dp),
                            color = if (on) Brand.ink else Color.White, fontSize = 15.sp, fontWeight = FontWeight.SemiBold)
                    }
                }
            }
            problem?.let { Text(it, color = Brand.amber, fontSize = 13.sp, fontWeight = FontWeight.SemiBold) }
            WhiteButton("Create crew", null, enabled = crewName.isNotBlank() && myName.isNotBlank(), busy = working) { focus.clearFocus(); create() }
        }
    }

    picking?.let { which ->
        DatePick(if (which == "from") startsOn else endsOn, min = if (which == "from") LocalDate.now() else startsOn,
            max = if (which == "from") null else startsOn.plusDays(13), close = { picking = null }) { d ->
            if (which == "from") {
                startsOn = d
                if (endsOn < d) endsOn = d.plusDays(3)
                if (endsOn > d.plusDays(13)) endsOn = d.plusDays(13)
            } else endsOn = d
            picking = null
        }
    }
}

@Composable
private fun DateRow(label: String, date: LocalDate, onClick: () -> Unit) {
    Row(Modifier.fillMaxWidth().clip(RoundedCornerShape(12.dp)).clickable(onClick = onClick).padding(vertical = 6.dp), verticalAlignment = Alignment.CenterVertically) {
        Text(label, Modifier.weight(1f), color = Brand.label)
        Text(date.format(DateTimeFormatter.ofPattern("EEE, MMM d")), Modifier.background(Color.White.copy(alpha = 0.1f), RoundedCornerShape(8.dp)).padding(horizontal = 12.dp, vertical = 6.dp), fontWeight = FontWeight.SemiBold)
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun DatePick(initial: LocalDate, min: LocalDate?, max: LocalDate?, close: () -> Unit, picked: (LocalDate) -> Unit) {
    val utc = java.time.ZoneOffset.UTC
    val state = rememberDatePickerState(initialSelectedDateMillis = initial.atStartOfDay(utc).toInstant().toEpochMilli(),
        selectableDates = object : SelectableDates {
            override fun isSelectableDate(utcTimeMillis: Long): Boolean {
                val d = java.time.Instant.ofEpochMilli(utcTimeMillis).atZone(utc).toLocalDate()
                return (min == null || !d.isBefore(min)) && (max == null || !d.isAfter(max))
            }
        })
    DatePickerDialog(close, confirmButton = {
        TextButton({ state.selectedDateMillis?.let { picked(java.time.Instant.ofEpochMilli(it).atZone(utc).toLocalDate()) } ?: close() }) { Text("OK", color = Brand.snow) }
    }, dismissButton = { TextButton(close) { Text("Cancel", color = Color.White) } }) { DatePicker(state) }
}

@Composable
private fun Labeled(title: String, content: @Composable ColumnScope.() -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Text(title.uppercase(), color = Brand.label, fontSize = 12.sp, fontWeight = FontWeight.Bold)
        content()
    }
}

@Composable
private fun Field(value: String, change: (String) -> Unit, hint: String, email: Boolean = false) {
    OutlinedTextField(value, change, Modifier.fillMaxWidth(), placeholder = { Text(hint, color = Brand.muted) }, singleLine = true,
        shape = RoundedCornerShape(14.dp),
        keyboardOptions = KeyboardOptions(capitalization = if (email) KeyboardCapitalization.None else KeyboardCapitalization.Words,
            keyboardType = if (email) KeyboardType.Email else KeyboardType.Text, imeAction = ImeAction.Done),
        colors = OutlinedTextFieldDefaults.colors(focusedContainerColor = Color.White.copy(alpha = 0.08f), unfocusedContainerColor = Color.White.copy(alpha = 0.08f),
            focusedBorderColor = Color.White.copy(alpha = 0.3f), unfocusedBorderColor = Color.White.copy(alpha = 0.14f), cursorColor = Brand.snow))
}

// MARK: One crew

@Composable
fun CrewScreen(token: String, back: () -> Unit, open: (String) -> Unit) {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    var page by remember { mutableStateOf(Crews.savedPage(token)) }
    var failed by remember { mutableStateOf(false) }
    var changing by remember { mutableStateOf(false) }
    var answering by remember { mutableStateOf<String?>(null) }
    var settings by remember { mutableStateOf(false) }
    var copied by remember { mutableStateOf(false) }
    val lifecycle = LocalLifecycleOwner.current.lifecycle
    BackHandler(onBack = back)

    suspend fun load() {
        val p = Crews.page(token)
        if (p != null) { page = p; failed = false } else if (page == null) failed = true
    }
    LaunchedEffect(token) { Analytics.screen("crew_page") }
    // Again on every return (joined on the web page, answered on a trip).
    LaunchedEffect(token) { lifecycle.repeatOnLifecycle(Lifecycle.State.RESUMED) { load() } }

    // The one-tap weekend trip: made the same way as the Plan tab's "Start this trip", then the same share sheet.
    var starting by remember { mutableStateOf(false) }
    var startProblem by remember { mutableStateOf<String?>(null) }
    var made by remember { mutableStateOf<PlanTripMade?>(null) }
    val startKeys = remember { mutableMapOf<String, String>() } // one per offer: a double tap gets back the trip it made
    fun startTrip(o: CrewPage.StartTrip) {
        if (starting) return
        starting = true; startProblem = null
        val key = startKeys.getOrPut("${o.resort.slug}|${o.startsOn}|${o.endsOn}") { UUID.randomUUID().toString() }
        scope.launch {
            val r = Server.post("/plan", listOf("resort" to o.resort.slug, "starts_on" to o.startsOn, "ends_on" to o.endsOn, "idem" to key, "crew" to token))
            val m = if (r.ok) runCatching { Api.json.decodeFromString(PlanTripMade.serializer(), r.body) }.getOrNull() else null
            starting = false
            if (m == null) { startProblem = r.error ?: "That didn't go through. Check your connection and try again."; return@launch }
            Analytics.capture("crew_start_trip", mapOf("resort" to o.resort.slug, "crew_size" to (page?.members?.size ?: 0), "everyone" to o.everyone))
            made = m
            PlanRequests.tripsChanged++
            load()
        }
    }

    fun answer(key: String) {
        val lead = page?.lead ?: return
        answering = key
        scope.launch {
            val r = Server.post("/crew/$token/rsvp", listOf("resort_id" to "${lead.id}", "rsvp" to key))
            if (r.ok) { Analytics.capture("crew_rsvp", mapOf("answer" to key, "from" to "native")); load() }
            answering = null; changing = false
        }
    }

    val p = page
    val mood = p?.lead?.let { moodOf(it.next7DaysIn, it.next3DaysIn, it.dailyIn?.firstOrNull() ?: 0.0) } ?: Mood.Cloudy
    Box(Modifier.fillMaxSize().background(Brand.ink)) {
        Box(Modifier.fillMaxWidth().height(480.dp).background(Brush.verticalGradient(listOf(mood.top, mood.top.copy(alpha = 0.5f), Brand.ink))))
        Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(horizontal = 16.dp).animateContentSize(), verticalArrangement = Arrangement.spacedBy(20.dp)) {
            IconButton(back, Modifier.padding(top = 4.dp).offset(x = (-8).dp)) { Icon(Icons.AutoMirrored.Filled.ArrowBack, "Back", tint = Color.White) }
            when {
                p != null -> {
                    Header(p)
                    if (p.meId == null) JoinCard(p) { open("/crew/$token?from=app") }
                    // A crew of one: the invite first. Then the one-tap weekend trip (members only), then the rest.
                    val invite: @Composable () -> Unit = {
                        Column(Modifier.fillMaxWidth().glassCard(22.dp).padding(18.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                            Text(if (p.members.size < 2) "Get your crew in" else "Invite more friends", fontSize = 20.sp, fontWeight = FontWeight.Bold)
                            Text("Anyone with the link can join. No app or account needed; each friend adds their pass.", color = Brand.label, fontSize = 15.sp)
                            WhiteButton("Share to group chat", Icons.AutoMirrored.Filled.Message) { shareInvite(context, p.inviteLine(), p.url, "crew_page") }
                            GlassButton(if (copied) "Copied" else "Copy link", if (copied) Icons.Default.Check else Icons.Default.Link) {
                                (context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager).setPrimaryClip(ClipData.newPlainText("Crew link", p.url))
                                copied = true; scope.launch { delay(2000); copied = false }
                            }
                        }
                    }
                    if (p.isSolo) invite()
                    val offer = p.startable?.takeIf { p.meId != null }
                    if (offer != null) StartTripCard(p, offer, starting, startProblem, open) { startTrip(offer) }
                    Top(p, open, answering, changing, { changing = true }, ::answer, planButton = offer == null)
                    SeasonBoard(p)
                    if (!p.isSolo) invite()
                    Chasing(p, open, answering, changing, { changing = true }, ::answer)
                    TextButton({ settings = true }, Modifier.fillMaxWidth()) {
                        Icon(Icons.Default.Settings, null, tint = Brand.label)
                        Text(if (p.creator) "Crew settings: name, home mountain, emails" else "Crew settings: emails, leave", Modifier.padding(start = 6.dp), color = Brand.label, fontSize = 14.sp, fontWeight = FontWeight.SemiBold)
                    }
                    Spacer(Modifier.height(30.dp))
                }
                failed -> Column(Modifier.fillMaxWidth().padding(top = 40.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                    Icon(Icons.Default.WifiOff, null, Modifier.size(40.dp), tint = Brand.muted)
                    Text("Waiting for a connection to load your crew.", Modifier.padding(top = 12.dp), color = Brand.label)
                    TextButton({ scope.launch { load() } }) { Text("Try again", color = Brand.snow) }
                }
                else -> { LoadingBlock(); LoadingBlock() }
            }
        }
    }
    made?.let { m -> TripReadySheet(m, close = { made = null }) { made = null; open("/trip/${m.token}") } }
    if (settings && p != null) CrewSettingsSheet(p, close = { settings = false }, changed = { scope.launch { load() } }, left = { settings = false; back() })
}

// Name and who's in, centered.
@Composable
private fun Header(p: CrewPage) {
    Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(10.dp)) {
        Text("SKI CREW", color = Brand.label, fontSize = 12.sp, fontWeight = FontWeight.Black, letterSpacing = 2.sp)
        Text(p.name, fontSize = 32.sp, fontWeight = FontWeight.Black, textAlign = TextAlign.Center, lineHeight = 36.sp)
        if (p.members.size <= 3) Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
            for (m in p.members) Row(Modifier.background(Color.White.copy(alpha = if (m.me) 0.16f else 0.08f), CircleShape).padding(horizontal = 12.dp, vertical = 6.dp)) {
                Text(m.name, fontSize = 14.sp, fontWeight = FontWeight.SemiBold)
                Text(" ${m.pass}${if (m.me) " (you)" else ""}", color = Brand.label, fontSize = 14.sp)
            }
        } else {
            val shown = p.members.sortedByDescending { it.me }
            Faces(shown.map { it.name }, size = 40, me = if (shown.firstOrNull()?.me == true) 0 else -1)
            Text(passLine(p.members.map { it.pass }), color = Brand.label, fontSize = 14.sp, fontWeight = FontWeight.SemiBold)
        }
    }
}

// Opened from a link but not in the crew yet: joining (your name and pass) happens on the crew's page.
@Composable
private fun JoinCard(p: CrewPage, join: () -> Unit) {
    Column(Modifier.fillMaxWidth().glassCard(22.dp).padding(18.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Text("Join ${p.name}", fontSize = 20.sp, fontWeight = FontWeight.Bold)
        Text("Add your first name and pass. Then you can say if you're in and see where you can all ski.", color = Brand.label, fontSize = 15.sp)
        WhiteButton("Join the crew", Icons.Default.GroupAdd) { Analytics.capture("crew_join_tapped", mapOf("from" to "native")); join() }
    }
}

// The top: the crew's trip when it has one; a home crew keeps its mountain up top; anyone else gets the plan card.
// planButton is false when the one-tap weekend trip card is showing: it has its own "Other dates or places".
@Composable
private fun Top(p: CrewPage, open: (String) -> Unit, answering: String?, changing: Boolean, change: () -> Unit, answer: (String) -> Unit, planButton: Boolean = true) {
    val t = p.nextTrip
    when {
        t != null -> TripCard(p, t, open)
        p.home && p.lead != null -> { WeeklyPick(p, p.lead, open, answering, changing, change, answer); if (planButton) PlanCard(p, primary = false, open) }
        planButton -> PlanCard(p, primary = true, open)
    }
}

// No trip coming up: this weekend at the crew's best mountain, one tap to make it a trip.
@Composable
private fun StartTripCard(p: CrewPage, o: CrewPage.StartTrip, starting: Boolean, problem: String?, open: (String) -> Unit, start: () -> Unit) {
    val inches = o.forecastInches ?: 0
    Column(Modifier.fillMaxWidth().glassCard(24.dp).padding(18.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
        if (o.label.isNotEmpty()) Text(o.label.uppercase(), color = Brand.snow, fontSize = 12.sp, fontWeight = FontWeight.Black, letterSpacing = 1.5.sp)
        Text(o.resort.name + if (inches > 0) ": $inches″ forecast" else "", fontSize = 24.sp, fontWeight = FontWeight.Black, lineHeight = 28.sp)
        if (o.everyone) Text("On everyone's pass.", color = Brand.label, fontSize = 15.sp)
        Text("Make it a trip and you get:", color = Brand.label, fontSize = 15.sp)
        Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
            val rooms = if (o.roomsFor > 0) "Rooms for ${o.roomsFor}" else "Rooms for the crew"
            for (line in listOf("Who's in, with one tap each", "Snow alerts for your dates", "$rooms, and flights from each person's airport")) {
                Row(verticalAlignment = Alignment.Top) {
                    Icon(Icons.Default.Check, null, Modifier.padding(top = 2.dp).size(16.dp), tint = Brand.snow)
                    Text(line, Modifier.padding(start = 8.dp), fontSize = 14.sp, fontWeight = FontWeight.SemiBold)
                }
            }
        }
        problem?.let { Text(it, color = Brand.amber, fontSize = 13.sp, fontWeight = FontWeight.SemiBold) }
        WhiteButton("Start a ${o.resort.name} trip", Icons.AutoMirrored.Filled.Send, Modifier.padding(top = 4.dp), busy = starting, onClick = start)
        TextButton({
            Analytics.capture("crew_plan_tapped", mapOf("crew_size" to p.members.size, "primary" to false, "from" to "start_trip_card"))
            open("/plan?crew=${p.token}")
        }, Modifier.align(Alignment.CenterHorizontally)) { Text("Other dates or places", color = Brand.label, fontWeight = FontWeight.SemiBold) }
    }
}

@Composable
private fun Chasing(p: CrewPage, open: (String) -> Unit, answering: String?, changing: Boolean, change: () -> Unit, answer: (String) -> Unit) {
    val pickUpTop = p.nextTrip == null && p.home
    if (p.lead != null && !pickUpTop) Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Text("Chasing snow this week?", fontSize = 20.sp, fontWeight = FontWeight.Bold)
        WeeklyPick(p, p.lead, open, answering, changing, change, answer)
    }
    if (p.nextTrip != null && p.home) PlanCard(p, primary = false, open)
    if (p.ranking.isNotEmpty()) Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Text(p.rankingTitle, fontSize = 20.sp, fontWeight = FontWeight.Bold)
        Column(Modifier.fillMaxWidth().glassCard(22.dp)) {
            p.ranking.forEachIndexed { i, r ->
                Row(Modifier.fillMaxWidth().clickable { open("/resorts/${r.slug}") }.padding(horizontal = 16.dp, vertical = 12.dp), verticalAlignment = Alignment.CenterVertically) {
                    Text("${i + 1}", Modifier.width(24.dp), color = Brand.muted, fontSize = 15.sp, fontWeight = FontWeight.Bold)
                    Column(Modifier.weight(1f).padding(start = 8.dp)) {
                        Text(r.name, fontSize = 16.sp, fontWeight = FontWeight.SemiBold, maxLines = 1, overflow = TextOverflow.Ellipsis)
                        Text(r.region, color = Brand.muted, fontSize = 13.sp, maxLines = 1)
                    }
                    Text("${r.next7DaysIn}″", color = if (r.next7DaysIn > 0) Brand.snow else Brand.muted, fontSize = 22.sp, fontWeight = FontWeight.Black)
                }
                if (i < p.ranking.size - 1) Box(Modifier.padding(start = 52.dp).fillMaxWidth().height(1.dp).background(Color.White.copy(alpha = 0.1f)))
            }
        }
    }
}

// The lead resort and "Who's in" for it: big until you answer, then one line.
@Composable
private fun WeeklyPick(p: CrewPage, lead: CrewPage.Resort, open: (String) -> Unit, answering: String?, changing: Boolean, change: () -> Unit, answer: (String) -> Unit) {
    val asking = p.meId != null && (p.myRsvp == null || changing)
    if (asking) Column(Modifier.fillMaxWidth().glassCard(22.dp).padding(18.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Text("Who's in for ${lead.name}?", fontSize = 20.sp, fontWeight = FontWeight.Bold)
        Text("${lead.next7DaysIn}″ of snow in the next 7 days. Answers reset after a week.", color = Brand.label, fontSize = 15.sp)
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            for (o in p.rsvpOptions) {
                val white = p.myRsvp == o.key || o.key == "in"
                Box(Modifier.weight(1f).clip(CircleShape).background(if (white) Color.White else Color.White.copy(alpha = 0.1f))
                    .clickable(enabled = answering == null) { answer(o.key) }.padding(vertical = 11.dp), contentAlignment = Alignment.Center) {
                    if (answering == o.key) CircularProgressIndicator(Modifier.size(16.dp), color = if (white) Brand.ink else Color.White, strokeWidth = 2.dp)
                    else Text(o.label, color = if (white) Brand.ink else Color.White, fontSize = 14.sp, fontWeight = FontWeight.SemiBold, maxLines = 1)
                }
            }
        }
        Answers(p)
    }
    Column(Modifier.fillMaxWidth().glassCard(26.dp).clickable { open("/resorts/${lead.slug}") }.padding(20.dp), verticalArrangement = Arrangement.spacedBy(14.dp)) {
        Row { Text(if (p.home) "OUR MOUNTAIN" else "THIS WEEK'S PICK", Modifier.weight(1f), color = Brand.label, fontSize = 12.sp, fontWeight = FontWeight.Black, letterSpacing = 1.5.sp); Icon(Icons.Default.ChevronRight, null, tint = Brand.label) }
        Row(verticalAlignment = Alignment.Bottom) {
            Column(Modifier.weight(1f)) {
                Text(lead.name, fontSize = 28.sp, fontWeight = FontWeight.Bold, maxLines = 2, lineHeight = 32.sp)
                Text(lead.region, color = Brand.label, fontSize = 14.sp)
            }
            BigInches(lead.next7DaysIn, "next 7 days", 60)
        }
        lead.dailyIn?.let { SnowBars(it, Modifier.fillMaxWidth(), height = 44.dp, barWidth = 10.dp) }
    }
    if (p.meId != null && p.myRsvp != null && !changing) {
        val mine = when (p.myRsvp) { "in" -> "You're in for ${lead.name}"; "maybe" -> "You're a maybe for ${lead.name}"; else -> "You can't make ${lead.name}" }
        Column(Modifier.fillMaxWidth().glassCard(18.dp).padding(14.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Icon(when (p.myRsvp) { "in" -> Icons.Default.CheckCircle; "maybe" -> Icons.AutoMirrored.Filled.Help; else -> Icons.Default.Cancel }, null, tint = Color.White)
                Text(mine, Modifier.weight(1f).padding(start = 8.dp), fontSize = 15.sp, fontWeight = FontWeight.SemiBold)
                TextButton(change) { Text("Change", color = Brand.label, fontWeight = FontWeight.SemiBold) }
            }
            Answers(p)
        }
    }
}

@Composable
private fun Answers(p: CrewPage) {
    val lines = p.rsvpOptions.mapNotNull { o -> p.rsvps[o.key]?.takeIf { it.isNotEmpty() }?.let { "${o.label}: ${namesList(it)}" } }
    if (lines.isNotEmpty()) Column { for (l in lines) Text(l, color = Brand.label, fontSize = 13.sp) }
}

private fun namesList(names: List<String>) = when (names.size) {
    0 -> ""; 1 -> names[0]; 2 -> "${names[0]} and ${names[1]}"
    else -> names.dropLast(1).joinToString(", ") + ", and " + names.last()
}

// No trip yet: pick the place and the dates.
@Composable
private fun PlanCard(p: CrewPage, primary: Boolean, open: (String) -> Unit) {
    Column(if (primary) Modifier.fillMaxWidth().glassCard(24.dp).padding(18.dp) else Modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(12.dp)) {
        if (primary) {
            Text("Where's the crew headed?", fontSize = 24.sp, fontWeight = FontWeight.Black)
            Text("Pick the mountain and your dates. Everyone sees the snow for those days, says if they're in, and finds a place to stay together.", color = Brand.label, fontSize = 15.sp)
        }
        WhiteButton(if (primary) "Plan the trip" else "Plan a trip with this crew", Icons.Default.EditCalendar) {
            Analytics.capture("crew_plan_tapped", mapOf("crew_size" to p.members.size, "primary" to primary))
            open("/plan?crew=${p.token}")
        }
    }
}

// The crew's trip, big: where and when, the snow for those dates, who's in, and the next steps.
@Composable
private fun TripCard(p: CrewPage, t: CrewPage.NextTrip, open: (String) -> Unit) {
    Column(Modifier.fillMaxWidth().glassCard(26.dp).padding(20.dp), verticalArrangement = Arrangement.spacedBy(14.dp)) {
        Column(Modifier.fillMaxWidth().clickable { Analytics.capture("crew_trip_opened", mapOf("from" to "crew_page")); open("/trip/${t.token}") }, verticalArrangement = Arrangement.spacedBy(12.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(if (t.over) "YOUR LAST TRIP" else if (t.underway) "ON THE TRIP" else "YOUR TRIP", Modifier.weight(1f), color = Brand.label, fontSize = 12.sp, fontWeight = FontWeight.Black, letterSpacing = 1.5.sp)
                Text(t.countdown, Modifier.background(Brand.snow, CircleShape).padding(horizontal = 10.dp, vertical = 4.dp), color = Brand.ink, fontSize = 12.sp, fontWeight = FontWeight.Bold)
            }
            Row(verticalAlignment = Alignment.Bottom) {
                Column(Modifier.weight(1f)) {
                    Text(t.resort.name, fontSize = 28.sp, fontWeight = FontWeight.Bold, maxLines = 2, lineHeight = 32.sp)
                    Text(t.dates, color = Brand.label, fontSize = 14.sp, fontWeight = FontWeight.SemiBold)
                }
                if (t.forecastInches != null && !t.over) BigInches(t.forecastInches, "on your dates", 56)
            }
            if (!t.over && (t.dailyIn?.size ?: 0) > 1) SnowBars(t.dailyIn!!, Modifier.fillMaxWidth(), height = 40.dp, barWidth = 12.dp)
            if (t.forecastInches == null && !t.over) Text(
                t.oddsPercent?.let { "Too far out for a forecast. In ${t.oddsMonth ?: "that month"}, $it% of days get an inch or more of new snow here." }
                    ?: "The forecast for your dates shows up two weeks out.", color = Brand.label, fontSize = 13.sp)
            Row(verticalAlignment = Alignment.CenterVertically) {
                Icon(Icons.Default.Group, null, Modifier.size(18.dp), tint = Color.White)
                val going = if (t.going.isEmpty()) "Nobody's said they're in yet"
                    else if (t.going.size > 4) "In: ${t.going.take(4).joinToString(", ")} and ${t.going.size - 4} more" else "In: ${t.going.joinToString(", ")}"
                Text(going, Modifier.padding(start = 6.dp), fontSize = 15.sp, fontWeight = FontWeight.SemiBold)
            }
        }
        if (t.over) WhiteButton("See how the trip went", Icons.Default.BarChart) { open("/trip/${t.token}") }
        else {
            WhiteButton(if (t.myStatus == null) "Are you in?" else "Open the trip", if (t.myStatus == null) Icons.Default.PanTool else Icons.Default.ArrowCircleRight) { open("/trip/${t.token}") }
            if (!t.underway && t.stayPath.isNotEmpty()) GlassButton("Places to stay for the crew", Icons.Default.Bed) {
                Analytics.capture("stay_tapped", mapOf("resort" to t.resort.slug, "from" to "crew_trip", "storm_dates" to false))
                open(t.stayPath)
            }
        }
    }
}

// The crew's season from everyone's recorded days. Hidden until someone records one.
@Composable
private fun SeasonBoard(p: CrewPage) {
    val rows = p.season.orEmpty()
    if (rows.isEmpty()) return
    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Text("This season", fontSize = 20.sp, fontWeight = FontWeight.Bold)
        Column(Modifier.fillMaxWidth().glassCard(20.dp)) {
            rows.forEachIndexed { i, r ->
                Row(Modifier.padding(horizontal = 14.dp, vertical = 11.dp), verticalAlignment = Alignment.CenterVertically) {
                    Text("${i + 1}", Modifier.width(24.dp), color = if (i == 0) Brand.snow else Brand.muted, fontSize = 15.sp, fontWeight = FontWeight.Bold)
                    Text(if (r.me) "${r.name} (you)" else r.name, Modifier.weight(1f).padding(start = 8.dp), fontSize = 16.sp, fontWeight = FontWeight.SemiBold, maxLines = 1)
                    Column(horizontalAlignment = Alignment.End) {
                        Text(app.snowway.track.Units.vertical(r.verticalM), fontSize = 17.sp, fontWeight = FontWeight.Bold)
                        Text("${r.days} ${if (r.days == 1) "day" else "days"}", color = Brand.label, fontSize = 12.sp)
                    }
                }
                if (i < rows.size - 1) Box(Modifier.padding(start = 50.dp).fillMaxWidth().height(1.dp).background(Color.White.copy(alpha = 0.08f)))
            }
        }
    }
}

// Crew settings: the maker can rename it and set its home mountain; anyone can get trip emails or leave.
@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun CrewSettingsSheet(page: CrewPage, close: () -> Unit, changed: () -> Unit, left: () -> Unit) {
    val scope = rememberCoroutineScope()
    var name by remember { mutableStateOf(page.name) }
    var email by remember { mutableStateOf("") }
    var homeQuery by remember { mutableStateOf("") }
    var homeResults by remember { mutableStateOf<List<PowderRow>>(emptyList()) }
    var busy by remember { mutableStateOf<String?>(null) }
    var note by remember { mutableStateOf<String?>(null) }
    var problem by remember { mutableStateOf<String?>(null) }
    var confirmLeave by remember { mutableStateOf(false) }
    LaunchedEffect(Unit) { Analytics.screen("crew_settings") }
    LaunchedEffect(homeQuery) {
        if (homeQuery.trim().length < 2) { homeResults = emptyList(); return@LaunchedEffect }
        delay(250); homeResults = runCatching { Api.search(homeQuery.trim()) }.getOrDefault(emptyList())
    }

    fun save(action: String, fields: List<Pair<String, String>>) {
        if (busy != null) return
        busy = action; problem = null; note = null
        scope.launch {
            val r = Server.post("/crew/${page.token}/$action", fields)
            busy = null
            if (!r.ok) { problem = r.error ?: if (r.code == 0) "That didn't go through. Check your connection." else "That didn't work. Try again."; return@launch }
            Analytics.capture("crew_settings", mapOf("change" to action, "from" to "native"))
            if (action == "leave") {
                Server.forgetCrew(page.token) // this phone forgets the crew
                left(); return@launch
            }
            note = if (action == "email") "Done. Trip updates for this crew will come by email." else "Saved."
            if (action == "email") email = ""
            homeQuery = ""
            changed()
        }
    }

    ModalBottomSheet(close, sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true), containerColor = Brand.card) {
        Column(Modifier.fillMaxWidth().verticalScroll(rememberScrollState()).padding(horizontal = 18.dp).padding(bottom = 30.dp), verticalArrangement = Arrangement.spacedBy(22.dp)) {
            Text("Crew settings", fontSize = 22.sp, fontWeight = FontWeight.Bold)
            if (page.creator) {
                Labeled("Crew name") {
                    Field(name, { name = it.take(40) }, "Crew name")
                    GlassButton("Save name", null) { if (name.isNotBlank() && name != page.name) save("rename", listOf("name" to name.trim())) }
                }
                Labeled("Home mountain") {
                    page.homeName?.let { h ->
                        Text("Now: $h", fontWeight = FontWeight.SemiBold)
                        TextButton({ save("home", listOf("remove" to "1")) }) { Text("No home mountain, follow the snow", color = Color(0xFFF87171)) }
                    }
                    Field(homeQuery, { homeQuery = it }, "Search resorts")
                    for (r in homeResults.take(5)) Row(Modifier.fillMaxWidth().clickable { save("home", listOf("resort_slug" to r.slug)) }.padding(horizontal = 12.dp, vertical = 10.dp)) {
                        Text(r.name, Modifier.weight(1f)); Text(r.region, color = Brand.label, fontSize = 13.sp)
                    }
                    Text("With a home mountain, the crew page leads with it. Without one, it leads with your next trip.", color = Brand.muted, fontSize = 13.sp)
                }
            }
            Labeled("Trip updates by email") {
                if (page.emailsOn == true) Row(verticalAlignment = Alignment.CenterVertically) {
                    Icon(Icons.Default.CheckCircle, null, tint = Brand.snow); Text("You get this crew's trip updates by email.", Modifier.padding(start = 8.dp))
                } else {
                    Field(email, { email = it.trim() }, "you@email.com", email = true)
                    GlassButton("Email me trip updates", null) { if (email.contains("@")) save("email", listOf("email" to email)) }
                }
                Text("When someone plans a trip or says they're in. Unsubscribe from any email.", color = Brand.muted, fontSize = 13.sp)
            }
            if (page.meId != null) TextButton({ confirmLeave = true }) { Text("Leave this crew", color = Color(0xFFF87171), fontWeight = FontWeight.SemiBold) }
            note?.let { Row(verticalAlignment = Alignment.CenterVertically) { Icon(Icons.Default.CheckCircle, null, tint = Brand.snow); Text(it, Modifier.padding(start = 8.dp), color = Brand.snow) } }
            problem?.let { Text(it, color = Brand.amber) }
            if (busy != null) LinearProgressIndicator(Modifier.fillMaxWidth(), color = Brand.snow)
        }
    }
    if (confirmLeave) AlertDialog(
        onDismissRequest = { confirmLeave = false },
        title = { Text("Leave ${page.name}?") },
        text = { Text("You can join again from the crew's link.") },
        confirmButton = { TextButton({ confirmLeave = false; save("leave", emptyList()) }) { Text("Leave crew", color = Color(0xFFF87171)) } },
        dismissButton = { TextButton({ confirmLeave = false }) { Text("Cancel", color = Color.White) } },
        containerColor = Brand.card,
    )
}
