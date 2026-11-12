import SwiftUI

extension HapticPattern {
    public var feedback: SensoryFeedback {
        switch self {
        case .selection: .selection
        case .impactSoft: .impact(flexibility: .soft)
        case .success: .success
        case .error: .error
        case .increase: .increase
        case .decrease: .decrease
        case .start: .start
        case .stop: .stop
        }
    }
}

extension View {
    /// Vibra con un token cuando cambia `trigger`, si la háptica está encendida.
    /// Usa `sensoryFeedback(_:trigger:condition:)` (iOS 17, watchOS 10) [Docs Apple].
    public func orbitaHaptic(_ token: HapticToken, trigger: some Equatable) -> some View {
        modifier(OrbitaHapticModifier(token: token, trigger: trigger))
    }

    /// Vibra con el token que devuelva `token` al cambiar `trigger` (o con
    /// ninguno si devuelve `nil`). Sirve cuando solo un cambio debe vibrar,
    /// por ejemplo al entrar a una fase y no al salir de ella.
    /// Usa `sensoryFeedback(trigger:_:)` (iOS 17, watchOS 10) [Docs Apple].
    public func orbitaHaptic<Trigger: Equatable>(
        trigger: Trigger,
        _ token: @escaping (_ old: Trigger, _ new: Trigger) -> HapticToken?
    ) -> some View {
        modifier(OrbitaConditionalHapticModifier(trigger: trigger, token: token))
    }
}

struct OrbitaConditionalHapticModifier<Trigger: Equatable>: ViewModifier {
    let trigger: Trigger
    let token: (Trigger, Trigger) -> HapticToken?
    @AppStorage(HapticsPreference.key) private var enabled = HapticsPreference.defaultValue

    func body(content: Content) -> some View {
        let isEnabled = enabled
        let token = token
        content.sensoryFeedback(trigger: trigger) { old, new in
            guard isEnabled else { return nil }
            return token(old, new)?.pattern(on: .current)?.feedback
        }
    }
}

struct OrbitaHapticModifier<Trigger: Equatable>: ViewModifier {
    let token: HapticToken
    let trigger: Trigger
    @AppStorage(HapticsPreference.key) private var enabled = HapticsPreference.defaultValue

    func body(content: Content) -> some View {
        if let pattern = token.pattern(on: .current) {
            let isEnabled = enabled
            content.sensoryFeedback(pattern.feedback, trigger: trigger) { _, _ in isEnabled }
        } else {
            content
        }
    }
}
