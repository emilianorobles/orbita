import Foundation
@testable import OrbitaDesign
import Testing

@Suite("Duración en partes")
struct DurationPartsTests {
    /// Las cifras y las unidades, en orden.
    private func parts(_ minutes: Int, _ locale: String) -> (values: [String], units: [String]) {
        let text = DialFormat.durationParts(minutes: minutes, locale: Locale(identifier: locale))
        func pick(_ component: AttributeScopes.FoundationAttributes.MeasurementAttribute.Component) -> [String] {
            text.runs.filter { $0.measurement == component }.map { String(text[$0.range].characters) }
        }
        return (pick(.value), pick(.unit))
    }

    @Test("Sin la y del español, y en inglés con sus unidades")
    func spanishAndEnglish() {
        #expect(String(DialFormat.durationParts(minutes: 1060, locale: Locale(identifier: "es_MX")).characters)
            .replacingOccurrences(of: "\u{a0}", with: " ") == "17 h\u{2002}40 min")
        #expect(parts(1060, "es_MX") == (["17", "40"], ["h", "min"]))
        #expect(parts(1060, "en_US") == (["17", "40"], ["hr", "min"]))
    }

    @Test("Lo que vale cero no se escribe")
    func zeros() {
        #expect(parts(960, "es_MX") == (["16"], ["h"]))
        #expect(parts(40, "es_MX") == (["40"], ["min"]))
        #expect(parts(0, "es_MX") == (["0"], ["min"]))
    }
}
