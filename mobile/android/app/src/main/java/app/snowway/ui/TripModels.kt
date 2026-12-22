package app.snowway.ui

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import java.time.LocalDate

// The Plan tab and the trip page (field names match the iPhone app's PlanView.swift and TripView.swift).

// GET /api/app/plan: the planner's answer for one question (dates, where, who).
@Serializable
data class PlanFeed(
    @SerialName("date_options") val dateOptions: List<PlanDate> = emptyList(),
    @SerialName("when") val whenDates: PlanDate,
    @SerialName("where_label") val whereLabel: String? = null,
    @SerialName("where_missed") val whereMissed: Boolean = false,
    val forecast: Boolean = false,
    val month: String = "",
    @SerialName("max_days") val maxDays: Int = 14,
    val places: List<String>? = null,
    @SerialName("place_resorts") val placeResorts: List<PlanPlaceGroup>? = null,
    val picks: List<PlanPick> = emptyList(),
    @SerialName("gear_path") val gearPath: String? = null, // "Gear reviewers like": the seasonal gear guide
    val nearby: List<PlanNearby>? = null, // the resorts closest to the phone, for "Where are you headed?"
)

@Serializable
data class PlanNearby(val slug: String, val name: String, val region: String = "", val miles: Int = 0)

@Serializable
data class PlanDate(
    val key: String,
    val label: String,
    @SerialName("starts_on") val startsOn: String,
    @SerialName("ends_on") val endsOn: String,
) {
    val start: LocalDate get() = runCatching { LocalDate.parse(startsOn) }.getOrDefault(LocalDate.now())
    val end: LocalDate get() = runCatching { LocalDate.parse(endsOn) }.getOrDefault(LocalDate.now())
}

@Serializable
data class PlanPick(
    val slug: String,
    val name: String,
    val region: String = "",
    val airport: String? = null,
    val kind: String = "forecast",
    val value: Int? = null,
    val coverage: String? = null,
    val everyone: Boolean = true,
    @SerialName("your_pick") val yourPick: Boolean = false,
    // Trip facts (server 12/20/2026).
    @SerialName("airport_name") val airportName: String? = null,
    val opening: String? = null,
    @SerialName("lift_ticket") val liftTicket: Int? = null,
    @SerialName("lift_tickets_path") val liftTicketsPath: String? = null,
    @SerialName("lift_ticket_line") val liftTicketLine: String? = null,
    @SerialName("stay_path") val stayPath: String? = null,
)

@Serializable
data class PlanPlaceGroup(val state: String, val resorts: List<PlanPlaceResort> = emptyList())

@Serializable
data class PlanPlaceResort(val name: String, val slug: String)

// GET /api/app/trips?tokens=: this phone's upcoming crew trips.
@Serializable
data class PlanTripList(val trips: List<PlanTripSummary> = emptyList())

@Serializable
data class PlanTripSummary(
    val token: String,
    val url: String = "",
    val resort: String,
    val slug: String,
    val crew: String = "",
    val dates: String,
    val countdown: String = "",
    val going: Int = 0,
    val members: Int = 0,
    val waiting: List<String> = emptyList(),
    @SerialName("crew_token") val crewToken: String? = null,
    @SerialName("starts_on") val startsOn: String? = null,
    @SerialName("ends_on") val endsOn: String? = null,
)

// GET /api/app/guides: the trip-planning starters, then every guide topic.
@Serializable
data class PlanGuides(val starters: List<Starter> = emptyList(), val topics: List<Topic> = emptyList()) {
    @Serializable
    data class Starter(val symbol: String = "", val title: String, val blurb: String = "", val path: String)
    @Serializable
    data class Topic(val name: String, val path: String, val count: Int = 0)
}

// GET /api/app/crews?tokens=: only what the planner's "Who" needs (name and head count).
@Serializable
data class PlanCrewList(val crews: List<PlanCrew> = emptyList())

