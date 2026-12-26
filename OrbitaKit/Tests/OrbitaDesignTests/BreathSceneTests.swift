import CoreGraphics
import Testing
@testable import OrbitaDesign

@Suite("Respira: la escena")
struct BreathSceneTests {
    /// iPhone 17, iPhone 17 Pro Max y uno bajo sin isla.
    static let screens: [(size: CGSize, top: CGFloat, bottom: CGFloat)] = [
        (CGSize(width: 402, height: 874), 62, 34),
        (CGSize(width: 440, height: 956), 62, 34),
        (CGSize(width: 375, height: 667), 20, 0),
    ]

    private func scene(_ index: Int, largeText: Bool) -> BreathScene {
        let screen = Self.screens[index]
        return BreathScene(size: screen.size, safeTop: screen.top, safeBottom: screen.bottom, largeText: largeText)
    }

    @Test("La luna queda completa: bajo el área segura y sin que el mar la toque ni en la ola más alta", arguments: 0..<3, [false, true])
    func moonIsClear(index: Int, largeText: Bool) {
        let scene = scene(index, largeText: largeText)
        let radius = BreathScene.moonDiameter / 2
        #expect(scene.moonCenter.y - radius >= Self.screens[index].top)
        let highestWave = scene.highTide - (9 + BreathTide.amplitude(progress: 0) * 1.42) * scene.waveScale
        #expect(highestWave > scene.moonCenter.y + radius)
    }

    @Test("El texto va sobre el agua y deja alto para él y los botones", arguments: 0..<3, [false, true])
    func textIsOnWater(index: Int, largeText: Bool) {
        let scene = scene(index, largeText: largeText)
        #expect(scene.highTide < scene.lowTide)
        #expect(scene.lowTide < scene.textTop)
        let controls = scene.size.height - Self.screens[index].bottom - BreathScene.controlsHeight
        #expect(controls - scene.textTop >= (largeText ? 180 : 75))
    }

    @Test("Caben las 42 estrellas en el cielo, sin pisar la luna ni encimarse", arguments: 0..<3, [false, true])
    func stars(index: Int, largeText: Bool) {
        let scene = scene(index, largeText: largeText)
        #expect(scene.stars.count == 42)
        for (offset, star) in scene.stars.enumerated() {
            #expect(BreathScene.distance(star.center, scene.moonCenter) >= BreathScene.moonDiameter / 2 + 20)
            #expect(star.center.y >= Self.screens[index].top && star.center.y < scene.highTide)
            #expect(scene.stars.dropFirst(offset + 1).allSatisfy { BreathScene.distance($0.center, star.center) >= 9 })
        }
        #expect(scene == self.scene(index, largeText: largeText), "El cielo es el mismo cada vez")
    }

    @Test("42 respiraciones completas caben en 10 minutos")
    func starCount() {
        #expect(BreathCycle.completedCycles(at: 600) == BreathScene.starCount)
    }

    @Test("El mar sube con la luna: sin saltos entre fases y lleno al sostener")
    func fullness() {
        #expect(BreathTide.fullness(for: (.inhale, 0)) == 0)
        #expect(BreathTide.fullness(for: (.inhale, 1)) == 1)
        #expect(BreathTide.fullness(for: (.hold, 0.5)) == 1)
        #expect(BreathTide.fullness(for: (.exhale, 0)) == 1)
        #expect(BreathTide.fullness(for: (.exhale, 1)) == 0)
    }

    @Test("Las olas solo se calman, y al final quedan casi planas")
    func calm() {
        let heights = stride(from: 0.0, through: 1, by: 0.05).map(BreathTide.amplitude(progress:))
        #expect(zip(heights, heights.dropFirst()).allSatisfy { $0 > $1 })
        #expect(heights.first! > 15 && heights.last! < 1)
    }
}
