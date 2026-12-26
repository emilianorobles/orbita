#if DEBUG
import ActivityKit
import OrbitaCore
import OrbitaDesign
import OrbitaSurface
import SwiftUI

/// Solo Debug: anota cada pasada de `LiveActivityScheduler` (#24) en una
/// bitácora del App Group, también las del refresco en segundo plano.
enum LiveActivityDebug {
    static func log(_ outcome: LiveActivityScheduler.Outcome, canRequest: Bool, now: Date) {
        guard let container = AppGroup.containerURL() else { return }
        var parts = [canRequest ? "primer plano" : "segundo plano"]
        if !outcome.enabled { parts.append("apagadas en Ajustes") }
        parts.append("pedidas \(outcome.requested), terminadas \(outcome.ended), actualizadas \(outcome.updated)")
        parts.append("cubren \(outcome.covered.count) avisos")
        parts += outcome.failures.map { "error \($0)" }
        let kind: SpikeLogEntry.Kind = outcome.failures.isEmpty ? .ran : .failed
        try? SpikeLog.liveActivity.append(SpikeLogEntry(date: now, kind: kind, detail: parts.joined(separator: "; ")), in: container)
    }

    static func recent(limit: Int = 12) -> [String] {
        SpikeLog.liveActivity.read(in: AppGroup.containerURL()).suffix(limit).reversed().map {
            "\(time($0.date)) · \($0.detail)"
        }
    }

    static func time(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.abbreviated).day().hour(.twoDigits(amPM: .omitted)).minute(.twoDigits).second(.twoDigits))
    }
}

/// Solo Debug: qué Live Activities hay, cuáles ya se pidieron y las últimas
/// pasadas. Para ver una sin esperar está la pestaña Pruebas (#93). Herramienta de desarrollo: textos con
/// `verbatim`, sin traducir.
struct LiveActivityDebugView: View {
    @State private var rows: [String] = []
    @State private var ledger: [String] = []
    @State private var passes: [String] = []
    @State private var manual: [String] = []
    @State private var intents: [String] = []

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent {
                        Text(verbatim: ActivityAuthorizationInfo().areActivitiesEnabled ? "Sí" : "No")
                    } label: {
                        Text(verbatim: "Permitidas en Ajustes")
                    }
                    if rows.isEmpty {
                        Text(verbatim: "Ninguna").foregroundStyle(.orbita(.inkSecondary))
                    }
                    ForEach(rows, id: \.self) { row in
                        Text(verbatim: row).orbitaText(.footnote).monospacedDigit()
                    }
                    Button { Task { await publish() } } label: { Text(verbatim: "Publicar ahora (reconcilia)") }
                } header: {
                    Text(verbatim: "Actividades de la app")
                }

                Section {
                    ForEach(ledger, id: \.self) { Text(verbatim: $0).orbitaText(.footnote).monospacedDigit() }
                } header: {
                    Text(verbatim: "Ya pedidas (no se vuelven a pedir)")
                } footer: {
                    Text(verbatim: manual.isEmpty ? "Ninguna a mano." : "A mano (su aviso de 30 min va por notificación): \(manual.joined(separator: ", ")).")
                }

                Section {
                    if intents.isEmpty {
                        Text(verbatim: "Ninguno todavía").foregroundStyle(.orbita(.inkSecondary))
                    }
                    ForEach(intents, id: \.self) { Text(verbatim: $0).orbitaText(.footnote) }
                    Button(role: .destructive) {
                        if let container = AppGroup.containerURL() { try? SpikeLog.intents.clear(in: container) }
                        refresh()
                    } label: { Text(verbatim: "Borrar bitácora") }
                } header: {
                    Text(verbatim: "App Intents (#25)")
                } footer: {
                    Text(verbatim: "Cada intent: cuál, en qué proceso (bundle) y modo, y qué contestó. Con la app abierta, la pasada sale como «intent» en Últimas pasadas.")
                }

                Section {
                    ForEach(passes, id: \.self) { Text(verbatim: $0).orbitaText(.footnote).monospacedDigit() }
                } header: {
                    Text(verbatim: "Últimas pasadas")
                }
            }
            .navigationTitle(Text(verbatim: "Live Activity"))
            .refreshable { refresh() }
        }
        .task(id: ScenarioCenter.shared.revision) { refresh() }
    }

    private func refresh() {
        rows = Activity<FastActivityAttributes>.activities.map { activity in
            let cue = LiveActivityCue(activity.attributes, activity.content.state)
            let label = cue.kind == .fastEnds ? "ventana" : "ayuno"
            return "\(activity.id.prefix(4)) · \(label) \(LiveActivityDebug.time(cue.date)) · \(activity.activityState)"
        }
        ledger = LiveActivityScheduler.Ledger.load().sorted { $0.date < $1.date }.map {
            "\($0.kind == .fastEnds ? "ventana" : "ayuno") \(LiveActivityDebug.time($0.date))"
        }
        passes = LiveActivityDebug.recent()
        manual = LiveActivityScheduler.Ledger.load(LiveActivityScheduler.Ledger.manualKey).sorted { $0.date < $1.date }.map {
            "\($0.kind == .fastEnds ? "ventana" : "ayuno") \(LiveActivityDebug.time($0.date))"
        }
        intents = SpikeLog.intents.read(in: AppGroup.containerURL()).suffix(12).reversed().map {
            "\(LiveActivityDebug.time($0.date)) · \($0.detail)"
        }
    }

    private func publish() async {
        await StatePublisher.publish(.command)
        refresh()
    }
}

