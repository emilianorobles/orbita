#if DEBUG
import Foundation

/// Bitácora de los spikes que se prueban "sin abrir la app": cada vez que el
/// sistema despierta la app, el spike anota qué pasó. Vive en el App Group
/// para que lo escrito en segundo plano se lea al abrir la app, y se comparte
/// desde la pantalla del spike. La usan S4 (#8, refresco en segundo plano) y S5 (#9,
/// entrega en segundo plano de Salud), cada uno en su archivo.
/// Herramienta de desarrollo: solo existe en Debug.
public struct SpikeLogEntry: Codable, Equatable, Sendable {
    public enum Kind: String, Codable, Sendable {
        /// La app pidió algo al sistema (un refresco, la entrega de Salud).
        case scheduled
        /// El sistema despertó la app y corrió lo pedido.
        case ran
        /// Algo falló.
        case failed
        /// Un dato para entender la prueba que no es ninguno de los anteriores.
        case note
    }

    public var date: Date
    public var kind: Kind
    public var detail: String

    public init(date: Date, kind: Kind, detail: String) {
        self.date = date
        self.kind = kind
        self.detail = detail
    }
}

/// Una bitácora: un archivo JSON en el contenedor que se le pase.
public struct SpikeLog: Sendable {
    /// S4 (#8): refresco en segundo plano. Conserva el archivo de antes.
    public static let refresh = SpikeLog(fileName: "spike-s4.json")
    /// S5 (#9): entrega en segundo plano de Salud.
    public static let health = SpikeLog(fileName: "spike-s5.json")
    /// S7 (#11): límite de notificaciones pendientes.
    public static let notifications = SpikeLog(fileName: "spike-s7.json")
    /// #22: cada pasada de `StatePublisher`, para ver en el iPhone cuándo y
    /// por qué se publicó (también desde el refresco en segundo plano).
    public static let publisher = SpikeLog(fileName: "publisher.json")
    /// Cada pasada de `LiveActivityScheduler` (#24): qué pidió, terminó y actualizó.
    public static let liveActivity = SpikeLog(fileName: "live-activity.json")
    /// Cada App Intent que corre: en qué proceso y modo, y qué contestó (#25, D-077).
    public static let intents = SpikeLog(fileName: "intents.json")

    /// Una noche de pruebas cabe de sobra; las más viejas se descartan.
    public static let maxEntries = 200

    public let fileName: String

    public init(fileName: String) {
        self.fileName = fileName
    }

    public func fileURL(in container: URL) -> URL {
        container.appending(path: fileName, directoryHint: .notDirectory)
    }

    /// Lee la bitácora, de la más vieja a la más nueva. Sin contenedor, sin
    /// archivo o con un archivo dañado devuelve una lista vacía: para un spike
    /// basta con saber que no hay nada que mostrar.
    public func read(in container: URL?) -> [SpikeLogEntry] {
        guard let container, let data = try? Data(contentsOf: fileURL(in: container)) else { return [] }
        return (try? Self.decoder.decode([SpikeLogEntry].self, from: data)) ?? []
    }

    /// Agrega una entrada al final y conserva solo las últimas `maxEntries`.
    public func append(_ entry: SpikeLogEntry, in container: URL) throws {
        let entries = (read(in: container) + [entry]).suffix(Self.maxEntries)
        try write(Array(entries), in: container)
    }

    public func clear(in container: URL) throws {
        try write([], in: container)
    }

    private func write(_ entries: [SpikeLogEntry], in container: URL) throws {
        try Self.encoder.encode(entries).write(to: fileURL(in: container), options: .atomic)
    }

    private static var encoder: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }

    private static var decoder: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
#endif
