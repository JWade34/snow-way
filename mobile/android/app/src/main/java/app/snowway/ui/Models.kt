package app.snowway.ui

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable

// The /api/app feed: the same numbers every resort page shows (field names match the iPhone app's NativeData.swift).

@Serializable
data class PowderRow(
    val slug: String,
    val name: String,
    val region: String = "",
    @SerialName("next_3_days_in") val next3DaysIn: Int? = null,
    @SerialName("next_7_days_in") val next7DaysIn: Int? = null,
    @SerialName("temp_f") val tempF: Int? = null,
    val miles: Int? = null,
    @SerialName("daily_in") val dailyIn: List<Double>? = null,
    val lat: Double? = null,
    val lng: Double? = null,
) {
    val week get() = next7DaysIn ?: 0
    val three get() = next3DaysIn ?: 0
}

@Serializable
data class PowderFeed(val resorts: List<PowderRow>, @SerialName("updated_at") val updatedAt: String? = null)

@Serializable
data class ResortList(val resorts: List<PowderRow>)

@Serializable
data class ResortForecast(
    val id: Int? = null,
    val slug: String,
    val name: String,
    val region: String = "",
    @SerialName("next_3_days_in") val next3DaysIn: Int? = null,
    @SerialName("next_7_days_in") val next7DaysIn: Int? = null,
    @SerialName("next_14_days_in") val next14DaysIn: Int? = null,
    @SerialName("last_48h_in") val last48hIn: Int? = null,
    @SerialName("temp_f") val tempF: Int? = null,
    val passes: List<String> = emptyList(),
    val status: String? = null,
    @SerialName("summit_ft") val summitFt: Int? = null,
    @SerialName("mid_ft") val midFt: Int? = null,
    @SerialName("vertical_ft") val verticalFt: Int? = null,
    val airport: String? = null,
    @SerialName("updated_at") val updatedAt: String? = null,
    @SerialName("snow_starts_at") val snowStartsAt: String? = null,
    @SerialName("snowing_now") val snowingNow: Boolean? = null,
    @SerialName("storm_stay") val stormStay: StormStay? = null,
    val days: List<Day> = emptyList(),
    val report: Report? = null,
    val hours: List<Hour>? = null,
    val gear: Gear? = null,
) {
    @Serializable
    data class Day(
        val date: String,
        @SerialName("snow_in") val snowIn: Double = 0.0,
        @SerialName("summit_in") val summitIn: Double? = null,
        @SerialName("high_f") val highF: Int? = null,
        @SerialName("low_f") val lowF: Int? = null,
        @SerialName("wind_mph") val windMph: Int? = null,
        val sky: String? = null,
    )

    @Serializable
    data class Report(
        @SerialName("last_24h_in") val last24hIn: Double? = null,
        @SerialName("last_7_days_in") val last7DaysIn: Double? = null,
        @SerialName("depth_in") val depthIn: Int? = null,
        @SerialName("depth_station") val depthStation: String? = null,
        val season: String? = null,
        @SerialName("wind_mph") val windMph: Int? = null,
        val sky: String? = null,
        @SerialName("official_url") val officialUrl: String? = null,
        @SerialName("webcams_url") val webcamsUrl: String? = null,
        @SerialName("trail_map_url") val trailMapUrl: String? = null,
        @SerialName("base_ft") val baseFt: Int? = null,
    )

    @Serializable
    data class Gear(val note: String = "", val sets: List<GearSet> = emptyList())

    @Serializable
    data class GearSet(val title: String, val items: List<GearItem> = emptyList(), val guide: GearGuide? = null)

    @Serializable
    data class GearItem(val label: String, val url: String)

    @Serializable
    data class GearGuide(val label: String, val path: String)

    @Serializable
    data class Hour(
        val at: Long,
        val t: String,
        @SerialName("temp_f") val tempF: Int? = null,
        @SerialName("snow_in") val snowIn: Double = 0.0,
        val rain: Boolean = false,
        @SerialName("wind_mph") val windMph: Int? = null,
        val sky: String? = null,
    )

    @Serializable
    data class StormStay(val peak: String, val checkin: String, val checkout: String)

    val hasSummit get() = days.any { (it.summitIn ?: 0.0) > 0 }

    // Hours from now on (the feed can start a block back).
    val hoursAhead: List<Hour> get() {
        val now = System.currentTimeMillis() / 1000 - 3 * 3600
        return hours.orEmpty().filter { it.at >= now }
    }

    // The sky behind the screen, same rule as the iPhone app.
    val mood: Mood get() {
        val week = next7DaysIn ?: 0; val three = next3DaysIn ?: 0
        val today = days.firstOrNull()
        if (three >= 8 || week >= 18) return Mood.Storm
        if (three >= 1 || (today?.snowIn ?: 0.0) >= 0.5) return Mood.Snowing
        val sky = today?.sky.orEmpty().lowercase()
        if ("clear" in sky || "sunny" in sky || "mainly" in sky) return Mood.Bluebird
        return if (week > 0) Mood.Snowing else if (sky.isEmpty()) Mood.Bluebird else Mood.Cloudy
    }
}
