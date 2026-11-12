import Foundation

/// Color sRGB de 8 bits por canal. No depende de SwiftUI, así que las pruebas
/// de contraste y del cielo corren en la Mac con `swift test`.
public struct RGB: Sendable, Hashable, CustomStringConvertible {
    /// Valor en hexadecimal, `0xRRGGBB`.
    public let hex: UInt32

    public init(_ hex: UInt32) {
        precondition(hex <= 0xFFFFFF, "RGB fuera de rango")
        self.hex = hex
    }

    public var red: Double { Double((hex >> 16) & 0xFF) / 255 }
    public var green: Double { Double((hex >> 8) & 0xFF) / 255 }
    public var blue: Double { Double(hex & 0xFF) / 255 }

    public var description: String { String(format: "#%06X", hex) }

    /// Luminancia relativa según WCAG 2.x (0 = negro, 1 = blanco).
    public var relativeLuminance: Double {
        func linear(_ c: Double) -> Double {
            c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }

    /// Razón de contraste WCAG entre dos colores (de 1 a 21).
    /// Texto normal pide al menos 4.5; texto grande y gráficos, 3.
    public func contrast(with other: RGB) -> Double {
        let a = relativeLuminance, b = other.relativeLuminance
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }

    /// Mezcla lineal en sRGB: `amount` 0 devuelve `self`, 1 devuelve `other`.
    /// Fuera de 0...1 se recorta.
    public func mixed(with other: RGB, amount: Double) -> RGB {
        let t = min(max(amount, 0), 1)
        func channel(_ shift: UInt32) -> UInt32 {
            let a = Double((hex >> shift) & 0xFF)
            let b = Double((other.hex >> shift) & 0xFF)
            return UInt32((a + (b - a) * t).rounded()) << shift
        }
        return RGB(channel(16) | channel(8) | channel(0))
    }
}
