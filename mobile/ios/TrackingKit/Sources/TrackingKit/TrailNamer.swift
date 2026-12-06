import Foundation

// Names what you rode: each run and lift segment is matched to the resort's mapped trails and lifts (OpenStreetMap).
//
// Every point of the segment votes for the nearest mapped line within `reach` meters. The line with the most votes
// names the segment if it got at least `share` of the points. A run that crosses three trails is named for the one
// you spent most of it on, which is what people call it ("I took Riva Ridge"). Unnamed trails can't win.
public struct TrailLine: Sendable {
    public var name: String?
    public var detail: String?      // difficulty for runs ("easy", "advanced"), lift type for lifts ("chair_lift")
    public var points: [(lat: Double, lng: Double)]
    public init(name: String?, detail: String?, points: [(lat: Double, lng: Double)]) {
        self.name = name; self.detail = detail; self.points = points
    }
}

public enum TrailNamer {
    public struct Match: Equatable, Sendable {
        public var name: String
        public var detail: String?
    }

    public static func name(_ track: [(lat: Double, lng: Double)], among lines: [TrailLine],
                            reach: Double = 40, share: Double = 0.35) -> Match? {
        guard !track.isEmpty else { return nil }
        let named = lines.filter { !($0.name ?? "").isEmpty && $0.points.count > 1 }
        guard !named.isEmpty else { return nil }
        // Only lines whose box comes near the track can win.
        let pad = reach / 111_000 * 2
        let lo = (lat: track.map(\.lat).min()! - pad, lng: track.map(\.lng).min()! - pad * 2)
        let hi = (lat: track.map(\.lat).max()! + pad, lng: track.map(\.lng).max()! + pad * 2)
        let near = named.filter { l in // the line's box overlaps the track's (a long trail can pass with no corner near)
            let lats = l.points.map(\.lat), lngs = l.points.map(\.lng)
            return lats.max()! >= lo.lat && lats.min()! <= hi.lat && lngs.max()! >= lo.lng && lngs.min()! <= hi.lng
        }
        guard !near.isEmpty else { return nil }

        // Votes go by name: OSM often draws one trail as several pieces.
        var votes: [String: Int] = [:]
        var detail: [String: String] = [:]
        for p in track {
            var best = reach, winner: TrailLine?
            for l in near {
                let d = distance(p, to: l.points)
                if d < best { best = d; winner = l }
            }
            if let w = winner, let n = w.name {
                votes[n, default: 0] += 1
                if detail[n] == nil, let d = w.detail { detail[n] = d }
            }
        }
        guard let top = votes.max(by: { $0.value < $1.value || ($0.value == $1.value && $0.key > $1.key) }),
              Double(top.value) >= share * Double(track.count) else { return nil }
        return Match(name: top.key, detail: detail[top.key])
    }

    // Meters from a point to the nearest spot on a polyline (flat-earth math, fine at trail scale).
    static func distance(_ p: (lat: Double, lng: Double), to line: [(lat: Double, lng: Double)]) -> Double {
        let kx = 111_320 * cos(p.lat * .pi / 180), ky = 110_540.0
        var best = Double.infinity
        for i in 1..<line.count {
            let ax = (line[i - 1].lng - p.lng) * kx, ay = (line[i - 1].lat - p.lat) * ky
            let bx = (line[i].lng - p.lng) * kx, by = (line[i].lat - p.lat) * ky
            let dx = bx - ax, dy = by - ay
            let len2 = dx * dx + dy * dy
            let t = len2 > 0 ? max(0, min(1, -(ax * dx + ay * dy) / len2)) : 0
            let x = ax + t * dx, y = ay + t * dy
            best = min(best, (x * x + y * y).squareRoot())
        }
        return best
    }
}
