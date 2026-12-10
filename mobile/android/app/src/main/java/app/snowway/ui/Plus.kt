package app.snowway.ui

import android.app.Activity
import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.ContextWrapper
import android.content.Intent
import android.content.SharedPreferences
import android.net.Uri
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import com.android.billingclient.api.*
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.launch
import kotlinx.coroutines.suspendCancellableCoroutine
import java.time.Instant
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.util.Locale
import kotlin.coroutines.resume

// SnowWay Plus with Google Play Billing, the same lineup as the iPhone app: yearly (a 7-day free trial, at a founding
// price), a founding lifetime unlock, and a Trip Pass (7 days of Plus, no subscription). Same product ids as the App
// Store, so the analytics line up. Free covers 3 resort alerts, 3 days hour by hour and your last 7 ski days.
//
// The Trip Pass is a one-time product we keep (acknowledged, not consumed) for its 7 days, so it survives a reinstall;
// once the 7 days are up it's consumed, and can be bought again. Plus state is kept in prefs so it shows at once.
object Plus {
    const val YEARLY = "app.snowway.plus.annual"
    const val LIFETIME = "app.snowway.plus.lifetime"
    const val TRIP = "app.snowway.plus.trippass"
    const val FREE_RESORT_ALERTS = 3
    const val FREE_DAYS = 7
    const val FREE_HOURLY_BLOCKS = 24 // 3 days of 3-hour blocks
    private const val TRIP_MS = 7 * 24 * 3600 * 1000L
    const val MANAGE_URL = "https://play.google.com/store/account/subscriptions?sku=$YEARLY&package=app.snowway"

    var active by mutableStateOf(false); private set
    var plan by mutableStateOf<String?>(null); private set // "yearly", "lifetime" or "trip"
    var tripEnds by mutableStateOf<Long?>(null); private set
    var yearly by mutableStateOf<ProductDetails?>(null); private set
    var lifetime by mutableStateOf<ProductDetails?>(null); private set
    var trip by mutableStateOf<ProductDetails?>(null); private set
    var loaded by mutableStateOf(false); private set     // asked Play for the products (they may still be missing)
    var sheetFrom by mutableStateOf<String?>(null)       // set to open the Plus sheet from anywhere
    var bought by mutableStateOf<String?>(null)          // the plan just bought: the sheet turns into the welcome
    var buying by mutableStateOf(false); private set
    var problem by mutableStateOf<String?>(null)

    private lateinit var app: Context
    private lateinit var prefs: SharedPreferences
    private lateinit var client: BillingClient
    private val scope = MainScope()
    private var pending: Pair<String, String>? = null    // product, from
    private var pendingTrial = false
    private var debugForced = false

    val tripPassesBought get() = prefs.getInt("plusTripPasses", 0)

    fun init(context: Context, forcePlus: Boolean = false) {
        if (::app.isInitialized) return // once per process (the activity can be made again)
        app = context.applicationContext
        prefs = app.getSharedPreferences("snowway", Context.MODE_PRIVATE)
        active = prefs.getBoolean("plus", false)
        plan = prefs.getString("plusPlan", null)
        if (forcePlus) { debugForced = true; active = true; plan = "yearly"; return } // screenshots (debug only)
        client = BillingClient.newBuilder(app)
            .setListener { result, purchases -> scope.launch { onPurchases(result, purchases.orEmpty()) } }
            .enablePendingPurchases(PendingPurchasesParams.newBuilder().enableOneTimeProducts().build())
            .enableAutoServiceReconnection()
            .build()
        scope.launch { if (connect()) { refresh(); loadProducts() } }
    }

    // Back in the app: a renewal, refund or a purchase finished elsewhere may have changed things.
    fun resume() { if (::client.isInitialized) scope.launch { refresh() } }

    // Someone reached for something Plus does: count it, then open the sheet.
    fun gate(name: String) {
        Analytics.capture("plus_gate_hit", mapOf("gate" to name))
        sheetFrom = name
    }

