package app.snowway.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.MenuBook
import androidx.compose.material.icons.automirrored.filled.Message
import androidx.compose.material.icons.automirrored.filled.Send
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
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneOffset
import java.time.format.TextStyle as DayStyle
import java.util.Locale
import java.util.UUID

// The Plan tab, native, like the iPhone app: "where should we go, and when?" Your crew trips first, then the planner
// (when, where, who), ranked by the snow forecast for those dates (or the measured odds of a powder day further out),
// the same ranking as snowway.app/plan. Then the trip-planning guides.

// Other screens ask the Plan tab for something: "Plan a trip here" on a resort (place), plan for one crew (crew), or
// a trip was made or cancelled somewhere else (tripsChanged). The Plan tab picks these up when it shows.
object PlanRequests {
    var place by mutableStateOf<String?>(null)
    var crew by mutableStateOf<String?>(null)
    var tripsChanged by mutableIntStateOf(0)
}

// Everything the Plan tab knows and asks, kept while the tab is on screen.
private class PlanModel {
    enum class Phase { Loading, Loaded, Failed }

    var phase by mutableStateOf(Phase.Loading)
    var feed by mutableStateOf<PlanFeed?>(null)
    var places by mutableStateOf<List<String>>(emptyList())
    var placeResorts by mutableStateOf<List<PlanPlaceGroup>>(emptyList())
    var trips by mutableStateOf<List<PlanTripSummary>>(emptyList())
    var guides by mutableStateOf<PlanGuides?>(null)
    var crews by mutableStateOf<List<PlanCrew>>(emptyList())

    // What you picked.
    var whenKey by mutableStateOf<String?>(null)
    var custom by mutableStateOf<Pair<LocalDate, LocalDate>?>(null)
    // The place you're headed, kept between launches: once you pick Vail, the tab opens on your Vail trip.
    private var placeState = mutableStateOf(Prefs.planPlace) // "" = not picked yet, or anywhere
    var place: String
        get() = placeState.value
        set(v) { placeState.value = v; Prefs.planPlace = v }
    // No place yet: ask "Where are you headed?" first (Justin 12/20: most people already know). "Go where the snow is"
    // shows the ranked picks instead, until a place is picked.
    var browsingSnow by mutableStateOf(false)
    val asking: Boolean get() = place.isEmpty() && !browsingSnow
    var crewToken by mutableStateOf<String?>(null) // null = just me
    var pass by mutableStateOf(Prefs.pass) // null = every mountain

    var madeHere by mutableStateOf<Map<String, String>>(emptyMap())
    private var feedQuery: List<Pair<String, String>> = emptyList()

    // Ties go to the closest: the place picked on Near me, else the time zone's city.
    private val near: Pair<Double, Double> = NearHome.saved()?.let { it.lat to it.lng } ?: TimeZoneCity.guess().let { it.lat to it.lng }

    init {
        // The last answer to this question is on screen before the first frame.
        Api.saved(saveName(query())) { Api.json.decodeFromString(PlanFeed.serializer(), it) }?.let { f ->
            feed = f; places = f.places.orEmpty(); placeResorts = f.placeResorts.orEmpty(); phase = Phase.Loaded
        }
        guides = Api.saved("plan-guides") { Api.json.decodeFromString(PlanGuides.serializer(), it) }
        crews = Api.saved("plan-crews") { Api.json.decodeFromString(PlanCrewList.serializer(), it) }?.crews.orEmpty()
    }

    // The question as the server sees it (also the saved copy's name).
    fun query(): List<Pair<String, String>> {
        val q = mutableListOf("limit" to "8", "places" to "1")
        val c = custom
        if (c != null) { q += "starts_on" to c.first.toString(); q += "ends_on" to c.second.toString() }
        else whenKey?.let { q += "when" to it }
        if (place.isNotEmpty()) q += "where" to place else q += "nearby" to "1"
        val crew = crewToken
        if (crew != null) q += "crew" to crew else pass?.let { q += "pass" to it }
        q += "lat" to "%.1f".format(Locale.US, near.first)
        q += "lng" to "%.1f".format(Locale.US, near.second)
        return q
    }

    private fun saveName(q: List<Pair<String, String>>) = "plan-" + Integer.toHexString(q.joinToString("&") { "${it.first}=${it.second}" }.hashCode())

    suspend fun load() {
        if (feed == null) phase = Phase.Loading
        val q = query()
        runCatching { Api.json.decodeFromString(PlanFeed.serializer(), Api.get("/api/app/plan", q, saveName(q))) }
            .onSuccess { f ->
                if (q != query()) return // the question changed while this answer was on its way
                feed = f; feedQuery = q
                f.places?.let { places = it }
                f.placeResorts?.let { placeResorts = it }
                phase = Phase.Loaded
            }
            .onFailure { if (feed == null) phase = Phase.Failed }
    }

    suspend fun loadCrews() {
        val tokens = Server.crewTokens()
        if (tokens.isEmpty()) { crews = emptyList(); return }
        runCatching { Api.json.decodeFromString(PlanCrewList.serializer(), Api.get("/api/app/crews", listOf("tokens" to tokens.joinToString(",")), "plan-crews")) }
            .onSuccess { crews = it.crews }
    }

    suspend fun loadExtras() {
        runCatching { Api.json.decodeFromString(PlanGuides.serializer(), Api.get("/api/app/guides", emptyList(), "plan-guides")) }.onSuccess { guides = it }
        val tokens = crews.map { it.token }
        if (tokens.isEmpty()) { trips = emptyList(); return }
        runCatching { Api.json.decodeFromString(PlanTripList.serializer(), Api.get("/api/app/trips", listOf("tokens" to tokens.joinToString(",")), null)) }
            .onSuccess { trips = it.trips }
    }

    suspend fun reload(all: Boolean) {
        if (all) {
            loadCrews()
            val t = crewToken
            if (t != null && crews.none { it.token == t } && madeHere.keys.none { it.startsWith("$t|") }) crewToken = null // keep a crew just made here
        }
        load()
        if (all) loadExtras()
    }

    // Makes the trip (for the crew, or a new crew just for you) in one step, as the website does. The reply sets the
    // crew cookie, which Server keeps, so this phone is you in that crew from now on.
    suspend fun startTrip(pick: PlanPick): Result<PlanTripMade> {
        val f = feed ?: return Result.failure(IllegalStateException())
        if (feedQuery != query()) return Result.failure(IllegalStateException()) // never a trip for an old answer's dates
        val fields = mutableListOf("resort" to pick.slug, "starts_on" to f.whenDates.startsOn, "ends_on" to f.whenDates.endsOn,
            "idem" to UUID.randomUUID().toString()) // one per tap: the server answers a repeat with the trip it already made
        crewToken?.let { fields += "crew" to it }
        val reply = Server.post("/plan", fields)
        val made = (if (reply.ok) runCatching { Api.json.decodeFromString(PlanTripMade.serializer(), reply.body) }.getOrNull() else null)
            ?: return Result.failure(Exception(reply.error))
        madeHere = madeHere + ("${made.crewToken}|${pick.slug}|${f.whenDates.startsOn}|${f.whenDates.endsOn}" to made.token)
        if (crewToken == null && made.crewToken.isNotEmpty()) crewToken = made.crewToken // "just me" made a crew: plan for it from now on
        return Result.success(made)
    }

