import Contacts
import ContactsUI
import MessageUI
import SwiftUI

// "Rode with" for friends who aren't on SnowWay yet. You pick a friend (Contacts or a typed first name), Messages
// opens with a link to your day (snowway.app/r/…), and they show on your day as invited. When they open the link in
// the app, they join a small crew with you, the day goes in their log, and your later days tag you together.
// Only the first name goes to the server. Phone numbers stay on this phone (Messages sends the text, not SnowWay).

// MARK: Server

@MainActor
enum RideTagAPI {
    struct Made { let tag: SkiDay.Tag; let text: String; let url: String }

    // The tag for one friend on one day. nil + message when it didn't work.
    static func create(name: String, myName: String, day: SkiDay) async -> (Made?, String?) {
        let iso = ISO8601DateFormatter()
        var fields = ["name": name, "my_name": myName]
        if day.taggedBy == nil { // a day from someone else's tag isn't yours to share
            fields.merge([
                "day_id": day.id.uuidString, "started_at": iso.string(from: day.start), "ended_at": iso.string(from: day.end),
                "skied_on": NativeAPI.dayFormatter.string(from: day.start), "resort_slug": day.resortSlug ?? "", "sport": day.sport.rawValue,
                "vertical_m": String(Int(day.verticalM)), "runs": String(day.runCount), "top_speed_ms": String(format: "%.1f", day.topSpeedMS),
            ]) { a, _ in a }
        }
        let (status, json) = await send("POST", "/r", fields)
        guard status == 200, let json, let token = json["token"] as? String, let url = json["url"] as? String, let text = json["text"] as? String else {
            return (nil, (json?["error"] as? String) ?? "No connection. Try again in a minute.")
        }
        return (Made(tag: SkiDay.Tag(name: (json["name"] as? String) ?? name, token: token), text: text, url: url), nil)
    }

    // Which of these tags the friends have opened in the app.
    static func status(_ tokens: [String]) async -> [String: (joined: Bool, name: String?)]? {
        guard !tokens.isEmpty else { return [:] }
        let (status, json) = await send("GET", "/r/status?tokens=\(tokens.joined(separator: ","))", nil)
        guard status == 200, let rows = json?["tags"] as? [[String: Any]] else { return nil }
        var out: [String: (joined: Bool, name: String?)] = [:]
        for r in rows { if let t = r["token"] as? String { out[t] = ((r["joined"] as? Bool) ?? false, r["joined_name"] as? String) } }
        return out
    }

    struct Invite {
        let inviter: String
        let name: String
        let joined: Bool
        let day: [String: Any]?
    }

    static func info(_ token: String) async -> Invite? {
        let (status, json) = await send("GET", "/r/\(token).json", nil)
        guard status == 200, let json else { return nil }
        return Invite(inviter: json["inviter"] as? String ?? "A friend", name: json["name"] as? String ?? "",
                      joined: json["joined"] as? Bool ?? false, day: json["day"] as? [String: Any])
    }

    // Joins the friend's crew as you. The crew cookie it sets is kept by NativeAPI.adoptCookies.
    static func accept(_ token: String, myName: String) async -> (Bool, String?) {
        let (status, json) = await send("POST", "/r/\(token)/accept", myName.isEmpty ? [:] : ["member_name": myName])
        if status == 200 { return (true, nil) }
        return (false, (json?["error"] as? String) ?? "No connection. Try again in a minute.")
    }

    private static func send(_ method: String, _ path: String, _ fields: [String: String]?) async -> (Int, [String: Any]?) {
        guard let url = URL(string: path, relativeTo: NativeAPI.base) else { return (0, nil) }
        var request = URLRequest(url: url, timeoutInterval: 20)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("1", forHTTPHeaderField: "X-SnowWay-Native")
        request.setValue("SnowWay/2 (iPhone) SnowWayApp/1.0 (iOS) SnowWayTabs/1", forHTTPHeaderField: "User-Agent") // counted as the app
        if let fields {
            var form = URLComponents()
            form.queryItems = fields.map { URLQueryItem(name: $0.key, value: $0.value) }
            request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
            request.httpBody = (form.percentEncodedQuery ?? "").replacingOccurrences(of: "+", with: "%2B").data(using: .utf8)
        }
        await CrewPageStore.addCrewCookies(to: &request)
        guard let (data, response) = try? await NativeAPI.session.data(for: request), let http = response as? HTTPURLResponse else { return (0, nil) }
        await NativeAPI.adoptCookies(from: http)
        return (http.statusCode, try? JSONSerialization.jsonObject(with: data) as? [String: Any])
    }
}

