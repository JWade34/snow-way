package app.snowway.ui

import android.Manifest
import android.annotation.SuppressLint
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import androidx.activity.compose.BackHandler
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.*
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectHorizontalDragGestures
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.content.ContextCompat
import com.google.android.gms.location.LocationServices
import com.google.android.gms.location.Priority
import kotlinx.coroutines.async
import kotlinx.coroutines.launch
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withTimeoutOrNull
import java.time.LocalDate
import java.time.format.TextStyle as DayStyle
import java.util.Locale
import kotlin.coroutines.resume
import kotlin.math.abs
import kotlin.math.sin
import kotlin.random.Random

// First launch, the same five screens as the iPhone app (2.1): touch a real resort's week, pick your pass, location,
// alerts, then your best bet this week. Skip on the first two. The location and alert screens have one Continue that
// goes straight to Android's own prompt. Ends by calling finish with a page to open (the best bet), or null.
@Composable
fun WelcomeScreen(finish: (String?) -> Unit) {
    val context = LocalContext.current
    val haptics = LocalHapticFeedback.current
    var step by rememberSaveable { mutableIntStateOf(0) }
    var pass by rememberSaveable { mutableStateOf(Prefs.pass) }
    var sample by remember { mutableStateOf<PowderRow?>(null) }
    val passTops = remember { mutableStateMapOf<String, PowderRow>() }
    var pick by remember { mutableStateOf<PowderRow?>(null) }
    var pickNear by remember { mutableStateOf(false) }
    var picked by remember { mutableStateOf<Int?>(null) } // the day under your finger on the sample chart
    var dragged by remember { mutableStateOf(false) }
    var scrubbedAt by remember { mutableLongStateOf(0L) }
    var working by remember { mutableStateOf(false) }
    val scope = rememberCoroutineScope()
    // Fetched as soon as location is allowed, so it's ready by the last screen.
    var here by remember { mutableStateOf<kotlinx.coroutines.Deferred<android.location.Location?>?>(null) }
    fun locate() { if (here == null && PhoneLocation.allowed(context)) here = scope.async { PhoneLocation.current(context) } }

    LaunchedEffect(Unit) {
        sample = runCatching { Api.powder(null, limit = 3).resorts.firstOrNull() }.getOrNull()
        for ((key, _) in Prefs.passes) {
            if (key == null) continue
            runCatching { Api.powder(key, limit = 1).resorts.firstOrNull() }.getOrNull()?.takeIf { it.week > 0 }?.let { passTops[key] = it }
        }
    }

    fun done(path: String?) {
        Prefs.welcomed = true
        finish(path)
    }

    fun next() {
        Analytics.capture("welcome_step", mapOf("step" to step + 1, "dragged" to dragged))
        haptics.performHapticFeedback(HapticFeedbackType.TextHandleMove)
        step += 1
    }

    // Android's location prompt, then on (asked once; a second request after "Don't allow" returns at once).
    val askLocation = rememberLauncherForActivityResult(ActivityResultContracts.RequestMultiplePermissions()) { result ->
        Prefs.askedLocation = true
        locate()
        Analytics.capture("welcome_location", mapOf("result" to if (result.values.any { it }) "on" else "declined"))
        working = false
        next()
    }
    // Android 13 and up ask before showing notifications. Yes turns on "biggest storms anywhere".
    val askAlerts = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { on ->
        Prefs.askedAlerts = true
        if (on) scope.launch { Push.enable(null) } // "biggest storms anywhere", like the iPhone welcome
        Analytics.capture("welcome_alerts", mapOf("result" to if (on) "on" else "declined"))
        working = false
        next()
    }

    fun forward() {
        if (working) return
        when (step) {
            0 -> next()
            1 -> { Prefs.pass = pass; Analytics.capture("pass_changed", mapOf("pass" to (pass ?: "all"), "from" to "welcome")); next() }
            2 -> if (PhoneLocation.decided(context)) { locate(); next() } else {
                working = true
                askLocation.launch(arrayOf(Manifest.permission.ACCESS_COARSE_LOCATION, Manifest.permission.ACCESS_FINE_LOCATION))
            }
            3 -> if (Build.VERSION.SDK_INT < 33 || Prefs.askedAlerts || granted(context, Manifest.permission.POST_NOTIFICATIONS)) {
                val on = Build.VERSION.SDK_INT < 33 || granted(context, Manifest.permission.POST_NOTIFICATIONS)
                if (on) scope.launch { Push.enable(null) }
                Analytics.capture("welcome_alerts", mapOf("result" to if (on) "on" else "declined"))
                next()
            } else {
                working = true
                askAlerts.launch(Manifest.permission.POST_NOTIFICATIONS)
            }
            else -> {
                Analytics.capture("welcome_reveal", mapOf("resort" to (pick?.slug ?: ""), "near" to pickNear))
                done(pick?.let { "/resorts/${it.slug}" })
            }
        }
    }

    fun back() {
        if (step <= 0 || step >= 4 || working) return // the reveal comes after the prompts: no going back
        step -= 1
        if (step == 2 && PhoneLocation.decided(context)) step = 1 // answered already: it would skip ahead again
    }

    BackHandler(enabled = step in 1..3) { back() }

    // The location screen skips itself when location was already answered.
    LaunchedEffect(step) { if (step == 2 && PhoneLocation.decided(context)) next() }

    // The reveal: near you (within a long drive) when location is on, else the snowiest on your pass anywhere.
    LaunchedEffect(step) {
        if (step != 4 || pick != null) return@LaunchedEffect
        locate()
        val spot = here?.await()
        val near = spot?.let { runCatching { Api.powder(pass, it.latitude, it.longitude, limit = 1).resorts.firstOrNull() }.getOrNull() }
        if (near != null && near.week > 0) { pick = near; pickNear = true }
        else { pick = runCatching { Api.powder(pass, limit = 1).resorts.firstOrNull() }.getOrNull(); pickNear = false }
    }

    val sampleDays = remember(sample) {
        val today = LocalDate.now()
        sample?.dailyIn.orEmpty().mapIndexed { i, v -> today.plusDays(i.toLong()).toString() to v }
    }
    val mood = picked?.let { sampleDays.getOrNull(it)?.second }?.let { if (it >= 6) Mood.Storm else if (it > 0) Mood.Snowing else Mood.Bluebird }
        ?: Mood.Snowing

    Box(
        Modifier.fillMaxSize().background(Brand.ink)
            // The bars at the top look like stories, so a swipe works like them: left is Continue (on the permission
            // screens that means the prompt, never a way around it), right goes back. A drag on the chart scrubs it instead.
            .pointerInput(Unit) {
                var total = 0f
                detectHorizontalDragGestures(
                    onDragStart = { total = 0f },
                    onHorizontalDrag = { _, dx -> total += dx },
                    onDragEnd = {
                        if (abs(total) > 60 * density && System.currentTimeMillis() - scrubbedAt > 600) {
                            Analytics.capture("welcome_swipe", mapOf("step" to step + 1, "forward" to (total < 0)))
                            if (total < 0) forward() else back()
                        }
                    },
                )
            },
    ) {
        val playIntro = step == 0 && sample != null && sampleDays.isNotEmpty()
        if (playIntro) {
            // The first thing you touch: the sky follows the day under your finger.
            Box(Modifier.fillMaxSize().background(Brush.verticalGradient(listOf(mood.top, mood.top.copy(alpha = 0.6f), Brand.ink))))
        } else {
            Box(Modifier.fillMaxSize().background(Brush.verticalGradient(listOf(Color(18, 56, 90), Brand.ink, Color.Black))))
            Snowfall(Modifier.fillMaxSize())
        }
        CompositionLocalProvider(LocalContentColor provides Color.White) {
        Column(Modifier.fillMaxSize().systemBarsPadding().padding(horizontal = 24.dp).widthIn(max = 560.dp).align(Alignment.TopCenter)) {
            Progress(step, showSkip = step < 2) {
                Analytics.capture("welcome_skip", mapOf("step" to step + 1))
                if (step == 1) Prefs.pass = pass
                done(null)
            }
            // Scrolls only when it doesn't fit (big text on a small phone), so the button is always reachable.
            Box(Modifier.weight(1f).fillMaxWidth().verticalScroll(rememberScrollState())) {
                AnimatedContent(
                    step,
                    transitionSpec = {
                        val dir = if (targetState > initialState) 1 else -1
                        (slideInHorizontally { it * dir / 3 } + fadeIn()) togetherWith (slideOutHorizontally { -it * dir / 3 } + fadeOut())
                    },
                    label = "welcome",
                    modifier = Modifier.padding(top = 40.dp, bottom = 20.dp),
                ) { s ->
                    when (s) {
                        0 -> if (playIntro) PlayIntro(sample!!, sampleDays, picked) { i ->
                            picked = i; scrubbedAt = System.currentTimeMillis(); if (i != null) dragged = true
                        } else PlainIntro()
                        1 -> PassStep(pass, passTops) { pass = it; haptics.performHapticFeedback(HapticFeedbackType.TextHandleMove) }
                        2 -> LocationStep(sample)
                        3 -> AlertsStep(pass?.let { passTops[it] } ?: sample, pass)
                        else -> RevealStep(pick, pickNear, pass)
                    }
                }
            }
            // One Continue in the same place on every screen, so tapping through never chases a moving button.
            val label = when {
                working -> "One second…"
                step == 4 -> pick?.let { "See ${shortName(it.name)}" } ?: "Let's go"
                else -> "Continue"
            }
            Button(
                ::forward, Modifier.fillMaxWidth().padding(top = 8.dp, bottom = 24.dp).height(56.dp), enabled = !working,
                shape = RoundedCornerShape(16.dp),
                colors = ButtonDefaults.buttonColors(containerColor = Color.White, contentColor = Brand.ink,
                    disabledContainerColor = Color.White.copy(alpha = 0.6f), disabledContentColor = Brand.ink),
            ) { Text(label, fontSize = 17.sp, fontWeight = FontWeight.Bold) }
        }
        }
    }
}

