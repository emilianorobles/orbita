import OrbitaCore
import SwiftUI

/// Dial de Hoy (brief I.3): solo se ve, no se arrastra.
///
/// - Ayunando: la parte recorrida del arco brilla con `glow.arc` y el resto
///   queda al 28 % (`pendingOpacity`).
/// - Ventana: el ayuno completo y la línea ámbar se llena hasta el siguiente.
/// - Horas extra: una estela dorada después de la meta (D-068).
/// - El sol marca la hora actual.
///
/// `center` es la cuenta regresiva. El dial en sí es decorativo para
/// VoiceOver: lo que importa lo dice el texto del centro.
public struct TodayDialView<Center: View>: View {
    private let dial: TodayDial
    private let center: Center

    public init(dial: TodayDial, @ViewBuilder center: () -> Center) {
        self.dial = dial
        self.center = center()
    }

    public var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            let radius = DialMetrics.radius(side: side)
            ZStack {
                DialFace(radius: radius)
                Group {
                    window(radius: radius)
                    fast(radius: radius)
                    extra(radius: radius)
                    sun(radius: radius)
                }
                .accessibilityHidden(true)
                center
                    .frame(width: DialMetrics.centerWidth(radius: radius))
            }
            .frame(width: side, height: side)
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    // MARK: - Capas

    private var windowLine: StrokeStyle {
        StrokeStyle(lineWidth: ArcMetrics.thickness * DialMetrics.windowLineRatio, lineCap: .round)
    }

    @ViewBuilder
    private func window(radius: Double) -> some View {
        let start = dial.windowStartMinute
        if dial.windowMinutes > 0 {
            DialArc(fromMinute: start, toMinute: start + dial.windowMinutes, radius: radius)
                .stroke(.orbita(.window).opacity(ArcMetrics.pendingOpacity), style: windowLine)
        }
        if dial.windowProgress > 0 {
            DialArc(fromMinute: start, toMinute: start + dial.windowMinutes * dial.windowProgress, radius: radius)
                .stroke(.orbita(.window), style: windowLine)
                .glow(Glow.window, color: .orbita(.window))
        }
    }

    /// Como en el dial editable: se dibuja desde las 3 en punto y se gira al
    /// inicio, así el degradado va del inicio a la punta.
    @ViewBuilder
    private func fast(radius: Double) -> some View {
        let total = dial.fastMinutes / Double(DialGeometry.minutesPerDay)
        let done = total * dial.fastProgress
        Circle()
            .trim(from: 0, to: total)
            .stroke(.orbita(.fast).opacity(ArcMetrics.pendingOpacity), style: StrokeStyle(lineWidth: ArcMetrics.thickness, lineCap: .round))
            .frame(width: radius * 2, height: radius * 2)
            .rotationEffect(Self.rotation(forMinute: dial.fastStartMinute))
        if done > 0 {
            Circle()
                .trim(from: 0, to: done)
                .stroke(
                    AngularGradient(colors: [.orbita(.fast), .orbita(.fastGlow)], center: .center, startAngle: .zero, endAngle: .degrees(360 * done)),
                    style: StrokeStyle(lineWidth: ArcMetrics.thickness, lineCap: .round)
                )
                .frame(width: radius * 2, height: radius * 2)
                .rotationEffect(Self.rotation(forMinute: dial.fastStartMinute))
                .glow(Glow.arc, color: .orbita(.fastGlow))
        }
    }

    /// Horas extra: el arco sigue después de la meta y pasa de lila a dorado,
    /// como una estela detrás del sol (D-068). Se dibuja desde las 3 en punto
    /// y se gira a la meta, igual que el ayuno, para que el degradado vaya de
    /// la meta a la punta.
    @ViewBuilder
    private func extra(radius: Double) -> some View {
        if dial.extraMinutes > 0 {
            let fraction = dial.extraMinutes / Double(DialGeometry.minutesPerDay)
            Circle()
                .trim(from: 0, to: fraction)
                .stroke(
                    AngularGradient(colors: [.orbita(.fastGlow), .orbita(.sun)], center: .center, startAngle: .zero, endAngle: .degrees(360 * fraction)),
                    style: StrokeStyle(lineWidth: ArcMetrics.thickness * DialMetrics.extraLineRatio, lineCap: .round)
                )
                .frame(width: radius * 2, height: radius * 2)
                .rotationEffect(Self.rotation(forMinute: dial.fastStartMinute + dial.fastMinutes))
                .glow(Glow.sun, color: .orbita(.sun))
        }
    }

    private func sun(radius: Double) -> some View {
        let p = DialGeometry.point(forMinute: dial.nowMinute, radius: radius)
        return SunMarker()
            .offset(x: p.x, y: p.y)
    }

    private static func rotation(forMinute minute: Double) -> Angle {
        .degrees(minute / Double(DialGeometry.minutesPerDay) * 360 - 90)
    }
}

