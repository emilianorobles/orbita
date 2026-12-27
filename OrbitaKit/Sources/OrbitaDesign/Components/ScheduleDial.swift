import OrbitaCore
import SwiftUI

/// Medidas del dial que no son de luz (las de luz están en `ArcMetrics`).
public enum DialMetrics {
    /// Opacidad del aro vacío sobre el cielo.
    public static let trackOpacity: Double = 0.13
    /// Grosor de la línea de la ventana respecto al grosor del arco.
    public static let windowLineRatio: Double = 0.34
    /// Diámetro de la luna y el sol editables respecto al grosor del arco.
    public static let knobRatio: Double = 0.92
    /// Tamaño del ícono de la luna y el sol respecto a su disco.
    public static let knobGlyphRatio: Double = 0.45
    /// Ancho de lo que va al centro respecto al hueco dentro del aro.
    public static let centerRatio: Double = 0.72
    /// Cuánto crecen al tomarlos.
    public static let knobGrabbedScale: Double = 1.18
    /// Alcance del dedo alrededor de cada extremo: 26 pt de radio dan un
    /// blanco de 52 pt, más que los 44 de la HIG.
    public static let knobReach: Double = OrbitaSpace.minControl / 2 + 4
    /// Margen entre el borde del dial y el aro (deja lugar a la luna crecida).
    public static let edgeInset: Double = 4
    /// Separación entre el aro y el inicio de las marcas.
    public static let tickGap: Double = 6
    /// Largo de las marcas: cada 15 min, cada hora y cada 6 h.
    public static let tickLengths = (quarter: 3.0, hour: 6.0, sixHours: 10.0)
    /// Distancia de los números a las marcas.
    public static let labelGap: Double = 14
    /// Números cada 3 h: 11 pt tabulares (brief I.3).
    public static let labelSize: Double = 11

    /// Horas extra en Hoy: la estela dorada mide casi la mitad del arco, para
    /// que el ayuno cumplido siga siendo lo principal (D-068).
    public static let extraLineRatio: Double = 0.45
    /// Día de descanso en Hoy: un punto cada 20 min y su diámetro (D-082).
    public static let restDots = 72
    public static let restDot: Double = 4

    /// Rayas que dibujan `restDots` puntos parejos en un aro de `radius`.
    public static func restDash(radius: Double) -> [CGFloat] {
        let step = 2 * .pi * max(radius, 1) / Double(restDots)
        // Una raya de largo 0 no está garantizada en todos los trazos.
        let dash = 0.01
        return [dash, step - dash]
    }
    /// Dial de un horario en su tarjeta (`ScheduleMiniDial`): tamaño y grosor.
    public static let scheduleMiniSize: Double = 46
    public static let scheduleMiniThickness: Double = 6
    /// Parte del hueco del dial compacto (widgets) que usa la cifra del centro.
    public static let compactCenterRatio: Double = 0.94

    /// Cuántos minutos del dial se recorta la línea de la ventana en cada
    /// lado para que toque las puntas redondas del ayuno sin encimarse: lo
    /// pendiente es translúcido y la línea se vería por debajo (D-081).
    ///
    /// La punta es medio círculo del grosor del arco. A media línea de altura,
    /// su borde está a √(r² - h²) del centro (Pitágoras), y ahí se corta la
    /// línea. Si la ventana es tan corta que las puntas se tocan, no hay línea.
    public static func windowInset(windowMinutes: Double, radius: Double, thickness: Double) -> Double {
        guard radius > 0 else { return 0 }
        let tip = thickness / 2
        let halfLine = thickness * windowLineRatio / 2
        let points = (tip * tip - halfLine * halfLine).squareRoot()
        let minutes = points / (2 * .pi * radius) * Double(DialGeometry.minutesPerDay)
        return min(minutes, max(0, windowMinutes) / 2)
    }

    /// Radio del aro (al centro del grosor) en un dial de `side` puntos.
    public static func radius(side: Double) -> Double {
        side / 2 - ArcMetrics.thickness / 2 - edgeInset
    }

    /// Ancho de lo que va en el centro, dentro del aro.
    public static func centerWidth(radius: Double) -> Double {
        max(0, (radius - ArcMetrics.thickness) * 2 * centerRatio)
    }
    /// Opacidad de las marcas menores respecto a las de hora.
    public static let minorTickOpacity: Double = 0.5
}

