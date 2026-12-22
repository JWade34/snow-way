package app.snowway.ui

import kotlinx.coroutines.launch

import android.annotation.SuppressLint
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.webkit.WebView
import android.webkit.WebViewClient
import androidx.activity.ComponentActivity
import androidx.activity.compose.BackHandler
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.layout.*
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.viewinterop.AndroidView
import androidx.core.splashscreen.SplashScreen.Companion.installSplashScreen
import androidx.navigation.NavHostController
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.currentBackStackEntryAsState
import androidx.navigation.compose.rememberNavController

// SnowWay 2.0 for Android: native tabs. Pages without a native screen yet open in the web view (WebPage below).
class NativeActivity : ComponentActivity() {
    private var pendingPath by mutableStateOf<String?>(null)

    override fun onCreate(savedInstanceState: Bundle?) {
        installSplashScreen()
        super.onCreate(savedInstanceState)
        if (app.snowway.BuildConfig.DEBUG) intent.getStringExtra("SNOWWAY_BASE")?.let { Api.debugBase(this, it) }
        Api.init(this); Prefs.init(this); Analytics.init(this); Push.init(this); app.snowway.track.TrackRecorder.init(this)
        Plus.init(this, forcePlus = app.snowway.BuildConfig.DEBUG && intent.getBooleanExtra("SNOWWAY_PLUS", false)) // debug: Plus on, for screenshots
        enableEdgeToEdge()
        if (savedInstanceState == null) AppReview.opened(this)
        pendingPath = pathFrom(intent) ?: intent.getStringExtra("SNOWWAY_OPEN")
        reviewAfterAlert(intent)
        if (app.snowway.BuildConfig.DEBUG && intent.getBooleanExtra("SNOWWAY_WELCOME", false)) { // testing: see the welcome again
            Prefs.welcomed = false; Prefs.askedLocation = false; Prefs.askedAlerts = false
        }
        setContent {
            SnowWayTheme {
                // First launch: the welcome, then the app (on the best bet it ends with, or the link that opened the app).
                var welcomed by remember { mutableStateOf(Prefs.welcomed) }
                if (!welcomed) WelcomeScreen { path -> if (path != null) pendingPath = path; welcomed = true }
                else Shell(pendingPath) { pendingPath = null }
                // The Plus sheet opens from any gate (Plus.gate) on any screen.
                Plus.sheetFrom?.let { from -> PlusSheet(from) { Plus.sheetFrom = null } }
            }
        }
    }

    override fun onStop() {
        super.onStop()
        val app = applicationContext
        kotlinx.coroutines.MainScope().launch { Widgets.refresh(app) }
    }

    override fun onResume() {
        super.onResume()
        Plus.resume()
        AppReview.resumed(this)
    }

    override fun onPause() {
        super.onPause()
        AppReview.paused()
    }

    // A tapped powder alert opened its resort: if the app is still open 10 seconds later, ask for a rating.
    private fun reviewAfterAlert(intent: Intent?) {
        if (intent?.getStringExtra("url")?.startsWith("/resorts/") == true) AppReview.ask("alert_open", afterMs = 10_000)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        pendingPath = pathFrom(intent)
        reviewAfterAlert(intent)
    }

    // A snowway.app link, a tapped notification ("url" extra) or a shortcut: the path to open.
    private fun pathFrom(intent: Intent?): String? {
        intent?.getStringExtra("url")?.let { if (it.startsWith("/")) return it }
        val uri: Uri = intent?.data ?: return null
        if (uri.host != "snowway.app") return null
        return (uri.path ?: "/") + (uri.query?.let { "?$it" } ?: "")
    }
}

enum class Tab(val route: String, val title: String, val icon: ImageVector) {
    Powder("powder", "Powder", Icons.Default.AcUnit),
    Near("near", "Near me", Icons.Default.NearMe),
    Track("track", "Track", Icons.Default.DownhillSkiing),
    Crew("crew", "Crew", Icons.Default.Groups),
    Plan("plan", "Plan", Icons.Default.Map),
}

