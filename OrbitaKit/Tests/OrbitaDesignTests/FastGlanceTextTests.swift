import Foundation
import OrbitaCore
import Testing
@testable import OrbitaDesign

/// Los textos y símbolos que comparten los widgets y el control del Centro
/// de Control (#26, D-078). La hora sale en el formato de la Mac, así que se
/// compara contra `GlanceFormat` y no contra un texto fijo.
@Suite("Widgets y control · textos de cada estado")
struct FastGlanceTextTests {
    let now = Date(timeIntervalSinceReferenceDate: 815_000_000)

    func glance(_ kind: FastGlance.Kind, target: Date? = nil) -> FastGlance {
        FastGlance(kind: kind, target: target, plannedDuration: 16 * 3600)
    }

    @Test("Cada estado tiene su propio título y símbolo")
    func titlesAndSymbols() {
        let kinds: [FastGlance.Kind] = [.fasting, .extraHours, .goalReached, .window, .firstFast, .restDay, .noSchedule, .needsApp]
        let glances = kinds.map { glance($0) }
        #expect(Set(glances.map(\.title)).count == kinds.count)
        #expect(glances.allSatisfy { !$0.symbolName.isEmpty })
        #expect(glance(.fasting).symbolName == "moon.fill")
        #expect(glance(.window).symbolName == "sun.max.fill")
    }

    @Test("El detalle dice la hora fija del siguiente cambio, no una cuenta")
    func detailUsesFixedTime() throws {
        let change = now.addingTimeInterval(2 * 3600)
        let when = GlanceFormat.when(change, now: now)
        for kind in [FastGlance.Kind.fasting, .window, .goalReached, .firstFast, .restDay] {
            let detail = try #require(glance(kind, target: change).detail(now: now))
            #expect(detail.contains(when), "\(kind): \(detail)")
        }
    }

    @Test("Sin hora: horas extra, sin horario y sin datos igual tienen detalle; los demás no")
    func detailWithoutTarget() {
        #expect(glance(.extraHours).detail(now: now) != nil)
        #expect(glance(.noSchedule).detail(now: now) != nil)
        #expect(glance(.needsApp).detail(now: now) != nil)
        #expect(glance(.fasting).detail(now: now) == nil)
    }

    @Test("Títulos y detalles están traducidos al inglés")
    func englishTranslations() throws {
        let path = try #require(Bundle.module.path(forResource: "en", ofType: "lproj"))
        let english = try #require(Bundle(path: path))
        let keys = ["Ayunando", "Horas extra", "Ayuno cumplido", "Ventana abierta", "Tu primer ayuno", "Hoy no ayunas",
                    "Sin horario activo", "Ventana %@", "Ayuno %@", "Empieza %@", "Siguiente ayuno %@",
                    "Activa un horario en Órbita", "Abre Órbita para empezar"]
        for key in keys {
            let value = english.localizedString(forKey: key, value: "∅", table: nil)
            #expect(value != "∅" && value != key, "\(key) sin traducir")
        }
    }
}
