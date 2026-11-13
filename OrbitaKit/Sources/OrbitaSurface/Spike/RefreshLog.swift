#if DEBUG
import Foundation

/// Spike S4 (#8): bitácora de cada vez que la app programa o corre el
/// refresco en segundo plano (`BGAppRefreshTask`). Vive en el App Group para
/// que el widget del spike muestre el último refresco sin abrir la app.
/// Herramienta de desarrollo: solo existe en Debug.
public struct RefreshLogEntry: Codable, Equatable, Sendable {
    public enum Kind: String, Codable, Sendable {
        /// La app pidió un refresco (`submit`).
        case scheduled
        /// El sistema despertó la app y corrió la tarea.
        case ran
        /// Algo falló: al programar o dentro de la tarea.
        case failed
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

public enum RefreshLogStore {
    public static let fileName = "spike-s4.json"
    /// `kind` del widget del spike; la tarea lo recarga al correr.
    public static let widgetKind = "SpikeRefresh"
    /// Una noche de pruebas cabe de sobra; las más viejas se descartan.
    public static let maxEntries = 200

    public static func fileURL(in container: URL) -> URL {
        container.appending(path: fileName, directoryHint: .notDirectory)
    }

    /// Lee la bitácora, de la más vieja a la más nueva. Sin contenedor, sin
    /// archivo o con un archivo dañado devuelve una lista vacía: para el spike
    /// basta con saber que no hay nada que mostrar.
    public static func read(in container: URL?) -> [RefreshLogEntry] {
        guard let container, let data = try? Data(contentsOf: fileURL(in: container)) else { return [] }
        return (try? decoder.decode([RefreshLogEntry].self, from: data)) ?? []
    }

    /// Agrega una entrada al final y conserva solo las últimas `maxEntries`.
    public static func append(_ entry: RefreshLogEntry, in container: URL) throws {
        let entries = (read(in: container) + [entry]).suffix(maxEntries)
        try write(Array(entries), in: container)
    }

    public static func clear(in container: URL) throws {
        try write([], in: container)
    }

    private static func write(_ entries: [RefreshLogEntry], in container: URL) throws {
        try encoder.encode(entries).write(to: fileURL(in: container), options: .atomic)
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
