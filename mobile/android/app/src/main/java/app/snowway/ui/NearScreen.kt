package app.snowway.ui

import android.Manifest
import android.content.Intent
import android.net.Uri
import android.provider.Settings
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material.icons.outlined.LocationOn
import androidx.compose.material3.*
import androidx.compose.material3.pulltorefresh.PullToRefreshBox
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.serialization.Serializable
import java.io.File
import java.util.TimeZone

// Near me, never empty, like the iPhone app. Before you share your location it guesses roughly where you are from the
// phone's time zone. With your location: resorts within 300 miles ranked by snow, or, if you live far from the
// mountains (most people do), the closest mountains at any distance. Or pick a ski town or a resort to measure from.
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun NearScreen(open: (String) -> Unit) {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    val pass = Prefs.pass
    val saved = remember { NearSnapshot.read()?.takeIf { it.pass == (pass ?: "all") } } // only a list for the pass you have now
    var home by remember { mutableStateOf(NearHome.saved()) }
    var rows by remember { mutableStateOf(saved?.rows.orEmpty()) }
    var far by remember { mutableStateOf(saved?.far ?: false) }
    var source by remember { mutableStateOf(home?.let { Source.Chosen(it.name) } ?: saved?.let { if (it.located) Source.Located else Source.Guess(it.place) } ?: Source.Guess("")) }
    var loading by remember { mutableStateOf(false) }
    var failed by remember { mutableStateOf(false) }
    var allowed by remember { mutableStateOf(PhoneLocation.allowed(context)) }
    var picking by remember { mutableStateOf(false) }
    val locationOff = !allowed && Prefs.askedLocation

    suspend fun load(lat: Double, lng: Double, from: Source) {
        loading = true
        runCatching {
            var feed = Api.powder(pass, lat, lng, limit = 30)
            var isFar = false
            if (feed.resorts.size < 4) { feed = Api.powder(pass, lat, lng, nearest = true, limit = 15); isFar = true }
            feed to isFar
        }.onSuccess { (feed, isFar) ->
            rows = feed.resorts; far = isFar; source = from; failed = false
            NearSnapshot(feed.resorts, isFar, from.place, from == Source.Located, pass ?: "all").write()
        }.onFailure { failed = rows.isEmpty() }
        loading = false
    }

    suspend fun refresh() {
        home?.let { load(it.lat, it.lng, Source.Chosen(it.name)); return }
        if (PhoneLocation.allowed(context)) {
            if (rows.isEmpty()) TimeZoneCity.guess().let { load(it.lat, it.lng, Source.Guess(it.name)) } // something to look at meanwhile
            PhoneLocation.current(context)?.let { load(it.latitude, it.longitude, Source.Located); return }
        }
        val g = TimeZoneCity.guess()
        load(g.lat, g.lng, if (locationOff) Source.Denied else Source.Guess(g.name))
    }

    val ask = rememberLauncherForActivityResult(ActivityResultContracts.RequestMultiplePermissions()) { result ->
        Prefs.askedLocation = true
        allowed = result.values.any { it }
        Analytics.capture("near_location", mapOf("result" to if (allowed) "on" else "declined"))
        scope.launch { refresh() }
    }

    LaunchedEffect(home, allowed) { refresh() }

    PullToRefreshBox(isRefreshing = loading && rows.isNotEmpty(), onRefresh = { scope.launch { refresh() } }) {
        LazyColumn(Modifier.fillMaxSize(), contentPadding = PaddingValues(start = 16.dp, end = 16.dp, top = 8.dp, bottom = 24.dp)) {
            item {
                Row(Modifier.fillMaxWidth().padding(vertical = 8.dp), verticalAlignment = Alignment.CenterVertically) {
                    Text("Near me", fontSize = 34.sp, fontWeight = FontWeight.Bold, modifier = Modifier.weight(1f))
                    PlaceButton(source) { picking = true }
                }
            }
            if (rows.isEmpty()) {
                item { if (failed) Text("Can't reach SnowWay. Pull down to try again.", color = Brand.muted, modifier = Modifier.padding(24.dp)) else LoadingBlock() }
                return@LazyColumn
            }
            // Before we know where you are: a short ask. Location off: how to turn it on. Located or picked: nothing.
            if (source != Source.Located && home == null) item {
                LocationCard(locationOff) {
                    if (locationOff) context.startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", context.packageName, null)))
                    else ask.launch(arrayOf(Manifest.permission.ACCESS_COARSE_LOCATION, Manifest.permission.ACCESS_FINE_LOCATION))
                }
            }
            item {
                val place = when (val s = source) { Source.Located -> "you"; Source.Denied -> "your area"; else -> s.place.ifEmpty { "your area" } }
                Column(Modifier.padding(top = 14.dp, bottom = 6.dp)) {
                    Text(if (far) "The closest mountains to $place" else if (source == Source.Located) "Within 300 miles, most snow first" else "Near $place, most snow first",
                        fontSize = 20.sp, fontWeight = FontWeight.Bold)
                    if (far) Text(if (home == null) "Nearest first. Far from the snow? Tap the place above to pick a ski town." else "Nearest first, with this week's snow.",
                        fontSize = 13.sp, color = Brand.label)
                }
            }
            // The place you picked comes first (the resort within 10 miles of it), then everything nearby by most snow.
            val pinned = if (home != null) rows.filter { (it.miles ?: 99) <= 10 }.minByOrNull { it.miles ?: 99 } else null
            pinned?.let { p -> item(key = "pin-" + p.slug) { RankRow(0, p, pinned = true) { open(p.slug) } } }
            itemsIndexed(rows.filter { it.slug != pinned?.slug }, key = { _, r -> r.slug }) { i, r -> RankRow(i + 1, r) { open(r.slug) } }
        }
    }

    if (picking) PlacePicker(home, close = { picking = false }) { place ->
        Analytics.capture("near_place_picked", mapOf("place" to (place?.name ?: "my_location")))
        picking = false
        NearHome.save(place); home = place; rows = emptyList()
        if (place == null && !PhoneLocation.allowed(context) && !Prefs.askedLocation)
            ask.launch(arrayOf(Manifest.permission.ACCESS_COARSE_LOCATION, Manifest.permission.ACCESS_FINE_LOCATION))
    }
}

