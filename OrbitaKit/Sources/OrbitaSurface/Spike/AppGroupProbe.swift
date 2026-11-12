#if DEBUG
import Foundation

/// Spike S2 (#6): un archivo mínimo que la app del watch escribe en el App
/// Group y la complicación lee. Si la complicación ve el contador que puso la
/// app, el App Group funciona con la cuenta gratuita y el plan de PLAN §7.6
/// (complicaciones que leen el snapshot del App Group) sigue en pie.
/// Herramienta de desarrollo: solo existe en Debug.
public struct AppGroupProbe: Codable, Equatable, Sendable {
    /// Cuántas veces se ha tocado "Escribir".
    public var count: Int
    /// Cuándo se escribió, con la hora que pasa quien escribe (reloj inyectado).
    public var writtenAt: Date

    public init(count: Int, writtenAt: Date) {
        self.count = count
        self.writtenAt = writtenAt
    }
}

/// Qué encontró quien intentó leer el archivo. Separa cada forma de fallar
/// para que, si la complicación no muestra el número, se sepa en qué paso se quedó.
public enum AppGroupProbeReading: Equatable, Sendable {
    /// `containerURL` dio `nil`: el target no tiene el App Group en su firma.
    case noContainer
    /// Hay contenedor, pero nadie ha escrito el archivo (o no se ve desde aquí).
    case noFile
    /// El archivo existe pero no se pudo leer o decodificar.
    case unreadable(String)
    case found(AppGroupProbe)
}

public enum AppGroupProbeStore {
    /// Nombre del archivo dentro del contenedor.
    public static let fileName = "spike-s2.json"
    /// `kind` de la complicación del spike; la app lo usa para pedir que se recargue.
    public static let widgetKind = "SpikeAppGroup"

    public static func fileURL(in container: URL) -> URL {
        container.appending(path: fileName, directoryHint: .notDirectory)
    }

    /// Lee el archivo. Recibe el contenedor (y no lo busca) para poder
    /// probarlo con una carpeta temporal.
    public static func read(in container: URL?, fileManager: FileManager = .default) -> AppGroupProbeReading {
        guard let container else { return .noContainer }
        let url = fileURL(in: container)
        guard fileManager.fileExists(atPath: url.path(percentEncoded: false)) else { return .noFile }
        do {
            let data = try Data(contentsOf: url)
            return .found(try decoder.decode(AppGroupProbe.self, from: data))
        } catch {
            return .unreadable(String(describing: error))
        }
    }

    /// Escribe el archivo de una sola vez (`.atomic`): quien lee al mismo
    /// tiempo ve el archivo anterior o el nuevo, nunca uno a medias.
    public static func write(_ probe: AppGroupProbe, in container: URL) throws {
        let data = try encoder.encode(probe)
        try data.write(to: fileURL(in: container), options: .atomic)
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
