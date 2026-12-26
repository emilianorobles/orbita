/// La cifra que va arriba de cada barra del historial.
public enum BarValue {
    /// Cuánto hay que subir la cifra para que la línea de meta no la cruce
    /// (#99). Un ayuno terminado poco antes de la meta deja la barra justo
    /// abajo de la línea, y su número quedaba tachado: sube hasta apoyarse en ella.
    ///
    /// - Parameters:
    ///   - bar: alto de la barra.
    ///   - line: altura de la línea de meta, si hay.
    ///   - value: alto de la cifra con su separación.
    public static func lift(bar: Double, line: Double?, value: Double) -> Double {
        guard let line, bar < line, line < bar + value else { return 0 }
        return line - bar
    }
}