// MARK: Contacts and Messages (UIKit sheets, shown over whatever is on screen)

@MainActor
enum Presenter { // the view controller on top, for UIKit sheets (also ShareSheet)
    static var top: UIViewController? {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first { $0.activationState == .foregroundActive }
            ?? UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        var vc = scene?.windows.first { $0.isKeyWindow }?.rootViewController
        while let next = vc?.presentedViewController, !next.isBeingDismissed { vc = next }
        return vc
    }
}

// Apple's contact picker runs outside the app: no permission prompt, and only the person tapped comes back.
@MainActor
final class ContactPick: NSObject, CNContactPickerDelegate {
    private static var current: ContactPick?
    private let done: (String, String?) -> Void

    private init(_ done: @escaping (String, String?) -> Void) { self.done = done }

    static func present(_ done: @escaping (_ firstName: String, _ phone: String?) -> Void) {
        let me = ContactPick(done)
        current = me
        let picker = CNContactPickerViewController()
        picker.delegate = me
        picker.displayedPropertyKeys = [CNContactPhoneNumbersKey]
        Presenter.top?.present(picker, animated: true)
    }

    nonisolated func contactPicker(_ picker: CNContactPickerViewController, didSelect contact: CNContact) {
        let first = [contact.givenName, contact.nickname, contact.familyName, contact.organizationName]
            .map { $0.trimmingCharacters(in: .whitespaces) }.first { !$0.isEmpty } ?? ""
        let numbers = contact.phoneNumbers
        let mobile = numbers.first { [CNLabelPhoneNumberMobile, CNLabelPhoneNumberiPhone].contains($0.label ?? "") } ?? numbers.first
        let phone = mobile?.value.stringValue
        Task { @MainActor in
            ContactPick.current?.done(String(first.split(separator: " ").first ?? ""), phone)
            ContactPick.current = nil
        }
    }

    nonisolated func contactPickerDidCancel(_ picker: CNContactPickerViewController) {
        Task { @MainActor in ContactPick.current = nil }
    }
}

// Messages, addressed and written, when the phone can text; otherwise the share sheet. done(true) once it's sent.
@MainActor
final class TextInvite: NSObject, MFMessageComposeViewControllerDelegate {
    private static var current: TextInvite?
    private let done: (Bool, String) -> Void

    private init(_ done: @escaping (Bool, String) -> Void) { self.done = done }

    static func send(to phone: String?, text: String, done: @escaping (_ sent: Bool, _ how: String) -> Void) {
        guard let top = Presenter.top else { done(false, "none"); return }
        if let phone, MFMessageComposeViewController.canSendText() {
            let me = TextInvite(done)
            current = me
            let compose = MFMessageComposeViewController()
            compose.messageComposeDelegate = me
            compose.recipients = [phone]
            compose.body = text
            top.present(compose, animated: true)
        } else {
            let sheet = UIActivityViewController(activityItems: [text], applicationActivities: nil)
            sheet.completionWithItemsHandler = { _, completed, _, _ in done(completed, "share_sheet") }
            sheet.popoverPresentationController?.sourceView = top.view
            sheet.popoverPresentationController?.sourceRect = CGRect(x: top.view.bounds.midX, y: top.view.bounds.maxY - 80, width: 1, height: 1)
            top.present(sheet, animated: true)
        }
    }

    nonisolated func messageComposeViewController(_ controller: MFMessageComposeViewController, didFinishWith result: MessageComposeResult) {
        Task { @MainActor in
            controller.dismiss(animated: true)
            TextInvite.current?.done(result == .sent, "messages")
            TextInvite.current = nil
        }
    }
}

// MARK: Tagging a friend (the day screen's "Add who you rode with")

struct TagFriendSheet: View {
    let day: SkiDay
    let added: (SkiDay.Tag) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var phone: String?
    @State private var myName = Profile.shared.name
    @State private var working = false
    @State private var problem: String?
    @FocusState private var focus: Field?
    private enum Field { case friend, me }

