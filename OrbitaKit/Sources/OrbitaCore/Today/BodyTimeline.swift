import Foundation

/// Un hito de "qué pasa en tu cuerpo" (#18, brief I.8). Las horas son
/// aproximadas y cambian de persona a persona: la app lo dice en pantalla.
public struct BodyMilestone: Hashable, Sendable, Identifiable {
    public enum Kind: String, Hashable, Sendable, CaseIterable {
        /// 0 h: empieza el ayuno.
        case start
        /// 4 h: termina la digestión.
        case digestion
        /// 8 h: el cuerpo usa sus reservas.
        case reserves
        /// 12 h: más grasa como energía.
        case fat
        /// La meta de tu plan.
        case goal
    }

    public var kind: Kind
    /// Segundos desde el inicio del ayuno.
    public var offset: TimeInterval
    /// Ya llegaste a este hito.
    public var isReached: Bool

    public var id: Kind { kind }

    public init(kind: Kind, offset: TimeInterval, isReached: Bool) {
        self.kind = kind
        self.offset = offset
        self.isReached = isReached
    }
}

public enum BodyTimeline {
    /// Horas de cada hito fijo.
    static let hours: [(BodyMilestone.Kind, Double)] = [(.start, 0), (.digestion, 4), (.reserves, 8), (.fat, 12)]

    /// Los hitos de un ayuno de `planned` segundos del que llevas `elapsed`.
    /// Solo entran los que caen antes de la meta; la meta siempre va al final.
    public static func milestones(planned: TimeInterval, elapsed: TimeInterval) -> [BodyMilestone] {
        let fixed = hours
            .map { ($0.0, $0.1 * 3600) }
            .filter { $0.1 < planned }
            .map { BodyMilestone(kind: $0.0, offset: $0.1, isReached: elapsed >= $0.1) }
        return fixed + [BodyMilestone(kind: .goal, offset: planned, isReached: elapsed >= planned)]
    }
}