    private class Purchases(val ok: Boolean, val list: List<Purchase>)
    private suspend fun purchases(type: String): Purchases = suspendCancellableCoroutine { c ->
        client.queryPurchasesAsync(QueryPurchasesParams.newBuilder().setProductType(type).build()) { r, list ->
            if (c.isActive) c.resume(Purchases(r.responseCode == BillingClient.BillingResponseCode.OK, list))
        }
    }
    private suspend fun details(params: QueryProductDetailsParams): List<ProductDetails> = suspendCancellableCoroutine { c ->
        client.queryProductDetailsAsync(params) { _, result -> if (c.isActive) c.resume(result.productDetailsList) }
    }

    private suspend fun connect(): Boolean {
        if (client.isReady) return true
        return suspendCancellableCoroutine { c ->
            client.startConnection(object : BillingClientStateListener {
                override fun onBillingSetupFinished(r: BillingResult) { if (c.isActive) c.resume(r.responseCode == BillingClient.BillingResponseCode.OK) }
                override fun onBillingServiceDisconnected() { if (c.isActive) c.resume(false) }
            })
        }
    }

    // Who has Plus right now: Play's current purchases. A failed answer keeps the last known state.
    suspend fun refresh() {
        if (debugForced || !connect()) return
        val subs = purchases(BillingClient.ProductType.SUBS)
        val inapp = purchases(BillingClient.ProductType.INAPP)
        if (!subs.ok || !inapp.ok) return
        var p: String? = null
        var ends: Long? = null
        val now = System.currentTimeMillis()
        for (purchase in subs.list + inapp.list) {
            if (purchase.purchaseState != Purchase.PurchaseState.PURCHASED) continue
            if (!purchase.isAcknowledged) acknowledge(purchase)
            for (id in purchase.products) when (id) {
                LIFETIME -> p = "lifetime"
                YEARLY -> if (p != "lifetime") p = "yearly"
                TRIP -> {
                    val e = purchase.purchaseTime + TRIP_MS
                    if (e > now) { if (e > (ends ?: 0)) ends = e } else consume(purchase) // used up: free to buy again
                }
            }
        }
        if (p == null && ends != null) p = "trip"
        val was = active
        plan = p; active = p != null; tripEnds = if (p == "trip") ends else null
        prefs.edit().putBoolean("plus", active).putString("plusPlan", p).apply()
        if (active != was) Analytics.capture(if (active) "plus_active" else "plus_ended", mapOf("plan" to (p ?: "")))
    }

    suspend fun loadProducts() {
        if (debugForced || !connect()) return
        fun product(id: String, type: String) = QueryProductDetailsParams.Product.newBuilder().setProductId(id).setProductType(type).build()
        val subs = details(QueryProductDetailsParams.newBuilder().setProductList(listOf(product(YEARLY, BillingClient.ProductType.SUBS))).build())
        val inapp = details(QueryProductDetailsParams.newBuilder()
            .setProductList(listOf(product(LIFETIME, BillingClient.ProductType.INAPP), product(TRIP, BillingClient.ProductType.INAPP))).build())
        val all = subs + inapp
        yearly = all.firstOrNull { it.productId == YEARLY }
        lifetime = all.firstOrNull { it.productId == LIFETIME }
        trip = all.firstOrNull { it.productId == TRIP }
        loaded = true
    }

    // The yearly offer to sell: the free trial when Play says this account can still have one, else the base plan.
    private fun offer(d: ProductDetails): ProductDetails.SubscriptionOfferDetails? {
        val offers = d.subscriptionOfferDetails.orEmpty()
        return offers.firstOrNull { o -> o.pricingPhases.pricingPhaseList.any { it.priceAmountMicros == 0L } } ?: offers.firstOrNull { it.offerId == null } ?: offers.firstOrNull()
    }
    val hasTrial get() = yearly?.let { d -> offer(d)?.pricingPhases?.pricingPhaseList?.any { it.priceAmountMicros == 0L } } == true
    val yearlyPrice get() = yearly?.let { d -> offer(d)?.pricingPhases?.pricingPhaseList?.lastOrNull()?.formattedPrice }
    fun price(d: ProductDetails?) = d?.oneTimePurchaseOfferDetails?.formattedPrice

