import SwiftUI

/// Destello de 4 puntas: estrellas de racha, destello del encabezado.
/// `nonisolated` porque SwiftUI dibuja las figuras fuera del hilo principal (D-048).
public nonisolated struct Sparkle: Shape {
    /// Qué tan delgado es el centro: 0 es una cruz, 1 un rombo.
    public var waist: CGFloat

    public init(waist: CGFloat = 0.28) {
        self.waist = waist
    }

    public func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let rx = rect.width / 2, ry = rect.height / 2
        let wx = rx * waist, wy = ry * waist
        var p = Path()
        p.move(to: CGPoint(x: c.x, y: c.y - ry))
        p.addQuadCurve(to: CGPoint(x: c.x + rx, y: c.y), control: CGPoint(x: c.x + wx, y: c.y - wy))
        p.addQuadCurve(to: CGPoint(x: c.x, y: c.y + ry), control: CGPoint(x: c.x + wx, y: c.y + wy))
        p.addQuadCurve(to: CGPoint(x: c.x - rx, y: c.y), control: CGPoint(x: c.x - wx, y: c.y + wy))
        p.addQuadCurve(to: CGPoint(x: c.x, y: c.y - ry), control: CGPoint(x: c.x - wx, y: c.y - wy))
        p.closeSubpath()
        return p
    }
}

/// Sol que marca la hora actual (`glow.sun`): degradado dorado más claro
/// arriba, borde blanco al 90 % de 2 pt y halo dorado.
public struct SunMarker: View {
    private let diameter: CGFloat
    private let glows: Bool

    /// Por defecto, el 78 % del grosor del arco. Sin brillo en los widgets
    /// teñidos o "vibrant" (D-075).
    public init(diameter: CGFloat = ArcMetrics.thickness * ArcMetrics.sunDiameterRatio, glows: Bool = true) {
        self.diameter = diameter
        self.glows = glows
    }

    public var body: some View {
        Circle()
            .fill(LinearGradient(colors: [.orbita(.starLight), .orbita(.sun)], startPoint: .top, endPoint: .bottom))
            .overlay(Circle().strokeBorder(.white.opacity(ArcMetrics.sunBorderOpacity), lineWidth: ArcMetrics.sunBorderWidth))
            .frame(width: diameter, height: diameter)
            .glow(glows ? Glow.sun : Glow.none, color: .orbita(.sun))
            .accessibilityHidden(true)
    }
}

/// Estrella dorada (`glow.star`): racha, encabezado y luna.
public struct StarMarker: View {
    private let size: CGFloat
    private let brightness: Double

    /// `brightness` de 0 (la más vieja) a 1 (la de anoche).
    public init(size: CGFloat, brightness: Double = 1) {
        self.size = size
        self.brightness = brightness
    }

    public var body: some View {
        Sparkle()
            .fill(LinearGradient(colors: [.orbita(.starLight), .orbita(.starDeep)], startPoint: .top, endPoint: .bottom))
            .frame(width: size, height: size)
            .glow(Glow.star(brightness: brightness), color: .orbita(.starDeep))
            .accessibilityHidden(true)
    }
}
