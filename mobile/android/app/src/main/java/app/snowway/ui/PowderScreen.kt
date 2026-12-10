package app.snowway.ui

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.KeyboardArrowDown
import androidx.compose.material.icons.filled.Notifications
import androidx.compose.material.icons.filled.Place
import androidx.compose.material.icons.filled.Search
import androidx.compose.material3.*
import androidx.compose.material3.pulltorefresh.PullToRefreshBox
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

// The home tab: every resort ranked by the next 7 days of snow, filtered to your pass.
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun PowderScreen(openAlerts: () -> Unit, open: (String) -> Unit) {
    var pass by remember { mutableStateOf(Prefs.pass) }
    var rows by remember { mutableStateOf(Api.saved("powder-${Prefs.pass ?: "all"}") { Api.json.decodeFromString(PowderFeed.serializer(), it) }?.resorts ?: emptyList()) }
    var loading by remember { mutableStateOf(false) }
    var failed by remember { mutableStateOf(false) }
    var query by remember { mutableStateOf("") }
    var results by remember { mutableStateOf<List<PowderRow>>(emptyList()) }
    val scope = rememberCoroutineScope()

    suspend fun load() {
        loading = true
        runCatching { Api.powder(pass) }.onSuccess { rows = it.resorts; failed = false }.onFailure { failed = rows.isEmpty() }
        loading = false
    }
    LaunchedEffect(pass) { load() }
    LaunchedEffect(query) {
        if (query.length < 2) { results = emptyList(); return@LaunchedEffect }
        delay(250)
        results = runCatching { Api.search(query) }.getOrDefault(emptyList())
    }

    PullToRefreshBox(isRefreshing = loading && rows.isNotEmpty(), onRefresh = { scope.launch { load() } }) {
        LazyColumn(Modifier.fillMaxSize(), contentPadding = PaddingValues(start = 16.dp, end = 16.dp, top = 8.dp, bottom = 24.dp)) {
            item {
                Row(Modifier.fillMaxWidth().padding(vertical = 8.dp), verticalAlignment = Alignment.CenterVertically) {
                    Text("Powder", fontSize = 34.sp, fontWeight = FontWeight.Bold, modifier = Modifier.weight(1f))
                    IconButton(openAlerts) { Icon(Icons.Default.Notifications, "Alerts", tint = Color.White) }
                    PassMenu(pass) { pass = it; Prefs.pass = it; Analytics.capture("pass_changed", mapOf("pass" to (it ?: "all"))) }
                }
                OutlinedTextField(
                    query, { query = it }, Modifier.fillMaxWidth().padding(bottom = 12.dp),
                    placeholder = { Text("Find a resort") }, singleLine = true, shape = RoundedCornerShape(14.dp),
                    leadingIcon = { Icon(Icons.Default.Search, null, tint = Brand.muted) },
                    colors = OutlinedTextFieldDefaults.colors(unfocusedBorderColor = Brand.line, focusedBorderColor = Brand.snow),
                )
            }
            if (query.length >= 2) {
                itemsIndexed(results, key = { _, r -> "s-" + r.slug }) { _, r ->
                    Column(Modifier.fillMaxWidth().clickable { open(r.slug) }.padding(vertical = 12.dp)) {
                        Text(r.name, fontWeight = FontWeight.SemiBold)
                        Text(r.region, color = Brand.muted, fontSize = 13.sp)
                    }
                    HorizontalDivider(color = Color.White.copy(alpha = 0.08f))
                }
                return@LazyColumn
            }
            if (rows.isEmpty()) {
                item { if (failed) Text("Can't reach SnowWay. Pull down to try again.", color = Brand.muted, modifier = Modifier.padding(24.dp)) else LoadingBlock() }
                return@LazyColumn
            }
            item { Hero(rows.first(), pass) { open(rows.first().slug) } }
            item { Spacer(Modifier.height(16.dp)) }
            itemsIndexed(rows.drop(1), key = { _, r -> r.slug }) { i, r -> RankRow(i + 2, r) { open(r.slug) } }
        }
    }
}

@Composable
private fun PassMenu(pass: String?, pick: (String?) -> Unit) {
    var shown by remember { mutableStateOf(false) }
    Box {
        FilledTonalButton(onClick = { shown = true }, colors = ButtonDefaults.filledTonalButtonColors(containerColor = Color.White.copy(alpha = 0.1f), contentColor = Color.White)) {
            Text(Prefs.passName(pass), fontSize = 14.sp); Icon(Icons.Default.KeyboardArrowDown, null, Modifier.size(18.dp))
        }
        DropdownMenu(shown, { shown = false }) {
            Prefs.passes.forEach { (key, name) -> DropdownMenuItem(text = { Text(name) }, onClick = { shown = false; pick(key) }) }
        }
    }
}

// The snowiest resort this week, big.
@Composable
private fun Hero(r: PowderRow, pass: String?, onClick: () -> Unit) {
    Column(Modifier.fillMaxWidth().glassCard(24.dp).clickable(onClick = onClick).padding(18.dp)) {
        Text(if (pass == null) "MOST SNOW THIS WEEK" else "MOST SNOW ON ${Prefs.passName(pass).uppercase()}", color = Brand.muted, fontSize = 11.sp, fontWeight = FontWeight.Bold, letterSpacing = 1.sp)
        Row(Modifier.fillMaxWidth().padding(top = 6.dp), verticalAlignment = Alignment.Bottom) {
            Column(Modifier.weight(1f)) {
                Text(r.name, fontSize = 24.sp, fontWeight = FontWeight.Bold, maxLines = 2, overflow = TextOverflow.Ellipsis)
                Text(r.region, color = Brand.muted, fontSize = 14.sp)
            }
            Column(horizontalAlignment = Alignment.End) {
                SnowNumber(r.week, 52)
                Text("next 7 days", color = Brand.muted, fontSize = 12.sp)
            }
        }
        r.dailyIn?.let { SnowBars(it, Modifier.padding(top = 14.dp), height = 44.dp, barWidth = 18.dp) }
    }
}

// One resort in a ranked list (Powder, Near me). Near me adds the miles; a picked place shows a pin instead of a rank.
@Composable
fun RankRow(rank: Int, r: PowderRow, pinned: Boolean = false, onClick: () -> Unit) {
    Row(Modifier.fillMaxWidth().clickable(onClick = onClick).padding(vertical = 12.dp), verticalAlignment = Alignment.CenterVertically) {
        if (pinned) Icon(Icons.Default.Place, "Your pick", Modifier.width(28.dp).size(18.dp), tint = Brand.snow)
        else Text("$rank", color = Brand.muted, fontSize = 13.sp, modifier = Modifier.width(28.dp))
        Column(Modifier.weight(1f)) {
            Text(r.name, fontWeight = FontWeight.SemiBold, maxLines = 1, overflow = TextOverflow.Ellipsis)
            Text(listOfNotNull(r.region.ifEmpty { null }, r.miles?.takeIf { !pinned }?.let { "$it mi" }).joinToString(" · "), color = Brand.muted, fontSize = 13.sp, maxLines = 1)
        }
        r.dailyIn?.let { SnowBars(it, Modifier.padding(horizontal = 10.dp)) }
        Text("${r.week}″", color = Brand.snow, fontWeight = FontWeight.Bold, fontSize = 18.sp, modifier = Modifier.widthIn(min = 44.dp))
    }
    HorizontalDivider(color = Color.White.copy(alpha = 0.08f))
}