    // A trip this crew already has for this resort and these dates (from Your trips, or one just made here).
    fun existingTrip(pick: PlanPick): String? {
        val f = feed ?: return null
        val s = f.whenDates.startsOn; val e = f.whenDates.endsOn
        val crew = crewToken ?: return trips.firstOrNull { it.slug == pick.slug && it.startsOn == s && it.endsOn == e }?.token
        madeHere["$crew|${pick.slug}|$s|$e"]?.let { return it }
        return trips.firstOrNull { it.crewToken == crew && it.slug == pick.slug && it.startsOn == s && it.endsOn == e }?.token
    }

    // The resort's places-to-stay page for these dates (it has the flights too), on snowway.app so bookings earn.
    fun stayPath(pick: PlanPick): String {
        var p = "/resorts/${pick.slug}/stay?utm_source=android_app&utm_medium=app&utm_campaign=plan"
        feed?.let { p += "&checkin=${it.whenDates.startsOn}&checkout=${it.whenDates.endsOn}" }
        return p
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun PlanScreen(open: (String) -> Unit) {
    val m = remember { PlanModel() }
    val scope = rememberCoroutineScope()
    val haptics = LocalHapticFeedback.current
    var refreshing by remember { mutableStateOf(false) }
    var choosingPlace by remember { mutableStateOf(false) }
    var choosingDates by remember { mutableStateOf(false) }
    var tripMade by remember { mutableStateOf<PlanTripMade?>(null) }
    var startingTrip by remember { mutableStateOf(false) }
    var tripFailed by remember { mutableStateOf<String?>(null) }

    fun change() {
        haptics.performHapticFeedback(HapticFeedbackType.TextHandleMove)
        Analytics.capture("plan_changed", mapOf("when" to (if (m.custom != null) "custom" else m.whenKey ?: "default"),
            "where_set" to m.place.isNotEmpty(), "crew" to (m.crewToken != null)))
        scope.launch { m.reload(all = false) }
    }

    LaunchedEffect(Unit) { m.reload(all = true) }
    // Trips made or cancelled elsewhere (the first value is the one this tab opened with).
    var seenTrips by remember { mutableIntStateOf(PlanRequests.tripsChanged) }
    LaunchedEffect(PlanRequests.tripsChanged) {
        if (PlanRequests.tripsChanged != seenTrips) { seenTrips = PlanRequests.tripsChanged; m.madeHere = emptyMap(); m.reload(all = true) }
    }
    // "Plan a trip here" on a resort: that resort, then straight to the dates.
    LaunchedEffect(PlanRequests.place) {
        val name = PlanRequests.place ?: return@LaunchedEffect
        PlanRequests.place = null
        m.place = name
        Analytics.capture("plan_trip_here", mapOf("resort" to name))
        launch { m.reload(all = false) }
        delay(400)
        choosingDates = true
    }
    // Plan for one crew (from a crew page).
    LaunchedEffect(PlanRequests.crew) {
        val token = PlanRequests.crew ?: return@LaunchedEffect
        PlanRequests.crew = null
        m.crewToken = token
        m.reload(all = true)
    }

    Box(Modifier.fillMaxSize().background(Brand.ink)) {
        Box(Modifier.fillMaxWidth().height(420.dp).background(Brush.verticalGradient(listOf(Mood.Bluebird.top, Mood.Bluebird.top.copy(alpha = 0.5f), Brand.ink))))
        PullToRefreshBox(refreshing, { scope.launch { refreshing = true; m.reload(all = true); refreshing = false } }, Modifier.fillMaxSize()) {
            Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(bottom = 40.dp)) {
                Text("Plan a trip", Modifier.padding(horizontal = 16.dp, vertical = 8.dp), fontSize = 34.sp, fontWeight = FontWeight.Bold)
                if (m.trips.isNotEmpty()) { YourTrips(m.trips, open); Spacer(Modifier.height(22.dp)) }
                Planner(m, { choosingDates = true }, { choosingPlace = true }, ::change)
                Spacer(Modifier.height(22.dp))
                Results(m, open, startingTrip, ask = { choosingPlace = true }, pickPlace = { name -> m.place = name; change() }, onStart = { pick ->
                    Analytics.capture("start_trip_tapped", mapOf("resort" to pick.slug, "crew" to (m.crewToken != null)))
                    startingTrip = true
                    scope.launch {
                        m.startTrip(pick)
                            .onSuccess { tripMade = it; haptics.performHapticFeedback(HapticFeedbackType.LongPress); m.loadCrews() }
                            .onFailure { tripFailed = it.message ?: "" }
                        startingTrip = false
                    }
                }, retry = { scope.launch { m.reload(all = true) } })
                m.guides?.let { Spacer(Modifier.height(22.dp)); Guides(it, open) }
            }
        }
    }

    if (choosingPlace) PlaceSheet(m.places, m.placeResorts, m.place, close = { choosingPlace = false }) { picked ->
        choosingPlace = false
        m.place = picked
        if (picked.isEmpty()) m.browsingSnow = true // "Anywhere": the best snow
        change()
    }
    if (choosingDates) DatesSheet(m.feed?.maxDays ?: 14, m.feed?.whenDates, m.feed?.dateOptions.orEmpty(), close = { choosingDates = false },
        quick = { o -> choosingDates = false; m.custom = null; m.whenKey = o.key; change() },
        pick = { from, to -> choosingDates = false; m.custom = from to to; m.whenKey = null; change() })
    tripMade?.let { made -> TripReadySheet(made, close = { tripMade = null }) { tripMade = null; open("/trip/${made.token}") } }
    tripFailed?.let { msg ->
        AlertDialog({ tripFailed = null }, confirmButton = { TextButton({ tripFailed = null }) { Text("OK", color = Color.White) } },
            title = { Text("That didn't go through") }, text = { Text(msg.ifEmpty { "Check your connection and try again." }) },
            containerColor = Brand.card)
    }
}

// MARK: Your trips

@Composable
private fun YourTrips(trips: List<PlanTripSummary>, open: (String) -> Unit) {
    Column(Modifier.padding(horizontal = 16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
        SectionLabel("Your trips", Modifier.padding(bottom = 0.dp))
        trips.forEach { trip ->
            Row(Modifier.fillMaxWidth().clip(RoundedCornerShape(20.dp)).glassCard(20.dp).clickable { open("/trip/${trip.token}") }.padding(14.dp),
                verticalAlignment = Alignment.CenterVertically) {
                Box(Modifier.size(44.dp).background(Color.White.copy(alpha = 0.08f), RoundedCornerShape(12.dp)), contentAlignment = Alignment.Center) {
                    Icon(Icons.Filled.DownhillSkiing, null, tint = Brand.snow)
                }
                Column(Modifier.weight(1f).padding(horizontal = 14.dp)) {
                    Text("${trip.resort}, ${trip.dates}", fontWeight = FontWeight.Bold, fontSize = 16.sp)
                    Text("${trip.countdown} · ${if (trip.members <= 1) "just you so far" else "${trip.going} of ${trip.members} in"}", color = Brand.label, fontSize = 14.sp)
                    if (trip.waiting.isNotEmpty()) Text("Next: get ${andList(trip.waiting)} in", color = Brand.amber, fontSize = 14.sp, fontWeight = FontWeight.SemiBold)
                }
                Icon(Icons.Filled.ChevronRight, null, tint = Brand.muted)
            }
        }
    }
}

// MARK: The planner

// One slim bar, three parts side by side: When, Where, Who. Most people never change them, so they read as the
// question the picks below answer; each part opens its choices.
@Composable
private fun Planner(m: PlanModel, chooseDates: () -> Unit, choosePlace: () -> Unit, change: () -> Unit) {
    var whoOpen by remember { mutableStateOf(false) }
    val f = m.feed
    val whenText = f?.whenDates?.let { if (it.key == "custom") dateRange(it) else it.label } ?: "This weekend"
    val whereText = if (m.asking) "Pick one" else if (m.place.isEmpty() || f?.whereMissed == true) "Anywhere" else m.place
    val crew = m.crewToken?.let { t -> m.crews.firstOrNull { it.token == t } }
    val whoShort = crew?.name ?: if (m.pass == null) "Just me" else "Me, ${Prefs.passName(m.pass)}"
    Column(Modifier.padding(horizontal = 16.dp)) {
        Row(Modifier.fillMaxWidth().height(IntrinsicSize.Min).clip(RoundedCornerShape(22.dp)).glassCard(22.dp)) {
            PlannerChip("When", whenText, Modifier.weight(1f)) { chooseDates() }
            ChipDivider()
            PlannerChip("Where", whereText, Modifier.weight(1f)) { choosePlace() }
            ChipDivider()
            Box(Modifier.weight(1f)) {
                PlannerChip("Who", whoShort, Modifier.fillMaxWidth()) { whoOpen = true }
                DropdownMenu(whoOpen, { whoOpen = false }, Modifier.background(Brand.card)) {
                    MenuHeader("Just me, on my pass")
                    Prefs.passes.forEach { (key, name) ->
                        val on = m.crewToken == null && m.pass == key
                        DropdownMenuItem(
                            text = { Text(if (key == null) "Every mountain (no pass)" else name) },
                            onClick = { whoOpen = false; m.crewToken = null; m.pass = key; change() },
                            trailingIcon = { if (on) Icon(Icons.Filled.Check, "Selected", tint = Brand.snow) },
                        )
                    }
                    if (m.crews.isNotEmpty()) {
                        HorizontalDivider(color = Color.White.copy(alpha = 0.1f))
                        MenuHeader("A crew (everyone's passes)")
                        m.crews.forEach { c ->
                            DropdownMenuItem(
                                text = { Text("${c.name} (${c.members.size})") },
                                onClick = { whoOpen = false; m.crewToken = c.token; change() },
                                leadingIcon = { Icon(Icons.Filled.Groups, null, tint = Brand.label) },
                                trailingIcon = { if (m.crewToken == c.token) Icon(Icons.Filled.Check, "Selected", tint = Brand.snow) },
                            )
                        }
                    }
                }
            }
        }
        if (f?.whereMissed == true) {
            Text("We couldn't find \"${m.place}\". Showing the best picks anywhere.", Modifier.padding(top = 10.dp), color = Brand.amber, fontSize = 13.sp)
        }
    }
}

@Composable
private fun MenuHeader(text: String) {
    Text(text, Modifier.padding(horizontal = 16.dp, vertical = 8.dp), color = Brand.muted, fontSize = 12.sp, fontWeight = FontWeight.Bold)
}

@Composable
private fun ChipDivider() {
    Box(Modifier.fillMaxHeight().padding(vertical = 12.dp).width(1.dp).background(Color.White.copy(alpha = 0.14f)))
}

// One part of the slim planner bar: a small label with a down arrow, the choice under it.
@Composable
private fun PlannerChip(label: String, value: String, modifier: Modifier = Modifier, onClick: () -> Unit) {
    Column(modifier.clickable(onClick = onClick).padding(horizontal = 12.dp, vertical = 12.dp)
        .semantics(mergeDescendants = true) { contentDescription = "$label: $value" }) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text(label.uppercase(), color = Brand.label, fontSize = 11.sp, fontWeight = FontWeight.Bold)
            Icon(Icons.Filled.KeyboardArrowDown, null, Modifier.size(14.dp), tint = Brand.label)
        }
        // Long choices ("Aspen Snowmass", "This weekend") shrink to fit, down to 11sp, like the iPhone chip, before they cut off.
        var size by remember(value) { mutableStateOf(15f) }
        Text(value, Modifier.padding(top = 3.dp), fontSize = size.sp, fontWeight = FontWeight.Bold, maxLines = 1, softWrap = false,
            overflow = TextOverflow.Ellipsis, onTextLayout = { if (it.hasVisualOverflow && size > 11f) size -= 1f })
    }
}

