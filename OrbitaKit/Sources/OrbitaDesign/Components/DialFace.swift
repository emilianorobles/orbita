import OrbitaCore
import SwiftUI

/// Lo que comparten el dial editable y el de Hoy: las marcas cada 15 min, los
/// números cada 3 h y el aro vacío (brief I.3). Solo se ve.
struct DialFace: View {
    let radius: Double
    /// Opacidad de marcas y números, para cuando aparecen con animación.
    var marks: Double = 1
    /// `false` mientras el aro lo dibujan los puntos del descanso (`DialMorph`).
    var showsTrack = true
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.skyPhase) private var skyPhase

    var body: some View {
        ZStack {
            ticks.opacity(marks)
            if showsTrack { track }
        }
    }

    private var ticks: some View {
        let secondary = OnSky.secondaryOpacity(on: skyPhase, appearance: Appearance(colorScheme), increasedContrast: contrast == .increased)
        return Canvas { context, size in
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            let outer = radius - ArcMetrics.thickness / 2 - DialMetrics.tickGap
            let lengths = DialMetrics.tickLengths
            for quarter in 0..<96 {
                let minute = Double(quarter * 15)
                let isHour = quarter % 4 == 0
                let isSixHours = quarter % 24 == 0
                let length = isSixHours ? lengths.sixHours : (isHour ? lengths.hour : lengths.quarter)
                let a = DialGeometry.point(forMinute: minute, radius: outer)
                let b = DialGeometry.point(forMinute: minute, radius: outer - length)
                var path = Path()
                path.move(to: CGPoint(x: c.x + a.x, y: c.y + a.y))
                path.addLine(to: CGPoint(x: c.x + b.x, y: c.y + b.y))
                let opacity = secondary * (isHour ? 1 : DialMetrics.minorTickOpacity)
                context.stroke(path, with: .color(.white.opacity(opacity)), lineWidth: isSixHours ? 2 : 1)
            }
            let labelRadius = outer - lengths.sixHours - DialMetrics.labelGap
            for hour in stride(from: 0, to: 24, by: 3) {
                let p = DialGeometry.point(forMinute: Double(hour * 60), radius: labelRadius)
                let label = Text(verbatim: hour < 10 ? "0\(hour)" : "\(hour)")
                    .font(.system(size: DialMetrics.labelSize, weight: .medium).monospacedDigit())
                    .foregroundStyle(.white.opacity(secondary))
                context.draw(label, at: CGPoint(x: c.x + p.x, y: c.y + p.y))
            }
        }
        .accessibilityHidden(true)
    }

    private var track: some View {
        Circle()
            .stroke(.white.opacity(DialMetrics.trackOpacity), lineWidth: ArcMetrics.thickness)
            .frame(width: radius * 2, height: radius * 2)
            .accessibilityHidden(true)
    }
}
