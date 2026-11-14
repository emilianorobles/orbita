import Foundation
import OrbitaCore
import SwiftData

/// Primera versión del esquema (PLAN §2.2, D-022).
///
/// Cada cambio futuro es una versión nueva (`OrbitaSchemaV2`) con su etapa en
/// `OrbitaMigrationPlan` y su test; esta no se vuelve a tocar cuando ya haya
/// datos reales. Por eso V1 trae desde ya todas las entidades, aunque agua,
/// comida y cuerpo lleguen hasta M4 y M6.
///
/// Reglas de guardado (D-065):
/// - Los días (`LocalDay`) se guardan como entero `20261109` (`...Key`).
/// - Los estados y tipos se guardan como texto (`...Raw`) y el modelo los
///   ofrece ya convertidos. Los filtros de SwiftData trabajan bien con
///   números y textos, no con structs ni enums propios.
/// - Las llaves únicas usan `#Unique` [Docs Apple, iOS 18].
public enum OrbitaSchemaV1: VersionedSchema {
    public static var versionIdentifier: Schema.Version { Schema.Version(1, 0, 0) }

    public static var models: [any PersistentModel.Type] {
        [
            FastingSchedule.self,
            OneOffFastPlan.self,
            FastRecord.self,
            DrinkLog.self,
            MealLog.self,
            BodyMeasurement.self,
            MeasurementSession.self,
            WorkoutRecord.self,
            DailyHealthSummary.self,
            GoalSet.self,
            XPEvent.self,
            StreakFreeze.self,
            AchievementUnlock.self,
            HealthSyncState.self,
            ProcessedCommand.self,
            StoreMarker.self,
        ]
    }

    // MARK: - Ayuno

    /// Un horario fijo en hora flotante (D-004, D-024).
    @Model
    public final class FastingSchedule {
        #Unique<FastingSchedule>([\.id])

        public var id: UUID
        public var name: String
        /// Minuto del día en que empieza: 20:00 es 1200 (0 a 1439).
        public var startMinuteOfDay: Int
        /// 60 a 1435 minutos (límite técnico, no de salud: D-012).
        public var fastingMinutes: Int
        /// Máscara de 7 bits; el bit 0 es domingo (`Weekdays`).
        public var weekdays: Int
        public var isActive: Bool
        public var createdAt: Date

        public init(
            id: UUID = UUID(),
            name: String,
            startMinuteOfDay: Int,
            fastingMinutes: Int,
            weekdays: Weekdays = .everyDay,
            isActive: Bool = true,
            createdAt: Date
        ) {
            self.id = id
            self.name = name
            self.startMinuteOfDay = startMinuteOfDay
            self.fastingMinutes = fastingMinutes
            self.weekdays = weekdays.rawValue
            self.isActive = isActive
            self.createdAt = createdAt
        }
    }

    /// Ayuno de una sola vez, en instantes absolutos (D-018).
    @Model
    public final class OneOffFastPlan {
        #Unique<OneOffFastPlan>([\.id])

        public var id: UUID
        public var start: Date
        public var durationMinutes: Int
        public var note: String?

        public init(id: UUID = UUID(), start: Date, durationMinutes: Int, note: String? = nil) {
            self.id = id
            self.start = start
            self.durationMinutes = durationMinutes
            self.note = note
        }
    }

    /// Una ocurrencia asentada: ajustada, en curso (fijada) o terminada (D-023, D-059).
    @Model
    public final class FastRecord {
        #Unique<FastRecord>([\.id], [\.slotKey])

