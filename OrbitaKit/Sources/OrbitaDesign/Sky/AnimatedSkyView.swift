import SwiftUI

/// El cielo de Hoy: cuando cambia de noche a día (o al revés) hace un
/// fundido con el token `phase` (1.5 s; 0.4 s con Reduce Motion, brief I.4).
/// Mientras ayunas se entibia minuto a minuto sin animación.
///
/// Es un fundido entre dos cielos porque `MeshGradient` no está documentado
/// como animable [Docs Apple: conformidades de `MeshGradient`].
public struct AnimatedSkyView: View {
    public var phase: SkyPhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(phase: SkyPhase) {
        self.phase = phase
    }

    private var isWindow: Bool { phase == .window }

    public var body: some View {
        ZStack {
            SkyView(phase: phase)
                .id(isWindow)
                .transition(.opacity)
        }
        .animation(MotionToken.phase.animation(reduceMotion: reduceMotion), value: isWindow)
    }
}
