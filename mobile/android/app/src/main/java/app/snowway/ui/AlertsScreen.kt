package app.snowway.ui

import android.Manifest
import android.content.Context
import android.content.Intent
import android.os.Build
import android.provider.Settings
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.ExperimentalFoundationApi
import androidx.compose.foundation.clickable
import androidx.compose.foundation.combinedClickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowRight
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.material3.pulltorefresh.PullToRefreshBox
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.compose.LocalLifecycleOwner
import androidx.lifecycle.repeatOnLifecycle
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import java.time.Duration
import java.time.OffsetDateTime

// Alerts, like the iPhone app's: what this phone gets (big storms, resorts, the Thursday report, gear sales), the
// alerts it got lately, and your pass. Every change goes to the same endpoints the website uses.
// Free follows 3 resorts; Plus follows every resort and adds your own inches and the 5 AM overnight total per resort.
@OptIn(ExperimentalMaterial3Api::class, ExperimentalFoundationApi::class)
@Composable
fun AlertsScreen(back: () -> Unit, open: (String) -> Unit) {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    var settings by remember { mutableStateOf(Push.savedCopy()) }
    var inbox by remember { mutableStateOf<List<Push.InboxItem>>(emptyList()) }
    var fresh by remember { mutableStateOf(setOf<Int>()) }
    var failed by remember { mutableStateOf(false) }
    var refreshing by remember { mutableStateOf(false) }
    var busy by remember { mutableStateOf(setOf<String>()) }
    var actionFailed by remember { mutableStateOf(false) }
    var blocked by remember { mutableStateOf(Push.blocked(context)) }
    var adding by remember { mutableStateOf(false) }
    var pass by remember { mutableStateOf(Prefs.pass) }
    var clearing by remember { mutableStateOf(false) }
    var menuFor by remember { mutableStateOf<Int?>(null) }

    // Tapping an alert: its dot goes, then its page opens.
    fun openItem(item: Push.InboxItem) {
        fresh = fresh - item.id
        Analytics.capture("alert_opened", mapOf("url" to (item.url ?: "")))
        scope.launch { Push.markSeen(listOf(item.id)) }
        item.url?.let(open)
    }

    // Delete one alert from the list, or all of them. Settings don't change.
    fun remove(items: List<Push.InboxItem>, all: Boolean = false) {
        val ids = items.map { it.id }.toSet()
        inbox = inbox.filter { it.id !in ids }
        fresh = fresh - ids
        scope.launch { Push.clear(if (all) null else ids.toList()) }
    }

    suspend fun load() {
        blocked = Push.blocked(context)
        val s = Push.settings()
        if (s == null) { failed = settings == null; return }
        settings = s; failed = false
        Push.inbox()?.let { items -> inbox = items; fresh = fresh + items.filter { !it.seen }.map { it.id } }
        if (inbox.any { !it.seen }) Push.markSeen()
    }

    // Plus on one resort: your own inches, or the 5 AM overnight total.
    suspend fun tune(a: Push.Followed, threshold: Int? = null, overnight: Boolean? = null) {
        val rid = a.resortId ?: return
        if (a.id in busy) return
        busy = busy + a.id; actionFailed = false
        if (Push.enable(rid, threshold = threshold, overnight = overnight)) {
            Analytics.capture("plus_feature_used", mapOf("feature" to if (overnight != null) "overnight" else "inches", "threshold" to (threshold ?: 0), "overnight" to (overnight ?: false)))
            load()
        } else actionFailed = true
        busy = busy - a.id
    }

    suspend fun toggle(id: String, on: Boolean, resortId: Int? = null) {
        if (id in busy) return
        busy = busy + id; actionFailed = false
        val ok = if (on) Push.enable(resortId) else Push.disable(resortId)
        if (ok) {
            Analytics.capture(if (on) "alert_turned_on" else "alert_turned_off", mapOf("resort_id" to (resortId?.toString() ?: "all"), "from" to "alerts"))
            load()
        } else actionFailed = true
        busy = busy - id
    }

    // Android 13+: the notification prompt first, then the "anywhere" alert.
    val ask = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        Prefs.askedAlerts = true
        blocked = Push.blocked(context)
        if (granted) scope.launch { toggle("resort:all", true) }
    }
    fun turnOnAnywhere() {
        if (Push.allowed(context)) scope.launch { toggle("resort:all", true) }
        else if (Build.VERSION.SDK_INT >= 33 && !Prefs.askedAlerts) ask.launch(Manifest.permission.POST_NOTIFICATIONS)
        else openNotificationSettings(context)
    }

    // Reload whenever the screen comes back (from Android settings, say).
    val lifecycle = LocalLifecycleOwner.current.lifecycle
    LaunchedEffect(Unit) { Analytics.screen("alerts"); lifecycle.repeatOnLifecycle(Lifecycle.State.RESUMED) { load() } }

    val s = settings
    PullToRefreshBox(refreshing, { scope.launch { refreshing = true; load(); refreshing = false } }, Modifier.fillMaxSize().background(Brand.ink)) {
        Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(horizontal = 16.dp), verticalArrangement = Arrangement.spacedBy(18.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                IconButton(back, Modifier.offset(x = (-12).dp)) { Icon(Icons.AutoMirrored.Filled.ArrowBack, "Back") }
                Text("Alerts", fontSize = 34.sp, fontWeight = FontWeight.Bold)
            }
            when {
                s == null && failed -> Column(horizontalAlignment = Alignment.CenterHorizontally, modifier = Modifier.fillMaxWidth().padding(top = 30.dp)) {
                    Text("Can't load your alerts right now.", fontWeight = FontWeight.SemiBold)
                    TextButton({ scope.launch { load() } }) { Text("Try again", color = Brand.snow) }
                }
                s == null -> LoadingBlock()
                else -> {
                    // After a no: the way to Android settings. Before any alert: a soft ask with an example.
                    if (blocked) AlertCard {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Icon(Icons.Default.NotificationsOff, null, tint = Brand.amber)
                            Text("Notifications are off for SnowWay", Modifier.padding(start = 8.dp), color = Brand.amber, fontWeight = FontWeight.Bold, fontSize = 17.sp)
                        }
                        Text("Turn them on in Settings to hear about big storms.", color = Brand.label, fontSize = 15.sp)
                        WhiteButton("Open Settings") { openNotificationSettings(context) }
                    } else if (s.alerts.isEmpty()) AlertCard {
                        Text("Hear about big storms first", fontSize = 24.sp, fontWeight = FontWeight.ExtraBold)
                        Text("One notification when a big storm lines up. No spam.", color = Brand.label, fontSize = 15.sp)
                        ExampleAlert()
                        WhiteButton(if (!Push.allowed(context)) "Continue" else "Turn on powder alerts", busy = "resort:all" in busy) { turnOnAnywhere() }
                        if (actionFailed) Text("That didn't go through. Check your signal and try again.", color = Brand.amber, fontSize = 13.sp)
                    }

                    if (clearing) AlertDialog(
                        onDismissRequest = { clearing = false },
                        title = { Text("Clear all recent alerts?") },
                        text = { Text("Your alert settings stay as they are.") },
                        confirmButton = { TextButton({ clearing = false; remove(inbox, all = true) }) { Text("Clear all") } },
                        dismissButton = { TextButton({ clearing = false }) { Text("Cancel") } },
                    )
                    if (inbox.isNotEmpty()) AlertCard(spacing = 0.dp) {
                        Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                            SectionLabel("Recent alerts", Modifier.weight(1f))
                            TextButton({ clearing = true }) { Text("Clear all", color = Brand.label, fontSize = 13.sp, fontWeight = FontWeight.SemiBold) }
                        }
                        inbox.take(8).forEachIndexed { i, item ->
                            Box {
                            Row(Modifier.fillMaxWidth().combinedClickable(onClick = { openItem(item) }, onLongClick = { menuFor = item.id }, onLongClickLabel = "Options").padding(vertical = 12.dp)) {
                                Box(Modifier.padding(top = 7.dp, end = 12.dp).size(8.dp).background(if (item.id in fresh) Brand.snow else Color.Transparent, CircleShape))
                                Column(Modifier.weight(1f)) {
                                    Text(item.title, fontWeight = FontWeight.SemiBold)
                                    item.body?.let { Text(it, color = Brand.label, fontSize = 14.sp) }
                                    Text(ago(item.at), color = Brand.muted, fontSize = 12.sp)
                                }
                                if (item.url != null) Icon(Icons.AutoMirrored.Filled.KeyboardArrowRight, null, Modifier.padding(top = 2.dp), tint = Brand.muted)
                            }
                            DropdownMenu(expanded = menuFor == item.id, onDismissRequest = { menuFor = null }) {
                                if (item.url != null) DropdownMenuItem(text = { Text("Open") }, onClick = { menuFor = null; openItem(item) })
                                DropdownMenuItem(text = { Text("Delete") }, leadingIcon = { Icon(Icons.Default.Delete, null) }, onClick = { menuFor = null; remove(listOf(item)) })
                            }
                            }
                            if (i < minOf(inbox.size, 8) - 1) HorizontalDivider(color = Color.White.copy(alpha = 0.1f))
                        }
                    }

                    AlertCard(spacing = 0.dp) {
                        SectionLabel("What you get")
                        val none = s.alerts.isEmpty()
                        SettingSwitch("Biggest storms anywhere", "When a big storm lines up at any resort", s.alerts.any { it.isAnywhere }, "resort:all" in busy) { on ->
                            if (on) turnOnAnywhere() else scope.launch { toggle("resort:all", false) }
                        }
                        HorizontalDivider(color = Color.White.copy(alpha = 0.1f))
                        SettingSwitch("Thursday Powder Report", "The week's 3 snowiest resorts, once a week", s.weekly, "weekly" in busy, enabled = !none) { on ->
                            scope.launch { busy = busy + "weekly"; if (Push.set("weekly", on)) load(); busy = busy - "weekly" }
                        }
                        HorizontalDivider(color = Color.White.copy(alpha = 0.1f))
                        SettingSwitch("Big gear sales", "A few a season, delivered quietly", s.deals, "deals" in busy, enabled = !none) { on ->
                            scope.launch { busy = busy + "deals"; if (Push.set("deals", on)) load(); busy = busy - "deals" }
                        }
                        if (none) Text("Turn on powder alerts above to choose these.", Modifier.padding(bottom = 12.dp), color = Brand.muted, fontSize = 13.sp)
                    }

                    AlertCard(spacing = 0.dp) {
                        SectionLabel("Resorts")
                        val resorts = s.alerts.filter { it.resortId != null }
                        if (resorts.isEmpty()) Text("Follow a resort and hear when a storm lines up there.", Modifier.padding(bottom = 6.dp), color = Brand.label, fontSize = 15.sp)
                        resorts.forEach { a ->
                            Row(Modifier.fillMaxWidth().padding(vertical = 10.dp), verticalAlignment = Alignment.CenterVertically) {
                                Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                                    Text(a.label, fontWeight = FontWeight.SemiBold)
                                    AlertTuning(a, { v -> scope.launch { tune(a, threshold = v) } }) { scope.launch { tune(a, overnight = !(a.overnight ?: false)) } }
                                }
                                if (a.id in busy) CircularProgressIndicator(Modifier.size(20.dp), color = Color.White, strokeWidth = 2.dp)
                                else TextButton({ scope.launch { toggle(a.id, false, a.resortId) } }) { Text("Turn off", color = Color.White, fontWeight = FontWeight.SemiBold) }
                            }
                            HorizontalDivider(color = Color.White.copy(alpha = 0.1f))
                        }
                        // A 4th resort: Plus follows every resort.
                        Row(Modifier.fillMaxWidth().clickable { if (Plus.active || resorts.size < Plus.FREE_RESORT_ALERTS) adding = true else Plus.gate("alerts_limit") }
                            .padding(vertical = 14.dp), verticalAlignment = Alignment.CenterVertically) {
                            Icon(Icons.Default.AddCircle, null, tint = Color.White)
                            Text("Add a resort", Modifier.padding(start = 10.dp), fontWeight = FontWeight.SemiBold)
                        }
                    }

                    PlusCard()

                    AlertCard {
                        SectionLabel("Your ski pass")
                        Text("Powder and Near me put the resorts you can ski first.", color = Brand.label, fontSize = 15.sp)
                        Row(Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                            Prefs.passes.forEach { (key, name) ->
                                val on = key == pass
                                Text(name, Modifier.clip(RoundedCornerShape(50)).background(if (on) Brand.ice else Color.White.copy(alpha = 0.08f))
                                    .border(1.dp, if (on) Color.Transparent else Color.White.copy(alpha = 0.14f), RoundedCornerShape(50))
                                    .clickable { pass = key; Prefs.pass = key; Analytics.capture("pass_changed", mapOf("pass" to (key ?: "all"), "from" to "alerts")) }
                                    .padding(horizontal = 14.dp, vertical = 8.dp),
                                    color = if (on) Brand.ink else Color.White, fontWeight = FontWeight.SemiBold, fontSize = 14.sp)
                            }
                        }
                    }
                }
            }
            Spacer(Modifier.height(24.dp))
        }
    }

    if (adding) AddResortAlert(close = { adding = false }) { row ->
        adding = false
        scope.launch {
            // The resort's id comes from its forecast (search results don't carry it).
            val id = runCatching { Api.forecast(row.slug).id }.getOrNull()
            if (id == null) { actionFailed = true; return@launch }
            if (Push.allowed(context)) toggle("resort:$id", true, id)
            else if (Build.VERSION.SDK_INT >= 33 && !Prefs.askedAlerts) ask.launch(Manifest.permission.POST_NOTIFICATIONS)
            else openNotificationSettings(context)
        }
    }
}