        public var id: UUID
        /// `sched-<id>-2026-11-09` u `oneoff-<id>` (`SlotKey`).
        public var slotKey: String
        /// `schedule` u `oneOff` (`FastOriginKind`).
        public var originKindRaw: String
        public var originID: UUID
        public var plannedStart: Date
        public var plannedEnd: Date
        public var actualStart: Date?
        public var actualEnd: Date?
        /// `FastRecordStatus.rawValue`.
        public var statusRaw: String
        /// "Sigo ayunando" (D-041, D-060).
        public var continuesPastPlan: Bool
        /// Día en que termina, en su zona (D-006). `nil` si sigue abierto o es "Hoy no ayuno".
        public var creditDayKey: Int?
        public var timeZoneID: String
        public var note: String?
        public var updatedAt: Date

        public init(
            id: UUID = UUID(),
            slotKey: String,
            originKind: FastOriginKind,
            originID: UUID,
            plannedStart: Date,
            plannedEnd: Date,
            status: FastRecordStatus,
            timeZoneID: String,
            updatedAt: Date
        ) {
            self.id = id
            self.slotKey = slotKey
            self.originKindRaw = originKind.rawValue
            self.originID = originID
            self.plannedStart = plannedStart
            self.plannedEnd = plannedEnd
            self.statusRaw = status.rawValue
            self.continuesPastPlan = false
            self.timeZoneID = timeZoneID
            self.updatedAt = updatedAt
        }

        public var status: FastRecordStatus {
            get { FastRecordStatus(rawValue: statusRaw) ?? .completed }
            set { statusRaw = newValue.rawValue }
        }

        public var creditDay: LocalDay? {
            get { creditDayKey.flatMap(LocalDay.init(key:)) }
            set { creditDayKey = newValue?.key }
        }
    }

    // MARK: - Agua y comida

    @Model
    public final class DrinkLog {
        #Unique<DrinkLog>([\.id], [\.healthKitUUID])

        public var id: UUID
        public var date: Date
        /// `DrinkKind.rawValue`: solo el agua llena el pilar de agua.
        public var kindRaw: String
        public var milliliters: Double
        public var kcal: Double?
        /// `DataSource.rawValue`.
        public var sourceRaw: String
        /// App de Salud que lo escribió, si no fue Órbita.
        public var sourceBundle: String?
        public var healthKitUUID: UUID?
        public var energySampleUUID: UUID?
        public var creditDayKey: Int

        public init(
            id: UUID = UUID(),
            date: Date,
            kind: DrinkKind,
            milliliters: Double,
            kcal: Double? = nil,
            source: DataSource = .app,
            sourceBundle: String? = nil,
            healthKitUUID: UUID? = nil,
            creditDay: LocalDay
        ) {
            self.id = id
            self.date = date
            self.kindRaw = kind.rawValue
            self.milliliters = milliliters
            self.kcal = kcal
            self.sourceRaw = source.rawValue
            self.sourceBundle = sourceBundle
            self.healthKitUUID = healthKitUUID
            self.creditDayKey = creditDay.key
        }
    }

    @Model
    public final class MealLog {
        #Unique<MealLog>([\.id], [\.healthKitEnergyUUID])

        public var id: UUID
        public var date: Date
        public var name: String
        public var kcal: Double
        public var protein: Double?
        public var carbs: Double?
        public var fat: Double?
        public var fiber: Double?
        public var sugar: Double?
        /// `MealMethod.rawValue`.
        public var methodRaw: String
        /// Ruta relativa al contenedor, nunca absoluta.
        public var photoPath: String?
        public var aiModel: String?
        public var confidence: String?
        public var ingredients: [Ingredient]
        public var userEdited: Bool
        public var healthKitEnergyUUID: UUID?
        public var creditDayKey: Int

        public init(
            id: UUID = UUID(),
            date: Date,
            name: String,
            kcal: Double,
            method: MealMethod,
            ingredients: [Ingredient] = [],
            creditDay: LocalDay
        ) {
            self.id = id
            self.date = date
            self.name = name
            self.kcal = kcal
            self.methodRaw = method.rawValue
            self.ingredients = ingredients
            self.userEdited = false
            self.creditDayKey = creditDay.key
        }
    }

    // MARK: - Cuerpo

