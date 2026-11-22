import Foundation
import OrbitaCore

/// Lo que la app reparte a widgets, Live Activity, avisos y watch después de
/// cada cambio (PLAN §7.2, D-028, D-074).
///
/// No guarda "la fase": lleva los horarios, los planes de una vez y los
/// ayunos asentados cercanos para que cada superficie la calcule sola con
/// `FastingTimeline.phase(at:)` (D-026). Así un widget que se dibuja a las
/// 03:00 sabe si estás ayunando sin preguntarle a la app.
///
/// **Versiones.** Agregar un campo opcional no cambia la versión: los
/// lectores viejos lo ignoran y los nuevos lo leen como `nil`. Quitar o
/// cambiar el sentido de un campo sí: se sube `currentVersion` y
/// `decode(_:)` aprende a leer la anterior. Un lector que recibe una
/// versión más nueva que la suya no la adivina: la rechaza
/// (`ReadError.newerVersion`). Pasa con el watch, que puede quedarse con
/// una app más vieja que la del iPhone.
public struct SurfaceSnapshot: Codable, Hashable, Sendable {
    public static let currentVersion = 1
    /// Cuántos cambios de fase próximos se guardan: más de una semana de un
    /// horario diario, suficiente para las entradas de los widgets.
    public static let transitionLimit = 16

    public var version: Int
    /// Cuándo se publicó. No cuenta para saber si cambió algo.
    public var publishedAt: Date
    /// Por qué se publicó (`PublishReason`). Texto libre para que un lector
    /// viejo no falle con un motivo nuevo; solo sirve para depurar.
    public var reason: String
    /// La zona del aparato al publicar. Los horarios son flotantes (D-024):
    /// cada superficie los calcula en su zona actual, no en esta.
    public var timeZoneID: String
    public var schedules: [Schedule]
    public var oneOffs: [OneOff]
    public var records: [Record]
    /// Los próximos cambios de fase después de `publishedAt`.
    public var transitions: [Transition]

    public init(
        version: Int = Self.currentVersion,
        publishedAt: Date,
        reason: String,
        timeZoneID: String,
        schedules: [Schedule],
        oneOffs: [OneOff],
        records: [Record],
        transitions: [Transition]
    ) {
        self.version = version
        self.publishedAt = publishedAt
        self.reason = reason
        self.timeZoneID = timeZoneID
        self.schedules = schedules
        self.oneOffs = oneOffs
        self.records = records
        self.transitions = transitions
    }

    /// Toma la línea de tiempo que leyó la app (ya asentada) y la deja lista
    /// para guardar.
    public init(timeline: FastingTimeline, now: Date, reason: PublishReason) {
        self.init(
            publishedAt: now,
            reason: reason.rawValue,
            timeZoneID: timeline.calendar.timeZone.identifier,
            schedules: timeline.schedules.map(Schedule.init),
            oneOffs: timeline.oneOffs.map(OneOff.init),
            records: timeline.records.map(Record.init).sorted { ($0.plannedStart, $0.slotKey) < ($1.plannedStart, $1.slotKey) },
            transitions: timeline.transitions(after: now, limit: Self.transitionLimit).map(Transition.init)
        )
    }

    /// La línea de tiempo para calcular la fase en `timeZone`, la zona actual
    /// de quien lee.
    public func timeline(in timeZone: TimeZone) -> FastingTimeline {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return FastingTimeline(
            schedules: schedules.map(\.spec),
            oneOffs: oneOffs.map(\.spec),
            records: records.map(\.spec),
            calendar: calendar
        )
    }

    /// ¿Dice lo mismo que `other`, sin contar cuándo ni por qué se publicó?
    /// Si no cambió nada, no hace falta recargar los widgets: fuera de primer
    /// plano cada recarga gasta de su presupuesto diario [Docs Apple: WidgetKit,
    /// "Keeping a widget up to date"].
    public func hasSameContent(as other: SurfaceSnapshot) -> Bool {
        var mine = self
        mine.publishedAt = other.publishedAt
        mine.reason = other.reason
        return mine == other
    }
}

// MARK: - Motivos

/// Por qué se publica (PLAN §7.1).
public enum PublishReason: String, Sendable, CaseIterable {
    /// La app abrió.
    case launch
    /// La app volvió a primer plano.
    case foreground
    /// Un comando cambió la base (vista, onboarding, historial).
    case command
    /// Hoy vio cambiar la fase con la app abierta y asentó.
    case phaseChange
    /// Una acción de un aviso ("Empecé más tarde", "Terminar ahora").
    case notificationAction
    /// iOS despertó la app con el refresco en segundo plano (S4, D-061).
    case backgroundRefresh
    /// Un App Intent: Atajos, Siri, la Live Activity o un control (#25, D-077).
    case intent
}

// MARK: - Piezas

extension SurfaceSnapshot {
    /// Un horario (`ScheduleSpec`).
    public struct Schedule: Codable, Hashable, Sendable {
        public var id: UUID
        public var startMinuteOfDay: Int
        public var fastingMinutes: Int
        /// Máscara de 7 bits, bit 0 = domingo (`Weekdays.rawValue`).
        public var weekdays: Int
        public var isActive: Bool
        public var createdAt: Date

