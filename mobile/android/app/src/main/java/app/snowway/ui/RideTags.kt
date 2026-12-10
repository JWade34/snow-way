package app.snowway.ui

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.provider.ContactsContract
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import app.snowway.track.CrewDays
import app.snowway.track.SkiDay
import app.snowway.track.SkiDayStore
import app.snowway.track.Units
import kotlinx.coroutines.launch
import kotlinx.serialization.json.*
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.util.Locale
import java.util.UUID

// "Rode with" for friends who aren't on SnowWay yet. You pick a friend (Contacts or a typed first name), Messages
// opens with a link to your day (snowway.app/r/…), and they show on your day as invited. When they open the link in
// the app, they join a small crew with you, the day goes in their log, and your later days tag you together.
// Only the first name goes to the server. Phone numbers stay on this phone. Same as the iPhone app's RideTags.
object RideTagApi {
    class Made(val tag: SkiDay.Tag, val text: String, val url: String)
    class Invite(val inviter: String, val name: String, val joined: Boolean, val day: JsonObject?)

    suspend fun create(name: String, myName: String, day: SkiDay): Pair<Made?, String?> {
        val fields = mutableListOf("name" to name, "my_name" to myName)
        if (day.taggedBy == null) {
            fields += listOf("day_id" to day.id, "started_at" to Instant.ofEpochMilli((day.start * 1000).toLong()).toString(),
                "ended_at" to Instant.ofEpochMilli((day.end * 1000).toLong()).toString(),
                "skied_on" to Instant.ofEpochMilli((day.start * 1000).toLong()).atZone(ZoneId.systemDefault()).toLocalDate().toString(),
                "resort_slug" to (day.resortSlug ?: ""), "sport" to day.sport, "vertical_m" to "${kotlin.math.round(day.verticalM).toInt()}",
                "runs" to "${day.runCount}", "top_speed_ms" to "%.1f".format(Locale.US, day.topSpeedMS))
        }
        val r = Server.post("/r", fields)
        val j = r.json
        val token = j?.str("token"); val url = j?.str("url"); val text = j?.str("text")
        if (!r.ok || token == null || url == null || text == null) return null to (r.error ?: "No connection. Try again in a minute.")
        return Made(SkiDay.Tag(j.str("name") ?: name, token), text, url) to null
    }

    // Which of these tags the friends have opened in the app: token to (joined, their name).
    suspend fun status(tokens: List<String>): Map<String, Pair<Boolean, String?>>? {
        if (tokens.isEmpty()) return emptyMap()
        val r = Server.get("/r/status", listOf("tokens" to tokens.joinToString(",")))
        val rows = r.json?.get("tags") as? JsonArray ?: return null
        return rows.mapNotNull { it as? JsonObject }.mapNotNull { o ->
            o.str("token")?.let { t -> t to Pair((o["joined"] as? JsonPrimitive)?.booleanOrNull == true, o.str("joined_name")) }
        }.toMap()
    }

    suspend fun info(token: String): Invite? {
        val r = Server.get("/r/$token.json")
        val j = r.json ?: return null
        if (!r.ok) return null
        return Invite(j.str("inviter") ?: "A friend", j.str("name") ?: "", (j["joined"] as? JsonPrimitive)?.booleanOrNull == true, j["day"] as? JsonObject)
    }

    // Joins the friend's crew as you. The crew cookie it sets is kept in the shared cookie jar.
    suspend fun accept(token: String, myName: String): Pair<Boolean, String?> {
        val r = Server.post("/r/$token/accept", if (myName.isBlank()) emptyList() else listOf("member_name" to myName))
        return if (r.ok) true to null else false to (r.error ?: "No connection. Try again in a minute.")
    }