    @Model
    public final class BodyMeasurement {
        #Unique<BodyMeasurement>([\.id], [\.healthKitUUID])

        public var id: UUID
        public var date: Date
        /// `weight`, `bodyFat`, `waist`, `hip`, `chest`, `neck`, `height`;
        /// texto libre para agregar tipos sin migración.
        public var kind: String
        /// En unidad canónica: kg, fracción de 0 a 1 o cm.
        public var value: Double
        public var sourceRaw: String
        public var sourceBundle: String?
        public var healthKitUUID: UUID?
        public var sessionID: UUID?

        public init(
            id: UUID = UUID(),
            date: Date,
            kind: String,
            value: Double,
            source: DataSource = .app,
            healthKitUUID: UUID? = nil,
            sessionID: UUID? = nil
        ) {
            self.id = id
            self.date = date
            self.kind = kind
            self.value = value
            self.sourceRaw = source.rawValue
            self.healthKitUUID = healthKitUUID
            self.sessionID = sessionID
        }
    }

    @Model
    public final class MeasurementSession {
        #Unique<MeasurementSession>([\.id])

        public var id: UUID
        public var date: Date
        public var photoPaths: [String]
        public var note: String?

        public init(id: UUID = UUID(), date: Date, photoPaths: [String] = [], note: String? = nil) {
            self.id = id
            self.date = date
            self.photoPaths = photoPaths
            self.note = note
        }
    }

    // MARK: - Salud

    /// Espejo local de un `HKWorkout` (D-037, D-063).
    @Model
    public final class WorkoutRecord {
        #Unique<WorkoutRecord>([\.id])

        /// El UUID del `HKWorkout`.
        public var id: UUID
        public var start: Date
        public var end: Date
        public var activityType: Int
        public var kcal: Double?
        /// Solo los de Fitness+ lo traen (D-063).
        public var fitnessPlusCatalogID: String?
        /// Solo como dato: el del watch cambia con cada aparato (D-063).
        public var sourceBundle: String
        /// `WorkoutOrigin.rawValue`.
        public var originRaw: String

        public init(
            id: UUID,
            start: Date,
            end: Date,
            activityType: Int,
            kcal: Double? = nil,
            fitnessPlusCatalogID: String? = nil,
            sourceBundle: String,
            origin: WorkoutOrigin = .health
        ) {
            self.id = id
            self.start = start
            self.end = end
            self.activityType = activityType
            self.kcal = kcal
            self.fitnessPlusCatalogID = fitnessPlusCatalogID
            self.sourceBundle = sourceBundle
            self.originRaw = origin.rawValue
        }
    }

    /// Caché de acumulados de Salud por día (D-037).
    @Model
    public final class DailyHealthSummary {
        #Unique<DailyHealthSummary>([\.dayKey])

        public var dayKey: Int
        public var exerciseMinutes: Double
        public var activeKcal: Double
        public var basalKcal: Double
        public var updatedAt: Date

        public init(day: LocalDay, exerciseMinutes: Double = 0, activeKcal: Double = 0, basalKcal: Double = 0, updatedAt: Date) {
            self.dayKey = day.key
            self.exerciseMinutes = exerciseMinutes
            self.activeKcal = activeKcal
            self.basalKcal = basalKcal
            self.updatedAt = updatedAt
        }
    }

    /// Una ancla por tipo de Salud (D-030).
    @Model
    public final class HealthSyncState {
        #Unique<HealthSyncState>([\.typeKey])

        public var typeKey: String
        public var anchor: Data
        public var lastSync: Date

        public init(typeKey: String, anchor: Data, lastSync: Date) {
            self.typeKey = typeKey
            self.anchor = anchor
            self.lastSync = lastSync
        }
    }

    // MARK: - Metas y gamificación

    /// Metas vigentes desde un día (D-033). Una por día: guardar dos veces
    /// el mismo día reemplaza.
    @Model
    public final class GoalSet {
        #Unique<GoalSet>([\.id], [\.effectiveFromKey])

