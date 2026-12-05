import SwiftUI

// SnowWay's signature: on a storm week, snow piles up on top of the cards while you look at them, the way it
// builds on a railing. It grows for a few seconds, then settles. With Reduce Motion on it's simply there.
extension View {
    func snowPile(_ depth: CGFloat, radius: CGFloat = 22, delay: Double = 0.4) -> some View {
        modifier(SnowPileModifier(maxDepth: depth, radius: radius, delay: delay))
    }
}

// How deep the pile gets for a forecast: storms pile high, a snowy week dusts, otherwise nothing.
extension SkyMood {
    var pileDepth: CGFloat {
        switch self {
        case .storm: 20
        case .snowing: 9
        case .bluebird, .cloudy: 0
        }
    }
}

private struct SnowPileModifier: ViewModifier {
    let maxDepth: CGFloat
    let radius: CGFloat
    let delay: Double
    @State private var grown: CGFloat = 0     // 0 to 1: how far the pile has grown
    @State private var started = false        // grow once; coming back to the screen keeps the snow
    @State private var seed = Int.random(in: 0..<10_000)
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                if maxDepth > 0 {
                    // The shape is built once at full depth and grows upward from the card's edge as a transform,
                    // so nothing is recomputed while it animates.
                    SnowCap(depth: maxDepth, seed: seed, inset: radius * 0.75)
                        .fill(LinearGradient(colors: [.white, Color(red: 0.9, green: 0.97, blue: 1)], startPoint: .top, endPoint: .bottom))
                        .shadow(color: Color(red: 0.4, green: 0.8, blue: 0.95).opacity(0.35), radius: 3, y: 1)
                        .frame(height: maxDepth * 1.6)
                        .scaleEffect(x: 1, y: max(grown, 0.001), anchor: UnitPoint(x: 0.5, y: 1.15 / 1.6))
                        .opacity(grown > 0 ? 1 : 0)
                        .offset(y: -maxDepth * 1.15)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            .onAppear {
                guard !started else { return }
                started = true
                grow()
            }
    }

    private func grow() {
        guard maxDepth > 0 else { return }
        if reduceMotion { grown = 1; return }
        withAnimation(.easeOut(duration: 5).delay(delay)) { grown = 1 }
    }
}

// A soft, lumpy line of snow sitting on a card's top edge: thickest in the middle, thin at the rounded corners,
// with a few little drips over the edge.
struct SnowCap: Shape {
    var depth: CGFloat
    var seed: Int
    var inset: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard depth > 0.3 else { return path }
        let edge = rect.maxY - rect.height * 0.45 / 1.6 // the card's top edge (fixed while the pile grows)
        let left = rect.minX + inset, right = rect.maxX - inset
        let width = right - left
        var rng = Seeded(seed)

        // A row of overlapping rounded lumps that merge into one soft mound: deepest in the middle, thin at the corners.
        let lumps = Swift.max(7, Int(width / 30))
        var mound = Path()
        for i in 0..<lumps {
            let t = (CGFloat(i) + 0.5) / CGFloat(lumps)
            let taper = 0.15 + 0.85 * sin(.pi * t)
            let h = depth * taper * (0.7 + 0.5 * rng.next())
            let w = width / CGFloat(lumps) * (1.6 + 0.6 * rng.next()) * (0.6 + 0.4 * taper)
            let x = left + width * t + (rng.next() - 0.5) * 6
            mound.addEllipse(in: CGRect(x: x - w / 2, y: edge - h, width: w, height: h * 2))
        }
        // Flat underneath where it sits on the card, with a slight lip over the edge.
        let lip = depth * 0.12
        path = mound.intersection(Path(roundedRect: CGRect(x: left - 2, y: rect.minY - depth, width: width + 4, height: edge + lip - rect.minY + depth), cornerRadius: lip))
        // A few short drips hanging over the edge.
        var drips = Path()
        for _ in 0..<Swift.max(2, lumps / 2) {
            let x = left + width * (0.12 + 0.76 * rng.next())
            let d = depth * (0.22 + 0.25 * rng.next())
            drips.addRoundedRect(in: CGRect(x: x - d * 0.3, y: edge - d * 0.2, width: d * 0.6, height: d * 1.1), cornerSize: CGSize(width: d * 0.3, height: d * 0.3))
        }
        path = path.union(drips)
        return path
    }
}

// The same lumps every time for one card (no jitter while it grows).
private struct Seeded {
    var state: UInt64
    init(_ seed: Int) { state = UInt64(truncatingIfNeeded: seed) &* 6364136223846793005 &+ 1442695040888963407 }
    mutating func next() -> CGFloat {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return CGFloat((state >> 33) % 10_000) / 10_000
    }
}
