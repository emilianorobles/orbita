import Foundation

// Matemática del dial de 24 h (brief I.3, AUDIT §9): medianoche arriba y
// sentido horario. Pura y sin interfaz, para probarla en la Mac y reusarla en
// el editor, el onboarding y el watch. Las coordenadas son de pantalla
// (y crece hacia abajo) y relativas al centro del dial.

/// Un horario en el dial: minuto del día en que empieza y cuánto dura.
public struct DialSelection: Hashable, Sendable {
    /// Minuto del día del inicio (0 a 1439).
    public var startMinute: Int
    /// Duración del ayuno en minutos (de `DialGeometry.minDuration` a `maxDuration`).
    public var durationMinutes: Int

    /// Crea una selección válida: el inicio se lleva a 0..<1440 y la duración
    /// se recorta a los límites.
    public init(startMinute: Int, durationMinutes: Int) {
        self.startMinute = DialGeometry.normalized(startMinute)
        self.durationMinutes = DialGeometry.clampedDuration(durationMinutes)
    }

    /// Minuto del día del fin (puede ser del día siguiente: 20:00 + 16 h = 12:00).
    public var endMinute: Int { DialGeometry.normalized(startMinute + durationMinutes) }

    /// Minutos de ventana de comida: lo que queda del día.
    public var windowMinutes: Int { DialGeometry.minutesPerDay - durationMinutes }

    /// Mueve el inicio y conserva la duración (VoiceOver y presets).
    public func movingStart(by minutes: Int) -> DialSelection {
        DialSelection(startMinute: startMinute + minutes, durationMinutes: durationMinutes)
    }

    /// Cambia la duración desde el mismo inicio; se detiene en los límites.
    public func changingDuration(by minutes: Int) -> DialSelection {
        DialSelection(startMinute: startMinute, durationMinutes: durationMinutes + minutes)
    }
}

/// Qué parte del dial tocaste al empezar a arrastrar.
public enum DialHandle: Hashable, Sendable {
    /// La luna: el inicio.
    case start
    /// El sol: el fin.
    case end
    /// El arco del ayuno. `grabOffset` son los minutos desde el inicio hasta
    /// donde lo tomaste, para que el arco no salte bajo el dedo.
    case arc(grabOffset: Double)
}

public enum DialGeometry {
    public static let minutesPerDay = 1440
    /// Paso del arrastre (brief I.3) y de la háptica.
    public static let snapStep = 5
    /// Paso de VoiceOver al ajustar inicio o duración.
    public static let accessibilityStep = 15
    /// Límites técnicos de la duración (D-012): al menos 1 h de ayuno y 5 min de ventana.
    public static let minDuration = 60
    public static let maxDuration = 1435

    // MARK: - Minutos y ángulos

    /// Lleva cualquier minuto a 0..<1440 (−60 es 23:00, 1500 es 01:00).
    public static func normalized(_ minute: Int) -> Int {
        ((minute % minutesPerDay) + minutesPerDay) % minutesPerDay
    }

    /// Igual que `normalized(_:)` para minutos con fracción.
    public static func normalized(_ minute: Double) -> Double {
        let day = Double(minutesPerDay)
        let r = minute.truncatingRemainder(dividingBy: day)
        return r < 0 ? r + day : r
    }

    /// Recorta una duración a los límites.
    public static func clampedDuration(_ minutes: Int) -> Int {
        min(max(minutes, minDuration), maxDuration)
    }

    /// Minutos hacia adelante (sentido horario) de `from` a `to`, en 0..<1440.
    /// De 22:00 a 02:00 son 240, no −1200.
    public static func forward(from: Int, to: Int) -> Int {
        normalized(to - from)
    }

    /// Igual que `forward(from:to:)` para minutos con fracción.
    public static func forward(from: Double, to: Double) -> Double {
        normalized(to - from)
    }

    /// Ángulo en radianes medido desde las 12 en punto, en sentido horario.
    public static func angle(forMinute minute: Double) -> Double {
        normalized(minute) / Double(minutesPerDay) * 2 * .pi
    }

    /// Punto del aro para un minuto, relativo al centro. Medianoche queda
    /// arriba (y negativa) y las 06:00 a la derecha.
    public static func point(forMinute minute: Double, radius: Double) -> (x: Double, y: Double) {
        let a = angle(forMinute: minute)
        return (radius * sin(a), -radius * cos(a))
    }

