import OrbitaCore
import Testing

@Suite("Cifra sobre la barra")
struct BarValueTests {
    @Test("Si la meta la cruza, sube hasta la línea")
    func crossed() {
        #expect(BarValue.lift(bar: 110, line: 128, value: 20) == 18)
    }

    @Test("Si no la cruza, se queda pegada a su barra", arguments: [
        (128.0, 128.0), // cumplido justo
        (140.0, 128.0), // horas extra
        (108.0, 128.0), // la cifra toca la línea por abajo
        (60.0, 128.0),
    ])
    func clear(bar: Double, line: Double) {
        #expect(BarValue.lift(bar: bar, line: line, value: 20) == 0)
    }

    @Test("Sin meta no hay nada que esquivar")
    func noGoal() {
        #expect(BarValue.lift(bar: 110, line: nil, value: 20) == 0)
    }
}
