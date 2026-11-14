import Foundation
import OrbitaCore

// Conversión entre los modelos de SwiftData y los valores `Sendable` del
// motor (PLAN §3): el núcleo nunca ve un `@Model`.

extension FastingSchedule {
    public var spec: ScheduleSpec {
        ScheduleSpec(
            id: id,
            startMinuteOfDay: startMinuteOfDay,
            fastingMinutes: fastingMinutes,
            weekdays: Weekdays(rawValue: weekdays),
            isActive: isActive,
            createdAt: createdAt
        )
    }
}

extension OneOffFastPlan {
    public var spec: OneOffSpec {
        OneOffSpec(id: id, start: start, durationMinutes: durationMinutes)
    }
}

extension FastRecord {
    public var origin: FastOrigin {
        FastOriginKind(rawValue: originKindRaw) == .oneOff ? .oneOff(originID) : .schedule(originID)
    }

    public var spec: RecordSpec {
        RecordSpec(
            slotKey: slotKey,
            origin: origin,
            plannedStart: plannedStart,
            plannedEnd: plannedEnd,
            actualStart: actualStart,
            actualEnd: actualEnd,
            status: status,
            continuesPastPlan: continuesPastPlan,
            timeZoneID: timeZoneID
        )
    }

    /// Copia todo lo de `spec` y recalcula el día de crédito con las reglas
    /// del motor (el día local en que termina, en su zona: D-006).
    func apply(_ spec: RecordSpec, updatedAt: Date) {
        switch spec.origin {
        case .schedule(let id):
            originKindRaw = FastOriginKind.schedule.rawValue
            originID = id
        case .oneOff(let id):
            originKindRaw = FastOriginKind.oneOff.rawValue
            originID = id
        }
        plannedStart = spec.plannedStart
        plannedEnd = spec.plannedEnd
        actualStart = spec.actualStart
        actualEnd = spec.actualEnd
        status = spec.status
        continuesPastPlan = spec.continuesPastPlan
        timeZoneID = spec.timeZoneID
        creditDay = spec.occurrence.creditDay
        self.updatedAt = updatedAt
    }
}

extension FastOrigin {
    var kind: FastOriginKind {
        if case .oneOff = self { return .oneOff }
        return .schedule
    }

    var id: UUID {
        switch self {
        case .schedule(let id), .oneOff(let id): id
        }
    }
}