private fun granted(context: Context, permission: String) =
    ContextCompat.checkSelfPermission(context, permission) == PackageManager.PERMISSION_GRANTED

// "Mt. Baker (WA)" -> "Mt. Baker"
private fun shortName(name: String) = name.substringBefore(" (")

private val titleStyle = TextStyle(fontSize = 32.sp, fontWeight = FontWeight.ExtraBold, color = Color.White, textAlign = TextAlign.Center, lineHeight = 38.sp)
private val leadStyle = TextStyle(fontSize = 19.sp, color = Brand.muted, textAlign = TextAlign.Center, lineHeight = 25.sp)
private val bigNumber = TextStyle(fontWeight = FontWeight.Black, letterSpacing = (-1).sp, brush = Brush.verticalGradient(listOf(Color.White, Brand.ice, Brand.snow)))

// The step bars, and Skip on the first two screens. Skip always takes its space, so nothing shifts.
@Composable
private fun Progress(step: Int, showSkip: Boolean, skip: () -> Unit) {
    Row(Modifier.fillMaxWidth().height(48.dp).alpha(if (step == 4) 0f else 1f), verticalAlignment = Alignment.CenterVertically) {
        Row(Modifier.weight(1f).semantics { contentDescription = "Step ${step + 1} of 4" }, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
            repeat(4) { i -> Box(Modifier.weight(1f).height(4.dp).clip(CircleShape).background(if (i <= step) Color.White else Color.White.copy(alpha = 0.18f))) }
        }
        TextButton(skip, enabled = showSkip, modifier = Modifier.alpha(if (showSkip) 1f else 0f)) {
            Text("Skip", color = Brand.label, fontWeight = FontWeight.SemiBold, fontSize = 15.sp)
        }
    }
}

