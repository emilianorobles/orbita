import OrbitaCore
import SwiftUI
// `widgetAccentable` vive en WidgetKit [Docs Apple]; fuera de un widget no hace nada.
import WidgetKit

/// Cómo se dibuja `TodayDialView` según dónde va.
public enum TodayDialStyle: Sendable, Equatable {
    /// Hoy: marcas, números y aro de 22 pt.
    case full
    /// Hoy en un día de descanso (D-082): una órbita punteada del mismo
    /// tamaño, sin arco, marcas ni ventana. El sol no cambia de lugar.
    case rest
    /// Widgets: solo el aro, de 14 pt.
    case compact(glows: Bool)
    /// Live Activity e isla dinámica (D-076): solo el aro, con grosor en
    /// proporción al tamaño (`ArcMetrics.miniThicknessRatio`), porque va
    /// de 22 a 48 pt y un aro fijo de 14 pt taparía el hueco.
    case mini(glows: Bool)
}

/// Dial de Hoy (brief I.3): solo se ve, no se arrastra.
///
/// - Ayunando: la parte recorrida del arco brilla con `glow.arc` y el resto
///   es una banda blanca (`pendingOpacity`, D-081).
/// - Ventana: el ayuno completo y la línea ámbar se llena hasta el siguiente.
/// - Horas extra: una estela dorada después de la meta (D-068).
/// - Día de descanso (`.rest`): una órbita punteada y el sol, sin arco (D-082).
/// - El sol marca la hora actual.
/// - Va sobre el cielo, así que los colores son siempre los brillantes (`onSky`).
///
/// `center` es la cuenta regresiva. El dial en sí es decorativo para
/// VoiceOver: lo que importa lo dice el texto del centro.
///
/// `.compact` es el de los widgets (brief I.3, D-075): sin números ni
/// marcas y con aro de 14 pt. Con `glows: false` no lleva brillos, para los
/// modos teñido y "vibrant", donde iOS pinta todo de un color según la
/// opacidad. Lo hecho del ayuno, la ventana llena y el sol van en el grupo
/// que iOS tiñe (`widgetAccentable` [Docs Apple]); lo pendiente, en el otro.
public struct TodayDialView<Center: View>: View {
    private let dial: TodayDial
    private let style: TodayDialStyle
    private let center: Center
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.skyPhase) private var skyPhase

    public init(dial: TodayDial, style: TodayDialStyle = .full, @ViewBuilder center: () -> Center) {
        self.dial = dial
        self.style = style
        self.center = center()
    }

    private func thickness(side: Double) -> Double {
        switch style {
        case .full, .rest: ArcMetrics.thickness
        case .compact: ArcMetrics.compactThickness
        case .mini: side * ArcMetrics.miniThicknessRatio
        }
    }

    /// En el compacto la cifra usa casi todo el hueco: un widget es chico.
    private var centerRatio: Double {
        switch style {
        case .full, .rest: DialMetrics.centerRatio
        case .compact, .mini: DialMetrics.compactCenterRatio
        }
    }

    /// En el mini el aro llega casi a la orilla: no hay espacio que perder.
    private var edgeInset: Double {
        if case .mini = style { return 0 }
        return DialMetrics.edgeInset
    }

    private var glows: Bool {
        switch style {
        case .full, .rest: true
        case .compact(let glows), .mini(let glows): glows
        }
    }

    public var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            let thickness = thickness(side: side)
            let radius = side / 2 - thickness / 2 - edgeInset
            ZStack {
                switch style {
                case .full:
                    DialFace(radius: radius)
                case .rest:
                    orbit(radius: radius)
                case .compact, .mini:
                    Circle()
                        .stroke(.white.opacity(DialMetrics.trackOpacity), lineWidth: thickness)
                        .frame(width: radius * 2, height: radius * 2)
                        .accessibilityHidden(true)
                }
                Group {
                    if style != .rest {
                        window(radius: radius, thickness: thickness)
                        fast(radius: radius, thickness: thickness)
                        extra(radius: radius, thickness: thickness)
                    }
                    sun(radius: radius, thickness: thickness)
                }
                .accessibilityHidden(true)
                center
                    .frame(width: max(0, (radius - thickness) * 2 * centerRatio))
            }
            .frame(width: side, height: side)
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    // MARK: - Capas

    /// Día de descanso: puntos en el centro de donde iría el arco. Cada punto
    /// es una raya de largo casi cero con puntas redondas, y la separación
    /// sale de la circunferencia para que la vuelta cierre pareja.
    private func orbit(radius: Double) -> some View {
        let opacity = OnSky.secondaryOpacity(on: skyPhase, appearance: Appearance(colorScheme), increasedContrast: contrast == .increased)
        return Circle()
            .stroke(
                .white.opacity(opacity),
                style: StrokeStyle(lineWidth: DialMetrics.restDot, lineCap: .round, dash: DialMetrics.restDash(radius: radius))
            )
            .frame(width: radius * 2, height: radius * 2)
            .accessibilityHidden(true)
    }

    /// Corte recto: la línea termina justo donde empieza la punta del ayuno, y
    /// el sol tapa el extremo de lo que ya pasó (D-081).
    private func windowLine(_ thickness: Double) -> StrokeStyle {
        StrokeStyle(lineWidth: thickness * DialMetrics.windowLineRatio, lineCap: .butt)
    }

    @ViewBuilder
    private func window(radius: Double, thickness: Double) -> some View {
        let start = dial.windowStartMinute
        let inset = DialMetrics.windowInset(windowMinutes: dial.windowMinutes, radius: radius, thickness: thickness)
        let from = start + inset
        let to = start + dial.windowMinutes - inset
        let filled = min(to, start + dial.windowMinutes * dial.windowProgress)
        if dial.windowMinutes > 0 {
            DialArc(fromMinute: from, toMinute: to, radius: radius)
                .stroke(.orbita(.window.onSky).opacity(ArcMetrics.windowPendingOpacity), style: windowLine(thickness))
        }
        if dial.windowProgress > 0, filled > from {
            DialArc(fromMinute: from, toMinute: filled, radius: radius)
                .stroke(.orbita(.window.onSky), style: windowLine(thickness))
                .glow(glows ? Glow.window : Glow.none, color: .orbita(.window.onSky))
                .widgetAccentable()
        }
    }

    /// Como en el dial editable: se dibuja desde las 3 en punto y se gira al
    /// inicio, así el degradado va del inicio a la punta.
    @ViewBuilder
    private func fast(radius: Double, thickness: Double) -> some View {
        let total = dial.fastMinutes / Double(DialGeometry.minutesPerDay)
        let done = total * dial.fastProgress
        Circle()
            .trim(from: 0, to: total)
            .stroke(.white.opacity(contrast == .increased ? ArcMetrics.pendingOpacityIncreasedContrast : ArcMetrics.pendingOpacity), style: StrokeStyle(lineWidth: thickness, lineCap: .round))
            .frame(width: radius * 2, height: radius * 2)
            .rotationEffect(Self.rotation(forMinute: dial.fastStartMinute))
        if done > 0 {
            Circle()
                .trim(from: 0, to: done)
                .stroke(
                    AngularGradient(colors: [.orbita(.fast.onSky), .orbita(.fastGlow.onSky)], center: .center, startAngle: .zero, endAngle: .degrees(360 * done)),
                    style: StrokeStyle(lineWidth: thickness, lineCap: .round)
                )
                .frame(width: radius * 2, height: radius * 2)
                .rotationEffect(Self.rotation(forMinute: dial.fastStartMinute))
                .glow(glows ? Glow.arc : Glow.none, color: .orbita(.fastGlow.onSky))
                .widgetAccentable()
        }
    }

    /// Horas extra: el arco sigue después de la meta y pasa de lila a dorado,
    /// como una estela detrás del sol (D-068). Se dibuja desde las 3 en punto
    /// y se gira a la meta, igual que el ayuno, para que el degradado vaya de
    /// la meta a la punta.
    @ViewBuilder
    private func extra(radius: Double, thickness: Double) -> some View {
        if dial.extraMinutes > 0 {
            let fraction = dial.extraMinutes / Double(DialGeometry.minutesPerDay)
            Circle()
                .trim(from: 0, to: fraction)
                .stroke(
                    AngularGradient(colors: [.orbita(.fastGlow.onSky), .orbita(.sun)], center: .center, startAngle: .zero, endAngle: .degrees(360 * fraction)),
                    style: StrokeStyle(lineWidth: thickness * DialMetrics.extraLineRatio, lineCap: .round)
                )
                .frame(width: radius * 2, height: radius * 2)
                .rotationEffect(Self.rotation(forMinute: dial.fastStartMinute + dial.fastMinutes))
                .glow(glows ? Glow.sun : Glow.none, color: .orbita(.sun))
                .widgetAccentable()
        }
    }

    private func sun(radius: Double, thickness: Double) -> some View {
        let p = DialGeometry.point(forMinute: dial.nowMinute, radius: radius)
        return SunMarker(diameter: thickness * ArcMetrics.sunDiameterRatio, glows: glows)
            .offset(x: p.x, y: p.y)
            .widgetAccentable()
    }

    private static func rotation(forMinute minute: Double) -> Angle {
        .degrees(minute / Double(DialGeometry.minutesPerDay) * 360 - 90)
    }
}

