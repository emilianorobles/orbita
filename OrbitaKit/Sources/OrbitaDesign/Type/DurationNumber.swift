import OrbitaCore
import SwiftUI

/// Una duración como número protagonista: "17 h 40 min" con las cifras en
/// `display` y las unidades chicas, al 32 % como en `BigNumber` (D-084).
///
/// Es un solo texto y no varios en fila: si no cabe, se encoge parejo. Qué es
/// cifra y qué es unidad lo dice el formato del sistema, así funciona en
/// cualquier idioma. VoiceOver lee "17 horas y 40 minutos".
public struct DurationNumber: View {
    private let minutes: Int
    @ScaledMetric(relativeTo: .largeTitle) private var size: CGFloat = 64

    public init(minutes: Int) {
        self.minutes = minutes
    }

    public var body: some View {
        Text(styled)
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .accessibilityLabel(Text(verbatim: DialFormat.duration(minutes: minutes)))
    }

    private var styled: AttributedString {
        var text = DialFormat.durationParts(minutes: minutes)
        for run in text.runs {
            let isValue = run.measurement == .value
            text[run.range].font = .system(size: isValue ? size : size * BigNumber.unitRatio, weight: .semibold)
        }
        return text
    }
}