// MARK: Results

@Composable
private fun Results(m: PlanModel, open: (String) -> Unit, starting: Boolean, ask: () -> Unit, pickPlace: (String) -> Unit, onStart: (PlanPick) -> Unit, retry: () -> Unit) {
    val f = m.feed
    when {
        m.phase == PlanModel.Phase.Loading || (m.phase == PlanModel.Phase.Loaded && f == null) ->
            LoadingBlock(Modifier.padding(horizontal = 16.dp).height(220.dp))
        m.phase == PlanModel.Phase.Failed -> Column(Modifier.fillMaxWidth().padding(24.dp), horizontalAlignment = Alignment.CenterHorizontally) {
            Text("Can't reach the planner right now.", fontWeight = FontWeight.SemiBold)
            TextButton(retry) { Text("Try again", color = Brand.snow) }
        }
        f != null && m.asking -> Column {
            WhereFirst(m, f, ask, pickPlace)
            Spacer(Modifier.height(22.dp))
            GetReady(f, open)
        }
        f != null -> {
            val top = f.picks.firstOrNull()
            if (top == null) {
                Column(Modifier.fillMaxWidth().padding(24.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                    Icon(Icons.Filled.EventBusy, null, Modifier.size(40.dp), tint = Brand.label)
                    Text("Nothing to rank yet", Modifier.padding(top = 10.dp), fontSize = 20.sp, fontWeight = FontWeight.Bold)
                    Text("No resorts to rank for those dates yet. Try another weekend or another pass.", Modifier.padding(top = 4.dp),
                        color = Brand.label, textAlign = TextAlign.Center)
                }
                return
            }
            TopPick(m, top, f, open, starting, onStart)
            val rest = f.picks.drop(1)
            if (rest.isNotEmpty()) { Spacer(Modifier.height(22.dp)); Others(rest, f, open) }
            Text(footnote(f, m.crewToken != null), Modifier.padding(horizontal = 16.dp, vertical = 12.dp), color = Brand.muted, fontSize = 13.sp)
        }
    }
}

@Composable
@OptIn(ExperimentalLayoutApi::class)
private fun TopPick(m: PlanModel, pick: PlanPick, f: PlanFeed, open: (String) -> Unit, starting: Boolean, onStart: (PlanPick) -> Unit) {
    val mood = Mood.Bluebird // planning, not powder (Justin 12/20)
    val shape = RoundedCornerShape(28.dp)
    Column(Modifier.padding(horizontal = 16.dp).fillMaxWidth().clip(shape)
        .background(Brush.verticalGradient(listOf(mood.top, mood.top.copy(alpha = 0.6f), Brand.ink)))
        .border(1.dp, Color.White.copy(alpha = 0.14f), shape)) {
        Column(Modifier.fillMaxWidth().clickable { open("/resorts/${pick.slug}") }.padding(start = 20.dp, end = 20.dp, top = 20.dp, bottom = 12.dp)
            .semantics(mergeDescendants = true) {
                contentDescription = "${if (pick.yourPick) "Your trip" else "Best pick"} for ${dateRange(f.whenDates)}: ${pick.name}, ${pick.region}. " +
                    facts(pick).joinToString(". ") { it.second } + ". " + (if (pick.yourPick) snowLine(pick, f) else reason(f))
            }) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text((if (pick.yourPick) "Your trip" else "Best pick").uppercase(),
                    Modifier.background(Color.White, RoundedCornerShape(50)).padding(horizontal = 10.dp, vertical = 5.dp),
                    color = Brand.ink, fontSize = 11.sp, fontWeight = FontWeight.Black)
                Spacer(Modifier.weight(1f))
                Text(dateRange(f.whenDates), color = Brand.label, fontSize = 12.sp, fontWeight = FontWeight.Bold)
                Icon(Icons.Filled.ChevronRight, null, Modifier.size(18.dp), tint = Brand.label)
            }
            Text(pick.name, Modifier.padding(top = 12.dp), fontSize = 28.sp, fontWeight = FontWeight.Bold, lineHeight = 32.sp, maxLines = 2, overflow = TextOverflow.Ellipsis)
            if (pick.region.isNotEmpty()) Text(pick.region, color = Brand.label, fontSize = 14.sp)
            FlowRow(Modifier.padding(top = 12.dp), horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                facts(pick).forEach { (icon, text) ->
                    Row(Modifier.background(Color.White.copy(alpha = 0.12f), RoundedCornerShape(50)).padding(horizontal = 10.dp, vertical = 6.dp),
                        verticalAlignment = Alignment.CenterVertically) {
                        Icon(icon, null, Modifier.size(15.dp))
                        Text(text, Modifier.padding(start = 5.dp), fontSize = 13.sp, fontWeight = FontWeight.SemiBold)
                    }
                }
            }
            Text(if (pick.yourPick) snowLine(pick, f) else reason(f), Modifier.padding(top = 10.dp), color = Brand.label, fontSize = 13.sp)
        }
        Column(Modifier.padding(start = 20.dp, end = 20.dp, bottom = 16.dp)) {
            val existing = m.existingTrip(pick)
            if (existing != null) {
                // Already made for this crew, resort and dates: open it instead of making a copy.
                PrimaryButton("Open the trip", Icons.Filled.DownhillSkiing) { open("/trip/$existing") }
            } else {
                PrimaryButton(if (m.crewToken == null) "Start this trip" else "Send to the crew", Icons.AutoMirrored.Filled.Send,
                    busy = starting, enabled = !starting) { onStart(pick) }
            }
            PlanTheTrip(m, pick, open)
        }
    }
}