    /// Minuto del día (con fracción, 0..<1440) del punto `(dx, dy)` relativo al centro.
    public static func minute(dx: Double, dy: Double) -> Double {
        // atan2(dx, -dy) mide desde arriba en sentido horario en coordenadas de pantalla.
        let a = atan2(dx, -dy)
        let turn = (a < 0 ? a + 2 * .pi : a) / (2 * .pi)
        return normalized(turn * Double(minutesPerDay))
    }

    /// Redondea al paso más cercano y lo lleva a 0..<1440 (23:58 con paso 5 es 00:00).
    public static func snapped(_ minute: Double, step: Int = snapStep) -> Int {
        let s = Double(step)
        return normalized(Int((minute / s).rounded()) * step)
    }

    // MARK: - Qué tocaste

    /// Decide qué se arrastra al tocar en `(dx, dy)` desde el centro.
    ///
    /// - Los extremos ganan si el dedo está a menos de `reach` de alguno; si
    ///   alcanza a los dos (un ayuno corto con los extremos juntos), gana el más cercano.
    /// - Si no, el arco cuenta si el dedo cae sobre el aro (a menos de
    ///   `trackWidth` del radio) y dentro del ayuno.
    /// - Fuera de eso no se arrastra nada: la ventana no se mueve sola.
    public static func handle(
        atDX dx: Double,
        dy: Double,
        selection: DialSelection,
        radius: Double,
        trackWidth: Double,
        reach: Double
    ) -> DialHandle? {
        let start = point(forMinute: Double(selection.startMinute), radius: radius)
        let end = point(forMinute: Double(selection.endMinute), radius: radius)
        let toStart = hypot(dx - start.x, dy - start.y)
        let toEnd = hypot(dx - end.x, dy - end.y)
        if min(toStart, toEnd) <= reach {
            return toStart <= toEnd ? .start : .end
        }
        let fromCenter = hypot(dx, dy)
        guard abs(fromCenter - radius) <= trackWidth else { return nil }
        let offset = forward(from: Double(selection.startMinute), to: minute(dx: dx, dy: dy))
        guard offset <= Double(selection.durationMinutes) else { return nil }
        return .arc(grabOffset: offset)
    }

    // MARK: - Arrastrar

    /// La selección nueva al llevar `handle` al minuto `minute` del aro.
    ///
    /// - Inicio: el fin se queda quieto y cambia la duración.
    /// - Fin: el inicio se queda quieto y cambia la duración.
    /// - Arco: se mueve completo y conserva la duración.
    ///
    /// Todo se ajusta a `snapStep`. Si el dedo pide una duración fuera de los
    /// límites o cruza el otro extremo, se queda en el límite del lado por el
    /// que venía (ver `limited(_:previous:)`).
    public static func dragging(_ handle: DialHandle, to minute: Double, from selection: DialSelection) -> DialSelection {
        switch handle {
        case .start:
            let end = selection.endMinute
            let start = snapped(minute)
            let wanted = forward(from: start, to: end)
            let duration = limited(wanted, previous: selection.durationMinutes)
            return DialSelection(startMinute: end - duration, durationMinutes: duration)
        case .end:
            let end = snapped(minute)
            let wanted = forward(from: selection.startMinute, to: end)
            let duration = limited(wanted, previous: selection.durationMinutes)
            return DialSelection(startMinute: selection.startMinute, durationMinutes: duration)
        case .arc(let grabOffset):
            return DialSelection(startMinute: snapped(minute - grabOffset), durationMinutes: selection.durationMinutes)
        }
    }

    /// Una duración dentro de los límites que no da la vuelta.
    ///
    /// Entre dos eventos del arrastre el dedo avanza unos minutos. Un salto de
    /// más de medio día solo pasa cuando el extremo cruzó al otro: de 1 h a
    /// 23 h 50 min (venías acortando) o de 23 h 55 min a 10 min (venías
    /// alargando). En ese caso se queda en el límite por el que venía.
    static func limited(_ wanted: Int, previous: Int) -> Int {
        let jump = wanted - previous
        if jump > minutesPerDay / 2 { return minDuration }
        if jump < -minutesPerDay / 2 { return maxDuration }
        return clampedDuration(wanted)
    }
}
