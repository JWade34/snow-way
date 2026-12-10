package app.snowway.track

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlin.math.max
import kotlin.math.sqrt

// The iPhone app's SegmenterTests, same days and same answers, so both apps measure a day the same way.
class SegmenterTest {
    // Repeatable noise (the same generator as the Swift tests).
    class SeededRng(private var state: ULong) {
        fun next(lo: Double, hi: Double): Double {
            state = state * 6364136223846793005UL + 1442695040888963407UL
            return lo + (hi - lo) * (state shr 11).toDouble() / (1UL shl 53).toDouble()
        }
    }

    class DayBuilder {
        val samples = mutableListOf<Sample>()
        var t = 1_765_000_000.0; var lat = 40.58; val lng = -111.64; var alt = 2600.0
        val rng = SeededRng(42UL); var baroBias = 0.0

        fun add(seconds: Int, verticalSpeed: Double, speed: Double, motion: Sample.Motion = Sample.Motion.Unknown, spikeEvery: Int = 0) {
            for (i in 0 until seconds) {
                t += 1; alt += verticalSpeed
                val horizontal = sqrt(max(0.0, speed * speed - verticalSpeed * verticalSpeed))
                lat += horizontal / 111_000
                baroBias += rng.next(-0.002, 0.002)
                var reported = speed + rng.next(-0.3, 0.3)
                if (spikeEvery > 0 && i % spikeEvery == spikeEvery - 1) reported = 80.0
                samples += Sample(t, lat + rng.next(-0.00004, 0.00004), lng, 6.0, alt + rng.next(-8.0, 8.0), max(0.0, reported), 0.8,
                    baroAltitude = alt - 2600 + baroBias + rng.next(-0.4, 0.4), motion = motion)
            }
        }

        fun lap(drop: Double, runSpeed: Double = 11.0, liftLine: Int = 180) {
            add(liftLine, 0.0, 0.2, Sample.Motion.Stationary)
            add((drop / 2.2).toInt(), 2.2, 4.5)
            add(40, 0.0, 0.5, Sample.Motion.Walking)
            add((drop / 1.6).toInt(), -1.6, runSpeed, spikeEvery = 97)
        }
    }

    private fun stats(s: List<Sample>) = DayStats(Segmenter.segment(s), s)

    @Test fun lapsAreCountedWithRightVertical() {
        val d = DayBuilder(); repeat(6) { d.lap(420.0) }
        val s = stats(d.samples)
        assertEquals(6, s.runs); assertEquals(6, s.lifts)
        assertEquals(6 * 420.0, s.vertical, 6 * 420 * 0.03)
        assertEquals(11.3, s.topSpeed, 0.6)
        assertTrue(s.timeInLines > 5 * 150)
    }

    @Test fun aFallMidRunDoesNotSplitIt() {
        val d = DayBuilder()
        d.add(200, 2.2, 4.5); d.add(120, -1.6, 11.0); d.add(90, 0.0, 0.1, Sample.Motion.Stationary); d.add(120, -1.6, 11.0)
        val s = stats(d.samples)
        assertEquals(1, s.runs); assertEquals(384.0, s.vertical, 15.0)
    }

    @Test fun lunchSplitsTheDayButAddsNothing() {
        val d = DayBuilder(); d.lap(400.0); d.add(45 * 60, 0.0, 0.3, Sample.Motion.Walking); d.lap(400.0)
        val s = stats(d.samples)
        assertEquals(2, s.runs); assertEquals(800.0, s.vertical, 24.0)
    }

    @Test fun smallBumpsAreNotRuns() {
        val d = DayBuilder()
        d.add(60, 0.0, 1.2, Sample.Motion.Walking); d.add(12, -1.0, 3.0); d.add(60, 0.0, 1.2, Sample.Motion.Walking)
        val s = stats(d.samples)
        assertEquals(0, s.runs); assertEquals(0.0, s.vertical, 0.0)
    }

    @Test fun aWalkAroundTheHouseFindsNoRuns() {
        val d = DayBuilder(); d.add(30 * 60, 0.0, 1.3, Sample.Motion.Walking)
        val s = stats(d.samples)
        assertEquals(0, s.runs); assertEquals(0, s.lifts); assertEquals(30 * 60 - 1.0, s.dayLength, 1.0)
    }

    @Test fun theDriveHomeIsNotARun() {
        val d = DayBuilder(); d.lap(400.0); d.add(600, -0.9, 26.0, Sample.Motion.Automotive)
        val s = stats(d.samples)
        assertEquals(1, s.runs); assertEquals(400.0, s.vertical, 12.0)
    }

    @Test fun withoutABarometerGpsAltitudeStillWorks() {
        val d = DayBuilder(); repeat(3) { d.lap(450.0) }
        val noBaro = d.samples.map { it.copy(baroAltitude = Double.NaN) }
        val s = stats(noBaro)
        assertEquals(3, s.runs); assertEquals(1350.0, s.vertical, 1350 * 0.08)
    }

    @Test fun rawLogLinesRoundTrip() {
        val d = DayBuilder(); d.lap(300.0)
        assertEquals(d.samples, d.samples.map { Sample.parse(it.line()) })
        assertEquals(null, Sample.parse("1765000000.0,40.5"))  // a torn last line is dropped, not a crash
    }
}
