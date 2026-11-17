import SwiftUI

/// La parte iluminada de la luna (brief I.4, II.4): crece iluminándose por la
/// derecha y mengua apagándose también por la derecha, así el último trozo
/// iluminado queda a la izquierda, como la luna real.
///
/// `fraction` es cuánto está iluminado (0 nueva, 1 llena). La línea entre luz
/// y sombra (el terminador) es media elipse: con 0.5 es una recta vertical.
public nonisolated struct MoonPhaseShape: Shape {
    public var fraction: Double
    /// `true` al crecer (luz a la derecha); `false` al menguar (luz a la izquierda).
    public var waxing: Bool

    public init(fraction: Double, waxing: Bool) {
        self.fraction = fraction
        self.waxing = waxing
    }

    public var animatableData: Double {
        get { fraction }
        set { fraction = newValue }
    }

    public func path(in rect: CGRect) -> Path {
        let r = min(rect.width, rect.height) / 2
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let f = min(max(fraction, 0), 1)
        // Lado iluminado del borde: derecha al crecer, izquierda al menguar.
        let limb: Double = waxing ? 1 : -1
        // Dónde cae el terminador como fracción del ancho de cada fila:
        // nueva = sobre el borde iluminado (nada de luz); llena = sobre el otro borde.
        let terminator = limb * (1 - 2 * f)
        let steps = MoonMetrics.pathSteps
        var path = Path()
        for i in 0...steps {
            let y = -r + 2 * r * Double(i) / Double(steps)
            let x = limb * (r * r - y * y).squareRoot()
            let point = CGPoint(x: c.x + x, y: c.y + y)
            i == 0 ? path.move(to: point) : path.addLine(to: point)
        }
        for i in stride(from: steps, through: 0, by: -1) {
            let y = -r + 2 * r * Double(i) / Double(steps)
            let x = terminator * (r * r - y * y).squareRoot()
            path.addLine(to: CGPoint(x: c.x + x, y: c.y + y))
        }
        path.closeSubpath()
        return path
    }
}

/// La luna de la respiración: el disco apagado detrás, la parte iluminada con
/// el degradado de las estrellas y un resplandor que crece al llenarse.
public struct BreathMoon: View {
    private let fraction: Double
    private let waxing: Bool

    public init(fraction: Double, waxing: Bool) {
        self.fraction = fraction
        self.waxing = waxing
    }

    public var body: some View {
        ZStack {
            Circle()
                .fill(.white.opacity(MoonMetrics.darkSideOpacity))
            MoonPhaseShape(fraction: fraction, waxing: waxing)
                .fill(.orbitaGradient(.starLight))
                .glow(Glow.moon(brightness: fraction), color: .orbita(.starDeep))
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

enum MoonMetrics {
    /// Filas con que se dibuja cada borde: más que suficiente para que se vea redondo.
    static let pathSteps = 48
    /// El lado oscuro de la luna se alcanza a ver, como en el prototipo.
    static let darkSideOpacity = 0.1
}