@Serializable
data class PlanCrew(val token: String, val name: String, val members: List<PlanCrewMember> = emptyList())

@Serializable
data class PlanCrewMember(val name: String? = null, val pass: String? = null)

// POST /plan (Accept: application/json): the trip just made, ready to share.
@Serializable
data class PlanTripMade(
    val token: String,
    val url: String = "",
    @SerialName("share_url") val shareUrl: String = "",
    val title: String = "",
    val dates: String = "",
    @SerialName("share_text") val shareText: String = "",
    @SerialName("crew_token") val crewToken: String = "",
    @SerialName("claim_path") val claimPath: String? = null,
    val resort: String? = null,
    @SerialName("crew_name") val crewName: String? = null,
    @SerialName("ask_name") val askName: Boolean = false, // this phone's crew member has no name yet (server 12/22/2026)
)

// POST /trip/:token/name: the name is saved, and the share text now says who's asking.
@Serializable
data class TripNameSaved(
    val ok: Boolean = false,
    val name: String = "",
    @SerialName("share_text") val shareText: String = "",
)

// GET /trip/:token (Accept: application/json): one trip page.
@Serializable
data class TripPage(
    val token: String,
    val title: String = "",
    val url: String = "",
    @SerialName("share_url") val shareUrl: String = "",
    @SerialName("share_text") val shareText: String = "",
    val resort: TripResort,
    val crew: TripCrew,
    val dates: String = "",
    @SerialName("starts_on") val startsOn: String? = null,
    @SerialName("ends_on") val endsOn: String? = null,
    val countdown: String = "",
    val over: Boolean = false,
    val adults: Int = 1,
    val forecast: Boolean = false,
    @SerialName("forecast_inches") val forecastInches: Int? = null,
    @SerialName("odds_percent") val oddsPercent: Int? = null,
    @SerialName("odds_month") val oddsMonth: String? = null,
    @SerialName("forecast_from") val forecastFrom: String = "",
    @SerialName("me_id") val meId: Int? = null,
    val status: String? = null,
    val creator: Boolean = false,
    val statuses: List<TripOption> = emptyList(),
    val going: List<String> = emptyList(),
    @SerialName("going_me") val goingMe: Boolean? = null,
    @SerialName("going_others") val goingOthers: List<String>? = null,
    @SerialName("going_unnamed") val goingUnnamed: Int? = null,
    val waiting: List<String> = emptyList(),
    @SerialName("stay_path") val stayPath: String = "",
    @SerialName("calendar_url") val calendarUrl: String = "",
    val recap: TripRecap? = null,
    // Planning facts (server 12/20/2026).
    @SerialName("airport_name") val airportName: String? = null,
    val opening: String? = null,
    @SerialName("lift_ticket") val liftTicket: Int? = null,
    @SerialName("lift_tickets_path") val liftTicketsPath: String? = null,
    @SerialName("lift_ticket_line") val liftTicketLine: String? = null,
    @SerialName("where_to_stay_path") val whereToStayPath: String? = null,
    @SerialName("gear_path") val gearPath: String? = null,
    @SerialName("ask_name") val askName: Boolean = false, // this phone's crew member has no name yet (server 12/22/2026)
)

@Serializable
data class TripResort(val slug: String, val name: String, val airport: String? = null)

@Serializable
data class TripCrew(val token: String, val name: String)

@Serializable
data class TripOption(val key: String, val label: String)

@Serializable
data class TripRecap(
    val title: String = "",
    val rows: List<Row> = emptyList(),
    @SerialName("total_vertical_m") val totalVerticalM: Double = 0.0,
) {
    @Serializable
    data class Row(
        val name: String,
        val me: Boolean = false,
        val days: Int = 0,
        @SerialName("vertical_m") val verticalM: Double = 0.0,
        val runs: Int = 0,
        @SerialName("top_speed_ms") val topSpeedMs: Double = 0.0,
    )
}