@Composable
private fun Others(rest: List<PlanPick>, f: PlanFeed, open: (String) -> Unit) {
    Column(Modifier.padding(horizontal = 16.dp)) {
        SectionLabel(if (f.picks.firstOrNull()?.yourPick == true) "Nearby, ranked by snow" else "Also great")
        Column(Modifier.fillMaxWidth().clip(RoundedCornerShape(22.dp)).glassCard(22.dp)) {
            rest.forEachIndexed { i, pick ->
                Row(Modifier.fillMaxWidth().clickable { open("/resorts/${pick.slug}") }.padding(horizontal = 16.dp, vertical = 12.dp)
                    .semantics(mergeDescendants = true) { contentDescription = "${pick.name}, ${pick.region}." + (pick.coverage?.let { " $it." } ?: "") + (pick.airport?.let { " Fly into $it." } ?: "") },
                    verticalAlignment = Alignment.CenterVertically) {
                    Column(Modifier.weight(1f).padding(end = 8.dp)) {
                        Text(pick.name, fontWeight = FontWeight.SemiBold, fontSize = 16.sp, maxLines = 1, overflow = TextOverflow.Ellipsis)
                        Text(listOfNotNull(pick.region.ifEmpty { null }, pick.coverage).joinToString(" · "), color = Brand.muted, fontSize = 13.sp,
                            maxLines = 1, overflow = TextOverflow.Ellipsis)
                    }
                    pick.airport?.let { code ->
                        Icon(Icons.Filled.Flight, null, Modifier.size(15.dp), tint = Brand.label)
                        Text(code, Modifier.padding(start = 4.dp), color = Brand.label, fontSize = 13.sp, fontWeight = FontWeight.SemiBold)
                    }
                }
                if (i < rest.size - 1) HorizontalDivider(Modifier.padding(start = 16.dp), color = Color.White.copy(alpha = 0.1f))
            }
        }
    }
}

// MARK: Guides