    fun buy(activity: Activity, productId: String, from: String) {
        val d = when (productId) { YEARLY -> yearly; LIFETIME -> lifetime; else -> trip } ?: return
        val params = BillingFlowParams.ProductDetailsParams.newBuilder().setProductDetails(d)
        pendingTrial = false
        if (productId == YEARLY) {
            val o = offer(d) ?: return
            params.setOfferToken(o.offerToken)
            pendingTrial = o.pricingPhases.pricingPhaseList.any { it.priceAmountMicros == 0L }
        }
        pending = productId to from
        problem = null
        Analytics.capture("plus_purchase_started", mapOf("from" to from, "plan" to productId))
        val flow = BillingFlowParams.newBuilder().setProductDetailsParamsList(listOf(params.build()))
            .setObfuscatedAccountId(Analytics.installId) // Play's notices reach the same PostHog person as the app's events
            .build()
        val r = client.launchBillingFlow(activity, flow)
        if (r.responseCode == BillingClient.BillingResponseCode.OK) buying = true
        else { problem = "Google Play couldn't start the purchase. Try again in a minute."; Analytics.capture("plus_purchase_result", mapOf("from" to from, "plan" to productId, "result" to "launch_${r.responseCode}")) }
    }

    private suspend fun onPurchases(result: BillingResult, purchases: List<Purchase>) {
        buying = false
        val (productId, from) = pending ?: ("" to "")
        val outcome = when (result.responseCode) {
            BillingClient.BillingResponseCode.OK -> if (purchases.any { it.purchaseState == Purchase.PurchaseState.PENDING }) "pending" else "success"
            BillingClient.BillingResponseCode.USER_CANCELED -> "cancelled"
            BillingClient.BillingResponseCode.ITEM_ALREADY_OWNED -> "owned"
            else -> "failed"
        }
        if (pending != null) Analytics.capture("plus_purchase_result", mapOf("from" to from, "plan" to productId, "result" to outcome))
        when (outcome) {
            "pending" -> problem = "Your payment is pending. Plus turns on as soon as Google Play confirms it."
            "failed" -> problem = "That didn't go through. Nothing was charged."
            "owned" -> refresh()
        }
        for (purchase in purchases) {
            if (purchase.purchaseState != Purchase.PurchaseState.PURCHASED) continue
            acknowledge(purchase)
            val id = purchase.products.firstOrNull() ?: continue
            if (id == TRIP) prefs.edit().putInt("plusTripPasses", tripPassesBought + 1).apply()
            val d = when (id) { YEARLY -> yearly; LIFETIME -> lifetime; else -> trip }
            val phase = if (id == YEARLY) d?.let { offer(it) }?.pricingPhases?.pricingPhaseList?.lastOrNull() else null
            val micros = phase?.priceAmountMicros ?: d?.oneTimePurchaseOfferDetails?.priceAmountMicros ?: 0L
            val currency = phase?.priceCurrencyCode ?: d?.oneTimePurchaseOfferDetails?.priceCurrencyCode ?: ""
            val trial = id == YEARLY && pendingTrial
            if (trial) { PlusReminder.schedule(app, purchase.purchaseTime + 5 * 86_400_000L); Analytics.capture("trial_started", mapOf("from" to from, "plan" to id)) }
            Analytics.capture("plus_purchased", mapOf("from" to from, "plan" to id, "trial" to trial, "price" to micros / 1_000_000.0, "currency" to currency, "passes" to tripPassesBought))
            bought = when (id) { YEARLY -> "yearly"; LIFETIME -> "lifetime"; else -> "trip" }
        }
        pending = null
        refresh()
    }

    private suspend fun acknowledge(p: Purchase) {
        if (p.isAcknowledged) return
        suspendCancellableCoroutine { c -> client.acknowledgePurchase(AcknowledgePurchaseParams.newBuilder().setPurchaseToken(p.purchaseToken).build()) { if (c.isActive) c.resume(Unit) } }
    }