/// Solo Debug: la Live Activity en la galería (pestaña Widgets), antes y
/// después de cada cambio, con racha de ejemplo. `ORBITA_GLANCE=live` deja
/// solo esta parte. La isla real la dibuja el sistema: aquí se imita su forma.
struct LiveActivityGallery: View {
    private enum Size {
        static let lockWidth: CGFloat = 370
        static let lockCorner: CGFloat = 24
        static let islandWidth: CGFloat = 370
        static let islandCorner: CGFloat = 44
        static let compactWidth: CGFloat = 250
        static let compactHeight: CGFloat = 37
        static let watchWidth: CGFloat = 184
    }

    var body: some View {
        VStack(alignment: .leading, spacing: OrbitaSpace.xl) {
            ForEach(Self.samples(now: .now), id: \.title) { sample in
                section(sample.title, sample.glance)
            }
        }
    }

    static func samples(now: Date) -> [(title: String, glance: FastActivityGlance)] {
        let soon = now.addingTimeInterval(28 * 60 + 41)
        let windowOpens = LiveActivityCue(
            kind: .fastEnds, date: soon, fastStart: soon.addingTimeInterval(-16 * 3600), fastEnd: soon, windowEnd: soon.addingTimeInterval(8 * 3600)
        )
        let fastStarts = LiveActivityCue(
            kind: .fastStarts, date: soon, fastStart: soon, fastEnd: soon.addingTimeInterval(16 * 3600), windowStart: soon.addingTimeInterval(-8 * 3600)
        )
        // Desactualizadas: el cambio fue hace 2 min.
        let past = now.addingTimeInterval(-120)
        let windowOpened = LiveActivityCue(
            kind: .fastEnds, date: past, fastStart: past.addingTimeInterval(-16 * 3600), fastEnd: past, windowEnd: past.addingTimeInterval(8 * 3600)
        )
        let fastStarted = LiveActivityCue(
            kind: .fastStarts, date: past, fastStart: past, fastEnd: past.addingTimeInterval(16 * 3600), windowStart: past.addingTimeInterval(-8 * 3600)
        )
        return [
            ("Antes de abrir la ventana", FastActivityGlance(cue: windowOpens, streak: 13, isStale: false, now: now)),
            ("Ventana abierta (desactualizada)", FastActivityGlance(cue: windowOpened, streak: 13, isStale: true, now: now)),
            ("Antes de empezar el ayuno", FastActivityGlance(cue: fastStarts, streak: nil, isStale: false, now: now)),
            ("Ayuno empezado (desactualizada)", FastActivityGlance(cue: fastStarted, streak: nil, isStale: true, now: now)),
        ]
    }

    private func section(_ title: String, _ glance: FastActivityGlance) -> some View {
        VStack(alignment: .leading, spacing: OrbitaSpace.s) {
            Text(verbatim: title)
                .orbitaText(.eyebrow)
                .foregroundStyle(.white.opacity(0.7))
            FastActivityLockScreen(glance) { doneButton }
                .frame(width: Size.lockWidth)
                .background(Color.orbita(.surface).environment(\.colorScheme, .dark))
                .clipShape(RoundedRectangle(cornerRadius: Size.lockCorner, style: .continuous))
            VStack(spacing: OrbitaSpace.m) {
                HStack(alignment: .top) {
                    FastActivityExpandedLeading(glance)
                    Spacer()
                    FastActivityExpandedTrailing(glance)
                }
                FastActivityExpandedBottom(glance) { doneButton }
            }
            .padding(OrbitaSpace.l)
            .frame(width: Size.islandWidth)
            .background(.black, in: RoundedRectangle(cornerRadius: Size.islandCorner, style: .continuous))
            HStack(spacing: OrbitaSpace.m) {
                HStack {
                    FastActivityRing(glance)
                    Spacer()
                    FastActivityCompactTrailing(glance)
                }
                .padding(.horizontal, OrbitaSpace.s)
                .frame(width: Size.compactWidth, height: Size.compactHeight)
                .background(.black, in: Capsule())
                FastActivityRing(glance)
                    .frame(width: Size.compactHeight, height: Size.compactHeight)
                    .background(.black, in: Circle())
            }
            FastActivitySmall(glance) { doneButton }
                .padding(OrbitaSpace.s)
                .frame(width: Size.watchWidth)
                .background(.black, in: RoundedRectangle(cornerRadius: Size.lockCorner, style: .continuous))
        }
    }

    private var doneButton: some View {
        Button {} label: { FastActivityDoneLabel() }
            .buttonStyle(.plain)
    }
}
#endif
