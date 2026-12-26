import SwiftUI

/// Las estrellas del cielo de Respira: una por respiración completa (#98, D-083).
public struct BreathStarsView: View {
    private let scene: BreathScene
    private let lit: Int
    private let sinceLast: Double
    private let time: Double

    /// - `lit`: cuántas respiraciones llevas.
    /// - `sinceLast`: segundos desde la última: su estrella nace grande y se
    ///   acomoda. Con Reduce Motion, un valor grande la muestra ya quieta.
    /// - `time`: segundos que mueven el parpadeo; fijo con Reduce Motion.
    public init(scene: BreathScene, lit: Int, sinceLast: Double, time: Double) {
        self.scene = scene
        self.lit = lit
        self.sinceLast = sinceLast
        self.time = time
    }

    public var body: some View {
        Canvas { context, _ in
            for speck in scene.dust {
                let opacity = 0.14 + 0.1 * sin(time * 0.8 + speck.phase)
                context.fill(Path(ellipseIn: Self.square(speck.size, at: speck.center)), with: .color(.white.opacity(opacity)))
            }
            for (index, star) in scene.stars.prefix(lit).enumerated() {
                draw(star, birth: index == lit - 1 ? BreathTide.eased(sinceLast / Self.birthDuration) : 1, in: &context)
            }
        }
        .accessibilityHidden(true)
    }

    private func draw(_ star: BreathScene.Star, birth: Double, in context: inout GraphicsContext) {
        var context = context
        // Entre 3 y 6 s por parpadeo, como en el resto del cielo (brief I.4).
        context.opacity = min(1, birth * 3) * (0.8 + 0.2 * sin(time * 1.3 + star.phase))
        let size = star.size * (1 + 0.7 * (1 - birth))
        let glow = Self.square(size * 2.6, at: star.center)
        context.fill(Path(ellipseIn: glow), with: .radialGradient(
            Self.halo,
            center: star.center, startRadius: 0, endRadius: glow.width / 2
        ))
        let body = Self.square(size, at: star.center)
        context.fill(Sparkle().path(in: body), with: .linearGradient(
            Gradient(colors: [.orbita(.starLight), .orbita(.starDeep)]),
            startPoint: CGPoint(x: body.midX, y: body.minY),
            endPoint: CGPoint(x: body.midX, y: body.maxY)
        ))
    }

    /// Cae rápido al principio y se pierde: con dos colores se notaba el borde.
    private static let halo = Gradient(stops: [
        .init(color: .orbita(.starDeep).opacity(0.42), location: 0),
        .init(color: .orbita(.starDeep).opacity(0.14), location: 0.4),
        .init(color: .orbita(.starDeep).opacity(0.03), location: 0.75),
        .init(color: .orbita(.starDeep).opacity(0), location: 1),
    ])

    private static func square(_ side: CGFloat, at center: CGPoint) -> CGRect {
        CGRect(x: center.x - side / 2, y: center.y - side / 2, width: side, height: side)
    }

    /// Lo que tarda en acomodarse la estrella nueva.
    private static let birthDuration = 1.2
}
