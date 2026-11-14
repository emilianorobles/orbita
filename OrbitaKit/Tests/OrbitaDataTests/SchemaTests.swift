import Foundation
import OrbitaCore
@testable import OrbitaData
import SwiftData
import Testing

@Suite("Esquema V1 y store")
struct SchemaTests {
    @Test("V1 trae las 16 entidades y el plan de migración empieza en V1")
    func schema() {
        #expect(OrbitaSchemaV1.models.count == 16)
        #expect(OrbitaSchemaV1.versionIdentifier == Schema.Version(1, 0, 0))
        #expect(OrbitaMigrationPlan.schemas.count == 1)
        #expect(OrbitaMigrationPlan.stages.isEmpty)
    }

    @Test("Abre en memoria y guarda una entidad de cada grupo")
    func opensInMemory() throws {
        let context = ModelContext(try OrbitaStore.inMemory())
        context.insert(FastingSchedule(name: "Diario", startMinuteOfDay: 1200, fastingMinutes: 960, createdAt: .now))
        context.insert(DrinkLog(date: .now, kind: .water, milliliters: 250, creditDay: Fixture.monday))
        context.insert(MealLog(date: .now, name: "Avena", kcal: 300, method: .manual,
                               ingredients: [Ingredient(name: "Avena", emoji: "🥣")], creditDay: Fixture.monday))
        context.insert(GoalSet(effectiveFrom: Fixture.monday))
        try context.save()
        #expect(try context.fetchCount(FetchDescriptor<FastingSchedule>()) == 1)
        let meal = try #require(try context.fetch(FetchDescriptor<MealLog>()).first)
        #expect(meal.ingredients.first?.emoji == "🥣")
    }

    @Test("Una llave repetida reemplaza en lugar de duplicar")
    func uniqueReplaces() throws {
        let context = ModelContext(try OrbitaStore.inMemory())
        context.insert(XPEvent(uniqueKey: "fast-1", day: Fixture.monday, kind: "fast", amount: 10, sourceID: "a"))
        try context.save()
        context.insert(XPEvent(uniqueKey: "fast-1", day: Fixture.monday, kind: "fast", amount: 12, sourceID: "a"))
        try context.save()
        let events = try context.fetch(FetchDescriptor<XPEvent>())
        #expect(events.count == 1)
        #expect(events.first?.amount == 12)
    }

    @Test("Varias filas sin UUID de Salud no chocan entre sí")
    func uniqueIgnoresNil() throws {
        // `#Unique` sobre un campo opcional: los registros hechos en la app
        // no traen `healthKitUUID`. Si `nil` contara como valor repetido, un
        // vaso de agua borraría al anterior.
        let context = ModelContext(try OrbitaStore.inMemory())
        for _ in 0..<3 {
            context.insert(DrinkLog(date: .now, kind: .water, milliliters: 250, creditDay: Fixture.monday))
            try context.save()
        }
        #expect(try context.fetchCount(FetchDescriptor<DrinkLog>()) == 3)

        let uuid = UUID()
        context.insert(DrinkLog(date: .now, kind: .water, milliliters: 250, healthKitUUID: uuid, creditDay: Fixture.monday))
        try context.save()
        context.insert(DrinkLog(date: .now, kind: .water, milliliters: 500, healthKitUUID: uuid, creditDay: Fixture.monday))
        try context.save()
        #expect(try context.fetchCount(FetchDescriptor<DrinkLog>()) == 4)
    }

    @Test("Los datos sobreviven a cerrar y volver a abrir la base")
    func persists() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "orbita-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appending(path: "Orbita.store")
        do {
            let context = ModelContext(try OrbitaStore.file(at: url))
            context.insert(AchievementUnlock(key: "primer-ayuno", unlockedAt: .now))
            try context.save()
        }
        let reopened = ModelContext(try OrbitaStore.file(at: url))
        #expect(try reopened.fetchCount(FetchDescriptor<AchievementUnlock>()) == 1)
    }
}