        public var id: UUID
        public var effectiveFromKey: Int
        public var targetWeightKg: Double?
        public var targetDateKey: Int?
        public var kcalMin: Double?
        public var kcalMax: Double?
        public var waterMl: Double?
        public var exerciseMinutes: Int?
        public var proteinG: Double?
        public var measurementTargets: [String: Double]

        public init(id: UUID = UUID(), effectiveFrom: LocalDay) {
            self.id = id
            self.effectiveFromKey = effectiveFrom.key
            self.measurementTargets = [:]
        }
    }

    /// Libro de XP reconciliable (D-034): `amount` siempre mayor que 0.
    @Model
    public final class XPEvent {
        #Unique<XPEvent>([\.id], [\.uniqueKey])

        public var id: UUID
        public var uniqueKey: String
        public var dayKey: Int
        public var kind: String
        public var amount: Int
        public var sourceID: String

        public init(id: UUID = UUID(), uniqueKey: String, day: LocalDay, kind: String, amount: Int, sourceID: String) {
            self.id = id
            self.uniqueKey = uniqueKey
            self.dayKey = day.key
            self.kind = kind
            self.amount = amount
            self.sourceID = sourceID
        }
    }

    /// Comodín de racha (D-040).
    @Model
    public final class StreakFreeze {
        #Unique<StreakFreeze>([\.id])

        public var id: UUID
        public var earnedOnKey: Int
        public var usedOnKey: Int?

        public init(id: UUID = UUID(), earnedOn: LocalDay) {
            self.id = id
            self.earnedOnKey = earnedOn.key
        }
    }

    /// El catálogo de logros vive en código; aquí solo cuándo se ganó.
    @Model
    public final class AchievementUnlock {
        #Unique<AchievementUnlock>([\.key])

        public var key: String
        public var unlockedAt: Date

        public init(key: String, unlockedAt: Date) {
            self.key = key
            self.unlockedAt = unlockedAt
        }
    }

    // MARK: - Infraestructura

    /// Un comando del watch o de un intent ya aplicado; evita aplicarlo dos veces.
    @Model
    public final class ProcessedCommand {
        #Unique<ProcessedCommand>([\.id])

        public var id: UUID
        public var receivedAt: Date

        public init(id: UUID, receivedAt: Date) {
            self.id = id
            self.receivedAt = receivedAt
        }
    }

    /// Datos sueltos de la propia base, como la última zona horaria vista y
    /// la última vez que se asentó (D-059, D-065). Viven aquí y no en
    /// `UserDefaults` para guardarse en la misma transacción que los ayunos.
    @Model
    public final class StoreMarker {
        #Unique<StoreMarker>([\.key])

        public var key: String
        public var text: String?
        public var date: Date?

        public init(key: String, text: String? = nil, date: Date? = nil) {
            self.key = key
            self.text = text
            self.date = date
        }
    }
}

// MARK: - Valores guardados como texto

/// De dónde viene un ayuno asentado.
public enum FastOriginKind: String, Codable, Sendable {
    case schedule
    case oneOff
}

public enum DrinkKind: String, Codable, Sendable, CaseIterable {
    case water, coffee, soda, juice, beer
}

/// Quién escribió un dato: Órbita o Salud (otra app).
public enum DataSource: String, Codable, Sendable {
    case app
    case health
}

public enum MealMethod: String, Codable, Sendable {
    case `repeat`, text, voice, photo, manual
}

public enum WorkoutOrigin: String, Codable, Sendable {
    case health
    case gym
}

/// Un ingrediente de una comida, con su emoji (D-035).
public struct Ingredient: Codable, Hashable, Sendable {
    public var name: String
    public var emoji: String

    public init(name: String, emoji: String) {
        self.name = name
        self.emoji = emoji
    }
}