fun openNotificationSettings(context: Context) {
    val i = if (Build.VERSION.SDK_INT >= 26) Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE, context.packageName)
            else Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, android.net.Uri.fromParts("package", context.packageName, null))
    runCatching { context.startActivity(i) }
}

// "3 hours ago", "yesterday".
private fun ago(at: String): String = runCatching {
    val mins = Duration.between(OffsetDateTime.parse(at), OffsetDateTime.now()).toMinutes()
    when {
        mins < 1 -> "just now"
        mins < 60 -> "$mins min ago"
        mins < 24 * 60 -> "${mins / 60} hr ago"
        mins < 48 * 60 -> "yesterday"
        else -> "${mins / (24 * 60)} days ago"
    }
}.getOrDefault("")

@Composable
private fun AlertCard(spacing: androidx.compose.ui.unit.Dp = 12.dp, content: @Composable ColumnScope.() -> Unit) {
    Column(Modifier.fillMaxWidth().glassCard(22.dp).padding(horizontal = 16.dp, vertical = 14.dp), verticalArrangement = Arrangement.spacedBy(spacing), content = content)
}

@Composable
private fun WhiteButton(label: String, busy: Boolean = false, onClick: () -> Unit) {
    Button(onClick, Modifier.fillMaxWidth().height(50.dp), enabled = !busy, shape = RoundedCornerShape(14.dp),
        colors = ButtonDefaults.buttonColors(containerColor = Color.White, contentColor = Brand.ink, disabledContainerColor = Color.White.copy(alpha = 0.6f))) {
        if (busy) CircularProgressIndicator(Modifier.size(18.dp), color = Brand.ink, strokeWidth = 2.dp) else Text(label, fontWeight = FontWeight.Bold, fontSize = 16.sp)
    }
}

