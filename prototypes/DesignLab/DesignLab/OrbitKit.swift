import SwiftUI

// Piezas compartidas de Órbita para todas las pantallas:
// cielo arriba (identidad), "suelo" sólido abajo (contenido), etiquetas en versalitas.

/// Página estándar: cielo con encabezado + panel sólido con el contenido.
struct OrbitPage<Header: View, Content: View>: View {
    var phase: OrbitPhase = .fasting(progress: Sample.fastFraction)
    var stars: Bool = true
    @ViewBuilder var header: () -> Header
    @ViewBuilder var content: () -> Content

    private let p = Palette.orbit

    private var isNight: Bool {
        if case .fasting = phase { return true }
        return false
    }

    var body: some View {
        ZStack {
            OrbitSky(phase: phase)
            if stars && isNight {
                StreakStarfield(count: Sample.streak).ignoresSafeArea()
            }
            ScrollView {
                VStack(spacing: 0) {
                    header()
                        .padding(.horizontal, 20)
                        .padding(.top, 8)
                        .padding(.bottom, 26)
                        .shadow(color: .black.opacity(0.12), radius: 8, y: 1)
                    VStack(spacing: 14) { content() }
                        .padding(.horizontal, 16)
                        .padding(.top, 22)
                        .padding(.bottom, 130)
                        .frame(maxWidth: .infinity)
                        .background(
                            UnevenRoundedRectangle(topLeadingRadius: 34, topTrailingRadius: 34)
                                .fill(p.background)
                                .ignoresSafeArea(edges: .bottom)
                        )
                }
            }
            .scrollIndicators(.hidden)
        }
    }
}

/// Etiqueta pequeña en versalitas (estilo instrumento).
struct Eyebrow: View {
    var text: String
    var onSky = false
    var body: some View {
        Text(text.uppercased())
            .font(.caption2.weight(.semibold))
            .tracking(1.5)
            .foregroundStyle(onSky ? AnyShapeStyle(.white.opacity(0.75)) : AnyShapeStyle(Palette.orbit.inkSecondary))
    }
}

/// Encabezado de cielo: etiqueta + título + accesorio a la derecha.
struct SkyHeader<Trailing: View>: View {
    var eyebrow: String
    var title: String
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 3) {
                Eyebrow(text: eyebrow, onSky: true)
                Text(title).font(.title2.weight(.semibold)).foregroundStyle(.white)
            }
            Spacer()
            trailing()
        }
    }
}

extension SkyHeader where Trailing == EmptyView {
    init(eyebrow: String, title: String) {
        self.init(eyebrow: eyebrow, title: title) { EmptyView() }
    }
}

/// Cifra grande tabular con unidad pequeña; rueda al cambiar.
struct BigNumber: View {
    var value: String
    var unit: String
    var size: CGFloat = 56
    var color: Color = .white
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(value).font(.system(size: size, weight: .semibold).monospacedDigit())
                .contentTransition(.numericText())
            Text(unit).font(.system(size: size * 0.32, weight: .semibold)).opacity(0.75)
        }
        .foregroundStyle(color)
    }
}

/// Fila de acción dentro de una tarjeta (icono + título + detalle + chevron).
struct ActionRow: View {
    var icon: String
    var title: String
    var detail: String
    var tint: Color
    var body: some View {
        let p = Palette.orbit
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.body.weight(.semibold))
                .foregroundStyle(tint)
                .frame(width: 36, height: 36)
                .background(tint.opacity(0.14), in: .rect(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(p.ink)
                Text(detail).font(.caption).foregroundStyle(p.inkSecondary)
            }
            Spacer()
            Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(p.inkSecondary.opacity(0.6))
        }
        .contentShape(Rectangle())
    }
}

/// Botón de vidrio para usar sobre el cielo (capa de controles).
struct SkyGlassButton: View {
    var icon: String
    var title: String
    var body: some View {
        Button {} label: {
            Label(title, systemImage: icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 16).padding(.vertical, 12)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.tint(Color(red: 0.24, green: 0.24, blue: 0.62).opacity(0.45)).interactive(), in: .capsule)
    }
}