    // The friend's day as one in your log: their totals, marked as theirs.
    fun day(i: Invite, token: String): SkiDay? {
        val d = i.day ?: return null
        val start = d.str("started_at")?.let { runCatching { Instant.parse(it) }.getOrNull() } ?: return null
        val end = d.str("ended_at")?.let { runCatching { Instant.parse(it) }.getOrNull() } ?: return null
        fun num(k: String) = (d[k] as? JsonPrimitive)?.doubleOrNull ?: 0.0
        return SkiDay(id = UUID.randomUUID().toString(), sport = d.str("sport") ?: "ski", start = start.toEpochMilli() / 1000.0, end = end.toEpochMilli() / 1000.0,
            resort = d.str("resort"), resortSlug = d.str("resort_slug"), verticalM = num("vertical_m"), topSpeedMS = num("top_speed_ms"),
            taggedBy = i.inviter, taggedRuns = (d["runs"] as? JsonPrimitive)?.intOrNull, tagToken = token, rodeWith = listOf(i.inviter), sharedWithCrews = true)
    }

    private fun JsonObject.str(k: String) = (this[k] as? JsonPrimitive)?.takeIf { it.isString }?.content
}

// The day screen's "Who'd you ride with?": a contact (or a typed first name), then Messages with the invite.
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun TagFriendSheet(day: SkiDay, close: () -> Unit, added: (SkiDay.Tag) -> Unit) {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    var name by remember { mutableStateOf("") }
    var phone by remember { mutableStateOf<String?>(null) }
    val askMyName = Prefs.myName.isBlank()
    var myName by remember { mutableStateOf(Prefs.myName) }
    var working by remember { mutableStateOf(false) }
    var problem by remember { mutableStateOf<String?>(null) }
    val ready = name.isNotBlank() && (!askMyName || myName.isNotBlank())
    LaunchedEffect(Unit) { Analytics.capture("ride_tag_opened_sheet") }

    // Android's contact picker: no permission needed, and only the person tapped comes back.
    val pick = rememberLauncherForActivityResult(ActivityResultContracts.StartActivityForResult()) { res ->
        val uri = res.data?.data ?: return@rememberLauncherForActivityResult
        if (res.resultCode != Activity.RESULT_OK) return@rememberLauncherForActivityResult
        runCatching {
            context.contentResolver.query(uri, arrayOf(ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME, ContactsContract.CommonDataKinds.Phone.NUMBER), null, null, null)?.use { c ->
                if (c.moveToFirst()) {
                    name = c.getString(0).orEmpty().trim().split(" ").firstOrNull().orEmpty().take(30)
                    phone = c.getString(1)
                }
            }
        }
    }

    fun send() {
        working = true; problem = null
        if (askMyName) Prefs.myName = myName
        scope.launch {
            val (made, error) = RideTagApi.create(name.trim(), (if (askMyName) myName else Prefs.myName).trim(), day)
            working = false
            if (made == null) { problem = error; return@launch }
            // Messages, addressed and written, when we have their number; otherwise the share sheet.
            val p = phone
            val intent = if (p != null) Intent(Intent.ACTION_SENDTO, Uri.parse("smsto:" + Uri.encode(p))).putExtra("sms_body", made.text)
                else Intent.createChooser(Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, made.text), "Send the invite")
            runCatching { context.startActivity(intent) }.onFailure {
                context.startActivity(Intent.createChooser(Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, made.text), "Send the invite"))
            }
            Analytics.capture("ride_tag_sent", mapOf("how" to if (p != null) "messages" else "share_sheet", "from_contacts" to (p != null)))
            added(made.tag)
            close()
        }
    }

    ModalBottomSheet(close, sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true), containerColor = Brand.ink) {
        Column(Modifier.fillMaxWidth().verticalScroll(rememberScrollState()).padding(horizontal = 18.dp).padding(bottom = 30.dp), verticalArrangement = Arrangement.spacedBy(18.dp)) {
            Text("Who'd you ride with?", fontSize = 24.sp, fontWeight = FontWeight.Bold)
            Text("They get a text with your day. When they open it in SnowWay, you ride as a crew and your days show up together.", color = Brand.label, fontSize = 15.sp)
            OutlinedButton({ pick.launch(Intent(Intent.ACTION_PICK, ContactsContract.CommonDataKinds.Phone.CONTENT_URI)) }, Modifier.fillMaxWidth().height(50.dp),
                shape = RoundedCornerShape(14.dp), border = androidx.compose.foundation.BorderStroke(1.dp, Color.White.copy(alpha = 0.18f)),
                colors = ButtonDefaults.outlinedButtonColors(containerColor = Color.White.copy(alpha = 0.08f), contentColor = Color.White)) {
                Icon(Icons.Default.PersonAdd, null); Text("Choose from Contacts", Modifier.padding(start = 8.dp), fontSize = 16.sp, fontWeight = FontWeight.Bold)
            }
            TagField(if (phone == null) "Or type their first name" else "Their first name", name, "First name") { name = it.take(30) }
            if (askMyName) TagField("Your first name, so they know who it's from", myName, "Your name") { myName = it.take(30) }
            problem?.let { Text(it, color = Brand.amber, fontSize = 13.sp, fontWeight = FontWeight.SemiBold) }
            Button({ send() }, Modifier.fillMaxWidth().height(52.dp), enabled = ready && !working, shape = RoundedCornerShape(16.dp),
                colors = ButtonDefaults.buttonColors(containerColor = Color.White, contentColor = Brand.ink, disabledContainerColor = Color.White.copy(alpha = 0.4f))) {
                if (working) CircularProgressIndicator(Modifier.size(18.dp), color = Brand.ink, strokeWidth = 2.dp)
                else Text(if (phone == null) "Send the invite" else "Text ${name.ifBlank { "them" }}", fontSize = 17.sp, fontWeight = FontWeight.Bold)
            }
        }
    }
}

