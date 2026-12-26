import CoreGraphics

/// Dónde va cada cosa en "Respira con la luna" (#98, D-083): la luna, el mar,
/// el texto y las estrellas. Son cuentas puras con pruebas; el dibujo vive en
/// `BreathStarsView` y `BreathSeaView`.
///
/// Las medidas salen del alto disponible, para que todo quepa sin scroll en
/// cualquier iPhone y con cualquier tamaño de letra.
public struct BreathScene: Sendable, Equatable {
    /// Una estrella del cielo: se enciende al completar una respiración.
    public struct Star: Sendable, Equatable {
        public let center: CGPoint
        public let size: CGFloat
        /// Desfase del parpadeo, en radianes.
        public let phase: Double
    }

    /// Toda la pantalla, con las áreas seguras.
    public let size: CGSize
    public let moonCenter: CGPoint
    /// Nivel del mar con los pulmones vacíos y llenos.
    public let lowTide: CGFloat
    public let highTide: CGFloat
    /// Donde empieza el texto, ya sobre el agua.
    public let textTop: CGFloat
    /// Qué tanto se separan las olas y qué tan altas son: menos con letra
    /// grande, donde el mar queda más cerca de la luna.
    public let waveScale: CGFloat
    public let stars: [Star]
    /// Puntos tenues del fondo, siempre encendidos.
    public let dust: [Star]

    /// El tamaño de la luna no cambia: es el ejercicio.
    public static let moonDiameter: CGFloat = 260
    /// Respiraciones completas que caben en los 10 minutos.
    public static let starCount = 42

    /// - `largeText`: letra de accesibilidad. La luna sube y el texto gana alto.
    public init(size: CGSize, safeTop: CGFloat, safeBottom: CGFloat, largeText: Bool) {
        let radius = Self.moonDiameter / 2
        // Lo que sobra después de la luna y los botones.
        let free = max(0, size.height - safeTop - safeBottom - Self.moonDiameter - Self.controlsHeight)
        let layout = largeText ? Layout.largeText : Layout.regular
        let center = CGPoint(x: size.width / 2, y: safeTop + free * layout.moonTop + radius)
        let bottom = center.y + radius

        self.size = size
        moonCenter = center
        let sky = bottom + free * layout.highTide
        lowTide = bottom + free * layout.lowTide
        highTide = sky
        textTop = bottom + free * layout.textTop
        waveScale = layout.waveScale

        var random = SeededRandom(seed: 7)
        let area = CGRect(
            x: Self.edge,
            y: safeTop,
            width: max(0, size.width - 2 * Self.edge),
            height: max(0, sky - Self.edge - safeTop)
        )
        stars = Self.scatter(Self.starCount, in: area, avoiding: center, radius: radius + Self.moonMargin, sizes: 9...18, gap: 27, random: &random)
        dust = (0..<Self.dustCount).map { _ in
            Star(
                center: CGPoint(x: size.width * random.next(), y: sky * random.next()),
                size: 1 + 1.6 * random.next(),
                phase: 2 * .pi * random.next()
            )
        }
    }

    /// El nivel del mar con la respiración a `fullness` (0 vacío, 1 lleno).
    public func seaLevel(fullness: Double) -> CGFloat {
        lowTide + (highTide - lowTide) * min(max(fullness, 0), 1)
    }

    // MARK: - Medidas

    /// Partes del alto libre.
    private struct Layout {
        let moonTop, highTide, lowTide, textTop, waveScale: CGFloat

        static let regular = Layout(moonTop: 0.18, highTide: 0.225, lowTide: 0.36, textTop: 0.495, waveScale: 1)
        static let largeText = Layout(moonTop: 0.03, highTide: 0.10, lowTide: 0.17, textTop: 0.27, waveScale: 0.5)
    }

    /// Alto de la fila de botones con su texto y su margen.
    static let controlsHeight: CGFloat = 100
    /// Distancia de las estrellas a la orilla y al mar.
    static let edge: CGFloat = 24
    /// Distancia de las estrellas al borde de la luna, para no pisar su brillo.
    static let moonMargin: CGFloat = 20
    static let dustCount = 50

    /// Reparte estrellas sin que se encimen. Si ya no caben, acepta que estén
    /// más juntas: siempre salen todas, y siempre en el mismo lugar.
    private static func scatter(
        _ count: Int, in area: CGRect, avoiding moon: CGPoint, radius: CGFloat,
        sizes: ClosedRange<CGFloat>, gap: CGFloat, random: inout SeededRandom
    ) -> [Star] {
        var stars: [Star] = []
        var gap = gap
        var misses = 0
        while stars.count < count, gap > 1 {
            let point = CGPoint(x: area.minX + area.width * random.next(), y: area.minY + area.height * random.next())
            let isFree = distance(point, moon) >= radius && stars.allSatisfy { distance($0.center, point) >= gap }
            if isFree {
                let size = sizes.lowerBound + (sizes.upperBound - sizes.lowerBound) * random.next()
                stars.append(Star(center: point, size: size, phase: 2 * .pi * random.next()))
                misses = 0
            } else {
                misses += 1
                if misses > 300 {
                    gap *= 0.9
                    misses = 0
                }
            }
        }
        return stars
    }

    static func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
        ((a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y)).squareRoot()
    }
}

/// Azar repetible (Park y Miller): el cielo es el mismo cada vez que abres.
struct SeededRandom {
    private var state: UInt64

    init(seed: UInt64) { state = seed }

    /// De 0 a 1.
    mutating func next() -> Double {
        state = state * 16_807 % 2_147_483_647
        return Double(state) / 2_147_483_647
    }
}
