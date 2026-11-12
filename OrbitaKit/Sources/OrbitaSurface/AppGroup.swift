import Foundation

/// El App Group que comparten la app y sus extensiones en el mismo aparato
/// (D-053). En el iPhone lo usan la app, los widgets y los App Intents; en el
/// watch, la app del watch y sus complicaciones. Son dos contenedores
/// distintos aunque tengan el mismo nombre: cada aparato tiene el suyo y no
/// se sincronizan. Lo que va del iPhone al watch viaja por WatchConnectivity (D-044).
public enum AppGroup {
    /// Debe coincidir con `com.apple.security.application-groups` en los
    /// `.entitlements` de los cuatro targets.
    public static let identifier = "group.com.emilianorobles.orbita"

    /// Carpeta compartida del grupo. En iOS y watchOS es `nil` si el target
    /// no tiene el App Group en su firma [Docs Apple:
    /// `FileManager.containerURL(forSecurityApplicationGroupIdentifier:)`].
    public static func containerURL(fileManager: FileManager = .default) -> URL? {
        fileManager.containerURL(forSecurityApplicationGroupIdentifier: identifier)
    }
}
