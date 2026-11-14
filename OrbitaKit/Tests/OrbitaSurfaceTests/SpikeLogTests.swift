#if DEBUG
import Foundation
import Testing
@testable import OrbitaSurface

/// Bitácora de los spikes S4 y S5. Usa una carpeta temporal en lugar del App Group.
@Suite("Spikes · bitácora")
struct SpikeLogTests {
    private let container: URL
    private let log = SpikeLog.refresh
    /// Fechas fijas sin fracciones de segundo: ISO 8601 no las guarda.
    private let start = Date(timeIntervalSince1970: 1_794_500_000)

    init() throws {
        container = FileManager.default.temporaryDirectory
            .appending(path: "SpikeLogTests-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: container, withIntermediateDirectories: true)
    }

    @Test("Sin contenedor o sin archivo, la bitácora está vacía")
    func empty() {
        #expect(log.read(in: nil).isEmpty)
        #expect(log.read(in: container).isEmpty)
    }

    @Test("Agrega al final, en orden")
    func appendsInOrder() throws {
        let first = SpikeLogEntry(date: start, kind: .scheduled, detail: "programado")
        let second = SpikeLogEntry(date: start.addingTimeInterval(900), kind: .ran, detail: "corrió")
        try log.append(first, in: container)
        try log.append(second, in: container)
        #expect(log.read(in: container) == [first, second])
    }

    @Test("Conserva solo las últimas entradas")
    func keepsTheNewest() throws {
        for index in 0..<(SpikeLog.maxEntries + 5) {
            let entry = SpikeLogEntry(date: start.addingTimeInterval(Double(index)), kind: .ran, detail: "\(index)")
            try log.append(entry, in: container)
        }
        let entries = log.read(in: container)
        #expect(entries.count == SpikeLog.maxEntries)
        #expect(entries.first?.detail == "5")
        #expect(entries.last?.detail == "\(SpikeLog.maxEntries + 4)")
    }

    @Test("Borrar deja la bitácora vacía")
    func clears() throws {
        try log.append(SpikeLogEntry(date: start, kind: .failed, detail: "x"), in: container)
        try log.clear(in: container)
        #expect(log.read(in: container).isEmpty)
    }

    @Test("Cada spike escribe en su propio archivo")
    func separateFiles() throws {
        try SpikeLog.refresh.append(SpikeLogEntry(date: start, kind: .ran, detail: "S4"), in: container)
        try SpikeLog.health.append(SpikeLogEntry(date: start, kind: .note, detail: "S5"), in: container)
        try SpikeLog.notifications.append(SpikeLogEntry(date: start, kind: .note, detail: "S7"), in: container)
        #expect(SpikeLog.refresh.read(in: container).map(\.detail) == ["S4"])
        #expect(SpikeLog.health.read(in: container).map(\.detail) == ["S5"])
        #expect(SpikeLog.notifications.read(in: container).map(\.detail) == ["S7"])
    }

    @Test("La bitácora del S4 sigue en el mismo archivo")
    func refreshKeepsItsFile() {
        #expect(SpikeLog.refresh.fileName == "spike-s4.json")
    }
}
#endif
