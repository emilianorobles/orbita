/// Los `kind` de los controles del Centro de Control (#26, D-078). La app los
/// recarga por nombre en cada pasada de `StatePublisher`
/// [Docs Apple: `ControlCenter.reloadControls(ofKind:)`].
public enum ControlKind {
    /// "Ayuno": la fase y la hora del siguiente cambio; abre la pestaña Ayuno.
    public static let fast = "com.emilianorobles.orbita.control.fast"
    /// "Terminar el ayuno" (`EndFastNowIntent`).
    public static let endFast = "com.emilianorobles.orbita.control.endFast"
    /// "Mostrar el ayuno" (`ShowFastLiveActivityIntent`).
    public static let showFast = "com.emilianorobles.orbita.control.showFast"
}
