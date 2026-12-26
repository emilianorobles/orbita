import SwiftUI

/// Estilos de texto (brief I.2, "Tipografía"). SF Pro, nunca pesos ligeros,
/// cifras tabulares donde hay números y Dynamic Type en todo.
public enum OrbitaTextStyle: Sendable, CaseIterable {
    /// Cuenta regresiva y horas de ayuno: 64 pt semibold, tabular.
    case display
    /// Título de pantalla sobre el cielo: Title 2 semibold.
    case title
    /// La palabra protagonista de una pantalla inmersiva ("Inhala"): Large
    /// Title semibold (D-083).
    case phase
    /// Etiqueta en versalitas: Caption 2 semibold, MAYÚSCULAS, tracking 1.5.
    case eyebrow
    /// Texto de tarjetas: Subheadline.
    case body
    /// Título dentro de una tarjeta: Subheadline semibold.
    case bodyEmphasized
    /// Detalle: Footnote.
    case footnote
    /// Cuenta regresiva de un widget: Title 3 semibold, tabular (D-075).
    case glance
    /// Cuenta de un widget con los segundos aparte: Title 2 semibold, tabular.
    case glanceLarge
    /// Cuenta de la Live Activity en la pantalla de bloqueo: Large Title
    /// semibold, tabular (D-076).
    case activity
}

extension View {
    /// Aplica un estilo de texto de Órbita: `.orbitaText(.eyebrow)`.
    public func orbitaText(_ style: OrbitaTextStyle) -> some View {
        modifier(OrbitaTextModifier(style: style))
    }
}

struct OrbitaTextModifier: ViewModifier {
    let style: OrbitaTextStyle

    /// 64 pt escalado con Dynamic Type como si fuera Large Title.
    /// Un `.system(size:)` fijo no crece con Dynamic Type; `@ScaledMetric` sí.
    @ScaledMetric(relativeTo: .largeTitle) private var displaySize: CGFloat = 64

    func body(content: Content) -> some View {
        switch style {
        case .display:
            content
                .font(.system(size: displaySize, weight: .semibold))
                .monospacedDigit()
                .lineLimit(1)
                // En tamaños de accesibilidad la cifra se encoge antes de cortarse.
                .minimumScaleFactor(0.5)
        case .title:
            content.font(.title2.weight(.semibold))
        case .phase:
            content.font(.largeTitle.weight(.semibold))
        case .eyebrow:
            content
                .font(.caption2.weight(.semibold))
                .textCase(.uppercase)
                .tracking(1.5)
        case .body:
            content.font(.subheadline)
        case .bodyEmphasized:
            content.font(.subheadline.weight(.semibold))
        case .footnote:
            content.font(.footnote)
        case .glance, .glanceLarge, .activity:
            content
                .font(Self.glanceFont(style).weight(.semibold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
    }
}

extension OrbitaTextModifier {
    static func glanceFont(_ style: OrbitaTextStyle) -> Font {
        switch style {
        case .glance: .title3
        case .activity: .largeTitle
        default: .title2
        }
    }
}

/// Número grande: cifra tabular semibold con la unidad al 32 % del tamaño
/// (brief I.2). Para kcal, peso y medidas.
public struct BigNumber: View {
    public enum Size: Sendable, CaseIterable {
        case small, medium, large
        var points: CGFloat {
            switch self {
            case .small: 32
            case .medium: 44
            case .large: 56
            }
        }
    }

    private let value: Text
    private let unit: Text
    @ScaledMetric private var size: CGFloat

    public init(_ value: Text, unit: Text, size: Size = .large) {
        self.value = value
        self.unit = unit
        _size = ScaledMetric(wrappedValue: size.points, relativeTo: .largeTitle)
    }

    public var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: OrbitaSpace.xs) {
            value
                .font(.system(size: size, weight: .semibold))
                .monospacedDigit()
                .contentTransition(.numericText())
            unit
                .font(.system(size: size * Self.unitRatio, weight: .semibold))
        }
        .lineLimit(1)
        .minimumScaleFactor(0.5)
    }

    static let unitRatio: CGFloat = 0.32
}
