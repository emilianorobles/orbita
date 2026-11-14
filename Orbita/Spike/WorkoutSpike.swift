#if DEBUG
import Foundation
import HealthKit

/// Spike S6 (#10): ¿qué trae de verdad un entrenamiento de Fitness+ en Salud,
/// comparado con uno manual de la app Fitness?
///
/// Lee los entrenamientos desde el 1 de mayo de 2026 y convierte cada uno en
/// texto: tipo, fechas, app y aparato de origen, calorías y todos sus
/// metadatos. El plan supone que solo los de Fitness+ traen
/// `HKMetadataKeyAppleFitnessPlusCatalogIdentifier` [Docs Apple, iOS 18.2].
/// Herramienta de desarrollo: solo existe en Debug.
enum WorkoutSpike {
    nonisolated static let workouts = HKObjectType.workoutType()
    nonisolated static let activeEnergy = HKQuantityType(.activeEnergyBurned)
    nonisolated static var readTypes: Set<HKObjectType> { [workouts, activeEnergy] }

    /// Antes del primer Fitness+ que importa (6 de mayo de 2026).
    nonisolated static let since = DateComponents(
        calendar: Calendar(identifier: .gregorian), year: 2026, month: 5, day: 1
    ).date ?? .distantPast

    /// Pide leer entrenamientos y calorías activas. Las calorías hacen falta
    /// para que `statistics(for:)` del entrenamiento traiga algo [Por verificar].
    static func requestAuthorization() async -> String {
        do {
            try await HealthSpike.store.requestAuthorization(toShare: [], read: readTypes)
            return "permiso pedido"
        } catch {
            return "permiso: \(error)"
        }
    }

    static func requestStatus() async -> String {
        switch try? await HealthSpike.store.statusForAuthorizationRequest(toShare: [], read: readTypes) {
        case .shouldRequest: "falta pedirlo"
        case .unnecessary: "ya se pidió"
        case .unknown, nil: "desconocido"
        @unknown default: "desconocido"
        }
    }

    /// Nuevo en iOS 27: en la hoja de permisos la persona puede compartir solo
    /// una parte de su historial. Este método dice desde cuándo, por tipo; si un
    /// tipo no aparece, la app tiene acceso completo o ninguno, y no se puede
    /// saber cuál de los dos [Docs Apple: `earliestAuthorizedSampleDate(for:)`].
    static func historyLimits() async -> [String] {
        let store = HealthSpike.store
        var lines = ["Límite del sistema: \(day(store.earliestPermittedSampleDate()))"]
        do {
            let limits = try await store.earliestAuthorizedSampleDate(for: readTypes)
            for (type, name) in [(workouts as HKObjectType, "Entrenamientos"), (activeEnergy, "Calorías activas")] {
                lines.append("\(name): \(limits[type].map { "desde \(day($0))" } ?? "completo o sin acceso")")
            }
        } catch {
            lines.append("No se pudo consultar: \(error)")
        }
        return lines
    }

    // MARK: - Lectura

    @concurrent
    nonisolated static func read() async throws -> [WorkoutRow] {
        let descriptor = HKSampleQueryDescriptor(
            predicates: [.workout(HKQuery.predicateForSamples(withStart: since, end: nil))],
            sortDescriptors: [SortDescriptor(\.startDate, order: .reverse)]
        )
        return try await descriptor.result(for: HealthSpike.store).map(row)
    }

