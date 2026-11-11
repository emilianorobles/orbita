import Testing
@testable import OrbitaCore

/// Prueba de humo: confirma que el paquete compila y que Swift Testing corre.
/// Las pruebas reales del núcleo llegan con el motor del ayuno (#12).
@Suite("Humo")
struct SmokeTests {
    @Test("El módulo OrbitaCore carga")
    func coreLoads() {
        #expect(OrbitaCore.moduleName == "OrbitaCore")
    }
}
