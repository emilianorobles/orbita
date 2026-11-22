import Foundation
import SwiftUI

/// La cuenta de los widgets con los segundos en chico cuando hay horas
/// ("2:19" grande y ":08" chico), como en Hoy (#23, D-075). Sin horas
/// ("45:20") todo va del mismo tamaño: sobra espacio y los segundos chicos
/// se ven raros (lo eligió el usuario).
///
/// Envuelve el contador del sistema (`SystemFormatStyle.Timer` [Docs Apple,
/// iOS 18]), que marca cada parte de lo que escribe (horas, minutos,
/// segundos), y le cambia la letra solo a los segundos y a sus dos puntos.
/// El sistema sigue decidiendo cuándo cambia la cifra
/// (`discreteInput(after:)`), así que corre sola igual que antes.
public struct GlanceTimerStyle: DiscreteFormatStyle {
    public typealias FormatInput = Date
    public typealias FormatOutput = AttributedString

    /// El tamaño de los segundos, como estilo de texto del sistema: crece
    /// con Dynamic Type igual que el resto.
    public enum SecondsSize: String, Codable, Hashable, Sendable {
        case caption2
        case footnote
        case subheadline
        /// Para la cuenta grande de la Live Activity (Large Title).
        case title3

        var font: Font {
            switch self {
            case .title3: .title3.weight(.semibold).monospacedDigit()
            case .caption2: .caption2.weight(.semibold).monospacedDigit()
            case .footnote: .footnote.weight(.semibold).monospacedDigit()
            case .subheadline: .subheadline.weight(.semibold).monospacedDigit()
            }
        }
    }

    public var timer: GlanceTimer
    public var secondsSize: SecondsSize

    public init(_ timer: GlanceTimer, secondsSize: SecondsSize) {
        self.timer = timer
        self.secondsSize = secondsSize
    }

    private var base: SystemFormatStyle.Timer {
        timer.countsDown ? .timer(countingDownIn: timer.range) : .timer(countingUpIn: timer.range)
    }

    public func format(_ input: Date) -> AttributedString {
        var output = base.format(input)
        guard output.runs.contains(where: { $0.durationField == .hours }),
              let seconds = output.runs.first(where: { $0.durationField == .seconds })?.range else { return output }
        // Los dos puntos antes de los segundos van del mismo tamaño que ellos.
        var start = seconds.lowerBound
        if start > output.startIndex {
            let before = output.characters.index(before: start)
            if output.characters[before] == ":" { start = before }
        }
        output[start..<seconds.upperBound].font = secondsSize.font
        return output
    }

    public func discreteInput(before input: Date) -> Date? {
        base.discreteInput(before: input)
    }

    public func discreteInput(after input: Date) -> Date? {
        base.discreteInput(after: input)
    }
}

extension GlanceTimer: Codable {
    enum CodingKeys: String, CodingKey {
        case start, end, countsDown
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let start = try container.decode(Date.self, forKey: .start)
        let end = try container.decode(Date.self, forKey: .end)
        self.init(range: start..<max(start, end), countsDown: try container.decode(Bool.self, forKey: .countsDown))
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(range.lowerBound, forKey: .start)
        try container.encode(range.upperBound, forKey: .end)
        try container.encode(countsDown, forKey: .countsDown)
    }
}