@Composable
private fun Guides(g: PlanGuides, open: (String) -> Unit) {
    Column(Modifier.padding(horizontal = 16.dp)) {
        SectionLabel("Trip planning guides")
        g.starters.chunked(2).forEach { pair ->
            Row(Modifier.fillMaxWidth().height(IntrinsicSize.Min).padding(bottom = 10.dp), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                pair.forEach { s ->
                    Column(Modifier.weight(1f).fillMaxHeight().heightIn(min = 110.dp).clip(RoundedCornerShape(20.dp)).glassCard(20.dp)
                        .clickable { open(s.path) }.padding(14.dp)) {
                        Icon(guideIcon(s.symbol), null, Modifier.size(26.dp))
                        Text(s.title, Modifier.padding(top = 6.dp), fontSize = 14.sp, fontWeight = FontWeight.Bold)
                        Text(s.blurb, Modifier.padding(top = 4.dp), color = Brand.label, fontSize = 12.sp)
                    }
                }
                if (pair.size == 1) Spacer(Modifier.weight(1f))
            }
        }
        if (g.topics.isNotEmpty()) Column(Modifier.fillMaxWidth().clip(RoundedCornerShape(22.dp)).glassCard(22.dp)) {
            g.topics.forEachIndexed { i, t ->
                Row(Modifier.fillMaxWidth().clickable { open(t.path) }.padding(horizontal = 16.dp, vertical = 14.dp)
                    .semantics(mergeDescendants = true) { contentDescription = "${t.name}, ${t.count} guides" },
                    verticalAlignment = Alignment.CenterVertically) {
                    Text(t.name, Modifier.weight(1f), fontWeight = FontWeight.SemiBold, fontSize = 16.sp)
                    Text("${t.count}", color = Brand.muted, fontSize = 14.sp)
                    Icon(Icons.Filled.ChevronRight, null, Modifier.size(18.dp), tint = Brand.muted)
                }
                if (i < g.topics.size - 1) HorizontalDivider(Modifier.padding(start = 16.dp), color = Color.White.copy(alpha = 0.1f))
            }
        }
    }
}

// The server names iPhone symbols; these are the closest Material icons.
private fun guideIcon(symbol: String): ImageVector = when {
    symbol.startsWith("map") -> Icons.Filled.Map
    symbol.startsWith("dollarsign") -> Icons.Filled.Paid
    symbol.startsWith("ticket") -> Icons.Filled.ConfirmationNumber
    symbol.startsWith("jacket") || symbol.startsWith("tshirt") -> Icons.Filled.Checkroom
    else -> Icons.AutoMirrored.Filled.MenuBook
}

// MARK: Pickers

// Every resort, under its state (A to Z). Typing narrows it: a state that matches keeps all its resorts, and
// otherwise only the resorts whose names match stay.
@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun PlaceSheet(places: List<String>, groups: List<PlanPlaceGroup>, current: String, close: () -> Unit, pick: (String) -> Unit) {
    var query by remember { mutableStateOf("") }
    val all = remember(places, groups) { groups.ifEmpty { places.map { PlanPlaceGroup(it) } } }
    val q = query.trim()
    val shown = if (q.isEmpty()) all else all.mapNotNull { g ->
        if (g.state.contains(q, ignoreCase = true)) g
        else g.resorts.filter { it.name.contains(q, ignoreCase = true) }.takeIf { it.isNotEmpty() }?.let { PlanPlaceGroup(g.state, it) }
    }
    val list = rememberLazyListState()
    // Open on the place you picked last.
    LaunchedEffect(Unit) {
        if (current.isEmpty()) return@LaunchedEffect
        val at = all.indexOfFirst { g -> g.state == current || g.resorts.any { it.name == current } }
        if (at < 0) return@LaunchedEffect
        delay(150)
        list.scrollToItem(1 + all.take(at).sumOf { 2 + it.resorts.size }) // "Anywhere", then each group's header, "All of", resorts
    }
    ModalBottomSheet(close, sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true), containerColor = Brand.card) {
        Text("Where", Modifier.padding(horizontal = 20.dp), fontSize = 20.sp, fontWeight = FontWeight.Bold)
        OutlinedTextField(
            query, { query = it }, Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 12.dp),
            placeholder = { Text("Search resorts or states") }, singleLine = true, shape = RoundedCornerShape(14.dp),
            leadingIcon = { Icon(Icons.Filled.Search, null, tint = Brand.muted) },
            colors = OutlinedTextFieldDefaults.colors(unfocusedBorderColor = Brand.line, focusedBorderColor = Brand.snow),
        )
        LazyColumn(Modifier.fillMaxWidth(), state = list, contentPadding = PaddingValues(bottom = 32.dp)) {
            if (q.isEmpty()) item(key = "anywhere") { PlaceRow(Icons.Filled.Public, "Anywhere", "Wherever the snow is best", current.isEmpty()) { pick("") } }
            shown.forEach { g ->
                item(key = "h-" + g.state) { SectionLabel(g.state, Modifier.padding(start = 20.dp, top = 16.dp)) }
                item(key = "s-" + g.state) {
                    PlaceRow(Icons.Filled.Map, "All of ${g.state}", if (g.resorts.isEmpty()) null else "${g.resorts.size} resort${if (g.resorts.size == 1) "" else "s"}",
                        current == g.state) { pick(g.state) }
                }
                g.resorts.forEach { r -> item(key = "r-" + g.state + r.slug) { PlaceRow(Icons.Filled.Landscape, r.name, null, current == r.name) { pick(r.name) } } }
            }
            if (shown.isEmpty()) item { Text("No resort or state matches \"$q\".", Modifier.padding(20.dp), color = Brand.muted) }
        }
    }
}

@Composable
private fun PlaceRow(icon: ImageVector, title: String, detail: String?, on: Boolean, onClick: () -> Unit) {
    Row(Modifier.fillMaxWidth().clickable(onClick = onClick).padding(horizontal = 20.dp, vertical = 12.dp), verticalAlignment = Alignment.CenterVertically) {
        Icon(icon, null, Modifier.size(22.dp), tint = Brand.label)
        Column(Modifier.weight(1f).padding(start = 14.dp)) {
            Text(title, fontSize = 16.sp, fontWeight = FontWeight.SemiBold)
            detail?.let { Text(it, fontSize = 13.sp, color = Brand.muted) }
        }
        if (on) Icon(Icons.Filled.Check, "Selected", tint = Color.White)
    }
}