// Learn the app by touching it: a real resort's week, live, that you can drag across.
@Composable
private fun PlayIntro(row: PowderRow, days: List<Pair<String, Double>>, picked: Int?, select: (Int?) -> Unit) {
    Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(20.dp)) {
        Text("Find the powder before everyone else", style = titleStyle)
        Column(Modifier.fillMaxWidth().glassCard(26.dp).padding(18.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
            Row(verticalAlignment = Alignment.Bottom) {
                Column(Modifier.weight(1f)) {
                    Text(row.name, fontSize = 20.sp, fontWeight = FontWeight.Bold, maxLines = 1, overflow = TextOverflow.Ellipsis)
                    val day = picked?.let { days.getOrNull(it) }
                    Text(day?.let { LocalDate.parse(it.first).dayOfWeek.getDisplayName(DayStyle.FULL, Locale.US) } ?: "Most snow this week",
                        fontSize = 15.sp, fontWeight = FontWeight.SemiBold, color = if (day == null) Brand.label else Color.White)
                }
                val text = picked?.let { days.getOrNull(it) }?.let { inchesText(it.second) } ?: "${row.week}″"
                Text(text, style = bigNumber.copy(fontSize = 54.sp))
            }
            SnowChart(days, height = 96.dp, selected = picked, onSelect = select)
        }
        // A plain line, not a "drag" instruction (an instruction made the first screen feel like a task). The chart
        // still answers a finger for anyone who tries.
        Text("Every ski resort ranked by the snow coming in the next 7 days. No account needed.", style = leadStyle)
    }
}

