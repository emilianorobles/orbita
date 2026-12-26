import CoreGraphics

/// Dónde amanece en un cielo con encabezado (D-084), en puntos desde el borde
/// de arriba de la pantalla. El azul baja hasta `start`, donde termina el
/// texto; de ahí a `end`, donde ya está el panel, se entibia. Más abajo
/// sigue el color del horizonte, que es lo que se ve al jalar la pantalla.
///
/// Sale del alto real del encabezado y no de una medida fija: con letra más
/// grande el horizonte baja junto con el texto, que nunca queda sobre lo claro.
public struct SkyHorizon: Equatable, Sendable {
    public var start: CGFloat
    public var end: CGFloat

    public init(start: CGFloat, end: CGFloat) {
        self.start = start
        self.end = end
    }

    /// Un encabezado cuyo texto termina en `textBottom` y su panel.
    public init(textBottom: CGFloat) {
        self.init(start: textBottom, end: textBottom + OrbitaSpace.dawn + OrbitaSpace.floorRadius)
    }

    /// El alto que hay que dibujar: con la letra más grande el horizonte
    /// puede quedar más abajo que la pantalla.
    func drawnHeight(in height: CGFloat) -> CGFloat {
        max(height, end + 1)
    }

    /// Las cuatro filas de la malla, de 0 a 1: arriba, `start`, `end` y abajo.
    func rows(in height: CGFloat) -> [Double] {
        let total = drawnHeight(in: height)
        return [0, start / total, end / total, 1]
    }
}
