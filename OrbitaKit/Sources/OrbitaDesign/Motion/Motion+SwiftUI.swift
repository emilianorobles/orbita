import SwiftUI

extension MotionCurve {
    /// Animación de SwiftUI; `nil` significa cambio directo.
    public var animation: Animation? {
        switch self {
        case .spring(let duration, let bounce): .spring(duration: duration, bounce: bounce)
        case .snappy(let duration): .snappy(duration: duration)
        case .smooth(let duration): .smooth(duration: duration)
        case .easeInOut(let duration): .easeInOut(duration: duration)
        case .none: nil
        }
    }
}

extension MotionToken {
    /// Animación del token, con su retraso de `stagger` si lleva `index`.
    public func animation(reduceMotion: Bool, index: Int = 0) -> Animation? {
        let delay = MotionMetrics.staggerDelay(index: index, reduceMotion: reduceMotion)
        guard let animation = spec.curve(reduceMotion: reduceMotion).animation else { return nil }
        return delay > 0 ? animation.delay(delay) : animation
    }

    /// Transición para que algo entre o salga de pantalla.
    public func transition(reduceMotion: Bool) -> AnyTransition {
        if reduceMotion { return .opacity }
        switch self {
        case .reveal: return .opacity.combined(with: .offset(y: OrbitaSpace.m))
        case .starBirth: return .scale(scale: 0).combined(with: .opacity)
        default: return .opacity
        }
    }
}

/// Ejecuta un cambio de estado con la animación de un token.
/// `reduceMotion` viene de `@Environment(\.accessibilityReduceMotion)` de la vista.
@MainActor
public func withOrbitaAnimation<Result>(
    _ token: MotionToken,
    reduceMotion: Bool,
    index: Int = 0,
    _ body: () throws -> Result
) rethrows -> Result {
    try withAnimation(token.animation(reduceMotion: reduceMotion, index: index), body)
}

extension View {
    /// Anima los cambios de `value` con un token; lee Reduce Motion solo.
    public func orbitaAnimation(_ token: MotionToken, value: some Equatable, index: Int = 0) -> some View {
        modifier(OrbitaAnimationModifier(token: token, value: value, index: index))
    }

    /// Transición de entrada y salida con un token; lee Reduce Motion solo.
    public func orbitaTransition(_ token: MotionToken) -> some View {
        modifier(OrbitaTransitionModifier(token: token))
    }

    /// `numeric`: los dígitos ruedan al cambiar `value`. Con Reduce Motion, cambio directo.
    public func orbitaNumeric(value: Double) -> some View {
        modifier(OrbitaNumericModifier(value: value))
    }
}

struct OrbitaAnimationModifier<Value: Equatable>: ViewModifier {
    let token: MotionToken
    let value: Value
    let index: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.animation(token.animation(reduceMotion: reduceMotion, index: index), value: value)
    }
}

struct OrbitaTransitionModifier: ViewModifier {
    let token: MotionToken
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.transition(token.transition(reduceMotion: reduceMotion))
    }
}

struct OrbitaNumericModifier: ViewModifier {
    let value: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .contentTransition(reduceMotion ? .identity : .numericText(value: value))
            .animation(MotionToken.numeric.animation(reduceMotion: reduceMotion), value: value)
    }
}

/// `tap`: el control se encoge a 0.97 mientras lo mantienes presionado y,
/// además, se hunde y regresa con resorte **cada vez que se activa**.
///
/// Por qué las dos cosas: dentro de un `ScrollView`, iOS retrasa el estado
/// presionado para saber si vas a desplazarte; con un toque rápido el
/// presionado y el soltado llegan casi juntos y `isPressed` no alcanza a
/// dibujarse. El hundimiento por activación siempre se ve. Con Reduce Motion
/// ambos son solo un cambio de opacidad. Uso: `.buttonStyle(.orbitaPress)`.
public struct OrbitaPressStyle: PrimitiveButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        PressButton(configuration: configuration)
    }

    /// Envuelve la acción original para contar activaciones.
    private struct PressButton: View {
        let configuration: PrimitiveButtonStyleConfiguration
        @State private var activations = 0
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            Button(role: configuration.role) {
                activations += 1
                configuration.trigger()
            } label: {
                configuration.label
            }
            .buttonStyle(PressFeedbackStyle(activations: activations, reduceMotion: reduceMotion))
        }
    }

    private struct PressFeedbackStyle: ButtonStyle {
        let activations: Int
        let reduceMotion: Bool

        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .modifier(PressAmount(amount: configuration.isPressed ? 1 : 0, reduceMotion: reduceMotion))
                .animation(MotionToken.tap.animation(reduceMotion: reduceMotion), value: configuration.isPressed)
                .keyframeAnimator(initialValue: 0.0, trigger: activations) { content, amount in
                    content.modifier(PressAmount(amount: amount, reduceMotion: reduceMotion))
                } keyframes: { _ in
                    // Se hunde rápido y regresa con el resorte de `tap`.
                    CubicKeyframe(1.0, duration: MotionMetrics.pressDipDuration)
                    SpringKeyframe(0.0, duration: MotionToken.tap.spec.curve(reduceMotion: reduceMotion).duration)
                }
        }
    }

    /// `amount` 0 = suelto, 1 = presionado del todo.
    private struct PressAmount: ViewModifier {
        let amount: Double
        let reduceMotion: Bool

        func body(content: Content) -> some View {
            content
                .scaleEffect(reduceMotion ? 1 : 1 - (1 - MotionMetrics.pressedScale) * amount)
                .opacity(reduceMotion ? 1 - (1 - MotionMetrics.pressedOpacity) * amount : 1)
        }
    }
}

extension PrimitiveButtonStyle where Self == OrbitaPressStyle {
    public static var orbitaPress: OrbitaPressStyle { OrbitaPressStyle() }
}
