import SwiftUI

/// El cielo de Hoy: cuando cambia de noche a día (o al revés) hace un
/// fundido con el token `phase` (1.5 s; 0.4 s con Reduce Motion, brief I.4).
/// Mientras ayunas se entibia minuto a minuto sin animación.
///
/// Es un fundido entre dos cielos porque `MeshGradient` no está documentado
/// como animable [Docs Apple: conformidades de `MeshGradient`].
public struct AnimatedSkyView: View {
    public var phase: SkyPhase
    /// Baja el horizonte claro fuera de la pantalla. Es para el texto de
    /// accesibilidad: llena la pantalla y se leería mal sobre esa parte (D-082).
    public var lowersHorizon: Bool
    /// Con encabezado y panel: dónde amanece (D-084).
    public var horizon: SkyHorizon?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(phase: SkyPhase, lowersHorizon: Bool = false, horizon: SkyHorizon? = nil) {
        self.phase = phase
        self.horizon = horizon
        self.lowersHorizon = lowersHorizon
    }

    private var isWindow: Bool { phase == .window }

    public var body: some View {
        ZStack {
            SkyView(phase: phase, horizon: horizon)
                .id(isWindow)
                .transition(.opacity)
        }
        .scaleEffect(y: lowersHorizon ? SkyPalette.loweredHorizonScale : 1, anchor: .top)
        .animation(MotionToken.phase.animation(reduceMotion: reduceMotion), value: isWindow)
    }
}
