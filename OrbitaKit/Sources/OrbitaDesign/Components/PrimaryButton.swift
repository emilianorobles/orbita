import SwiftUI

/// El botón principal de una pantalla (D-057): relleno `fast`, texto en
/// `onFast`, esquinas de `controlRadius` y todo el ancho. Con texto grande
/// crece hacia abajo en vez de cortarse.
public struct PrimaryButton: View {
    private let title: Text
    private let action: @MainActor () -> Void

    public init(_ title: Text, action: @escaping @MainActor () -> Void) {
        self.title = title
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            title
                .orbitaText(.bodyEmphasized)
                .foregroundStyle(.orbita(.onFast))
                .multilineTextAlignment(.center)
                .padding(.horizontal, OrbitaSpace.l)
                .padding(.vertical, OrbitaSpace.s)
                .frame(maxWidth: .infinity, minHeight: OrbitaSpace.minControl)
                .background(.orbitaGradient(.fast), in: RoundedRectangle(cornerRadius: OrbitaSpace.controlRadius, style: .continuous))
        }
        .buttonStyle(.orbitaPress)
    }
}

/// Un botón secundario sobre el cielo: vidrio teñido, texto blanco.
public struct SecondaryButtonOnSky: View {
    private let title: Text
    private let action: @MainActor () -> Void

    public init(_ title: Text, action: @escaping @MainActor () -> Void) {
        self.title = title
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            title
                .orbitaText(.bodyEmphasized)
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .padding(.horizontal, OrbitaSpace.l)
                .padding(.vertical, OrbitaSpace.s)
                .frame(maxWidth: .infinity, minHeight: OrbitaSpace.minControl)
        }
        .glassControl(onSky: true, in: RoundedRectangle(cornerRadius: OrbitaSpace.controlRadius, style: .continuous))
        .buttonStyle(.orbitaPress)
    }
}