@Composable
private fun TagField(label: String, value: String, hint: String, change: (String) -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
        Text(label, color = Brand.label, fontSize = 13.sp, fontWeight = FontWeight.SemiBold)
        OutlinedTextField(value, change, Modifier.fillMaxWidth(), placeholder = { Text(hint, color = Brand.muted) }, singleLine = true, shape = RoundedCornerShape(14.dp),
            keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.Words),
            colors = OutlinedTextFieldDefaults.colors(focusedContainerColor = Color.White.copy(alpha = 0.08f), unfocusedContainerColor = Color.White.copy(alpha = 0.08f),
                focusedBorderColor = Color.White.copy(alpha = 0.3f), unfocusedBorderColor = Color.White.copy(alpha = 0.14f), cursorColor = Brand.snow))
    }
}

// Rode with: crew members matched automatically, plus friends you tagged by text (invited until they open it).
@OptIn(ExperimentalLayoutApi::class)
@Composable
fun RodeWithCard(day: SkiDay, rodeWith: List<String>, tags: List<SkiDay.Tag>, tag: () -> Unit) {
    val joinedNames = rodeWith.map { it.lowercase() }.toSet()
    val invited = tags.filter { it.joined != true && it.name.lowercase() !in joinedNames }
    val riders = rodeWith + tags.filter { it.joined == true }.map { it.joinedName ?: it.name }.filter { it.lowercase() !in joinedNames }
    Column {
        SectionLabel("Rode with")
        Column(Modifier.fillMaxWidth().glassCard(20.dp).padding(16.dp), verticalArrangement = Arrangement.spacedBy(14.dp)) {
            val by = day.taggedBy
            if (by != null) Text("Added from $by's tag. These are $by's numbers.", color = Brand.label, fontSize = 15.sp)
            else if (riders.isEmpty() && invited.isEmpty()) Text("Tag the friends you skied with, even if they're not on SnowWay. They get a text with your day, and once they're in, your days show up together.", color = Brand.label, fontSize = 15.sp)
            if (riders.isNotEmpty() || invited.isNotEmpty()) FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                for (n in riders) RiderChip(n, false)
                for (t in invited) RiderChip(t.name, true)
            }
            if (by == null) Button({ Analytics.capture("ski_day_tag", mapOf("tagged" to tags.size)); tag() }, Modifier.fillMaxWidth().height(50.dp), shape = RoundedCornerShape(16.dp),
                colors = ButtonDefaults.buttonColors(containerColor = Color.White, contentColor = Brand.ink)) {
                Icon(Icons.Default.PersonAdd, null); Text(if (riders.isEmpty() && invited.isEmpty()) "Add who you rode with" else "Add someone else", Modifier.padding(start = 8.dp), fontSize = 16.sp, fontWeight = FontWeight.Bold)
            }
        }
    }
}