// "When": the quick picks on top (one tap and done) and your own dates below (from today, up to maxDays long).
@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun DatesSheet(maxDays: Int, current: PlanDate?, options: List<PlanDate>, close: () -> Unit,
                       quick: (PlanDate) -> Unit, pick: (LocalDate, LocalDate) -> Unit) {
    val today = LocalDate.now()
    fun millis(d: LocalDate) = d.atStartOfDay(ZoneOffset.UTC).toInstant().toEpochMilli()
    fun date(ms: Long) = Instant.ofEpochMilli(ms).atZone(ZoneOffset.UTC).toLocalDate()
    val custom = current?.takeIf { it.key == "custom" }
    val state = rememberDateRangePickerState(
        initialSelectedStartDateMillis = millis(custom?.start ?: today),
        initialSelectedEndDateMillis = millis(custom?.end ?: today.plusDays(2)),
        selectableDates = object : SelectableDates {
            override fun isSelectableDate(utcTimeMillis: Long) = !date(utcTimeMillis).isBefore(today)
            override fun isSelectableYear(year: Int) = year >= today.year
        },
    )
    val from = state.selectedStartDateMillis?.let(::date)
    val to = state.selectedEndDateMillis?.let(::date)
    val tooLong = from != null && to != null && to.toEpochDay() - from.toEpochDay() >= maxDays
    ModalBottomSheet(close, sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true), containerColor = Brand.card) {
        Column(Modifier.verticalScroll(rememberScrollState()).padding(bottom = 32.dp)) {
            Text("When are you going?", Modifier.padding(horizontal = 20.dp), fontSize = 20.sp, fontWeight = FontWeight.Bold)
            if (options.isNotEmpty()) Column(Modifier.padding(16.dp).fillMaxWidth().clip(RoundedCornerShape(18.dp)).glassCard(18.dp)) {
                options.forEachIndexed { i, o ->
                    Row(Modifier.fillMaxWidth().clickable { quick(o) }.padding(horizontal = 16.dp, vertical = 14.dp), verticalAlignment = Alignment.CenterVertically) {
                        Text(o.label, Modifier.weight(1f), fontWeight = FontWeight.SemiBold, fontSize = 16.sp)
                        Text(shortRange(o), color = Brand.label, fontSize = 15.sp)
                        if (current?.key == o.key) Icon(Icons.Filled.Check, "Selected", Modifier.padding(start = 8.dp).size(20.dp), tint = Color.White)
                    }
                    if (i < options.size - 1) HorizontalDivider(Modifier.padding(start = 16.dp), color = Color.White.copy(alpha = 0.1f))
                }
            }
            SectionLabel("Your own dates", Modifier.padding(start = 20.dp, top = 8.dp))
            DateRangePicker(state, Modifier.fillMaxWidth().height(440.dp), title = null, headline = null, showModeToggle = false,
                colors = DatePickerDefaults.colors(containerColor = Brand.card, selectedDayContainerColor = Brand.snow, selectedDayContentColor = Brand.ink,
                    dayInSelectionRangeContainerColor = Brand.snow.copy(alpha = 0.25f), todayDateBorderColor = Brand.snow))
            Text("Trips can be up to $maxDays days. Inside the next 14 days we rank by the forecast; further out, by how often it snows.",
                Modifier.padding(horizontal = 20.dp, vertical = 8.dp), color = Brand.muted, fontSize = 13.sp)
            if (tooLong) Text("Pick $maxDays days or fewer.", Modifier.padding(horizontal = 20.dp), color = Brand.amber, fontSize = 13.sp)
            Box(Modifier.padding(horizontal = 16.dp, vertical = 8.dp)) {
                PrimaryButton("Use these dates", Icons.Filled.EventAvailable, enabled = from != null && !tooLong) {
                    from?.let { pick(it, to ?: it) }
                }
            }
        }
    }
}

// The trip is made: share it to the group chat right away, or open its page. Also opens from a crew's one-tap
// weekend trip. No name for you in the crew yet: one small field first, so the invite says who's asking.
@OptIn(ExperimentalMaterial3Api::class)
@Composable
internal fun TripReadySheet(made: PlanTripMade, close: () -> Unit, openTrip: () -> Unit) {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    var name by remember { mutableStateOf(Prefs.myName) }
    var named by remember { mutableStateOf(!made.askName) }
    var shareText by remember { mutableStateOf(made.shareText) }
    var saving by remember { mutableStateOf(false) }
    ModalBottomSheet(close, sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true), containerColor = Brand.card) {
        Column(Modifier.fillMaxWidth().background(Brush.verticalGradient(listOf(Mood.Snowing.top, Brand.card))).padding(24.dp),
            horizontalAlignment = Alignment.CenterHorizontally) {
            Icon(Icons.Filled.DownhillSkiing, null, Modifier.padding(top = 12.dp).size(44.dp))
            Text("${made.resort ?: made.title} is on", Modifier.padding(top = 18.dp), fontSize = 32.sp, fontWeight = FontWeight.Black,
                textAlign = TextAlign.Center, lineHeight = 36.sp)
            val crewPart = made.crewName?.let { if (it == made.title) "" else "$it · " } ?: ""
            Text("$crewPart${made.dates}. Send it to the group chat so everyone can say they're in.", Modifier.padding(top = 14.dp),
                color = Brand.label, fontSize = 18.sp, textAlign = TextAlign.Center)
            Spacer(Modifier.height(20.dp))
            if (!named) { WhosComing(name, { name = it }); Spacer(Modifier.height(14.dp)) }
            PrimaryButton("Share to group chat", Icons.AutoMirrored.Filled.Message, busy = saving, enabled = !saving) {
                Analytics.capture("trip_share_tapped", mapOf("from" to "trip_ready"))
                val url = made.shareUrl.ifEmpty { "https://snowway.app/trip/${made.token}" }
                val typed = name.trim()
                if (named || typed.isEmpty()) { Share.text(context, shareText, url, "trip_share_sent", "trip_ready"); return@PrimaryButton }
                saving = true
                scope.launch {
                    saveTripName(made.token, typed)?.let { saved ->
                        named = true; Prefs.myName = typed
                        if (saved.shareText.isNotEmpty()) shareText = saved.shareText
                    }
                    saving = false
                    Share.text(context, shareText, url, "trip_share_sent", "trip_ready")
                }
            }
            TextButton(openTrip, Modifier.padding(top = 8.dp)) { Text("Open the trip page", color = Color.White, fontWeight = FontWeight.SemiBold) }
            Spacer(Modifier.height(24.dp))
        }
    }
}

// MARK: Shared with the trip page

// "Who's coming?": your first name, so the invite says who's asking. Shown when the crew has no name for you yet.
@Composable
internal fun WhosComing(name: String, change: (String) -> Unit, modifier: Modifier = Modifier) {
    Column(modifier.fillMaxWidth()) {
        Text("Who's coming?", fontSize = 16.sp, fontWeight = FontWeight.Bold)
        OutlinedTextField(name, { change(it.take(30)) }, Modifier.fillMaxWidth().padding(top = 8.dp),
            label = { Text("Your first name") }, placeholder = { Text("Alex", color = Brand.muted) }, singleLine = true,
            shape = RoundedCornerShape(14.dp),
            keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.Words, imeAction = ImeAction.Done),
            colors = OutlinedTextFieldDefaults.colors(focusedContainerColor = Color.White.copy(alpha = 0.08f), unfocusedContainerColor = Color.White.copy(alpha = 0.08f),
                focusedBorderColor = Color.White.copy(alpha = 0.3f), unfocusedBorderColor = Color.White.copy(alpha = 0.14f),
                focusedLabelColor = Brand.label, unfocusedLabelColor = Brand.muted, cursorColor = Brand.snow))
        Text("So friends know who's asking.", Modifier.padding(top = 6.dp), color = Brand.muted, fontSize = 13.sp)
    }
}