@Composable
private fun SettingSwitch(title: String, detail: String, on: Boolean, busy: Boolean, enabled: Boolean = true, change: (Boolean) -> Unit) {
    Row(Modifier.fillMaxWidth().padding(vertical = 10.dp), verticalAlignment = Alignment.CenterVertically) {
        Column(Modifier.weight(1f)) {
            Text(title, fontWeight = FontWeight.SemiBold, color = if (enabled) Color.White else Brand.muted)
            Text(detail, color = Brand.muted, fontSize = 13.sp)
        }
        if (busy) CircularProgressIndicator(Modifier.size(20.dp), color = Color.White, strokeWidth = 2.dp)
        else Switch(on, change, enabled = enabled, colors = SwitchDefaults.colors(checkedTrackColor = Brand.snow, checkedThumbColor = Brand.ink,
            uncheckedTrackColor = Color.White.copy(alpha = 0.12f), uncheckedThumbColor = Brand.label, uncheckedBorderColor = Brand.line))
    }
}

@Composable
private fun ExampleAlert() {
    Row(Modifier.fillMaxWidth().background(Color.White.copy(alpha = 0.10f), RoundedCornerShape(18.dp)).padding(12.dp), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
        Box(Modifier.size(40.dp).background(Brand.snow, RoundedCornerShape(9.dp)), contentAlignment = Alignment.Center) { Icon(Icons.Default.AcUnit, null, tint = Brand.ink) }
        Column {
            Text("SnowWay", fontSize = 12.sp, color = Brand.muted, fontWeight = FontWeight.SemiBold)
            Text("Big storm lining up", fontWeight = FontWeight.SemiBold)
            Text("Tap for the forecast and places to stay.", fontSize = 14.sp, color = Brand.label)
        }
    }
}