@Composable
private fun PlainIntro() {
    Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(22.dp)) {
        Icon(Icons.Default.AcUnit, null, Modifier.size(64.dp), tint = Brand.snow)
        Text("Find the powder before everyone else", style = titleStyle)
        Text("Every resort ranked by the snow coming in the next 7 days. No account needed.", style = leadStyle)
    }
}

@Composable
private fun PassStep(pass: String?, tops: Map<String, PowderRow>, choose: (String?) -> Unit) {
    Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(18.dp)) {
        Text("Got a ski pass?", style = titleStyle)
        Text("We'll put the powder you can ski first. Here's where each pass is getting the most snow this week.", style = leadStyle)
        Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
            // Passes first, "no pass" last, like the iPhone app.
            (Prefs.passes.filter { it.first != null } + Prefs.passes.filter { it.first == null }).forEach { (key, name) ->
                val on = key == pass
                val shape = RoundedCornerShape(16.dp)
                Row(
                    Modifier.fillMaxWidth().clip(shape)
                        // Selected is a frosted white, not solid white, so it never looks like the Continue button.
                        .background(Color.White.copy(alpha = if (on) 0.22f else 0.08f))
                        .border(1.5.dp, Color.White.copy(alpha = if (on) 0.85f else 0f), shape)
                        .clickable { choose(key) }
                        .padding(horizontal = 18.dp, vertical = 15.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Text(if (key == null) "No pass, show me everything" else name, fontSize = 17.sp, fontWeight = FontWeight.SemiBold, maxLines = 1)
                    Spacer(Modifier.weight(1f).widthIn(min = 8.dp))
                    // Live: where each pass is getting the most snow right now.
                    tops[key]?.let {
                        Text("${shortName(it.name)} ${it.week}″", Modifier.padding(end = 10.dp).widthIn(max = 170.dp),
                            color = Brand.ice, fontSize = 14.sp, fontWeight = FontWeight.SemiBold, maxLines = 1, overflow = TextOverflow.Ellipsis)
                    }
                    Icon(if (on) Icons.Default.CheckCircle else Icons.Default.RadioButtonUnchecked, null, tint = Color.White)
                }
            }
        }
    }
}

