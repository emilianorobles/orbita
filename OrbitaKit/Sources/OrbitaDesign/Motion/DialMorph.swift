import CoreGraphics

/// Cómo se convierte la órbita punteada del descanso en el dial del ayuno
/// (D-082): los puntos crecen y se unen en el aro, aparecen las marcas, el
/// arco se dibuja desde su inicio y la ventana cierra la vuelta.
///
/// Es pura: recibe el avance (0 descanso, 1 dial completo) y dice cuánto lleva
/// cada parte. Al revés, del dial al descanso, corre la misma secuencia hacia
/// atrás.
public struct DialMorph: Equatable, Sendable {
    /// De puntos sueltos (0) a aro continuo (1).
    public let ring: Double
    /// Opacidad de las marcas y los números.
    public let face: Double
    /// Parte dibujada del arco del ayuno y de las horas extra.
    public let fast: Double
    /// Parte dibujada de la línea de la ventana.
    public let window: Double

    /// Sin animar: el dial completo.
    public static let complete = DialMorph(progress: 1)

    /// En qué tramo del avance corre cada parte. Se enciman para que se vea
    /// como un solo movimiento y no como cuatro pasos.
    static let ringSpan = 0.0...0.5
    static let faceSpan = 0.3...0.7
    static let fastSpan = 0.35...0.85
    static let windowSpan = 0.75...1.0

    public init(progress: Double) {
        ring = Self.eased(progress, in: Self.ringSpan)
        face = Self.eased(progress, in: Self.faceSpan)
        fast = Self.eased(progress, in: Self.fastSpan)
        window = Self.eased(progress, in: Self.windowSpan)
    }

    /// Avance dentro de un tramo, suave al salir y al llegar (`3t² - 2t³`).
    static func eased(_ progress: Double, in span: ClosedRange<Double>) -> Double {
        let t = min(max((progress - span.lowerBound) / (span.upperBound - span.lowerBound), 0), 1)
        return t * t * (3 - 2 * t)
    }

    static func mix(_ from: Double, _ to: Double, _ amount: Double) -> Double {
        from + (to - from) * amount
    }

    /// Grosor de los puntos: crecen hasta el del arco.
    func ringWidth(thickness: Double) -> Double {
        Self.mix(DialMetrics.restDot, thickness, ring)
    }

    /// Cada punto se alarga hasta tocar al siguiente.
    func ringDash(radius: Double) -> [CGFloat] {
        let rest = DialMetrics.restDash(radius: radius)
        let step = rest[0] + rest[1]
        let dash = Self.mix(rest[0], step, ring)
        return [dash, max(step - dash, 0)]
    }
}
