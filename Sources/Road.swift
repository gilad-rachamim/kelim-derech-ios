import SwiftUI

/// The road seen from the driver's seat. The dashed lane rolls towards the viewer while `moving`.
struct RoadView: View {
    var moving = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(paused: !moving || reduceMotion)) { timeline in
            let phase = moving && !reduceMotion
                ? timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1) : 0
            Canvas { context, size in
                let mid = size.width / 2
                let far = size.width * 0.16, near = size.width * 0.62
                var asphalt = Path()
                asphalt.move(to: CGPoint(x: mid - far, y: 0))
                asphalt.addLine(to: CGPoint(x: mid + far, y: 0))
                asphalt.addLine(to: CGPoint(x: mid + near, y: size.height))
                asphalt.addLine(to: CGPoint(x: mid - near, y: size.height))
                asphalt.closeSubpath()
                context.fill(asphalt, with: .color(Palette.road))
                context.stroke(asphalt, with: .color(.white.opacity(0.85)), lineWidth: 3)
                let count = 5.0
                for index in 0..<Int(count) {
                    let t = (Double(index) + phase) / count
                    let depth = t * t
                    let dash = CGRect(x: mid - 2 - depth * 7, y: depth * size.height,
                                      width: 4 + depth * 14, height: 6 + depth * size.height * 0.2)
                    context.fill(Path(roundedRect: dash, cornerRadius: 2), with: .color(Palette.lane))
                }
            }
        }
        .accessibilityHidden(true)
    }
}
