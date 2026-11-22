import Foundation

/// El archivo del `SurfaceSnapshot` en el App Group (PLAN §7.2, D-074). Lo
/// escribe solo `StatePublisher` en la app; widgets, intents y la Live
/// Activity lo leen.
public struct SnapshotStore: Sendable {
    public static let fileName = "surface-snapshot.json"

    public let fileURL: URL

    public init(fileURL: URL) {
        self.fileURL = fileURL
    }

    /// El archivo dentro del App Group; `nil` si el target no tiene el grupo
    /// en su firma.
    public static func appGroup(fileManager: FileManager = .default) -> SnapshotStore? {
        AppGroup.containerURL(fileManager: fileManager).map {
            SnapshotStore(fileURL: $0.appending(path: fileName, directoryHint: .notDirectory))
        }
    }

    /// `nil` si todavía no hay archivo (la app nunca ha publicado).
    public func read() throws(SurfaceSnapshot.ReadError) -> SurfaceSnapshot? {
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        return try SurfaceSnapshot.decode(data)
    }

    /// Escribe el snapshot de una vez: quien lee ve el archivo anterior
    /// completo o el nuevo completo, nunca uno a medias [Docs Apple:
    /// `Data.WritingOptions.atomic`]. Devuelve si cambió algo respecto al
    /// anterior, sin contar la hora ni el motivo.
    @discardableResult
    public func write(_ snapshot: SurfaceSnapshot) throws -> Bool {
        let previous = try? read()
        try snapshot.encoded().write(to: fileURL, options: .atomic)
        return previous.map { !snapshot.hasSameContent(as: $0) } ?? true
    }
}
