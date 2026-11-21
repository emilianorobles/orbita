import OrbitaDesign
import SwiftUI

/// La luna en 3D de "Respira con la luna" (#19, D-071): una esfera con
/// cráteres que gira sobre sí misma. La dibuja el shader `moon` (Moon.metal)
/// con `colorEffect` [Docs Apple, iOS 17]; aquí solo se le pasan el tamaño, el
/// giro y el color de la luz. Detrás va un resplandor que crece con lo iluminado.
struct MoonSphere: View {
    /// Cuánto ha girado: 0 nueva, π llena, 2π nueva otra vez.
    let angle: Double

    var body: some View {
        // Parte iluminada que ves de frente, de 0 a 1.
        let lit = (1 - cos(angle)) / 2
        ZStack {
            Circle()
                .fill(.orbita(.starLight).opacity(lit))
                .glow(Glow.moon(brightness: lit), color: .orbita(.starDeep))
            Rectangle()
                .fill(.white)
                .visualEffect { content, proxy in
                    content.colorEffect(ShaderLibrary.moon(
                        .float2(CGPoint(x: proxy.size.width, y: proxy.size.height)),
                        .float(angle),
                        .color(.orbita(.starLight))
                    ))
                }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }

    /// El giro de la luna en un momento de la respiración: media vuelta al
    /// inhalar (de nueva a llena), quieta al sostener y la otra media vuelta
    /// al exhalar (de llena a nueva). Con entrada y salida suaves.
    static func angle(for breath: (phase: BreathCycle.Phase, progress: Double)) -> Double {
        let t = breath.progress
        let eased = t * t * (3 - 2 * t)
        switch breath.phase {
        case .inhale: return .pi * eased
        case .hold: return .pi
        case .exhale: return .pi * (1 + eased)
        }
    }

    /// Llena, quieta: para Reduce Motion y el final de los 10 minutos.
    static let full = Double.pi
    /// Casi llena, creciendo: la luna de la tarjeta de entrada. Chica y muy
    /// oscura no se reconocería.
    static let gibbous = 0.85 * Double.pi
}