@Composable
fun Shell(pending: String?, consumed: () -> Unit) {
    val nav = rememberNavController()
    val entry by nav.currentBackStackEntryAsState()
    val current = entry?.destination?.route
    LaunchedEffect(pending) { pending?.let { route(nav, it); consumed() } }
    Scaffold(
        containerColor = Brand.ink,
        bottomBar = {
            NavigationBar(containerColor = Brand.card) {
                Tab.entries.forEach { t ->
                    NavigationBarItem(
                        selected = current == t.route, label = { Text(t.title) }, icon = { Icon(t.icon, null) },
                        colors = NavigationBarItemDefaults.colors(selectedIconColor = Brand.ink, indicatorColor = Brand.snow, selectedTextColor = androidx.compose.ui.graphics.Color.White),
                        onClick = {
                            nav.navigate(t.route) { popUpTo(Tab.Powder.route) { saveState = true }; launchSingleTop = true; restoreState = true }
                        },
                    )
                }
            }
        },
    ) { pad ->
        NavHost(nav, Tab.Powder.route, Modifier.padding(pad)) {
            composable(Tab.Powder.route) { Screen("powder") { PowderScreen(openAlerts = { nav.navigate("alerts") }) { nav.navigate("resort/$it") } } }
            composable("alerts") { Box(Modifier.statusBarsPadding()) { AlertsScreen(back = { nav.popBackStack() }) { route(nav, it) } } }
            composable(Tab.Near.route) { Screen("near_me") { NearScreen { nav.navigate("resort/$it") } } }
            composable(Tab.Track.route) { Screen("track") { TrackScreen() } }
            composable(Tab.Crew.route) { Screen("crew") { CrewsScreen { route(nav, it) } } }
            composable("ride/{token}") { e ->
                Box(Modifier.statusBarsPadding()) { RideInviteScreen(e.arguments?.getString("token").orEmpty(), close = { nav.popBackStack() }) { route(nav, it) } }
            }
            composable("crew/{token}") { e ->
                val token = e.arguments?.getString("token").orEmpty()
                Box(Modifier.statusBarsPadding()) { CrewScreen(token, back = { nav.popBackStack() }) { route(nav, it) } }
            }
            composable(Tab.Plan.route) { Screen("plan") { PlanScreen { route(nav, it) } } }
            composable("trip/{token}") { e ->
                Box(Modifier.statusBarsPadding()) { TripScreen(e.arguments?.getString("token").orEmpty(), back = { nav.popBackStack() }) { route(nav, it) } }
            }
            composable("resort/{slug}") { e ->
                val slug = e.arguments?.getString("slug") ?: return@composable
                ResortScreen(slug, back = { nav.popBackStack() }, openWeb = { nav.navigate("web?path=" + Uri.encode(it)) })
            }
            composable("web?path={path}") { e ->
                Column {
                    IconButton({ nav.popBackStack() }) { Icon(Icons.AutoMirrored.Filled.ArrowBack, "Back") }
                    WebPage(e.arguments?.getString("path") ?: "/")
                }
            }
        }
    }
}

@Composable
private fun Screen(name: String, content: @Composable () -> Unit) {
    LaunchedEffect(name) { Analytics.screen(name) }
    Box(Modifier.statusBarsPadding()) { content() }
}