// Location finds the closest mountains (Near me) and records your runs (Track). The picture shows what yes gets you:
// the closest mountain with its snow, and an example ski day, marked as an example so nobody reads it as their own.
@Composable
private fun LocationStep(sample: PowderRow?) {
    val runs = listOf(0.55f, 0.8f, 0.45f, 1f, 0.7f, 0.9f, 0.6f, 0.85f, 0.5f, 0.75f, 0.95f)
    Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(18.dp)) {
        Text("Snow near you. Every run tracked.", style = titleStyle)
        Text("Your location finds the closest mountains, and records your runs when you start a ski day.", style = leadStyle)
        Column(
            Modifier.fillMaxWidth().glassCard(22.dp).padding(16.dp)
                .semantics(mergeDescendants = true) { contentDescription = "Example: ${sample?.name ?: "a mountain near you"} and its snow this week, and a ski day of 11 runs and 14,108 feet." },
            verticalArrangement = Arrangement.spacedBy(14.dp),
        ) {
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                Box(Modifier.size(32.dp).background(Brand.snow, CircleShape), contentAlignment = Alignment.Center) {
                    Icon(Icons.Default.NearMe, null, Modifier.size(16.dp), tint = Brand.ink)
                }
                Column(Modifier.weight(1f)) {
                    Text(sample?.name ?: "Your closest mountain", fontSize = 17.sp, fontWeight = FontWeight.SemiBold, maxLines = 1, overflow = TextOverflow.Ellipsis)
                    Text("Example · snow this week", fontSize = 12.sp, color = Brand.muted)
                }
                sample?.let { Text("${it.week}″", fontSize = 28.sp, fontWeight = FontWeight.Black, color = Brand.ice) }
            }
            HorizontalDivider(color = Color.White.copy(alpha = 0.15f))
            Row {
                Text("EXAMPLE SKI DAY", Modifier.weight(1f), fontSize = 12.sp, fontWeight = FontWeight.Bold, color = Brand.label)
                Text("11 runs · 14,108 ft", fontSize = 12.sp, fontWeight = FontWeight.SemiBold)
            }
            Row(Modifier.fillMaxWidth().height(54.dp), horizontalArrangement = Arrangement.spacedBy(5.dp), verticalAlignment = Alignment.Bottom) {
                runs.forEach { h ->
                    Box(Modifier.weight(1f).fillMaxHeight(h).clip(RoundedCornerShape(3.dp)).background(Brush.verticalGradient(listOf(Brand.ice, Brand.snow))))
                }
            }
        }
    }
}

@Composable
private fun AlertsStep(sample: PowderRow?, pass: String?) {
    Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(18.dp)) {
        Text("Hear about big storms first", style = titleStyle)
        Text("One notification when a big storm lines up${if (pass == null) "" else " on ${Prefs.passName(pass)}"}. No spam.", style = leadStyle)
        // A sample notification built from this week's real forecast.
        Row(
            Modifier.fillMaxWidth().background(Color.White.copy(alpha = 0.12f), RoundedCornerShape(22.dp)).padding(14.dp)
                .semantics(mergeDescendants = true) {},
            horizontalArrangement = Arrangement.spacedBy(12.dp),
        ) {
            Box(Modifier.size(44.dp).background(Brand.snow, RoundedCornerShape(10.dp)), contentAlignment = Alignment.Center) {
                Icon(Icons.Default.AcUnit, null, Modifier.size(26.dp), tint = Brand.ink)
            }
            Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                Text("SnowWay", fontSize = 12.sp, fontWeight = FontWeight.SemiBold, color = Brand.muted)
                Text(sample?.let { "${it.name}: ${it.week}″ this week" } ?: "Big storm coming to a resort near you", fontSize = 17.sp, fontWeight = FontWeight.SemiBold)
                Text("Tap for the forecast and places to stay.", fontSize = 15.sp, color = Brand.muted)
            }
        }
    }
}

// The payoff: your best bet this week from what you just told us, then the two things people don't expect.
@Composable
private fun RevealStep(pick: PowderRow?, near: Boolean, pass: String?) {
    Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(18.dp)) {
        Text("Your powder this week", style = titleStyle)
        if (pick != null) {
            Column(Modifier.fillMaxWidth().glassCard(26.dp).padding(18.dp).semantics(mergeDescendants = true) {}, verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Text(((if (near) "Best bet near you" else "Best bet") + (if (pass == null) "" else " on ${Prefs.passName(pass)}")).uppercase(),
                    fontSize = 12.sp, fontWeight = FontWeight.ExtraBold, letterSpacing = 1.1.sp, color = Brand.label)
                Row(verticalAlignment = Alignment.Bottom) {
                    Column(Modifier.weight(1f)) {
                        Text(pick.name, fontSize = 22.sp, fontWeight = FontWeight.Bold, maxLines = 2, overflow = TextOverflow.Ellipsis)
                        Text(listOfNotNull(pick.region.ifEmpty { null }, pick.miles?.let { "$it mi away" }).joinToString(" · "),
                            fontSize = 15.sp, color = Brand.muted, maxLines = 1)
                    }
                    Text("${pick.week}″", style = bigNumber.copy(fontSize = 54.sp))
                }
                pick.dailyIn?.takeIf { it.isNotEmpty() }?.let { d ->
                    val today = LocalDate.now()
                    SnowChart(d.mapIndexed { i, v -> today.plusDays(i.toLong()).toString() to v }, height = 64.dp)
                }
            }
        } else {
            LoadingBlock()
        }
        RevealTile(Icons.Default.DownhillSkiing, "Track your ski day", "Tap Start, phone in your pocket: runs, vertical and top speed on the trail map.")
        RevealTile(Icons.Default.Groups, "Plan a trip with friends", "Pick dates, see the snow, one link for the group chat.")
    }
}

