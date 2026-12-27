import CoreGraphics

/// Forma y espacio (brief I.2, "Forma y espacio").
public enum OrbitaSpace {
    /// Esquinas superiores del panel "suelo" que sube sobre el cielo.
    public static let floorRadius: CGFloat = 34
    /// Cuánto suelo hay debajo del panel para el rebote del scroll.
    public static let floorOverscroll: CGFloat = 1000
    /// Franja de cielo entre el texto del encabezado y el panel, donde se ve
    /// amanecer (D-084).
    public static let dawn: CGFloat = 40
    /// Radio de tarjetas.
    public static let cardRadius: CGFloat = 22
    /// Relleno interior de tarjetas.
    public static let cardPadding: CGFloat = 16
    /// Separación entre tarjetas.
    public static let cardGap: CGFloat = 14
    /// Margen lateral normal (el brief permite 16 a 20).
    public static let margin: CGFloat = 16
    /// Margen lateral amplio, para encabezados sobre el cielo.
    public static let marginWide: CGFloat = 20
    /// Grosor del borde de tarjetas.
    public static let hairline: CGFloat = 1
    /// Borde de la opción elegida en un grupo de botones (presets del dial).
    public static let selectedBorder: CGFloat = 2
    /// Tamaño mínimo de un control tocable (HIG).
    public static let minControl: CGFloat = 44
    /// Radio de botones con texto. Con 44 pt de alto se ve como cápsula; con
    /// Dynamic Type AX el texto ocupa varias líneas y una `Capsule` le recortaría
    /// las esquinas, un radio fijo no (D-057).
    public static let controlRadius: CGFloat = minControl / 2

    /// Separaciones internas de componentes (no vienen en el brief; se fijan
    /// aquí para no escribir números sueltos en las vistas).
    public static let xxs: CGFloat = 2
    public static let xs: CGFloat = 4
    public static let s: CGFloat = 8
    public static let m: CGFloat = 12
    public static let l: CGFloat = 20
    public static let xl: CGFloat = 28
}
