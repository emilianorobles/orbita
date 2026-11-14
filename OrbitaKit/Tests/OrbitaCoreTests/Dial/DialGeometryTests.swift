import Foundation
import Testing
@testable import OrbitaCore

@Suite("Geometría del dial")
struct DialGeometryTests {
    /// 20:00 a 12:00 (16 h), el horario de todas las pruebas.
    let sixteen = DialSelection(startMinute: 20 * 60, durationMinutes: 16 * 60)
    let radius = 150.0

    func close(_ a: Double, _ b: Double, tolerance: Double = 0.0001) -> Bool {
        abs(a - b) < tolerance
    }

    // MARK: - Minutos y ángulos

    @Test("Medianoche arriba, las 6 a la derecha, las 12 abajo y las 18 a la izquierda")
    func cardinalPoints() {
        let cases: [(minute: Double, x: Double, y: Double)] = [
            (0, 0, -150), (360, 150, 0), (720, 0, 150), (1080, -150, 0),
        ]
        for c in cases {
            let p = DialGeometry.point(forMinute: c.minute, radius: radius)
            #expect(close(p.x, c.x) && close(p.y, c.y), "minuto \(c.minute)")
            #expect(close(DialGeometry.minute(dx: p.x, dy: p.y), c.minute))
        }
    }

    @Test("Ida y vuelta entre minuto y punto en todo el día")
    func roundTrip() {
        for minute in stride(from: 0.0, to: 1440, by: 7.5) {
            let p = DialGeometry.point(forMinute: minute, radius: radius)
            #expect(close(DialGeometry.minute(dx: p.x, dy: p.y), minute, tolerance: 0.001))
        }
    }

    @Test("Normalizar lleva cualquier minuto al día")
    func normalize() {
        #expect(DialGeometry.normalized(-60) == 1380)
        #expect(DialGeometry.normalized(1500) == 60)
        #expect(DialGeometry.normalized(1440) == 0)
        #expect(DialGeometry.normalized(-1.5) == 1438.5)
    }

    @Test("Hacia adelante cruza medianoche por el camino del reloj")
    func forwardAcrossMidnight() {
        #expect(DialGeometry.forward(from: 22 * 60, to: 2 * 60) == 240)
        #expect(DialGeometry.forward(from: 2 * 60, to: 22 * 60) == 1200)
        #expect(DialGeometry.forward(from: 600, to: 600) == 0)
    }

    @Test("El ajuste redondea a 5 min y 23:58 pasa a 00:00")
    func snap() {
        #expect(DialGeometry.snapped(1202.4) == 1200)
        #expect(DialGeometry.snapped(1202.6) == 1205)
        #expect(DialGeometry.snapped(1438) == 0)
        #expect(DialGeometry.snapped(-2) == 0)
        #expect(DialGeometry.snapped(97, step: 15) == 90)
    }

    // MARK: - Selección

    @Test("El fin y la ventana cruzan medianoche")
    func selectionEnd() {
        #expect(sixteen.endMinute == 12 * 60)
        #expect(sixteen.windowMinutes == 8 * 60)
    }

    @Test("Una selección se crea siempre válida")
    func selectionClamps() {
        #expect(DialSelection(startMinute: -60, durationMinutes: 10) == DialSelection(startMinute: 1380, durationMinutes: 60))
        #expect(DialSelection(startMinute: 0, durationMinutes: 1440).durationMinutes == 1435)
    }

    @Test("Mover el inicio conserva la duración y cruza medianoche")
    func moveStart() {
        let moved = DialSelection(startMinute: 23 * 60 + 50, durationMinutes: 600).movingStart(by: 15)
        #expect(moved.startMinute == 5)
        #expect(moved.durationMinutes == 600)
        #expect(sixteen.movingStart(by: -15).startMinute == 1185)
    }

    @Test("Cambiar la duración se detiene en los límites")
    func changeDuration() {
        #expect(sixteen.changingDuration(by: 15).durationMinutes == 975)
        #expect(DialSelection(startMinute: 0, durationMinutes: 70).changingDuration(by: -15).durationMinutes == 60)
        #expect(DialSelection(startMinute: 0, durationMinutes: 1430).changingDuration(by: 15).durationMinutes == 1435)
    }

    // MARK: - Qué tocaste

    func handle(atMinute minute: Double, distance: Double? = nil, in selection: DialSelection? = nil) -> DialHandle? {
        let p = DialGeometry.point(forMinute: minute, radius: distance ?? radius)
        return DialGeometry.handle(atDX: p.x, dy: p.y, selection: selection ?? sixteen, radius: radius, trackWidth: 22, reach: 26)
    }