private sealed class Source(val place: String) {
    data object Located : Source("")
    data object Denied : Source("")
    class Guess(city: String) : Source(city) { override fun equals(other: Any?) = other is Guess && other.place == place; override fun hashCode() = place.hashCode() }
    class Chosen(name: String) : Source(name) { override fun equals(other: Any?) = other is Chosen && other.place == place; override fun hashCode() = place.hashCode() }
}

// Where the list is measured from, and the way to change it.
@Composable
private fun PlaceButton(source: Source, onClick: () -> Unit) {
    val (icon, name) = when (source) {
        Source.Located -> Icons.Default.MyLocation to "My location"
        Source.Denied -> Icons.Default.LocationDisabled to "Your area"
        is Source.Chosen -> Icons.Default.Place to source.place
        is Source.Guess -> Icons.Outlined.LocationOn to (if (source.place.isEmpty()) "Your area" else "Near ${source.place}")
    }
    FilledTonalButton(onClick, Modifier.widthIn(max = 200.dp),
        colors = ButtonDefaults.filledTonalButtonColors(containerColor = Color.White.copy(alpha = 0.1f), contentColor = Color.White)) {
        Icon(icon, null, Modifier.size(16.dp), tint = Brand.snow)
        Spacer(Modifier.width(6.dp))
        Text(name, fontSize = 14.sp, maxLines = 1, overflow = TextOverflow.Ellipsis, modifier = Modifier.weight(1f, fill = false))
        Icon(Icons.Default.KeyboardArrowDown, null, Modifier.size(18.dp))
    }
}

@Composable
private fun LocationCard(off: Boolean, onClick: () -> Unit) {
    Row(Modifier.fillMaxWidth().padding(top = 4.dp).glassCard(20.dp).padding(14.dp), verticalAlignment = Alignment.CenterVertically) {
        Box(Modifier.size(44.dp).background(Color.White.copy(alpha = 0.1f), CircleShape), contentAlignment = Alignment.Center) {
            Icon(if (off) Icons.Default.LocationDisabled else Icons.Default.NearMe, null, tint = Color.White)
        }
        Column(Modifier.weight(1f).padding(horizontal = 12.dp)) {
            Text(if (off) "Location is off" else "Exact drive distances", fontSize = 15.sp, fontWeight = FontWeight.Bold)
            Text(if (off) "Turn it on in Settings for exact drive distances." else "Used only to find the mountains near you.", fontSize = 13.sp, color = Brand.label)
        }
        Button(onClick, shape = RoundedCornerShape(12.dp), contentPadding = PaddingValues(horizontal = 14.dp),
            colors = ButtonDefaults.buttonColors(containerColor = Color.White, contentColor = Brand.ink)) {
            Text(if (off) "Settings" else "Continue", fontWeight = FontWeight.Bold)
        }
    }
}

