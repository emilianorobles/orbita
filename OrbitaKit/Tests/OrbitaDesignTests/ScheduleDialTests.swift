import Foundation
import Testing
@testable import OrbitaDesign

@Suite("Dial del horario")
struct ScheduleDialTests {
    /// El catálogo del paquete se compila con los dos idiomas.
    func localized(_ key: String, in language: String) -> String? {
        guard let path = Bundle.module.path(forResource: language, ofType: "lproj"),
              let bundle = Bundle(path: path) else { return nil }
        return bundle.localizedString(forKey: key, value: nil, table: nil)
    }

    @Test("Los textos de VoiceOver existen en español e inglés")
    func voiceOverStrings() {
        #expect(localized("Inicio del ayuno", in: "en") == "Fast starts")
        #expect(localized("Duración del ayuno", in: "en") == "Fast length")
        #expect(localized("%@, termina a las %@", in: "en") == "%1$@, ends at %2$@")
        #expect(localized("%@, termina a las %@", in: "es") == "%1$@, termina a las %2$@")
    }

    @Test("La hora del reloj no depende de la zona horaria")
    func timeIgnoresTimeZone() {
        // 20:00 se lee igual aunque el aparato esté en otra zona: usa GMT a propósito.
        let text = DialFormat.time(minute: 20 * 60)
        #expect(text.contains("20") || text.contains("8"))
        #expect(DialFormat.time(minute: 20 * 60) == DialFormat.time(minute: 20 * 60 + 1440))
    }

    @Test("Medidas del dial: el blanco de la luna y el sol supera los 44 pt de la HIG")
    func touchTarget() {
        #expect(DialMetrics.knobReach * 2 >= Double(OrbitaSpace.minControl))
    }
}