    @Test("Tocar cerca de la luna o del sol toma ese extremo")
    func hitEndpoints() {
        #expect(handle(atMinute: 20 * 60) == .start)
        #expect(handle(atMinute: 20 * 60 + 5, distance: radius + 10) == .start)
        #expect(handle(atMinute: 12 * 60) == .end)
    }

    @Test("Tocar el arco lo toma con su distancia al inicio")
    func hitArc() {
        // Las 04:00 están 8 h después del inicio de las 20:00.
        guard case .arc(let offset) = handle(atMinute: 4 * 60) else {
            Issue.record("Debía tomar el arco")
            return
        }
        #expect(close(offset, 480, tolerance: 0.001))
    }

    @Test("La ventana, el centro y fuera del aro no toman nada")
    func hitNothing() {
        #expect(handle(atMinute: 16 * 60) == nil)
        #expect(handle(atMinute: 4 * 60, distance: 40) == nil)
        #expect(handle(atMinute: 4 * 60, distance: radius + 40) == nil)
    }

    @Test("Con los extremos juntos gana el más cercano")
    func hitNearest() {
        let short = DialSelection(startMinute: 0, durationMinutes: 60)
        // A 150 de radio, 1 h son unos 39 pt de arco: los dos están al alcance.
        #expect(handle(atMinute: 10, in: short) == .start)
        #expect(handle(atMinute: 50, in: short) == .end)
    }

    // MARK: - Arrastrar

    @Test("Arrastrar el arco mueve todo y conserva la duración")
    func dragArc() {
        let moved = DialGeometry.dragging(.arc(grabOffset: 480), to: 5 * 60 + 2, from: sixteen)
        #expect(moved.startMinute == 21 * 60)
        #expect(moved.durationMinutes == 16 * 60)
    }

    @Test("Arrastrar el arco por medianoche no cambia nada más")
    func dragArcAcrossMidnight() {
        let late = DialSelection(startMinute: 23 * 60, durationMinutes: 600)
        let moved = DialGeometry.dragging(.arc(grabOffset: 30), to: 50, from: late)
        #expect(moved.startMinute == 20)
        #expect(moved.durationMinutes == 600)
    }

    @Test("Arrastrar la luna cambia el inicio y deja el fin")
    func dragStart() {
        let moved = DialGeometry.dragging(.start, to: 18 * 60 + 1, from: sixteen)
        #expect(moved.startMinute == 18 * 60)
        #expect(moved.endMinute == 12 * 60)
        #expect(moved.durationMinutes == 18 * 60)
    }

    @Test("Arrastrar el sol cambia el fin y deja el inicio, cruzando medianoche")
    func dragEnd() {
        let moved = DialGeometry.dragging(.end, to: 23 * 60 + 33, from: DialSelection(startMinute: 14 * 60, durationMinutes: 300))
        #expect(moved.startMinute == 14 * 60)
        #expect(moved.endMinute == 23 * 60 + 35)
        let past = DialGeometry.dragging(.end, to: 30, from: moved)
        #expect(past.endMinute == 30)
        #expect(past.durationMinutes == 630)
    }

    @Test("Al acortar, el extremo se queda en 1 h aunque el dedo siga")
    func dragStopsAtMinimum() {
        let short = DialSelection(startMinute: 20 * 60, durationMinutes: 65)
        // El sol baja hacia la luna: 55 min no se puede, se queda en 60.
        let atLimit = DialGeometry.dragging(.end, to: 20 * 60 + 55, from: short)
        #expect(atLimit.durationMinutes == 60)
        // El dedo cruza la luna: no da la vuelta a 23 h 55 min.
        let crossed = DialGeometry.dragging(.end, to: 19 * 60 + 50, from: atLimit)
        #expect(crossed.durationMinutes == 60)
        #expect(crossed.startMinute == 20 * 60)
        // Igual con la luna hacia el sol.
        let moon = DialGeometry.dragging(.start, to: 21 * 60 + 10, from: short)
        #expect(moon.durationMinutes == 60)
        #expect(moon.endMinute == 21 * 60 + 5)
    }

    @Test("Al alargar, el extremo se queda en 23 h 55 min")
    func dragStopsAtMaximum() {
        let long = DialSelection(startMinute: 0, durationMinutes: 1430)
        let atLimit = DialGeometry.dragging(.end, to: 1436, from: long)
        #expect(atLimit.durationMinutes == 1435)
        let crossed = DialGeometry.dragging(.end, to: 10, from: atLimit)
        #expect(crossed.durationMinutes == 1435)
    }
}
