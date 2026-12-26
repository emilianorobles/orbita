import Foundation
import OrbitaCore
import SwiftData

/// Modelos SwiftData (`VersionedSchema` V1), el store y los comandos
/// (PLAN §2, D-022, D-065).
public enum OrbitaData {
    public static let moduleName = "OrbitaData"
}

// La versión vigente del esquema. El resto del código usa estos nombres y no
// los de `OrbitaSchemaV1`, así una versión nueva solo cambia estas líneas.
public typealias FastingSchedule = OrbitaSchemaV1.FastingSchedule
public typealias OneOffFastPlan = OrbitaSchemaV1.OneOffFastPlan
public typealias FastRecord = OrbitaSchemaV1.FastRecord
public typealias DrinkLog = OrbitaSchemaV1.DrinkLog
public typealias MealLog = OrbitaSchemaV1.MealLog
public typealias BodyMeasurement = OrbitaSchemaV1.BodyMeasurement
public typealias MeasurementSession = OrbitaSchemaV1.MeasurementSession
public typealias WorkoutRecord = OrbitaSchemaV1.WorkoutRecord
public typealias DailyHealthSummary = OrbitaSchemaV1.DailyHealthSummary
public typealias GoalSet = OrbitaSchemaV1.GoalSet
public typealias XPEvent = OrbitaSchemaV1.XPEvent
public typealias StreakFreeze = OrbitaSchemaV1.StreakFreeze
public typealias AchievementUnlock = OrbitaSchemaV1.AchievementUnlock
public typealias HealthSyncState = OrbitaSchemaV1.HealthSyncState
public typealias ProcessedCommand = OrbitaSchemaV1.ProcessedCommand
public typealias StoreMarker = OrbitaSchemaV1.StoreMarker

/// Cómo pasa la base de una versión a otra (D-022). Hoy solo existe V1; cada
/// versión nueva se agrega a `schemas` con su etapa en `stages` y su test.
public enum OrbitaMigrationPlan: SchemaMigrationPlan {
    public static var schemas: [any VersionedSchema.Type] { [OrbitaSchemaV1.self] }
    public static var stages: [MigrationStage] { [] }
}

/// Abre la base. Siempre con el plan de migración, nunca con la migración
/// automática (D-022).
public enum OrbitaStore {
    /// Nombre del archivo dentro del contenedor.
    public static let name = "Orbita"

    /// La base de verdad, en el contenedor del App Group (D-029), para que
    /// widgets e intents escriban aunque la app no esté abierta. El nombre del
    /// grupo lo pasa la app: OrbitaData no depende de OrbitaSurface.
    public static func shared(groupIdentifier: String) throws -> ModelContainer {
        try container(ModelConfiguration(
            name,
            schema: schema,
            groupContainer: .identifier(groupIdentifier),
            cloudKitDatabase: .none
        ))
    }

    /// Una base que vive solo en memoria: para tests y vistas previas.
    public static func inMemory() throws -> ModelContainer {
        try container(ModelConfiguration(
            name,
            schema: schema,
            isStoredInMemoryOnly: true,
            groupContainer: .none,
            cloudKitDatabase: .none
        ))
    }

    /// Una base en un archivo concreto: para el test de que los datos
    /// sobreviven a cerrar y volver a abrir.
    public static func file(at url: URL) throws -> ModelContainer {
        try container(ModelConfiguration(name, schema: schema, url: url, cloudKitDatabase: .none))
    }

    /// Borra todos los datos sin cerrar la base: queda vacía, abierta y lista,
    /// y los comandos que ya la usan siguen funcionando. Para la pestaña
    /// Pruebas en Debug y, más adelante, "Borrar mis datos" en Ajustes.
    ///
    /// No usa `erase()`: ese borra los archivos y obliga a abrir otra base
    /// sobre el mismo archivo mientras la anterior sigue viva. En el iPhone,
    /// después de eso el onboarding a veces no guardaba el horario hasta
    /// reiniciar la app (en la Mac no se reprodujo).
    public static func deleteAll(in container: ModelContainer) throws {
        let context = ModelContext(container)
        for model in OrbitaSchemaV1.models {
            try delete(model, in: context)
        }
        try context.save()
    }

    private static func delete<Model: PersistentModel>(_ model: Model.Type, in context: ModelContext) throws {
        // [Docs Apple: `delete(model:where:includeSubclasses:)`, iOS 17]
        try context.delete(model: model)
    }

    static let schema = Schema(versionedSchema: OrbitaSchemaV1.self)

    private static func container(_ configuration: ModelConfiguration) throws -> ModelContainer {
        try ModelContainer(for: schema, migrationPlan: OrbitaMigrationPlan.self, configurations: configuration)
    }
}