    private suspend fun consume(p: Purchase) {
        suspendCancellableCoroutine { c -> client.consumeAsync(ConsumeParams.newBuilder().setPurchaseToken(p.purchaseToken).build()) { _, _ -> if (c.isActive) c.resume(Unit) } }
    }

    suspend fun restore() {
        refresh()
        Analytics.capture("plus_restore", mapOf("found" to active))
    }
}

// The trial reminder: 2 days before the trial ends, a plain note (no surprise charges). Same as the iPhone app.
object PlusReminder {
    fun schedule(context: Context, at: Long) {
        if (at <= System.currentTimeMillis()) return
        val am = context.getSystemService(AlarmManager::class.java) ?: return
        val pi = PendingIntent.getBroadcast(context, 4343, Intent(context, PlusReminderReceiver::class.java), PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        am.set(AlarmManager.RTC_WAKEUP, at, pi) // inexact is fine: a reminder, not an alarm clock
    }
}

class PlusReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val open = PendingIntent.getActivity(context, 4344, Intent(context, NativeActivity::class.java).putExtra("url", "/alerts"),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        val n = NotificationCompat.Builder(context, "powder")
            .setSmallIcon(context.applicationInfo.icon)
            .setContentTitle("Your Plus trial ends in 2 days")
            .setContentText("Keep it and your plan starts then. To cancel, open Google Play, then Payments and subscriptions.")
            .setStyle(NotificationCompat.BigTextStyle().bigText("Keep it and your plan starts then. To cancel, open Google Play, then Payments and subscriptions."))
            .setContentIntent(open).setAutoCancel(true).build()
        runCatching { NotificationManagerCompat.from(context).notify(4343, n) } // no permission: nothing to show
    }
}

fun Context.findActivity(): Activity? { var c: Context? = this; while (c is ContextWrapper) { if (c is Activity) return c; c = c.baseContext }; return null }

// Free vs Plus, side by side: everything free first (it's a lot, and it stays free), then what Plus adds.
@Composable
fun PlusCompare() {
    val rows = listOf(
        Triple("Every resort ranked by snow", "✓", "✓"),
        Triple("7-day forecast and snow map", "✓", "✓"),
        Triple("Crews and trip planning", "✓", "✓"),
        Triple("Ski day tracking", "✓", "✓"),
        Triple("Hour by hour", "3 days", "14 days"),
        Triple("Ski days kept", "Last 7", "Every one"),
        Triple("Powder alerts", "3 resorts", "Every resort"),
        Triple("Your own inches per resort", "", "✓"),
        Triple("The 5 AM powder call", "", "✓"),
    )
    Column(Modifier.fillMaxWidth().glassCard(20.dp).padding(horizontal = 16.dp, vertical = 10.dp)) {
        Row(Modifier.padding(vertical = 6.dp)) {
            Spacer(Modifier.weight(1f))
            Text("Free", Modifier.width(72.dp), color = Brand.label, fontSize = 13.sp, fontWeight = FontWeight.Bold, textAlign = TextAlign.Center)
            Text("Plus", Modifier.width(80.dp), color = Brand.snow, fontSize = 13.sp, fontWeight = FontWeight.Bold, textAlign = TextAlign.Center)
        }
        rows.forEachIndexed { i, (feature, free, plus) ->
            if (i > 0) HorizontalDivider(color = Color.White.copy(alpha = 0.08f))
            Row(Modifier.padding(vertical = 9.dp), verticalAlignment = Alignment.CenterVertically) {
                Text(feature, Modifier.weight(1f), fontSize = 14.sp)
                Cell(free, Modifier.width(72.dp), plus = false)
                Cell(plus, Modifier.width(80.dp), plus = true)
            }
        }
    }
}

@Composable
private fun Cell(v: String, modifier: Modifier, plus: Boolean) {
    Box(modifier, contentAlignment = Alignment.Center) {
        when (v) {
            "✓" -> Icon(Icons.Default.Check, "Included", Modifier.size(18.dp), tint = if (plus) Brand.snow else Brand.label)
            "" -> Text("–", color = Brand.muted)
            else -> Text(v, color = if (plus) Color.White else Brand.label, fontSize = 13.sp, fontWeight = if (plus) FontWeight.Bold else FontWeight.Normal)
        }
    }
}

