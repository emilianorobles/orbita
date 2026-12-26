import Foundation
import SwiftUI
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

    @Test("La lectura del centro mide lo mismo con o sin minutos")
    func readoutKeepsWidth() {
        let widths = [960, 965, 990, 1435].map { DialFormat.readout(minutes: $0).count }
        #expect(Set(widths).count == 1, "\(widths)")
        #expect(DialFormat.readout(minutes: 960).contains("00"))
    }

    @Test("El tramo del aro cruza medianoche y termina donde debe")
    func arcAcrossMidnight() {
        // De la 01:00 del día siguiente (1500) a las 06:00 (1800), con radio 100.
        let rect = CGRect(x: 0, y: 0, width: 300, height: 300)
        let path = DialArc(fromMinute: 1500, toMinute: 1800, radius: 100).path(in: rect)
        let end = path.currentPoint ?? .zero
        #expect(abs(end.x - 250) < 0.001 && abs(end.y - 150) < 0.001)
        // Sin vuelta completa: todo el tramo queda en la mitad derecha.
        #expect(path.boundingRect.minX >= 150 - 0.001)
    }

    @Test("Medidas del dial: el blanco de la luna y el sol supera los 44 pt de la HIG")
    func touchTarget() {
        #expect(DialMetrics.knobReach * 2 >= Double(OrbitaSpace.minControl))
    }
}

@Suite("Línea de la ventana en el dial")
struct WindowInsetTests {
    /// Las tres medidas de arco: Hoy, widgets y Live Activity.
    @Test("Toca las puntas redondas del ayuno sin encimarse", arguments: [(150.0, 22.0), (55.0, 14.0), (21.0, 6.0)])
    func touchesTheCaps(radius: Double, thickness: Double) {
        let inset = DialMetrics.windowInset(windowMinutes: 480, radius: radius, thickness: thickness)
        let points = inset / 1440 * 2 * .pi * radius
        // La esquina de la línea cae justo en el borde de la punta.
        let halfLine = thickness * DialMetrics.windowLineRatio / 2
        let corner = (points * points + halfLine * halfLine).squareRoot()
        #expect(abs(corner - thickness / 2) < 0.001)
        #expect(inset < 240)
    }

    @Test("Si las puntas se tocan, no queda línea que dibujar")
    func shortWindow() {
        #expect(DialMetrics.windowInset(windowMinutes: 10, radius: 150, thickness: 22) == 5)
        #expect(DialMetrics.windowInset(windowMinutes: 0, radius: 150, thickness: 22) == 0)
        #expect(DialMetrics.windowInset(windowMinutes: 480, radius: 0, thickness: 22) == 0)
    }
}