        public init(_ spec: ScheduleSpec) {
            id = spec.id
            startMinuteOfDay = spec.startMinuteOfDay
            fastingMinutes = spec.fastingMinutes
            weekdays = spec.weekdays.rawValue
            isActive = spec.isActive
            createdAt = spec.createdAt
        }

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

    /// Un ayuno de una sola vez (`OneOffSpec`).
    public struct OneOff: Codable, Hashable, Sendable {
        public var id: UUID
        public var start: Date
        public var durationMinutes: Int

        public init(_ spec: OneOffSpec) {
            id = spec.id
            start = spec.start
            durationMinutes = spec.durationMinutes
        }

        public var spec: OneOffSpec {
            OneOffSpec(id: id, start: start, durationMinutes: durationMinutes)
        }
    }

    /// De dónde viene un ayuno asentado (`FastOrigin`).
    public struct Origin: Codable, Hashable, Sendable {
        public enum Kind: String, Codable, Hashable, Sendable {
            case schedule
            case oneOff
        }

        public var kind: Kind
        public var id: UUID

        public init(_ origin: FastOrigin) {
            switch origin {
            case .schedule(let id): self.kind = .schedule; self.id = id
            case .oneOff(let id): self.kind = .oneOff; self.id = id
            }
        }

        public var origin: FastOrigin {
            switch kind {
            case .schedule: .schedule(id)
            case .oneOff: .oneOff(id)
            }
        }
    }

    /// Un ayuno asentado (`RecordSpec`): ajustado, en curso o terminado.
    public struct Record: Codable, Hashable, Sendable {
        public var slotKey: String
        public var origin: Origin
        public var plannedStart: Date
        public var plannedEnd: Date
        public var actualStart: Date?
        public var actualEnd: Date?
        public var status: FastRecordStatus
        public var continuesPastPlan: Bool
        public var timeZoneID: String

        public init(_ spec: RecordSpec) {
            slotKey = spec.slotKey
            origin = Origin(spec.origin)
            plannedStart = spec.plannedStart
            plannedEnd = spec.plannedEnd
            actualStart = spec.actualStart
            actualEnd = spec.actualEnd
            status = spec.status
            continuesPastPlan = spec.continuesPastPlan
            timeZoneID = spec.timeZoneID
        }

        public var spec: RecordSpec {
            RecordSpec(
                slotKey: slotKey,
                origin: origin.origin,
                plannedStart: plannedStart,
                plannedEnd: plannedEnd,
                actualStart: actualStart,
                actualEnd: actualEnd,
                status: status,
                continuesPastPlan: continuesPastPlan,
                timeZoneID: timeZoneID
            )
        }
    }

    /// Un cambio de fase próximo (`FastTransition`), para las entradas de
    /// los widgets y las complicaciones.
    public struct Transition: Codable, Hashable, Sendable {
        public enum Kind: String, Codable, Hashable, Sendable {
            /// Empieza el ayuno.
            case fastStarts
            /// Termina el ayuno y abre la ventana.
            case fastEnds
        }

        public var date: Date
        public var kind: Kind
        public var slotKey: String

        public init(date: Date, kind: Kind, slotKey: String) {
            self.date = date
            self.kind = kind
            self.slotKey = slotKey
        }

        public init(_ transition: FastTransition) {
            date = transition.date
            kind = switch transition.kind {
            case .fastStarts: .fastStarts
            case .fastEnds: .fastEnds
            }
            slotKey = transition.occurrence.slotKey
        }
    }
}

// MARK: - Leer y escribir

extension SurfaceSnapshot {
    public enum ReadError: Error, Equatable {
        /// No es un snapshot (archivo dañado o a medias).
        case unreadable
        /// Lo escribió una app más nueva; esta no sabe leerlo.
        case newerVersion(Int)
    }

    /// Solo la versión, para decidir cómo leer el resto.
    private struct Envelope: Decodable {
        var version: Int
    }

    public func encoded() throws -> Data {
        try Self.encoder.encode(self)
    }

    /// Lee cualquier versión conocida y la convierte a la actual.
    public static func decode(_ data: Data) throws(ReadError) -> SurfaceSnapshot {
        guard let envelope = try? decoder.decode(Envelope.self, from: data) else { throw .unreadable }
        guard envelope.version <= currentVersion else { throw .newerVersion(envelope.version) }
        switch envelope.version {
        // La V2 agregará aquí `case 1:` con la conversión de la V1.
        case currentVersion:
            guard let snapshot = try? decoder.decode(SurfaceSnapshot.self, from: data) else { throw .unreadable }
            return snapshot
        default:
            throw .unreadable
        }
    }

    /// Fechas como número (segundos desde 2001): ida y vuelta exactas, sin
    /// perder las fracciones de segundo como ISO 8601. Llaves en orden para
    /// que el mismo snapshot dé siempre los mismos bytes.
    private static var encoder: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }

    private static var decoder: JSONDecoder { JSONDecoder() }
}