// The Plus sheet: what Plus adds, the honest trial timeline, yearly first, then the Trip Pass and lifetime. After a
// purchase it turns into the welcome.
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun PlusSheet(from: String, close: () -> Unit) {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    val opened = remember { System.currentTimeMillis() }
    var showStore by remember { mutableStateOf(false) } // after a 2nd Trip Pass: "See the year" goes back to the store
    LaunchedEffect(Unit) { Analytics.capture("paywall_shown", mapOf("from" to from)); if (!Plus.loaded) Plus.loadProducts() }
    DisposableEffect(Unit) {
        onDispose {
            Analytics.capture("paywall_closed", mapOf("from" to from, "purchased" to (Plus.bought != null), "seconds_open" to (System.currentTimeMillis() - opened) / 1000))
            Plus.bought = null; Plus.problem = null
        }
    }
    val headline = when {
        from.startsWith("alerts") -> "Get the 5 AM call for every mountain"
        from == "season_day" || from == "season" -> "Your season, run by run"
        from.startsWith("forecast") -> "Two weeks, hour by hour"
        else -> "Go deeper on every storm"
    }
    val welcome = Plus.bought != null && !showStore

    ModalBottomSheet(close, sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true), containerColor = Brand.ink) {
        Box(Modifier.fillMaxWidth().background(Brush.verticalGradient(listOf(Mood.Snowing.top, Brand.ink)))) {
            Column(Modifier.fillMaxWidth().verticalScroll(rememberScrollState()).padding(horizontal = 20.dp).padding(top = 8.dp, bottom = 28.dp), verticalArrangement = Arrangement.spacedBy(16.dp)) {
                if (welcome) Welcome(close) { showStore = true; Plus.bought = null }
                else {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Icon(Icons.Default.AcUnit, null, Modifier.size(18.dp), tint = Brand.snow)
                        Text("SNOWWAY PLUS", Modifier.padding(start = 8.dp), color = Brand.snow, fontSize = 15.sp, fontWeight = FontWeight.Black)
                    }
                    Text(headline, fontSize = 32.sp, lineHeight = 36.sp, fontWeight = FontWeight.Black)
                    PlusCompare()
                    Text("A whole season of Plus costs less than one lift ticket.", color = Brand.ice, fontSize = 15.sp, fontWeight = FontWeight.SemiBold)
                    Row(verticalAlignment = Alignment.Top) {
                        Icon(Icons.Default.Star, null, Modifier.size(16.dp).padding(top = 2.dp), tint = Color.White)
                        Text("Founding price. Join this season and your price stays the same when it goes up.", Modifier.padding(start = 8.dp), fontSize = 13.sp, fontWeight = FontWeight.SemiBold)
                    }
                    if (Plus.hasTrial) Column(Modifier.fillMaxWidth().glassCard(20.dp).padding(16.dp)) {
                        Step(Icons.Default.LockOpen, "Today", "Everything in Plus unlocks.", last = false)
                        Step(Icons.Default.Notifications, "Day 5", "We remind you the trial is ending.", last = false)
                        Step(Icons.Default.Verified, "Day 7", "Your plan starts. Cancel anytime before, in Google Play.", last = true)
                    }
                    Text("Everything free in SnowWay stays free.", color = Brand.muted, fontSize = 13.sp)

                    val activity = context.findActivity()
                    if (Plus.yearly == null) {
                        if (!Plus.loaded) Box(Modifier.fillMaxWidth().padding(12.dp), contentAlignment = Alignment.Center) { CircularProgressIndicator(color = Color.White) }
                        else Column {
                            Text("Plus isn't available right now. Check your connection and that Google Play is signed in.", color = Brand.amber, fontSize = 14.sp, fontWeight = FontWeight.SemiBold)
                            TextButton({ scope.launch { Plus.loadProducts() } }) { Text("Try again", color = Brand.snow) }
                        }
                    } else if (Plus.plan == "yearly" || Plus.plan == "lifetime") {
                        Text("You have Plus. Thanks for backing SnowWay.", color = Brand.ice, fontSize = 16.sp, fontWeight = FontWeight.Bold)
                    } else {
                        Button({ activity?.let { Plus.buy(it, Plus.YEARLY, from) } }, Modifier.fillMaxWidth().heightIn(min = 58.dp), enabled = !Plus.buying, shape = RoundedCornerShape(18.dp),
                            colors = ButtonDefaults.buttonColors(containerColor = Color.White, contentColor = Brand.ink)) {
                            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                                Text(if (Plus.hasTrial) "Try it free for 7 days" else "Get Plus", fontSize = 18.sp, fontWeight = FontWeight.Black)
                                Plus.yearlyPrice?.let { Text(if (Plus.hasTrial) "then $it a year" else "$it a year", fontSize = 13.sp, fontWeight = FontWeight.SemiBold) }
                            }
                        }
                        // Just this trip: 7 days of everything in Plus, no subscription, nothing to cancel.
                        Plus.price(Plus.trip)?.takeIf { Plus.plan == null }?.let { p ->
                            TextButton({ activity?.let { Plus.buy(it, Plus.TRIP, from) } }, Modifier.fillMaxWidth(), enabled = !Plus.buying) {
                                Text("Just this trip: 7 days for $p, no subscription", color = Color.White, fontSize = 14.sp, fontWeight = FontWeight.SemiBold, textAlign = TextAlign.Center)
                            }
                        }
                        Plus.price(Plus.lifetime)?.let { p ->
                            TextButton({ activity?.let { Plus.buy(it, Plus.LIFETIME, from) } }, Modifier.fillMaxWidth(), enabled = !Plus.buying) {
                                Text("Founding lifetime: $p, one time", color = Color.White, fontSize = 14.sp, fontWeight = FontWeight.SemiBold)
                            }
                        }
                    }
                    Plus.problem?.let { Text(it, color = Brand.amber, fontSize = 13.sp, fontWeight = FontWeight.SemiBold) }
                    Plus.tripEnds?.let { Text("Your Trip Pass runs until ${dayName(it)}.", color = Brand.label, fontSize = 13.sp) }
                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.Center, verticalAlignment = Alignment.CenterVertically) {
                        TextButton({ scope.launch { Plus.restore() } }) { Text("Restore purchases", color = Brand.muted, fontSize = 13.sp) }
                        TextButton({ context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse("${Api.BASE}/terms"))) }) { Text("Terms", color = Brand.muted, fontSize = 13.sp) }
                        TextButton({ context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse("${Api.BASE}/privacy"))) }) { Text("Privacy", color = Brand.muted, fontSize = 13.sp) }
                    }
                    if (Plus.hasTrial || Plus.plan == "yearly") Text("Renews yearly until you cancel in Google Play.", Modifier.fillMaxWidth(), color = Brand.muted, fontSize = 12.sp, textAlign = TextAlign.Center)
                }
            }
        }
    }
}

