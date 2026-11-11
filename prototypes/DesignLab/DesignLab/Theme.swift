import SwiftUI
import UIKit

// MARK: - Direcciones de diseño a comparar

enum Direction: String, CaseIterable, Identifiable {
    case orbit, a, b, c
    var id: String { rawValue }

    var name: String {
        switch self {
        case .orbit: "Órbita (B + A)"
        case .a: "A · Cronógrafo"
        case .b: "B · Día solar"
        case .c: "C · Arcade"
        }
    }

    var palette: Palette {
        switch self {
        case .orbit: .orbit
        case .a: .chrono
        case .b: .solar
        case .c: .arcade
        }
    }
}

// MARK: - Paleta (cada color con variante clara y oscura)

struct Palette {
    var background: Color
    var surface: Color
    var surfaceRaised: Color
    var ink: Color
    var inkSecondary: Color
    var hairline: Color
    var fast: Color
    var fastGlow: Color
    var window: Color
    var water: Color
    var move: Color
    var food: Color
    var good: Color
    var accent: Color

    /// Órbita: cielo de B arriba, superficies sólidas y precisión de A abajo.
    /// Ámbar = ventana = comer (mismo color, mismo significado).
    static let orbit = Palette(
        background: Color(light: 0xF3F4F9, dark: 0x0B0D1A),
        surface: Color(light: 0xFFFFFF, dark: 0x151831),
        surfaceRaised: Color(light: 0xE7E9F3, dark: 0x1E2240),
        ink: Color(light: 0x10132B, dark: 0xF3F2FA),
        inkSecondary: Color(light: 0x646985, dark: 0x9095B4),
        hairline: Color(light: 0xDCDFEC, dark: 0x252A4A),
        fast: Color(light: 0x4B4FCF, dark: 0x8F94FF),
        fastGlow: Color(light: 0x8C7CF5, dark: 0xC3B8FF),
        window: Color(light: 0xE59A2F, dark: 0xFFC46B),
        water: Color(light: 0x2A86D1, dark: 0x6CC8FF),
        move: Color(light: 0xE0613F, dark: 0xFF8A65),
        food: Color(light: 0xE59A2F, dark: 0xFFC46B),
        good: Color(light: 0x2E9C78, dark: 0x5FD3A6),
        accent: Color(light: 0x4B4FCF, dark: 0x8F94FF)
    )

    static let chrono = Palette(
        background: Color(light: 0xF3F1EC, dark: 0x0C0C0D),
        surface: Color(light: 0xFFFFFF, dark: 0x161618),
        surfaceRaised: Color(light: 0xEAE7E0, dark: 0x1F1F22),
        ink: Color(light: 0x141414, dark: 0xF4F1EA),
        inkSecondary: Color(light: 0x6E6A63, dark: 0x8E8A82),
        hairline: Color(light: 0xD9D5CC, dark: 0x2A2A2D),
        fast: Color(light: 0xE8541C, dark: 0xFF6A2B),
        fastGlow: Color(light: 0xFF9A5C, dark: 0xFFB36B),
        window: Color(light: 0xB9B3A6, dark: 0x4A4740),
        water: Color(light: 0x2C6FB8, dark: 0x6FB0FF),
        move: Color(light: 0x2E8C6A, dark: 0x5FD3A6),
        food: Color(light: 0x8A6A2E, dark: 0xE2B866),
        good: Color(light: 0x2E8C6A, dark: 0x5FD3A6),
        accent: Color(light: 0xE8541C, dark: 0xFF6A2B)
    )

    static let solar = Palette(
        background: Color(light: 0xEAF0FA, dark: 0x0A0E24),
        surface: Color(light: 0xFFFFFF, dark: 0x151A36),
        surfaceRaised: Color(light: 0xDCE5F5, dark: 0x1E2448),
        ink: Color(light: 0x0E1430, dark: 0xF5F3FF),
        inkSecondary: Color(light: 0x56607E, dark: 0xA9B0D6),
        hairline: Color(light: 0xC9D3E8, dark: 0x2A3160),
        fast: Color(light: 0x3B3FB8, dark: 0x8F94FF),
        fastGlow: Color(light: 0x7A6CF0, dark: 0xC3B8FF),
        window: Color(light: 0xF0A33C, dark: 0xFFC069),
        water: Color(light: 0x1F86C9, dark: 0x6CC8FF),
        move: Color(light: 0xE07A2F, dark: 0xFFA25C),
        food: Color(light: 0xD45A7A, dark: 0xFF8FA8),
        good: Color(light: 0x2F9D73, dark: 0x6EE0AF),
        accent: Color(light: 0xF0A33C, dark: 0xFFC069)
    )

    static let arcade = Palette(
        background: Color(light: 0xFFF7EA, dark: 0x14111C),
        surface: Color(light: 0xFFFFFF, dark: 0x221D2E),
        surfaceRaised: Color(light: 0xF2E8D8, dark: 0x2E2740),
        ink: Color(light: 0x1C1530, dark: 0xFBF6FF),
        inkSecondary: Color(light: 0x6E6584, dark: 0xB2A8C8),
        hairline: Color(light: 0xE6DAC6, dark: 0x3A3250),
        fast: Color(light: 0x6B4DFF, dark: 0x8C75FF),
        fastGlow: Color(light: 0xA894FF, dark: 0xBBAAFF),
        window: Color(light: 0xFFB020, dark: 0xFFC24D),
        water: Color(light: 0x2E8BFF, dark: 0x5CA8FF),
        move: Color(light: 0xFF7A1A, dark: 0xFF9640),
        food: Color(light: 0xFF5C7A, dark: 0xFF7F98),
        good: Color(light: 0x22B573, dark: 0x3DD68C),
        accent: Color(light: 0x6B4DFF, dark: 0x8C75FF)
    )
}

extension Color {
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

// MARK: - Datos de ejemplo (un sábado real a las 9:41)

enum Sample {
    static let fastStart = 20 * 60          // 20:00
    static let fastDuration = 16 * 60       // 16 h
    static let now = 9 * 60 + 41            // 9:41
    static var elapsed: Int { (now + 1440 - fastStart) % 1440 }        // 821 min
    static var remaining: Int { fastDuration - elapsed }               // 139 min
    static var fastFraction: Double { Double(elapsed) / Double(fastDuration) }

    static let waterLiters = 1.4, waterGoal = 2.5
    static let moveMinutes = 22, moveGoal = 30
    static let caloriesInYesterday = 1780, caloriesOutYesterday = 2210
    static var deficitYesterday: Int { caloriesOutYesterday - caloriesInYesterday }
    static let streak = 12, level = 7, xp = 2340, xpNext = 3000
    static let weightTrend = 82.4, weightWeekly = -0.6, weightGoal = 76.0
    static let weightSeries: [Double] = [84.1, 83.9, 84.2, 83.6, 83.5, 83.7, 83.2, 83.0, 83.3, 82.8, 82.9, 82.6, 82.7, 82.4]
}

enum Fmt {
    static func clock(_ minutes: Int) -> String {
        let m = ((minutes % 1440) + 1440) % 1440
        return String(format: "%02d:%02d", m / 60, m % 60)
    }

    static func duration(_ minutes: Int) -> String {
        let h = minutes / 60, m = minutes % 60
        if m == 0 { return "\(h) h" }
        if h == 0 { return "\(m) min" }
        return "\(h) h \(m) min"
    }
}