@Composable
private fun RevealTile(icon: ImageVector, title: String, detail: String) {
    Row(
        Modifier.fillMaxWidth().background(Color.White.copy(alpha = 0.08f), RoundedCornerShape(16.dp)).padding(14.dp).semantics(mergeDescendants = true) {},
        horizontalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        Icon(icon, null, Modifier.width(30.dp), tint = Brand.snow)
        Column {
            Text(title, fontSize = 17.sp, fontWeight = FontWeight.SemiBold)
            Text(detail, fontSize = 15.sp, color = Brand.muted)
        }
    }
}

// Gentle falling snow. Off when the phone's animations are turned off.
@Composable
fun Snowfall(modifier: Modifier = Modifier, density: Int = 40) {
    val context = LocalContext.current
    val off = remember {
        android.provider.Settings.Global.getFloat(context.contentResolver, android.provider.Settings.Global.ANIMATOR_DURATION_SCALE, 1f) == 0f
    }
    if (off) return
    data class Flake(val x: Float, val speed: Float, val size: Float, val drift: Float, val phase: Float)
    val flakes = remember { List(density) { Flake(Random.nextFloat(), 18f + Random.nextFloat() * 27f, 2f + Random.nextFloat() * 3f, 4f + Random.nextFloat() * 12f, Random.nextFloat() * 900f) } }
    var t by remember { mutableFloatStateOf(0f) }
    LaunchedEffect(Unit) {
        val start = withFrameNanos { it }
        while (true) withFrameNanos { t = (it - start) / 1e9f }
    }
    Canvas(modifier.alpha(0.6f)) {
        val d = this.density
        flakes.forEach { f ->
            val y = ((t * f.speed * d + f.phase * d) % (size.height + 20 * d)) - 10 * d
            val x = f.x * size.width + sin(t * 0.6f + f.phase) * f.drift * d
            drawCircle(Color.White.copy(alpha = 0.7f), f.size * d / 2, Offset(x, y))
        }
    }
}

// The phone's location for the welcome's best bet and Near me: permission state and one quick fix.
object PhoneLocation {
    fun allowed(context: Context) =
        granted(context, Manifest.permission.ACCESS_COARSE_LOCATION) || granted(context, Manifest.permission.ACCESS_FINE_LOCATION)

    // Already answered (yes, or asked before): nothing to ask on the welcome.
    fun decided(context: Context) = allowed(context) || Prefs.askedLocation

    // The last known spot first (instant, and close enough for "near you"), else a fresh fix within 6 seconds.
    @SuppressLint("MissingPermission")
    suspend fun current(context: Context): android.location.Location? {
        if (!allowed(context)) return null
        val client = LocationServices.getFusedLocationProviderClient(context)
        val last = withTimeoutOrNull(2000) {
            suspendCancellableCoroutine<android.location.Location?> { cont ->
                client.lastLocation.addOnSuccessListener { if (cont.isActive) cont.resume(it) }.addOnFailureListener { if (cont.isActive) cont.resume(null) }
            }
        }
        if (last != null) return last
        return withTimeoutOrNull(6000) {
            suspendCancellableCoroutine { cont ->
                client.getCurrentLocation(Priority.PRIORITY_BALANCED_POWER_ACCURACY, null)
                    .addOnSuccessListener { if (cont.isActive) cont.resume(it) }
                    .addOnFailureListener { if (cont.isActive) cont.resume(null) }
            }
        }
    }
}