/// Dial de 24 h para editar un horario (brief I.3): medianoche arriba,
/// sentido horario, la luna en el inicio y el sol en el fin. Va sobre el cielo.
///
/// - Arrastrar el arco mueve todo el ayuno; arrastrar un extremo cambia la
///   duración. Todo se ajusta a 5 min y cada paso vibra con `dialStep`.
/// - El arrastre no mueve el dibujo con animación (el arco va pegado al dedo),
///   pero lo que va en el centro sí recibe sus animaciones (los números ruedan).
///   Para animar un cambio que no viene del dedo, como un preset, quien llama
///   usa `withOrbitaAnimation(.dialPreset, ...)`.
/// - VoiceOver lo lee como dos controles ajustables: inicio y duración, de 15 en 15 min.
/// - `center` es lo que va dentro del aro (la lectura de horas del editor).
///   Solo se ve: los toques en el centro pasan a lo de atrás.
public struct ScheduleDial<Center: View>: View {
    @Binding private var selection: DialSelection
    private let center: Center

    private enum DragState: Equatable {
        /// El dedo empezó fuera de la luna, el sol y el arco: no mueve nada.
        case ignored
        case active(DialHandle)
    }

    @State private var drag: DragState?

    public init(selection: Binding<DialSelection>, @ViewBuilder center: () -> Center) {
        _selection = selection
        self.center = center()
    }

    public var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            let radius = DialMetrics.radius(side: side)
            let dragging = drag != nil
            ZStack {
                DialFace(radius: radius)
                Group {
                    windowLine(radius: radius)
                    fastArc(radius: radius)
                }
                // Mientras arrastras, el dibujo no se anima aunque quien llama
                // tenga una animación puesta: el arco va pegado al dedo.
                .transaction { if dragging { $0.animation = nil } }
                center
                    .frame(width: DialMetrics.centerWidth(radius: radius))
                Group {
                    knob(.start, radius: radius)
                    knob(.end, radius: radius)
                }
                .transaction { if dragging { $0.animation = nil } }
            }
            .frame(width: side, height: side)
            .contentShape(DialRing(radius: radius, halfWidth: DialMetrics.knobReach), eoFill: true)
            .gesture(dragGesture(radius: radius, side: side))
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .aspectRatio(1, contentMode: .fit)
        .orbitaHaptic(.dialStep, trigger: selection)
        .accessibilityElement(children: .contain)
    }

    // MARK: - Capas

    /// La ventana va del fin del ayuno al siguiente inicio. Es una forma
    /// propia (`DialArc`) y no un `Circle` recortado y girado: el giro y el
    /// recorte se animaban por separado y el borde junto a la luna temblaba un
    /// poco con los presets. El fin va sin llevar a 0..<1440 para que cruce
    /// medianoche de corrido.
    private func windowLine(radius: Double) -> some View {
        let start = selection.startMinute
        return DialArc(
            fromMinute: Double(start + selection.durationMinutes),
            toMinute: Double(start + DialGeometry.minutesPerDay),
            radius: radius
        )
            .stroke(.orbita(.window.onSky), style: StrokeStyle(lineWidth: ArcMetrics.thickness * DialMetrics.windowLineRatio, lineCap: .round))
            .glow(Glow.window, color: .orbita(.window.onSky))
            .accessibilityHidden(true)
    }

    /// El arco se dibuja desde las 3 en punto (donde empieza `Circle`) y se
    /// gira hasta el inicio. Así el degradado `fast` → `fastGlow` siempre va
    /// del inicio al fin, y el giro y el recorte se animan solos con un preset.
    private func fastArc(radius: Double) -> some View {
        let fraction = Double(selection.durationMinutes) / Double(DialGeometry.minutesPerDay)
        let gradient = AngularGradient(
            colors: [.orbita(.fast.onSky), .orbita(.fastGlow.onSky)],
            center: .center,
            startAngle: .zero,
            endAngle: .degrees(360 * fraction)
        )
        return Circle()
            .trim(from: 0, to: fraction)
            .stroke(gradient, style: StrokeStyle(lineWidth: ArcMetrics.thickness, lineCap: .round))
            .frame(width: radius * 2, height: radius * 2)
            .rotationEffect(Self.rotation(forMinute: selection.startMinute))
            .glow(Glow.arcEditor, color: .orbita(.fastGlow.onSky))
            .accessibilityHidden(true)
    }

    private func knob(_ handle: DialHandle, radius: Double) -> some View {
        let isStart = handle == .start
        // El fin sin llevar a 0..<1440, por la misma razón que la ventana.
        let minute = isStart ? selection.startMinute : selection.startMinute + selection.durationMinutes
        let grabbed = drag == .active(handle)
        let diameter = ArcMetrics.thickness * DialMetrics.knobRatio
        return Circle()
            .fill(.white)
            .overlay(
                Image(systemName: isStart ? "moon.fill" : "sun.max.fill")
                    .font(.system(size: diameter * DialMetrics.knobGlyphRatio, weight: .semibold))
                    // Ícono índigo fijo: el disco es blanco en claro y en oscuro.
                    .foregroundStyle(ColorToken.fast.light.color)
            )
            .frame(width: diameter, height: diameter)
            .scaleEffect(grabbed ? DialMetrics.knobGrabbedScale : 1)
            .orbitaAnimation(.tap, value: grabbed)
            .shadowOnSky()
            // Un blanco de toque visible para VoiceOver del tamaño del alcance.
            .frame(width: DialMetrics.knobReach * 2, height: DialMetrics.knobReach * 2)
            .contentShape(Circle())
            .modifier(OrbitPosition(minute: Double(minute), radius: radius))
            .modifier(KnobAccessibility(handle: handle, selection: $selection))
    }

    /// `Circle` empieza a las 3 en punto; el minuto 0 está arriba.
    private static func rotation(forMinute minute: Int) -> Angle {
        .degrees(Double(minute) / Double(DialGeometry.minutesPerDay) * 360 - 90)
    }

    // MARK: - Arrastre

    private func dragGesture(radius: Double, side: Double) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                let c = side / 2
                if drag == nil {
                    let start = value.startLocation
                    let handle = DialGeometry.handle(
                        atDX: start.x - c, dy: start.y - c,
                        selection: selection,
                        radius: radius,
                        trackWidth: ArcMetrics.thickness,
                        reach: DialMetrics.knobReach
                    )
                    drag = handle.map(DragState.active) ?? .ignored
                }
                guard case .active(let handle) = drag else { return }
                let minute = DialGeometry.minute(dx: value.location.x - c, dy: value.location.y - c)
                let next = DialGeometry.dragging(handle, to: minute, from: selection)
                if next != selection {
                    // Sin `withAnimation`: el arco sigue al dedo (brief I.4). No
                    // se apagan todas las animaciones (`disablesAnimations`)
                    // para que los números del centro sigan rodando.
                    selection = next
                }
            }
            .onEnded { _ in drag = nil }
    }
}