// Saves your name on the trip's crew. The answer has the share text that now leads with it; null when it didn't save.
internal suspend fun saveTripName(token: String, name: String): TripNameSaved? {
    val r = Server.post("/trip/$token/name", listOf("member_name" to name))
    val saved = if (r.ok) runCatching { Api.json.decodeFromString(TripNameSaved.serializer(), r.body) }.getOrNull() else null
    Analytics.capture("trip_name_added", mapOf("ok" to (saved?.ok == true)))
    return saved?.takeIf { it.ok }
}

// The white button with ink text, full width.
@Composable
internal fun PrimaryButton(title: String, icon: ImageVector?, modifier: Modifier = Modifier, busy: Boolean = false, enabled: Boolean = true, onClick: () -> Unit) {
    Button(onClick, modifier.fillMaxWidth().heightIn(min = 50.dp), enabled = enabled, shape = RoundedCornerShape(16.dp),
        colors = ButtonDefaults.buttonColors(containerColor = Color.White, contentColor = Brand.ink,
            disabledContainerColor = Color.White.copy(alpha = 0.6f), disabledContentColor = Brand.ink.copy(alpha = 0.7f))) {
        if (busy) { CircularProgressIndicator(Modifier.size(18.dp), color = Brand.ink, strokeWidth = 2.dp); Spacer(Modifier.width(8.dp)) }
        else if (icon != null) { Icon(icon, null, Modifier.size(18.dp)); Spacer(Modifier.width(8.dp)) }
        Text(title, fontWeight = FontWeight.Bold, fontSize = 16.sp, maxLines = 1, overflow = TextOverflow.Ellipsis)
    }
}

// "Sam", "Sam and Maya", "Sam, Maya, and Chris" (the iPhone's list style).
internal fun andList(names: List<String>): String = when (names.size) {
    0 -> ""
    1 -> names[0]
    2 -> "${names[0]} and ${names[1]}"
    else -> names.dropLast(1).joinToString(", ") + ", and " + names.last()
}

// MARK: Words and numbers

private fun monthDay(d: LocalDate) = "${d.month.getDisplayName(DayStyle.SHORT, Locale.US)} ${d.dayOfMonth}"

// "Dec 11 to 13", "Dec 30 to Jan 2", "Dec 11".
private fun dateRange(o: PlanDate): String {
    val a = monthDay(o.start)
    if (o.startsOn == o.endsOn) return a
    val sameMonth = o.start.month == o.end.month && o.start.year == o.end.year
    return "$a to ${if (sameMonth) o.end.dayOfMonth.toString() else monthDay(o.end)}"
}

private fun shortRange(o: PlanDate): String = if (o.startsOn == o.endsOn) monthDay(o.start) else "${monthDay(o.start)} to ${o.end.dayOfMonth}"

// Chips: getting there, pass, opening, what a day costs.
private fun facts(p: PlanPick): List<Pair<ImageVector, String>> = buildList {
    p.airport?.let { code -> add(Icons.Filled.Flight to (p.airportName?.let { "Fly $code, $it" } ?: "Fly $code")) }
    p.coverage?.let { add(Icons.Filled.ConfirmationNumber to it) }
    p.opening?.let { add(Icons.Filled.CalendarMonth to it) }
}

// Your own pick: the snow is one plain line on the card, not the headline.
private fun snowLine(p: PlanPick, f: PlanFeed): String {
    val v = p.value ?: return "Snow forecast: we'll show it here 14 days before your trip."
    if (f.forecast) return if (v > 0) "Snow forecast for your dates: $v″ of new snow." else "No new snow in the forecast for your dates yet."
    return "In ${f.month}, $v% of days here get 1″ or more of new snow."
}

// No place picked yet: ask, with search and the resorts closest to you. Going wherever the snow is best is the second
// choice, one tap away.
@Composable
private fun WhereFirst(m: PlanModel, f: PlanFeed, ask: () -> Unit, pickPlace: (String) -> Unit) {
    val shape = RoundedCornerShape(28.dp)
    Column(Modifier.padding(horizontal = 16.dp).fillMaxWidth().clip(shape)
        .background(Brush.verticalGradient(listOf(Mood.Bluebird.top, Mood.Bluebird.top.copy(alpha = 0.6f), Brand.ink)))
        .border(1.dp, Color.White.copy(alpha = 0.14f), shape).padding(20.dp)) {
        Text("Where are you headed?", fontSize = 22.sp, fontWeight = FontWeight.Bold)
        Text("Pick the mountain and we'll line up the rest: flights, lift tickets, where to stay and what to pack.",
            Modifier.padding(top = 6.dp), color = Brand.label, fontSize = 14.sp)
        Row(Modifier.padding(top = 16.dp).fillMaxWidth().clip(RoundedCornerShape(50)).background(Color.White)
            .clickable { Analytics.capture("plan_where_search_tapped"); ask() }.padding(horizontal = 16.dp, vertical = 14.dp),
            verticalAlignment = Alignment.CenterVertically) {
            Icon(Icons.Filled.Search, null, Modifier.size(20.dp), tint = Brand.ink)
            Text("Search resorts or states", Modifier.padding(start = 10.dp), color = Brand.ink, fontWeight = FontWeight.SemiBold)
        }
        val near = f.nearby.orEmpty()
        if (near.isNotEmpty()) {
            Text("CLOSE TO YOU", Modifier.padding(top = 16.dp, bottom = 4.dp), color = Brand.label, fontSize = 11.sp, fontWeight = FontWeight.Black)
            near.forEachIndexed { i, r ->
                Row(Modifier.fillMaxWidth().clickable {
                    Analytics.capture("plan_where_nearby_tapped", mapOf("resort" to r.slug)); pickPlace(r.name)
                }.padding(vertical = 10.dp), verticalAlignment = Alignment.CenterVertically) {
                    Icon(Icons.Filled.Landscape, null, Modifier.size(20.dp), tint = Brand.label)
                    Column(Modifier.padding(start = 10.dp).weight(1f)) {
                        Text(r.name, fontSize = 15.sp, fontWeight = FontWeight.SemiBold)
                        if (r.region.isNotEmpty()) Text(r.region, color = Brand.muted, fontSize = 12.sp)
                    }
                    Text("${r.miles} mi", color = Brand.label, fontSize = 13.sp, fontWeight = FontWeight.SemiBold)
                    Icon(Icons.Filled.ChevronRight, null, Modifier.size(18.dp), tint = Brand.muted)
                }
                if (i < near.size - 1) HorizontalDivider(color = Color.White.copy(alpha = 0.1f))
            }
        }
        HorizontalDivider(Modifier.padding(vertical = 12.dp), color = Color.White.copy(alpha = 0.14f))
        Row(Modifier.fillMaxWidth().clickable { Analytics.capture("plan_snow_browse_tapped"); m.browsingSnow = true }.padding(vertical = 4.dp),
            verticalAlignment = Alignment.CenterVertically) {
            Icon(Icons.Filled.AcUnit, null, Modifier.size(20.dp))
            Column(Modifier.padding(start = 10.dp).weight(1f)) {
                Text("Not sure yet? Go where the snow is", fontSize = 15.sp, fontWeight = FontWeight.SemiBold)
                Text("The best snow for ${dateRange(f.whenDates)}, ranked", color = Brand.muted, fontSize = 12.sp)
            }
            Icon(Icons.Filled.ChevronRight, null, Modifier.size(18.dp), tint = Brand.muted)
        }
    }
}

