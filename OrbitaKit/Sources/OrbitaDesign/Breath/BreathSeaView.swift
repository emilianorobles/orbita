import SwiftUI

/// El mar bajo la luna, con su reflejo roto por las olas (#98, D-083).
/// Se dibuja con `Canvas` cada cuadro; quien la usa le pasa el reloj.
public struct BreathSeaView: View {
    private let scene: BreathScene
    private let fullness: Double
    private let progress: Double
    private let time: Double
    @Environment(\.colorScheme) private var colorScheme

    /// - `fullness`: qué tan llenos están los pulmones (0 a 1): sube el nivel y
    ///   enciende el reflejo, que es la luz de la luna.
    /// - `progress`: cuánto va de los 10 minutos (0 a 1): calma las olas.
    /// - `time`: segundos que mueven las olas; fijo con Reduce Motion.
    public init(scene: BreathScene, fullness: Double, progress: Double, time: Double) {
        self.scene = scene
        self.fullness = fullness
        self.progress = progress
        self.time = time
    }

    public var body: some View {
        let appearance = Appearance(colorScheme)
        Canvas { context, size in
            drawWaves(in: &context, size: size, appearance: appearance)
            drawReflection(in: &context, size: size)
        }
        .accessibilityHidden(true)
    }

    private var level: CGFloat { scene.seaLevel(fullness: fullness) }
    private var amplitude: Double { BreathTide.amplitude(progress: progress) * scene.waveScale }

    private func drawWaves(in context: inout GraphicsContext, size: CGSize, appearance: Appearance) {
        let deep = SeaPalette.deep(appearance).color
        for (layer, color) in zip(BreathTide.layers, SeaPalette.waves(appearance)) {
            let base = level + layer.offset * scene.waveScale
            var crest = Path()
            for x in stride(from: 0, through: size.width + Self.step, by: Self.step) {
                let y = base + BreathTide.wave(x: x, time: time, layer: layer.index, amplitude: amplitude)
                x == 0 ? crest.move(to: CGPoint(x: x, y: y)) : crest.addLine(to: CGPoint(x: x, y: y))
            }
            var water = crest
            water.addLine(to: CGPoint(x: size.width + Self.step, y: size.height))
            water.addLine(to: CGPoint(x: 0, y: size.height))
            water.closeSubpath()
            context.fill(water, with: .linearGradient(
                Gradient(colors: [color.color.opacity(layer.opacity), deep.opacity(layer.opacity)]),
                startPoint: CGPoint(x: 0, y: level),
                endPoint: CGPoint(x: 0, y: size.height)
            ))
            context.stroke(crest, with: .color(SeaPalette.crest.color.opacity(layer.crestOpacity)), lineWidth: OrbitaSpace.hairline)
        }
    }

    /// Franjas de luz bajo la luna. Terminan donde empieza el texto.
    private func drawReflection(in context: inout GraphicsContext, size: CGSize) {
        let top = level + (BreathTide.layers.last?.offset ?? 0) * scene.waveScale + OrbitaSpace.xs
        let count = Int((scene.textTop - top) / Self.stripeSpacing)
        guard count > 0 else { return }
        for index in 0..<count {
            let depth = Double(index) / Double(count)
            // Angosto arriba, ancho en medio: como el disco de la luna.
            let width = (30 + 90 * sin(.pi * min(1, depth * 1.15 + 0.08))) * (0.55 + 0.45 * progress)
            let drift = sin(Double(index) * 1.7 + time * 2.1) * amplitude * 1.5 * (0.4 + depth)
            let shimmer = 0.6 + 0.4 * sin(Double(index) * 2.3 + time * 1.7 * (1.2 - progress))
            let opacity = (0.06 + 0.34 * fullness) * (1 - depth) * shimmer
            let stripe = CGRect(
                x: scene.moonCenter.x + drift - width,
                y: top + CGFloat(index) * Self.stripeSpacing,
                width: width * 2,
                height: Self.stripeHeight
            )
            context.fill(Path(ellipseIn: stripe), with: .color(.orbita(.starLight).opacity(opacity)))
        }
    }

    /// Cada cuántos puntos se calcula la ola.
    private static let step: CGFloat = 4
    private static let stripeSpacing: CGFloat = 3.4
    private static let stripeHeight: CGFloat = 3
}