extension ScheduleDial where Center == EmptyView {
    public init(selection: Binding<DialSelection>) {
        self.init(selection: selection) { EmptyView() }
    }
}

/// Pone la luna o el sol sobre el aro en el minuto dado.
///
/// Es `Animatable`: con un preset, SwiftUI interpola el minuto y el extremo
/// recorre el aro junto con la punta del arco. Con un `offset` directo,
/// SwiftUI interpolaría x e y por separado y el extremo cruzaría por el centro.
struct OrbitPosition: ViewModifier, Animatable {
    var minute: Double
    let radius: Double

    nonisolated var animatableData: Double {
        get { minute }
        set { minute = newValue }
    }

    func body(content: Content) -> some View {
        let p = DialGeometry.point(forMinute: minute, radius: radius)
        return content.offset(x: p.x, y: p.y)
    }
}

/// Un tramo del aro de `fromMinute` a `toMinute`, en sentido horario.
///
/// Los dos minutos se animan juntos (`animatableData`), así un extremo que no
/// cambia se queda quieto durante la animación. Pueden pasar de 1440: 1500 es
/// la 01:00 del día siguiente, y el tramo cruza medianoche sin dar la vuelta.
/// `nonisolated` porque SwiftUI pide la forma fuera del hilo principal (D-048).
nonisolated struct DialArc: Shape {
    var fromMinute: Double
    var toMinute: Double
    let radius: Double

    var animatableData: AnimatablePair<Double, Double> {
        get { AnimatablePair(fromMinute, toMinute) }
        set { (fromMinute, toMinute) = (newValue.first, newValue.second) }
    }

    func path(in rect: CGRect) -> Path {
        // Un punto cada minuto del dial: a 150 pt de radio son 0.65 pt, se ve curvo.
        let sweep = max(0, toMinute - fromMinute)
        let steps = max(1, Int(sweep.rounded(.up)))
        var path = Path()
        for i in 0...steps {
            let minute = fromMinute + sweep * Double(i) / Double(steps)
            let p = DialGeometry.point(forMinute: minute, radius: radius)
            let point = CGPoint(x: rect.midX + p.x, y: rect.midY + p.y)
            if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        return path
    }
}

/// Zona tocable: un anillo alrededor del aro. Fuera de ella (el centro y las
/// esquinas) el toque pasa a lo de atrás, así un `ScrollView` sigue funcionando.
/// `nonisolated` porque SwiftUI pide la forma fuera del hilo principal (D-048).
nonisolated struct DialRing: Shape {
    let radius: Double
    let halfWidth: Double

    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        var path = Path()
        for r in [radius + halfWidth, max(0, radius - halfWidth)] {
            path.addEllipse(in: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
        }
        return path
    }
}

/// VoiceOver: la luna es "Inicio del ayuno" y mueve todo el horario; el sol es
/// "Duración del ayuno" y mueve el fin. Los dos de 15 en 15 min.
struct KnobAccessibility: ViewModifier {
    let handle: DialHandle
    @Binding var selection: DialSelection

    func body(content: Content) -> some View {
        let step = DialGeometry.accessibilityStep
        content
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(label)
            .accessibilityValue(value)
            .accessibilityAdjustableAction { direction in
                let delta: Int
                switch direction {
                case .increment: delta = step
                case .decrement: delta = -step
                @unknown default: return
                }
                selection = handle == .start
                    ? selection.movingStart(by: delta)
                    : selection.changingDuration(by: delta)
            }
    }

    private var label: Text {
        handle == .start
            ? Text("Inicio del ayuno", bundle: .module)
            : Text("Duración del ayuno", bundle: .module)
    }

    private var value: Text {
        let start = DialFormat.time(minute: selection.startMinute)
        let end = DialFormat.time(minute: selection.endMinute)
        let duration = DialFormat.duration(minutes: selection.durationMinutes)
        return handle == .start
            ? Text("\(start), termina a las \(end)", bundle: .module)
            : Text("\(duration), termina a las \(end)", bundle: .module)
    }
}

/// Textos de horas y duraciones del dial, en el idioma y formato del usuario.
public enum DialFormat {
    /// "20:00" o "8:00 PM" según la región. Usa GMT a propósito: es una hora
    /// de reloj sin fecha, y en GMT no hay cambios de horario que la muevan.
    public static func time(minute: Int) -> String {
        let date = Date(timeIntervalSinceReferenceDate: Double(DialGeometry.normalized(minute) * 60))
        return date.formatted(Date.FormatStyle(date: .omitted, time: .shortened, timeZone: .gmt))
    }

    /// Lectura para el centro del dial: "16 h 05 min". Siempre lleva los
    /// minutos con dos cifras, así el texto mide lo mismo de 10 h a 23 h 55 min
    /// y no se recentra mientras los números ruedan (con "16 h" a secas, el
    /// "min" que se iba alcanzaba a salirse del aro).
    public static func readout(minutes: Int) -> String {
        let hours = Duration.seconds(minutes / 60 * 3600)
            .formatted(.units(allowed: [.hours], width: .abbreviated))
        let rest = Duration.seconds(minutes % 60 * 60)
            .formatted(.units(allowed: [.minutes], width: .abbreviated, zeroValueUnits: .show(length: 2), valueLength: 2))
        return "\(hours) \(rest)"
    }

    /// "17 h 40 min" en partes: cada tramo dice si es cifra o unidad
    /// (`measurement` [Docs Apple]), para darles tamaños distintos. Las horas y
    /// los minutos se formatean aparte porque juntos el español agrega una
    /// "y" ("17 h y 40 min"); los separa un espacio más ancho que el de la
    /// unidad. Lo que vale cero no se escribe.
    public static func durationParts(minutes: Int, locale: Locale = .autoupdatingCurrent) -> AttributedString {
        func part(_ seconds: Int, _ unit: Duration.UnitsFormatStyle.Unit) -> AttributedString {
            Duration.seconds(seconds).formatted(.units(allowed: [unit], width: .abbreviated).locale(locale).attributed)
        }
        let hours = minutes / 60, rest = minutes % 60
        if hours == 0 { return part(rest * 60, .minutes) }
        if rest == 0 { return part(hours * 3600, .hours) }
        return part(hours * 3600, .hours) + AttributedString("\u{2002}") + part(rest * 60, .minutes)
    }

    /// "16 horas, 30 minutos" (o "16 h 30 min" con `width: .abbreviated`).
    public static func duration(minutes: Int, width: Duration.UnitsFormatStyle.UnitWidth = .wide) -> String {
        Duration.seconds(minutes * 60).formatted(.units(allowed: [.hours, .minutes], width: width))
    }
}