    private var askMyName: Bool { Profile.shared.name.trimmingCharacters(in: .whitespaces).isEmpty }
    private var ready: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty && (!askMyName || !myName.trimmingCharacters(in: .whitespaces).isEmpty)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("They get a text with your day. When they open it in SnowWay, you ride as a crew and your days show up together.")
                        .font(.subheadline).foregroundStyle(Brand.label)
                    Button {
                        ContactPick.present { first, number in
                            if !first.isEmpty { name = first }
                            phone = number
                            if first.isEmpty { focus = .friend }
                        }
                    } label: {
                        Label("Choose from Contacts", systemImage: "person.crop.circle.badge.plus").font(.headline)
                            .frame(maxWidth: .infinity).padding(.vertical, 8)
                    }
                    .glassButton()
                    VStack(alignment: .leading, spacing: 6) {
                        Text(phone == nil ? "Or type their first name" : "Their first name").font(.footnote.weight(.semibold)).foregroundStyle(Brand.label)
                        TextField("", text: $name, prompt: Text("First name").foregroundStyle(Brand.muted))
                            .textContentType(.givenName).textInputAutocapitalization(.words).autocorrectionDisabled()
                            .focused($focus, equals: .friend)
                            .padding(.horizontal, 14).padding(.vertical, 12)
                            .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .onChange(of: name) { _, v in if v.count > 30 { name = String(v.prefix(30)) } }
                    }
                    if askMyName {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Your first name, so they know who it's from").font(.footnote.weight(.semibold)).foregroundStyle(Brand.label)
                            TextField("", text: $myName, prompt: Text("Your name").foregroundStyle(Brand.muted))
                                .textContentType(.givenName).textInputAutocapitalization(.words).autocorrectionDisabled()
                                .focused($focus, equals: .me)
                                .padding(.horizontal, 14).padding(.vertical, 12)
                                .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                    }
                    if let problem { Text(problem).font(.footnote.weight(.semibold)).foregroundStyle(Brand.amber) }
                    Button { Task { await send() } } label: {
                        HStack(spacing: 8) {
                            if working { ProgressView().tint(Brand.ink) }
                            Text(phone == nil ? "Send the invite" : "Text \(name.isEmpty ? "them" : name)").font(.headline)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(!ready || working)
                    .opacity(ready ? 1 : 0.5)
                }
                .padding()
                .readableColumn(560)
            }
            .background(Brand.ink)
            .navigationTitle("Who'd you ride with?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
        .tint(.white)
        .presentationDetents([.medium, .large])
        .onAppear { Analytics.capture("ride_tag_opened_sheet") }
    }

    private func send() async {
        let friend = name.trimmingCharacters(in: .whitespaces)
        let mine = (askMyName ? myName : Profile.shared.name).trimmingCharacters(in: .whitespaces)
        if askMyName { Profile.shared.name = String(mine.prefix(30)) }
        working = true; problem = nil
        let (made, error) = await RideTagAPI.create(name: friend, myName: mine, day: day)
        working = false
        guard let made else { problem = error; return }
        TextInvite.send(to: phone, text: made.text) { sent, how in
            Analytics.capture("ride_tag_sent", ["how": how, "sent": sent, "from_contacts": phone != nil])
            guard sent else { return }
            added(made.tag)
            dismiss()
        }
    }
}

// MARK: Opening a tag (the friend's side: snowway.app/r/… in the app)