    nonisolated private static func row(_ workout: HKWorkout) -> WorkoutRow {
        let source = workout.sourceRevision
        let catalogID = workout.metadata?[HKMetadataKeyAppleFitnessPlusCatalogIdentifier] as? String
        let minutes = Int((workout.duration / 60).rounded())
        let kcal = workout.statistics(for: activeEnergy)?.sumQuantity()?.doubleValue(for: .kilocalorie())

        var lines = [
            "\(day(workout.startDate)) → \(time(workout.endDate)) · \(minutes) min",
            "App: \(source.source.name) (\(source.source.bundleIdentifier)) · versión \(source.version ?? "?")",
            "Aparato que guardó: \(source.productType ?? "?") · sistema \(osVersion(source.operatingSystemVersion))",
            "Aparato que midió: \(device(workout.device))",
            "Calorías activas: \(kcal.map { "\(Int($0.rounded())) kcal" } ?? "sin dato")",
        ]
        if !workout.workoutActivities.isEmpty {
            let parts = workout.workoutActivities.map {
                "\(activityName($0.workoutConfiguration.activityType)) \(Int(($0.duration / 60).rounded())) min"
            }
            lines.append("Actividades: \(parts.joined(separator: ", "))")
        }
        let metadata = (workout.metadata ?? [:]).sorted { $0.key < $1.key }
        lines.append(metadata.isEmpty ? "Metadatos: ninguno" : "Metadatos (\(metadata.count)):")
        lines += metadata.map { "  \($0.key) = \(describe($0.value))" }

        return WorkoutRow(
            id: workout.uuid,
            start: workout.startDate,
            end: workout.endDate,
            title: activityName(workout.workoutActivityType),
            bundle: source.source.bundleIdentifier,
            fitnessPlusID: catalogID,
            lines: lines
        )
    }

    // MARK: - Formato

    nonisolated private static func describe(_ value: Any) -> String {
        switch value {
        case let date as Date: "\(day(date)) (fecha)"
        case let quantity as HKQuantity: "\(quantity) (cantidad)"
        case let number as NSNumber: "\(number) (número)"
        case let text as String: "\"\(text)\""
        default: "\(value) (\(type(of: value)))"
        }
    }

    nonisolated private static func device(_ device: HKDevice?) -> String {
        guard let device else { return "sin dato" }
        let parts = [device.name, device.model, device.hardwareVersion, device.softwareVersion].compactMap { $0 }
        return parts.isEmpty ? "sin dato" : parts.joined(separator: " · ")
    }

    nonisolated private static func osVersion(_ version: OperatingSystemVersion) -> String {
        "\(version.majorVersion).\(version.minorVersion).\(version.patchVersion)"
    }

    nonisolated static func day(_ date: Date) -> String {
        date.formatted(.dateTime.year().day().month(.abbreviated).hour(.twoDigits(amPM: .omitted)).minute(.twoDigits))
    }

    nonisolated private static func time(_ date: Date) -> String {
        date.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits))
    }

    /// Solo los tipos más comunes; el resto sale con su número.
    nonisolated static func activityName(_ type: HKWorkoutActivityType) -> String {
        let name: String? = switch type {
        case .traditionalStrengthTraining: "Fuerza tradicional"
        case .functionalStrengthTraining: "Fuerza funcional"
        case .highIntensityIntervalTraining: "HIIT"
        case .coreTraining: "Core"
        case .yoga: "Yoga"
        case .pilates: "Pilates"
        case .dance: "Baile"
        case .cycling: "Ciclismo"
        case .running: "Correr"
        case .walking: "Caminar"
        case .rowing: "Remo"
        case .mixedCardio: "Cardio mixto"
        case .kickboxing: "Kickboxing"
        case .mindAndBody: "Mente y cuerpo"
        case .cooldown: "Enfriamiento"
        case .other: "Otro"
        default: nil
        }
        return "\(name ?? "Tipo") (\(type.rawValue))"
    }
}

/// Un entrenamiento ya convertido en texto, para cruzarlo con seguridad del
/// hilo de Salud a la vista.
nonisolated struct WorkoutRow: Sendable, Identifiable {
    let id: UUID
    let start: Date
    let end: Date
    let title: String
    let bundle: String
    let fitnessPlusID: String?
    let lines: [String]

    var isFitnessPlus: Bool { fitnessPlusID != nil }
}

extension [WorkoutRow] {
    /// Pares que se enciman en el tiempo y vienen de apps distintas: posibles
    /// duplicados del mismo entrenamiento (iPhone y watch, por ejemplo).
    nonisolated var overlappingPairs: [(WorkoutRow, WorkoutRow)] {
        let sorted = sorted { $0.start < $1.start }
        return zip(sorted, sorted.dropFirst()).filter { first, second in
            second.start < first.end && first.bundle != second.bundle
        }
    }

    /// Cuántos entrenamientos hay de cada app.
    nonisolated var countBySource: [(bundle: String, count: Int)] {
        Dictionary(grouping: self, by: \.bundle)
            .map { (bundle: $0.key, count: $0.value.count) }
            .sorted { $0.count > $1.count }
    }
}
#endif