// Routes a snowway.app path to its screen (notifications, links, shortcuts).
fun route(nav: NavHostController, path: String) {
    val clean = path.substringBefore('?').substringBefore('#')
    val parts = clean.split('/').filter { it.isNotEmpty() }
    when {
        clean == "/" || clean == "/resorts" -> nav.navigate(Tab.Powder.route) { launchSingleTop = true }
        parts.size == 2 && parts[0] == "resorts" && !path.contains('#') -> nav.navigate("resort/${parts[1]}")
        clean == "/ski-resorts-near-me" -> nav.navigate(Tab.Near.route) { launchSingleTop = true }
        clean == "/ski" -> nav.navigate(Tab.Track.route) { launchSingleTop = true }
        clean == "/crew" -> nav.navigate(Tab.Crew.route) { launchSingleTop = true }
        // A friend tagged you on their ski day: add it and ride as a crew.
        parts.size == 2 && parts[0] == "r" && parts[1].matches(Regex("[a-z0-9]{8}")) -> nav.navigate("ride/${parts[1]}")
        clean == "/crew/new" -> { Crews.pendingNew = true; nav.navigate(Tab.Crew.route) { launchSingleTop = true } }
        // A crew link with nothing extra: the native crew. A claim link (from "Start a crew" on the website) makes this
        // phone a member first. Invites (?from=) stay on the web page, where you add your name and pass.
        // Tracking tags (a push's ?utm_...) don't count as extra.
        parts.size == 2 && parts[0] == "crew" && parts[1].matches(Regex("[a-z0-9]{8}")) && withoutUtm(path).let { !it.contains('?') && !it.contains('#') } ->
            nav.navigate("crew/${parts[1]}")
        parts.size == 3 && parts[0] == "crew" && parts[2] == "claim" -> kotlinx.coroutines.MainScope().launch {
            Crews.claim(path); nav.navigate("crew/${parts[1]}")
        }
        // A crew trip: native screen (its calendar file and other sub-pages stay on the web).
        parts.size == 2 && parts[0] == "trip" && parts[1].matches(Regex("[a-z0-9]{8}")) && !path.contains('#') -> nav.navigate("trip/${parts[1]}")
        clean == "/plan" -> {
            // "Start a trip here" (?where=) and a crew's "Plan a trip" (?crew=) set up the Plan tab first.
            val q = Uri.parse(path)
            q.getQueryParameter("where")?.takeIf { it.isNotBlank() }?.let { PlanRequests.place = it }
            q.getQueryParameter("crew")?.takeIf { it.matches(Regex("[a-z0-9]{8}")) }?.let { PlanRequests.crew = it }
            nav.navigate(Tab.Plan.route) { launchSingleTop = true }
        }
        clean == "/alerts" || clean == "/app/alerts" -> nav.navigate("alerts") { launchSingleTop = true }
        else -> nav.navigate("web?path=" + Uri.encode(path))
    }
}

// The path without its utm_ tracking params (other params and the #anchor stay).
private fun withoutUtm(path: String): String {
    val hash = path.indexOf('#').let { if (it < 0) "" else path.substring(it) }
    val noHash = path.removeSuffix(hash)
    if (!noHash.contains('?')) return path
    val kept = noHash.substringAfter('?').split('&').filter { it.isNotEmpty() && !it.startsWith("utm_") }
    return noHash.substringBefore('?') + (if (kept.isEmpty()) "" else "?" + kept.joinToString("&")) + hash
}

// A snowway.app page in the app's web view (the site serves its app layout to this user agent).
@SuppressLint("SetJavaScriptEnabled")
@Composable
fun WebPage(path: String) {
    var web by remember { mutableStateOf<WebView?>(null) }
    BackHandler(enabled = web?.canGoBack() == true) { web?.goBack() }
    AndroidView(
        factory = { ctx ->
            WebView(ctx).apply {
                settings.javaScriptEnabled = true
                settings.domStorageEnabled = true
                settings.userAgentString = settings.userAgentString + " " + Api.USER_AGENT + " SnowWayTabs/1"
                setBackgroundColor(android.graphics.Color.parseColor("#0F172A"))
                webViewClient = object : WebViewClient() {
                    override fun shouldOverrideUrlLoading(view: WebView, request: android.webkit.WebResourceRequest): Boolean {
                        val u = request.url
                        if (u.host == Api.host) return false
                        view.context.startActivity(Intent(Intent.ACTION_VIEW, u)) // other sites open in the browser
                        return true
                    }
                }
                val sep = if (path.contains('?')) "&" else "?"
                loadUrl("${Api.BASE}$path${sep}utm_source=android_app&utm_medium=app")
                web = this
            }
        },
        modifier = Modifier.fillMaxSize(),
    )
}
