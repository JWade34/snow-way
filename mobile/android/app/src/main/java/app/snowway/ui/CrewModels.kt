package app.snowway.ui

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable

// The Crew tab's cards (GET /api/app/crews?tokens=…), same fields as the iPhone app's CrewSummary.
@Serializable
data class CrewSummary(
    val token: String,
    val name: String,
    val url: String,
    val home: String? = null,
    val members: List<Member> = emptyList(),
    val pick: Pick? = null,
    @SerialName("next_trip") val nextTrip: NextTrip? = null,
    @SerialName("invite_text") val inviteText: String = "",
) {
    @Serializable data class Member(val name: String, val pass: String = "No pass")
    @Serializable data class Pick(
        val slug: String, val name: String, val region: String = "",
        @SerialName("next_7_days_in") val next7DaysIn: Int = 0,
        @SerialName("next_3_days_in") val next3DaysIn: Int = 0,
        @SerialName("daily_in") val dailyIn: List<Double>? = null,
    )
    @Serializable data class NextTrip(val token: String, val resort: String, val dates: String, val countdown: String, val going: Int = 0)
}

@Serializable data class CrewList(val crews: List<CrewSummary> = emptyList())

// One crew (GET /crew/<token> as JSON). The phone's crew cookie says which member is "you".
@Serializable
data class CrewPage(
    val token: String,
    val name: String,
    val url: String,
    @SerialName("invite_text") val inviteText: String = "",
    val home: Boolean = false,
    @SerialName("home_name") val homeName: String? = null,
    @SerialName("emails_on") val emailsOn: Boolean? = null,
    @SerialName("me_id") val meId: Int? = null,
    val creator: Boolean = false,
    val members: List<Member> = emptyList(),
    val lead: Resort? = null,
    @SerialName("rsvp_options") val rsvpOptions: List<Option> = emptyList(),
    @SerialName("my_rsvp") val myRsvp: String? = null,
    val rsvps: Map<String, List<String>> = emptyMap(),
    @SerialName("ranking_title") val rankingTitle: String = "",
    val ranking: List<Resort> = emptyList(),
    val season: List<SeasonRow>? = null,
    @SerialName("next_trip") val nextTrip: NextTrip? = null,
    // Server 12/22/2026. solo: under 2 members (null from older servers: count the members). start_trip: a one-tap
    // trip for the coming weekend, null when the crew already has a trip coming up.
    val solo: Boolean? = null,
    @SerialName("start_trip") val startTrip: StartTrip? = null,
) {
    @Serializable data class StartTrip(
        val resort: NextTrip.Place = NextTrip.Place("", ""),
        @SerialName("starts_on") val startsOn: String = "",
        @SerialName("ends_on") val endsOn: String = "",
        val label: String = "",
        @SerialName("forecast_inches") val forecastInches: Int? = null,
        val everyone: Boolean = false,
        @SerialName("rooms_for") val roomsFor: Int = 0,
    )
    @Serializable data class Member(val id: Int, val name: String, val pass: String = "No pass", val me: Boolean = false)
    @Serializable data class Resort(
        val id: Int, val slug: String, val name: String, val region: String = "",
        @SerialName("next_7_days_in") val next7DaysIn: Int = 0,
        @SerialName("next_3_days_in") val next3DaysIn: Int = 0,
        @SerialName("daily_in") val dailyIn: List<Double>? = null,
    )
    @Serializable data class Option(val key: String, val label: String)
    @Serializable data class SeasonRow(val name: String, val days: Int = 0, @SerialName("vertical_m") val verticalM: Double = 0.0, val me: Boolean = false)
    @Serializable data class NextTrip(
        val token: String,
        val resort: Place,
        val dates: String,
        val countdown: String,
        val underway: Boolean = false,
        val over: Boolean = false,
        @SerialName("forecast_inches") val forecastInches: Int? = null,
        @SerialName("daily_in") val dailyIn: List<Double>? = null,
        @SerialName("odds_percent") val oddsPercent: Int? = null,
        @SerialName("odds_month") val oddsMonth: String? = null,
        val going: List<String> = emptyList(),
        @SerialName("my_status") val myStatus: String? = null,
        @SerialName("stay_path") val stayPath: String = "",
    ) { @Serializable data class Place(val slug: String, val name: String) }
}

// A crew just made (POST /crew).
@Serializable
data class CrewMade(
    val token: String, val name: String, val url: String,
    @SerialName("claim_path") val claimPath: String = "",
    @SerialName("invite_text") val inviteText: String = "",
)

// Invites a friend might have copied: a crew (or its claim link), a trip, or a ride tag.
fun invitePath(text: String): String? {
    val m = Regex("""snowway\.app(/crew/[a-z0-9]{8}(?:/claim\?key=\S+)?|/trip/[a-z0-9]{8}|/r/[a-z0-9]{8})""", RegexOption.IGNORE_CASE).find(text) ?: return null
    val path = m.groupValues[1]
    return if (path.contains("/claim?")) path else path.lowercase()
}

// The share text without its link (the link goes separately, so it previews as a card).
fun CrewSummary.inviteLine() = inviteText.replace(url, "").trim()
fun CrewPage.inviteLine() = inviteText.replace(url, "").trim()

// A crew of one: the invite comes first.
val CrewPage.isSolo: Boolean get() = solo ?: (members.size < 2)

// The one-tap weekend trip, when the server sent a usable one.
val CrewPage.startable: CrewPage.StartTrip? get() = startTrip?.takeIf { it.resort.slug.isNotEmpty() && it.startsOn.isNotEmpty() && it.endsOn.isNotEmpty() }

// "5 skiers · 3 Ikon, 1 Epic, 1 no pass": the biggest group first.
fun passLine(passes: List<String>): String {
    val counts = passes.groupingBy { it }.eachCount().entries.sortedWith(compareByDescending<Map.Entry<String, Int>> { it.value }.thenBy { it.key })
    return "${passes.size} skiers · " + counts.joinToString(", ") { "${it.value} ${if (it.key == "No pass") "no pass" else it.key}" }
}