@Composable
private fun Step(icon: ImageVector, `when`: String, what: String, last: Boolean) {
    Row {
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            Box(Modifier.size(28.dp).background(Brand.snow, CircleShape), contentAlignment = Alignment.Center) { Icon(icon, null, Modifier.size(15.dp), tint = Brand.ink) }
            if (!last) Box(Modifier.width(2.dp).height(22.dp).background(Brand.snow.copy(alpha = 0.35f)))
        }
        Column(Modifier.padding(start = 12.dp, bottom = if (last) 0.dp else 6.dp)) {
            Text(`when`, fontSize = 15.sp, fontWeight = FontWeight.Bold)
            Text(what, color = Brand.muted, fontSize = 14.sp)
        }
    }
}

@Composable
private fun Welcome(close: () -> Unit, seeYear: () -> Unit) {
    val trip = Plus.bought == "trip"
    Column(Modifier.fillMaxWidth().padding(top = 20.dp), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(14.dp)) {
        Icon(Icons.Default.AcUnit, null, Modifier.size(48.dp), tint = Brand.snow)
        Text("You're in.", fontSize = 34.sp, fontWeight = FontWeight.Black)
        Text(Plus.tripEnds?.takeIf { trip }?.let { "Plus is yours until ${dayName(it)}." } ?: "Welcome to SnowWay Plus.", color = Brand.label, fontSize = 17.sp, textAlign = TextAlign.Center)
        Column(Modifier.fillMaxWidth().glassCard(20.dp).padding(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
            listOf("Alerts for every mountain", "Your own inches per resort", "The 5 AM powder call", "14 days, hour by hour", "Every ski day, every season").forEach {
                Row(verticalAlignment = Alignment.CenterVertically) { Icon(Icons.Default.Check, null, Modifier.size(18.dp), tint = Brand.snow); Text(it, Modifier.padding(start = 10.dp), fontSize = 15.sp) }
            }
        }
        if (trip && Plus.tripPassesBought >= 2) Plus.yearlyPrice?.let { year ->
            Text("That's your ${ordinal(Plus.tripPassesBought)} Trip Pass. A whole year of Plus is $year. It covers every trip, with a free week to start.", color = Brand.ice, fontSize = 15.sp, textAlign = TextAlign.Center)
            OutlinedButton(seeYear, Modifier.fillMaxWidth().height(50.dp), shape = RoundedCornerShape(16.dp)) { Text("See the year", color = Color.White, fontWeight = FontWeight.Bold) }
        }
        Button(close, Modifier.fillMaxWidth().height(52.dp), shape = RoundedCornerShape(16.dp), colors = ButtonDefaults.buttonColors(containerColor = Color.White, contentColor = Brand.ink)) {
            Text("Go find the deep days", fontSize = 17.sp, fontWeight = FontWeight.Bold)
        }
    }
}

private fun dayName(ms: Long) = Instant.ofEpochMilli(ms).atZone(ZoneId.systemDefault()).format(DateTimeFormatter.ofPattern("EEEE, MMMM d", Locale.US))
private fun ordinal(n: Int) = when { n % 100 in 11..13 -> "${n}th"; n % 10 == 1 -> "${n}st"; n % 10 == 2 -> "${n}nd"; n % 10 == 3 -> "${n}rd"; else -> "${n}th" }

// The Plus card on Alerts: what Plus adds, or which plan you have and where to manage it.
@Composable
fun PlusCard() {
    val context = LocalContext.current
    Column(Modifier.fillMaxWidth().glassCard(22.dp).padding(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Icon(Icons.Default.AcUnit, null, Modifier.size(18.dp), tint = Brand.snow)
            Text("SnowWay Plus", Modifier.padding(start = 8.dp), fontSize = 17.sp, fontWeight = FontWeight.Bold)
        }
        when (Plus.plan) {
            null -> {
                Text("You already get a lot, free. Plus goes deeper: alerts for every mountain, your own inches, the 5 AM call and 14 days hour by hour.", color = Brand.label, fontSize = 15.sp)
                Button({ Plus.gate("alerts_card") }, shape = RoundedCornerShape(14.dp), colors = ButtonDefaults.buttonColors(containerColor = Color.White, contentColor = Brand.ink)) { Text("See Plus", fontWeight = FontWeight.Bold) }
            }
            "trip" -> Text("Trip Pass: Plus until ${Plus.tripEnds?.let { dayName(it) } ?: "the end of your trip"}.", color = Brand.label, fontSize = 15.sp)
            "lifetime" -> Text("Founding lifetime. Thanks for backing SnowWay.", color = Brand.label, fontSize = 15.sp)
            else -> {
                Text("Plus yearly is on.", color = Brand.label, fontSize = 15.sp)
                TextButton({ context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(Plus.MANAGE_URL))) }, contentPadding = PaddingValues(0.dp)) {
                    Text("Manage in Google Play", color = Brand.snow, fontWeight = FontWeight.SemiBold)
                }
            }
        }
    }
}
