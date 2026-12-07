import AppIntents
import Foundation

// A page the app should open once its web view is ready (set by intents that launch the app).
enum PendingOpen {
    static var path: String?
}

// Opens the app on the powder rankings. Used by the Control Center button; it runs in the app, not the widget.
@available(iOS 16.0, *)
struct OpenPowderIntent: AppIntent {
    static var title: LocalizedStringResource = "Open powder rankings"
    static var openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        PendingOpen.path = "/resorts"
        NotificationCenter.default.post(name: Notification.Name("snowWayOpenPath"), object: "/resorts")
        return .result()
    }
}

// Starts a ski day: Control Center, the Action button, Siri and Shortcuts. Opens the app on the Track tab and starts
// recording (or shows the one permission screen first, if location was never asked).
@available(iOS 16.0, *)
struct StartSkiDayIntent: AppIntent {
    static var title: LocalizedStringResource = "Start a ski day"
    static var description = IntentDescription("Starts recording your runs, vertical and top speed in SnowWay.")
    static var openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        PendingOpen.path = "/ski/start"
        NotificationCenter.default.post(name: Notification.Name("snowWayOpenPath"), object: "/ski/start")
        return .result()
    }
}