@Composable
private fun RiderChip(name: String, invited: Boolean) {
    Row(Modifier.background(Color.White.copy(alpha = if (invited) 0.05f else 0.1f), CircleShape)
        .then(if (invited) Modifier.border(1.dp, Color.White.copy(alpha = 0.18f), CircleShape) else Modifier)
        .padding(start = 4.dp, end = 12.dp, top = 4.dp, bottom = 4.dp), verticalAlignment = Alignment.CenterVertically) {
        Box(Modifier.size(28.dp).background(if (invited) Color.White.copy(alpha = 0.14f) else Brand.ice, CircleShape), contentAlignment = Alignment.Center) {
            Text(name.take(1).uppercase(), color = if (invited) Color.White else Brand.ink, fontSize = 12.sp, fontWeight = FontWeight.Black)
        }
        Text(name, Modifier.padding(start = 8.dp), fontSize = 14.sp, fontWeight = FontWeight.SemiBold)
        if (invited) Text(" invited", color = Brand.muted, fontSize = 12.sp, fontWeight = FontWeight.SemiBold)
    }
}

// The friend's side: snowway.app/r/… opened in the app. Accepting joins a crew with the friend and adds their day.
@Composable
fun RideInviteScreen(token: String, close: () -> Unit, open: (String) -> Unit) {
    val scope = rememberCoroutineScope()
    var invite by remember { mutableStateOf<RideTagApi.Invite?>(null) }
    var failed by remember { mutableStateOf(false) }
    var working by remember { mutableStateOf(false) }
    var problem by remember { mutableStateOf<String?>(null) }
    var done by remember { mutableStateOf(false) }
    LaunchedEffect(token) { Analytics.screen("ride_invite"); invite = RideTagApi.info(token); failed = invite == null }
    androidx.activity.compose.BackHandler(onBack = close)

    val i = invite
    val dayDate = i?.day?.let { (it["skied_on"] as? JsonPrimitive)?.contentOrNull }?.let { runCatching { LocalDate.parse(it) }.getOrNull() }
    val days = remember(done) { SkiDayStore.all() }
    val alreadyAdded = days.any { it.tagToken == token }
    // You recorded the same day yourself: keep yours, just join.
    val alreadyHave = dayDate != null && days.any { (it.taggedBy == null && Instant.ofEpochMilli((it.start * 1000).toLong()).atZone(ZoneId.systemDefault()).toLocalDate() == dayDate) || it.tagToken == token }

    fun accept(inv: RideTagApi.Invite) {
        working = true; problem = null
        scope.launch {
            val (ok, error) = RideTagApi.accept(token, Prefs.myName)
            working = false
            if (!ok) { problem = error; return@launch }
            if (!alreadyHave && !alreadyAdded) RideTagApi.day(inv, token)?.let { SkiDayStore.save(it) }
            Analytics.capture("ride_tag_accepted", mapOf("added_day" to !alreadyHave))
            done = true
        }
    }

    Box(Modifier.fillMaxSize().background(Brush.verticalGradient(listOf(Mood.Bluebird.top, Mood.Bluebird.top.copy(alpha = 0.5f), Brand.ink)))) {
        Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(16.dp), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(16.dp)) {
            Row(Modifier.fillMaxWidth()) { TextButton(close) { Text(if (done) "Done" else "Not now", color = Color.White, fontSize = 16.sp) } }
            when {
                i != null -> {
                    Icon(Icons.Default.People, null, Modifier.size(48.dp).padding(top = 8.dp), tint = Brand.snow)
                    Text("${i.inviter} tagged you", fontSize = 32.sp, fontWeight = FontWeight.Black, textAlign = TextAlign.Center)
                    val resort = (i.day?.get("resort") as? JsonPrimitive)?.contentOrNull
                    Text(listOfNotNull(resort, dayDate?.format(DateTimeFormatter.ofPattern("EEEE, MMMM d", Locale.US))).joinToString(" · "), color = Brand.label, fontSize = 17.sp, fontWeight = FontWeight.SemiBold)
                    val v = (i.day?.get("vertical_m") as? JsonPrimitive)?.doubleOrNull ?: 0.0
                    if (v > 0) {
                        Row(verticalAlignment = Alignment.Bottom) {
                            Text(Units.verticalNumber(v), color = Brand.snow, fontSize = 56.sp, fontWeight = FontWeight.Black)
                            Text(" ${Units.verticalUnit} down", Modifier.padding(bottom = 10.dp), color = Brand.label, fontSize = 17.sp, fontWeight = FontWeight.SemiBold)
                        }
                        Text("${i.inviter}'s numbers. ${(i.day?.get("runs") as? JsonPrimitive)?.intOrNull ?: 0} runs.", color = Brand.muted, fontSize = 13.sp)
                    }
                    if (done) {
                        Text("You're riding with ${i.inviter}. Your days will show up together.", color = Brand.ice, fontSize = 17.sp, fontWeight = FontWeight.SemiBold, textAlign = TextAlign.Center)
                        Button({ close(); open("/ski") }, Modifier.fillMaxWidth().height(52.dp), shape = RoundedCornerShape(16.dp),
                            colors = ButtonDefaults.buttonColors(containerColor = Color.White, contentColor = Brand.ink)) { Text("See your days", fontSize = 17.sp, fontWeight = FontWeight.Bold) }
                    } else {
                        problem?.let { Text(it, color = Brand.amber, fontSize = 13.sp, fontWeight = FontWeight.SemiBold, textAlign = TextAlign.Center) }
                        Button({ accept(i) }, Modifier.fillMaxWidth().height(52.dp), enabled = !working, shape = RoundedCornerShape(16.dp),
                            colors = ButtonDefaults.buttonColors(containerColor = Color.White, contentColor = Brand.ink)) {
                            if (working) CircularProgressIndicator(Modifier.size(18.dp), color = Brand.ink, strokeWidth = 2.dp)
                            else Text(if (alreadyHave) "Ride with ${i.inviter}" else "Add it to my days", fontSize = 17.sp, fontWeight = FontWeight.Bold)
                        }
                        Text(when {
                            alreadyAdded -> "This day is already in your days."
                            alreadyHave -> "You tracked this day too, so we'll keep your own numbers."
                            else -> "Next time, track your day in SnowWay and you'll get your own runs, vertical and speed."
                        }, color = Brand.muted, fontSize = 13.sp, textAlign = TextAlign.Center)
                    }
                }
                failed -> Column(Modifier.padding(top = 60.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                    Icon(Icons.Default.WifiOff, null, Modifier.size(40.dp), tint = Brand.muted)
                    Text("Couldn't open this tag", Modifier.padding(top = 10.dp), fontSize = 20.sp, fontWeight = FontWeight.Bold)
                    Text("Check your connection and tap the link again.", color = Brand.label)
                }
                else -> CircularProgressIndicator(Modifier.padding(top = 80.dp), color = Color.White)
            }
        }
    }
}