struct RideInviteView: View {
    let token: String
    var close: () -> Void = {}
    @State private var invite: RideTagAPI.Invite?
    @State private var failed = false
    @State private var working = false
    @State private var problem: String?
    @State private var done = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if let invite { card(invite) }
                    else if failed {
                        ContentUnavailableView("Couldn't open this tag", systemImage: "wifi.slash", description: Text("Check your connection and tap the link again."))
                    } else {
                        ProgressView().tint(.white).padding(.top, 80)
                    }
                }
                .padding()
                .readableColumn(560)
            }
            .background { SkyBackground(mood: .bluebird, height: 420).ignoresSafeArea() }
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(done ? "Done" : "Not now") { close() } } }
        }
        .tint(.white)
        .task {
            invite = await RideTagAPI.info(token)
            failed = invite == nil
            #if DEBUG
            if let invite, ProcessInfo.processInfo.environment["SNOWWAY_ACCEPT"] != nil { // tests: accept without a tap
                try? await Task.sleep(for: .seconds(2)); await accept(invite)
            }
            #endif
        }
    }

    private var dayDate: Date? {
        (invite?.day?["skied_on"] as? String).flatMap { NativeAPI.dayFormatter.date(from: $0) }
    }

    @ViewBuilder private func card(_ i: RideTagAPI.Invite) -> some View {
        let resort = i.day?["resort"] as? String
        VStack(spacing: 14) {
            Image(systemName: "person.2.fill").font(.system(size: 44)).foregroundStyle(Brand.snow).padding(.top, 20)
            Text("\(i.inviter) tagged you").font(.largeTitle.weight(.heavy)).multilineTextAlignment(.center)
            Text([resort, dayDate?.formatted(.dateTime.weekday(.wide).month().day())].compactMap { $0 }.joined(separator: " · "))
                .font(.headline).foregroundStyle(Brand.label)
            if let v = i.day?["vertical_m"] as? Double ?? (i.day?["vertical_m"] as? Int).map(Double.init), v > 0 {
                HStack(alignment: .lastTextBaseline, spacing: 6) {
                    Text(Units.verticalNumber(v)).font(.snowNumber(56)).foregroundStyle(Brand.snow)
                    Text("\(Units.verticalUnit) down").font(.headline).foregroundStyle(Brand.label)
                }
                Text("\(i.inviter)'s numbers. \(i.day?["runs"] as? Int ?? 0) runs.").font(.footnote).foregroundStyle(Brand.muted)
            }
        }
        .frame(maxWidth: .infinity)
        if done {
            Label("You're riding with \(i.inviter). Your days will show up together.", systemImage: "checkmark.circle.fill")
                .font(.headline).foregroundStyle(Brand.ice).multilineTextAlignment(.center)
            Button("See your days") { close(); AppShell.route("/ski") }.buttonStyle(PrimaryButtonStyle())
        } else {
            if let problem { Text(problem).font(.footnote.weight(.semibold)).foregroundStyle(Brand.amber).multilineTextAlignment(.center) }
            Button { Task { await accept(i) } } label: {
                HStack(spacing: 8) {
                    if working { ProgressView().tint(Brand.ink) }
                    Text(alreadyHave ? "Ride with \(i.inviter)" : "Add it to my days").font(.headline)
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(working)
            Text(SkiDayStore.all().contains { $0.tagToken == token } ? "This day is already in your days."
                 : alreadyHave ? "You tracked this day too, so we'll keep your own numbers."
                 : "Next time, track your day in SnowWay and you'll get your own runs, vertical and speed.")
                .font(.footnote).foregroundStyle(Brand.muted).multilineTextAlignment(.center)
        }
    }

    // You recorded the same day yourself: keep yours, just join.
    private var alreadyHave: Bool {
        guard let date = dayDate else { return false }
        return SkiDayStore.all().contains { ($0.taggedBy == nil && Calendar.current.isDate($0.start, inSameDayAs: date)) || $0.tagToken == token }
    }

    private func accept(_ i: RideTagAPI.Invite) async {
        working = true; problem = nil
        let (ok, error) = await RideTagAPI.accept(token, myName: Profile.shared.name.trimmingCharacters(in: .whitespaces))
        working = false
        guard ok else { problem = error; return }
        let added = SkiDayStore.all().contains { $0.tagToken == token }
        if !alreadyHave, !added, var day = Self.day(from: i) {
            day.tagToken = token
            day.rodeWith = [i.inviter]
            day.sharedWithCrews = true // the server put it in your crew with them when you accepted
            SkiDayStore.save(day)
            NotificationCenter.default.post(name: .snowWayDaysChanged, object: nil)
        }
        Analytics.capture("ride_tag_accepted", ["added_day": !alreadyHave])
        withAnimation(.snappy) { done = true }
    }

    // The friend's day as one in your log: their totals, marked as theirs, never in Apple Health.
    static func day(from i: RideTagAPI.Invite) -> SkiDay? {
        guard let d = i.day, let s = d["started_at"] as? String, let e = d["ended_at"] as? String else { return nil }
        let iso = ISO8601DateFormatter()
        guard let start = iso.date(from: s), let end = iso.date(from: e) else { return nil }
        let number: (String) -> Double = { (d[$0] as? Double) ?? (d[$0] as? Int).map(Double.init) ?? 0 }
        var day = SkiDay(id: UUID(), sport: SkiDay.Sport(rawValue: d["sport"] as? String ?? "ski") ?? .ski, start: start, end: end,
                         resort: d["resort"] as? String, resortSlug: d["resort_slug"] as? String, runs: [], lifts: 0,
                         verticalM: number("vertical_m"), topSpeedMS: number("top_speed_ms"), skiDistanceM: 0,
                         timeOnRunsS: 0, timeOnLiftsS: 0, timeInLinesS: 0, route: [])
        day.taggedBy = i.inviter
        day.taggedRuns = d["runs"] as? Int
        return day
    }
}

extension Notification.Name {
    static let snowWayDaysChanged = Notification.Name("snowWayDaysChanged")
}
