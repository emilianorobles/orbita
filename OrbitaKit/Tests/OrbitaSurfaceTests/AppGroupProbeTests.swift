#if DEBUG
import Foundation
import Testing
@testable import OrbitaSurface

/// El lector del spike S2 distingue cada forma de fallar. Usa una carpeta
/// temporal en lugar del App Group, que en la Mac no existe para `swift test`.
@Suite("Spike S2 · archivo del App Group")
struct AppGroupProbeTests {
    private let container: URL

    init() throws {
        container = FileManager.default.temporaryDirectory
            .appending(path: "AppGroupProbeTests-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: container, withIntermediateDirectories: true)
    }

    @Test("Sin contenedor lo dice")
    func noContainer() {
        #expect(AppGroupProbeStore.read(in: nil) == .noContainer)
    }

    @Test("Con contenedor y sin archivo lo dice")
    func noFile() {
        #expect(AppGroupProbeStore.read(in: container) == .noFile)
    }

    @Test("Lee lo que se escribió")
    func roundTrip() throws {
        // Fecha fija sin fracciones de segundo: ISO 8601 no las guarda.
        let probe = AppGroupProbe(count: 3, writtenAt: Date(timeIntervalSince1970: 1_794_500_000))
        try AppGroupProbeStore.write(probe, in: container)
        #expect(AppGroupProbeStore.read(in: container) == .found(probe))
    }

    @Test("Un archivo dañado no se confunde con uno que falta")
    func unreadable() throws {
        try Data("no es json".utf8).write(to: AppGroupProbeStore.fileURL(in: container))
        guard case .unreadable = AppGroupProbeStore.read(in: container) else {
            Issue.record("Esperaba .unreadable")
            return
        }
    }
}
#endif