private fun gearPath(f: PlanFeed?): String = f?.gearPath ?: "/guides/best-heated-socks"

// Useful before a place is picked: three tiles to the guides that pack the trip (the gear guide carries the Amazon
// links, with reviewers' reasons). Quiet, like the rest of the page.
@Composable
private fun GetReady(f: PlanFeed, open: (String) -> Unit) {
    val tiles = listOf(
        listOf("Gear reviewers like", gearPath(f), "gear") to Icons.Filled.Star,
        listOf("Packing list", "/guides/ski-trip-packing-list", "packing_list") to Icons.Filled.Luggage,
        listOf("What to wear", "/guides/what-to-wear-skiing", "what_to_wear") to Icons.Filled.AcUnit,
    )
    Column(Modifier.padding(horizontal = 16.dp)) {
        SectionLabel("Get ready for the trip")
        Row(Modifier.padding(top = 10.dp).height(IntrinsicSize.Min), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            tiles.forEach { (t, icon) ->
                Column(Modifier.weight(1f).fillMaxHeight().clip(RoundedCornerShape(18.dp)).background(Brand.card)
                    .clickable { Analytics.capture("plan_link_tapped", mapOf("from" to "plan_get_ready", "link" to t[2])); open(t[1]) }
                    .padding(12.dp)) {
                    Icon(icon, null, Modifier.size(22.dp))
                    Text(t[0], Modifier.padding(top = 8.dp), fontSize = 14.sp, fontWeight = FontWeight.Bold)
                }
            }
        }
    }
}

private fun reason(f: PlanFeed): String =
    if (f.forecast) "Picked for the best snow on your dates." else "Picked for the best snow odds in ${f.month}."

// The trip checklist: pages that book and pack the trip (lodging and gear links live on those pages).
@Composable
private fun PlanTheTrip(m: PlanModel, pick: PlanPick, open: (String) -> Unit) {
    val rows = buildList {
        add(PlanItem(Icons.Filled.Hotel, "Places to stay and flights", m.feed?.let { dateRange(it.whenDates) }, m.stayPath(pick), "stay"))
        pick.liftTicketsPath?.let { add(PlanItem(Icons.Filled.ConfirmationNumber, "Lift ticket prices", pick.liftTicketLine, it, "lift_tickets")) }
        pick.stayPath?.let { add(PlanItem(Icons.Filled.Map, "Best areas to stay", PlanRows.WHERE_TO_STAY, it, "where_to_stay")) }
        add(PlanItem(Icons.Filled.Luggage, "Ski trip packing list", PlanRows.PACKING, "/guides/ski-trip-packing-list", "packing_list"))
        add(PlanItem(Icons.Filled.AcUnit, "What to wear skiing", PlanRows.WEAR, "/guides/what-to-wear-skiing", "what_to_wear"))
        add(PlanItem(Icons.Filled.Star, "Gear reviewers like", PlanRows.GEAR, gearPath(m.feed), "gear"))
    }
    Column(Modifier.padding(top = 12.dp)) {
        Text("PLAN THE TRIP", color = Brand.label, fontSize = 11.sp, fontWeight = FontWeight.Black)
        rows.forEachIndexed { i, r ->
            PlanRow(r.icon, r.title, r.detail, first = i == 0) {
                Analytics.capture(if (r.key == "stay") "stay_tapped" else "plan_link_tapped", mapOf("resort" to pick.slug, "from" to "plan", "link" to r.key))
                open(r.path)
            }
            if (i in 1 until rows.size - 1) HorizontalDivider(color = Color.White.copy(alpha = 0.1f))
        }
    }
}

private class PlanItem(val icon: ImageVector, val title: String, val detail: String?, val path: String, val key: String)

// The one-line previews under the "Plan the trip" rows, shared by the Plan tab and the trip page.
object PlanRows {
    const val WHERE_TO_STAY = "Where to base yourself"
    const val PACKING = "What to bring"
    const val WEAR = "Layers for cold days"
    const val GEAR = "Picks with strong reviews"
}

// One "Plan the trip" row. The first (places to stay) stands out: it's the one to do first.
@Composable
fun PlanRow(icon: ImageVector, title: String, detail: String?, first: Boolean, onClick: () -> Unit) {
    val shape = RoundedCornerShape(14.dp)
    Row(Modifier.fillMaxWidth().padding(bottom = if (first) 6.dp else 0.dp).clip(shape)
        .background(if (first) Color.White.copy(alpha = 0.14f) else Color.Transparent, shape)
        .clickable(onClick = onClick).padding(horizontal = if (first) 12.dp else 0.dp, vertical = 10.dp),
        verticalAlignment = Alignment.CenterVertically) {
        Icon(icon, null, Modifier.size(20.dp), tint = if (first) Color.White else Brand.label)
        Column(Modifier.weight(1f).padding(start = 12.dp)) {
            Text(title, fontSize = 15.sp, fontWeight = if (first) FontWeight.Bold else FontWeight.SemiBold)
            detail?.let { Text(it, color = Brand.label, fontSize = 12.sp) }
        }
        Icon(Icons.Filled.ChevronRight, null, Modifier.size(18.dp), tint = if (first) Color.White else Brand.muted)
    }
}

private fun footnote(f: PlanFeed, crew: Boolean): String {
    if (f.forecast) return "Ranked by the snow forecast for ${dateRange(f.whenDates)}${if (crew) ", resorts everyone's pass covers first" else ""}."
    return "Too far out for a forecast, so this ranks by how often it snows 1″ or more in ${f.month}, measured at nearby snow stations. " +
        "Your trip page switches to the live forecast 14 days before."
}