// Pick where Near me measures from: your location, a ski town, or any resort.
@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun PlacePicker(current: NearHome?, close: () -> Unit, pick: (NearHome?) -> Unit) {
    var query by remember { mutableStateOf("") }
    var results by remember { mutableStateOf<List<PowderRow>>(emptyList()) }
    LaunchedEffect(query) {
        if (query.trim().length < 2) { results = emptyList(); return@LaunchedEffect }
        delay(250)
        results = runCatching { Api.search(query.trim()) }.getOrDefault(emptyList()).filter { it.lat != null && it.lng != null }
    }
    ModalBottomSheet(close, sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true), containerColor = Brand.card) {
        Text("Show mountains near", Modifier.padding(horizontal = 20.dp), fontSize = 20.sp, fontWeight = FontWeight.Bold)
        OutlinedTextField(
            query, { query = it }, Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 12.dp),
            placeholder = { Text("Search resorts") }, singleLine = true, shape = RoundedCornerShape(14.dp),
            leadingIcon = { Icon(Icons.Default.Search, null, tint = Brand.muted) },
            colors = OutlinedTextFieldDefaults.colors(unfocusedBorderColor = Brand.line, focusedBorderColor = Brand.snow),
        )
        LazyColumn(Modifier.fillMaxWidth(), contentPadding = PaddingValues(bottom = 32.dp)) {
            if (query.trim().length < 2) {
                item { PickRow(Icons.Default.MyLocation, "My location", "Where your phone is", current == null) { pick(null) } }
                item { SectionLabel("Ski towns", Modifier.padding(start = 20.dp, top = 16.dp)) }
                items(NearHome.towns, key = { it.name }) { t -> PickRow(Icons.Default.Place, t.name, t.detail, current?.name == t.name) { pick(t) } }
            } else {
                items(results, key = { it.slug }) { r -> PickRow(Icons.Default.Landscape, r.name, r.region, current?.name == r.name) { pick(NearHome(r.name, r.lat!!, r.lng!!)) } }
                if (results.isEmpty()) item { Text("No resorts match \"${query.trim()}\"", Modifier.padding(20.dp), color = Brand.label) }
            }
        }
    }
}

@Composable
private fun PickRow(icon: ImageVector, title: String, detail: String, on: Boolean, onClick: () -> Unit) {
    Row(Modifier.fillMaxWidth().clickable(onClick = onClick).padding(horizontal = 20.dp, vertical = 12.dp), verticalAlignment = Alignment.CenterVertically) {
        Icon(icon, null, Modifier.size(22.dp), tint = Brand.snow)
        Column(Modifier.weight(1f).padding(start = 14.dp)) {
            Text(title, fontSize = 16.sp)
            if (detail.isNotEmpty()) Text(detail, fontSize = 13.sp, color = Brand.label)
        }
        if (on) Icon(Icons.Default.Check, "Selected", tint = Brand.snow)
    }
}

// A place you picked to measure from. Saved on this phone.
data class NearHome(val name: String, val lat: Double, val lng: Double, val detail: String = "") {
    companion object {
        fun saved(): NearHome? = Prefs.nearHome?.split('|')?.takeIf { it.size == 3 }?.let { (n, a, b) ->
            val lat = a.toDoubleOrNull(); val lng = b.toDoubleOrNull()
            if (lat != null && lng != null) NearHome(n, lat, lng) else null
        }
        fun save(h: NearHome?) { Prefs.nearHome = h?.let { "${it.name.replace("|", " ")}|${it.lat}|${it.lng}" } }

        val towns = listOf(
            NearHome("Denver", 39.74, -104.99, "Colorado Rockies"), NearHome("Vail", 39.64, -106.37, "Colorado"),
            NearHome("Salt Lake City", 40.76, -111.89, "Utah's Wasatch"), NearHome("Lake Tahoe", 39.10, -120.03, "California and Nevada"),
            NearHome("Jackson Hole", 43.48, -110.76, "Wyoming"), NearHome("Bozeman", 45.68, -111.04, "Montana"),
            NearHome("Seattle", 47.61, -122.33, "Washington Cascades"), NearHome("Vancouver", 49.28, -123.12, "BC Coast Mountains"),
            NearHome("Burlington", 44.48, -73.21, "Vermont"), NearHome("Albuquerque", 35.08, -106.65, "New Mexico"),
        )
    }
}