// Follow one more resort: type its name, tap it.
@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun AddResortAlert(close: () -> Unit, pick: (PowderRow) -> Unit) {
    var query by remember { mutableStateOf("") }
    var results by remember { mutableStateOf<List<PowderRow>>(emptyList()) }
    LaunchedEffect(query) {
        if (query.trim().length < 2) { results = emptyList(); return@LaunchedEffect }
        delay(250)
        results = runCatching { Api.search(query.trim()) }.getOrDefault(emptyList())
    }
    ModalBottomSheet(close, sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true), containerColor = Brand.card) {
        Text("Add a resort alert", Modifier.padding(horizontal = 20.dp), fontSize = 20.sp, fontWeight = FontWeight.Bold)
        OutlinedTextField(query, { query = it }, Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 12.dp),
            placeholder = { Text("Search resorts") }, singleLine = true, shape = RoundedCornerShape(14.dp),
            leadingIcon = { Icon(Icons.Default.Search, null, tint = Brand.muted) },
            colors = OutlinedTextFieldDefaults.colors(unfocusedBorderColor = Brand.line, focusedBorderColor = Brand.snow))
        LazyColumn(Modifier.fillMaxWidth().heightIn(min = 200.dp), contentPadding = PaddingValues(bottom = 32.dp)) {
            if (query.trim().length < 2) item { Text("Type a resort's name to follow it.", Modifier.padding(20.dp), color = Brand.label) }
            items(results, key = { it.slug }) { r ->
                Row(Modifier.fillMaxWidth().clickable { pick(r) }.padding(horizontal = 20.dp, vertical = 12.dp), verticalAlignment = Alignment.CenterVertically) {
                    Icon(Icons.Default.Landscape, null, tint = Brand.snow)
                    Column(Modifier.padding(start = 14.dp)) { Text(r.name); Text(r.region, fontSize = 13.sp, color = Brand.label) }
                }
            }
        }
    }
}

