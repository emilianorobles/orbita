import SwiftUI

/// Aviso neutro para conflictos, errores y faltantes (brief I.3, D-051).
/// Sin ámbar (ámbar = ventana y comida) ni color nuevo: fondo `surfaceRaised`,
/// ícono y texto en `ink`. El detalle también va en `ink` porque
/// `inkSecondary` sobre `surfaceRaised` no llega a 4.5:1 en claro.
public struct Notice: View {
    /// Acción opcional, por ejemplo "Revisar horarios".
    public struct Action {
        let title: Text
        let perform: @MainActor () -> Void

        public init(_ title: Text, perform: @escaping @MainActor () -> Void) {
            self.title = title
            self.perform = perform
        }
    }

    private let title: Text
    private let detail: Text?
    private let action: Action?

    public init(_ title: Text, detail: Text? = nil, action: Action? = nil) {
        self.title = title
        self.detail = detail
        self.action = action
    }

    public var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: OrbitaSpace.m) {
            // El significado lo lleva el texto; el ícono no se lee en VoiceOver.
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.body.weight(.semibold))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: OrbitaSpace.xs) {
                VStack(alignment: .leading, spacing: OrbitaSpace.xxs) {
                    title.orbitaText(.bodyEmphasized)
                    if let detail {
                        detail.orbitaText(.footnote)
                    }
                }
                .accessibilityElement(children: .combine)
                if let action {
                    Button(action: action.perform) {
                        action.title.orbitaText(.bodyEmphasized).underline()
                    }
                    .buttonStyle(.plain)
                    .frame(minHeight: OrbitaSpace.minControl, alignment: .leading)
                }
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(.orbita(.ink))
        .padding(OrbitaSpace.cardPadding)
        .background(.orbita(.surfaceRaised), in: RoundedRectangle(cornerRadius: OrbitaSpace.cardRadius, style: .continuous))
    }
}