// The last list and how it was found, on screen before the first frame.
@Serializable
private data class NearSnapshot(val rows: List<PowderRow>, val far: Boolean, val place: String, val located: Boolean, val pass: String) {
    fun write() { runCatching { File(Api.cacheDir, "near-last.json").writeText(Api.json.encodeToString(serializer(), this)) } }
    companion object {
        fun read(): NearSnapshot? = runCatching { Api.json.decodeFromString(serializer(), File(Api.cacheDir, "near-last.json").readText()) }.getOrNull()
    }
}

// A rough "where are you" without asking: the city the phone's time zone is named for (same list as the iPhone app).
object TimeZoneCity {
    data class City(val name: String, val lat: Double, val lng: Double)
    private val cities = mapOf(
        "America/Los_Angeles" to City("Los Angeles", 34.05, -118.24), "America/Vancouver" to City("Vancouver", 49.28, -123.12),
        "America/Denver" to City("Denver", 39.74, -104.99), "America/Boise" to City("Boise", 43.62, -116.20),
        "America/Phoenix" to City("Phoenix", 33.45, -112.07), "America/Edmonton" to City("Calgary", 51.05, -114.07),
        "America/Chicago" to City("Chicago", 41.88, -87.63), "America/Winnipeg" to City("Winnipeg", 49.90, -97.14),
        "America/Detroit" to City("Detroit", 42.33, -83.05), "America/Indiana/Indianapolis" to City("Indianapolis", 39.77, -86.16),
        "America/New_York" to City("New York", 40.71, -74.01), "America/Toronto" to City("Toronto", 43.65, -79.38),
        "America/Halifax" to City("Halifax", 44.65, -63.57), "America/Anchorage" to City("Anchorage", 61.22, -149.90),
        "Pacific/Honolulu" to City("Honolulu", 21.31, -157.86), "America/Mexico_City" to City("Mexico City", 19.43, -99.13),
        "America/Santiago" to City("Santiago", -33.45, -70.67), "America/Argentina/Buenos_Aires" to City("Buenos Aires", -34.60, -58.38),
        "Europe/London" to City("London", 51.51, -0.13), "Europe/Paris" to City("Paris", 48.86, 2.35), "Europe/Zurich" to City("Zurich", 47.37, 8.54),
        "Europe/Berlin" to City("Berlin", 52.52, 13.40), "Europe/Vienna" to City("Vienna", 48.21, 16.37), "Europe/Rome" to City("Rome", 41.90, 12.50),
        "Europe/Madrid" to City("Madrid", 40.42, -3.70), "Europe/Amsterdam" to City("Amsterdam", 52.37, 4.90), "Europe/Oslo" to City("Oslo", 59.91, 10.75),
        "Europe/Stockholm" to City("Stockholm", 59.33, 18.07), "Asia/Tokyo" to City("Tokyo", 35.68, 139.69), "Asia/Seoul" to City("Seoul", 37.57, 126.98),
        "Australia/Sydney" to City("Sydney", -33.87, 151.21), "Australia/Melbourne" to City("Melbourne", -37.81, 144.96),
        "Pacific/Auckland" to City("Auckland", -36.85, 174.76),
    )

    fun guess(zone: TimeZone = TimeZone.getDefault()): City {
        cities[zone.id]?.let { return it }
        // A US zone we don't list: place it by its offset across the country. Anywhere else: the Rockies.
        val hours = zone.rawOffset / 3_600_000.0
        if (zone.id.startsWith("America/") && hours in -10.0..-4.0) {
            return City(zone.id.substringAfterLast('/').replace('_', ' '), 40.0, -75 - (-5 - hours) * 15)
        }
        return City("the Rockies", 39.74, -104.99)
    }
}
