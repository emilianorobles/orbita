#if DEBUG
import Foundation
import Testing
@testable import OrbitaSurface

/// Bitácora del spike S4. Usa una carpeta temporal en lugar del App Group.
@Suite("Spike S4 · bitácora del refresco")
struct RefreshLogTests {
    private let container: URL
    /// Fechas fijas sin fracciones de segundo: ISO 8601 no las guarda.
    private let start = Date(timeIntervalSince1970: 1_794_500_000)

    init() throws {
        container = FileManager.default.temporaryDirectory
            .appending(path: "RefreshLogTests-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: container, withIntermediateDirectories: true)
    }

    @Test("Sin contenedor o sin archivo, la bitácora está vacía")
    func empty() {
        #expect(RefreshLogStore.read(in: nil).isEmpty)
        #expect(RefreshLogStore.read(in: container).isEmpty)
    }

    @Test("Agrega al final, en orden")
    func appendsInOrder() throws {
        let first = RefreshLogEntry(date: start, kind: .scheduled, detail: "programado")
        let second = RefreshLogEntry(date: start.addingTimeInterval(900), kind: .ran, detail: "corrió")
        try RefreshLogStore.append(first, in: container)
        try RefreshLogStore.append(second, in: container)
        #expect(RefreshLogStore.read(in: container) == [first, second])
    }

    @Test("Conserva solo las últimas entradas")
    func keepsTheNewest() throws {
        for index in 0..<(RefreshLogStore.maxEntries + 5) {
            let entry = RefreshLogEntry(date: start.addingTimeInterval(Double(index)), kind: .ran, detail: "\(index)")
            try RefreshLogStore.append(entry, in: container)
        }
        let entries = RefreshLogStore.read(in: container)
        #expect(entries.count == RefreshLogStore.maxEntries)
        #expect(entries.first?.detail == "5")
        #expect(entries.last?.detail == "\(RefreshLogStore.maxEntries + 4)")
    }

    @Test("Borrar deja la bitácora vacía")
    func clears() throws {
        try RefreshLogStore.append(RefreshLogEntry(date: start, kind: .failed, detail: "x"), in: container)
        try RefreshLogStore.clear(in: container)
        #expect(RefreshLogStore.read(in: container).isEmpty)
    }
}
#endif