// Plus on each resort: your own inches, and the 5 AM overnight total. Free shows them locked, with the way to Plus.
@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun AlertTuning(a: Push.Followed, setInches: (Int) -> Unit, toggleOvernight: () -> Unit) {
    val inches = a.thresholdInches ?: 6
    val overnight = (a.overnight ?: false) && Plus.active
    var picking by remember { mutableStateOf(false) }
    FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Box {
            TuningPill(Icons.Default.AcUnit, "$inches″+ in 3 days", on = true, locked = !Plus.active) { if (Plus.active) picking = true else Plus.gate("alerts_inches") }
            DropdownMenu(picking, { picking = false }) {
                listOf(2, 4, 6, 8, 12, 18, 24).forEach { v ->
                    DropdownMenuItem({ Text("$v″ or more", fontWeight = if (v == inches) FontWeight.Bold else FontWeight.Normal) }, { picking = false; if (v != inches) setInches(v) })
                }
            }
        }
        TuningPill(Icons.Default.WbTwilight, "5 AM overnight total", on = overnight, locked = !Plus.active) { if (Plus.active) toggleOvernight() else Plus.gate("alerts_overnight") }
    }
}

@Composable
private fun TuningPill(icon: androidx.compose.ui.graphics.vector.ImageVector, text: String, on: Boolean, locked: Boolean, tap: () -> Unit) {
    Row(Modifier.clip(RoundedCornerShape(50)).background(if (on && !locked) Brand.snow.copy(alpha = 0.18f) else Color.White.copy(alpha = 0.06f))
        .border(1.dp, if (on && !locked) Brand.snow.copy(alpha = 0.5f) else Color.White.copy(alpha = 0.14f), RoundedCornerShape(50))
        .clickable(onClick = tap).padding(horizontal = 10.dp, vertical = 6.dp), verticalAlignment = Alignment.CenterVertically) {
        Icon(icon, null, Modifier.size(14.dp), tint = if (on && !locked) Brand.snow else Brand.muted)
        Text(text, Modifier.padding(start = 6.dp), color = if (locked) Brand.muted else Color.White, fontSize = 12.sp, fontWeight = FontWeight.SemiBold)
        if (locked) Text("PLUS", Modifier.padding(start = 6.dp).background(Brand.snow, RoundedCornerShape(4.dp)).padding(horizontal = 4.dp, vertical = 1.dp), color = Brand.ink, fontSize = 9.sp, fontWeight = FontWeight.Black)
    }
}
