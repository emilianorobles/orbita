import OrbitaCore
import OrbitaDesign
import SwiftUI

/// El suelo de Hoy (#97, D-082): sube sobre el cielo y lleva una sola tarjeta.
/// El nivel (#28), la racha (#29) y los pilares se suman aquí, en la misma
/// columna, sin mover el dial.
struct TodayPanel: View {
    let card: TodayCard
    let openFasting: () -> Void

    var body: some View {
        VStack(spacing: OrbitaSpace.cardGap) {
            content
        }
        .padding(.horizontal, OrbitaSpace.margin)
        .padding(.top, OrbitaSpace.l)
        .padding(.bottom, OrbitaSpace.xl)
        // Crece hasta el fondo antes de pintar el panel, igual que en Ayuno.
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .floorPanel()
        .floorOverscroll()
    }

    @ViewBuilder
    private var content: some View {
        switch card {
        case .nextMilestone(let milestone, let date):
            LinkCard(
                title: Text("Sigue en tu cuerpo · aproximado"),
                icon: Self.icon(milestone.kind),
                row: BodyTimelineCard.title(milestone.kind),
                detail: Text("\(BodyTimelineCard.hours(milestone.offset)) · a las \(TodayReadout.time(date))"),
                action: openFasting
            )
        case .currentMilestone(let milestone, let date):
            LinkCard(
                title: Text("Ahora en tu cuerpo · aproximado"),
                icon: Self.icon(milestone.kind),
                row: BodyTimelineCard.title(milestone.kind),
                detail: Text("Desde las \(TodayReadout.time(date))"),
                action: openFasting
            )
        case .hours(let subject, let entries):
            HoursCard(title: Self.title(subject), entries: entries)
        case .schedules:
            LinkCard(
                title: Text("Horarios"),
                icon: "calendar",
                row: Text("Revisa tus horarios"),
                detail: Text("Están en la pestaña Ayuno."),
                action: openFasting
            )
        }
    }

    private static func title(_ subject: TodayCard.Subject) -> Text {
        switch subject {
        case .current: Text("Este ayuno")
        case .lastAndNext: Text("Tus horas")
        case .first: Text("Tu primer ayuno")
        case .next: Text("Tu siguiente ayuno")
        }
    }

    private static func icon(_ kind: BodyMilestone.Kind) -> String {
        switch kind {
        case .start: "moon"
        case .digestion: "fork.knife"
        case .reserves: "bolt"
        case .fat: "flame"
        case .goal: "checkmark"
        }
    }
}

/// Una tarjeta que se toca completa y lleva a otra pestaña.
private struct LinkCard: View {
    let title: Text
    let icon: String
    let row: Text
    let detail: Text
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            FastingCard(title: title) {
                CardRowLabel(icon: icon, title: row, detail: detail)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.orbitaPress)
        // Un solo elemento: qué es, qué dice y a dónde lleva.
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(title)
        .accessibilityValue(Text("\(row). \(detail)"))
        .accessibilityHint(Text("Abre la pestaña Ayuno"))
        .accessibilityAction(.default, action)
    }
}

/// "Tus horas": hasta tres datos en columnas; con texto de accesibilidad, uno
/// debajo del otro.
private struct HoursCard: View {
    let title: Text
    let entries: [TodayCard.Entry]
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        FastingCard(title: title) {
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: OrbitaSpace.m))
                : AnyLayout(HStackLayout(alignment: .top, spacing: OrbitaSpace.s))
            layout {
                ForEach(entries, id: \.self) { entry in
                    column(Self.fact(entry))
                }
            }
        }
    }

    private func column(_ fact: Fact) -> some View {
        VStack(alignment: .leading, spacing: OrbitaSpace.xxs) {
            Text(verbatim: fact.label)
                .orbitaText(.footnote)
                .foregroundStyle(.orbita(.inkSecondary))
            Text(verbatim: fact.value)
                .orbitaText(.glance)
                .foregroundStyle(.orbita(.ink))
                .lineLimit(1)
                .minimumScaleFactor(TodayMetrics.hoursMinimumScale)
            if let detail = fact.detail {
                Text(verbatim: detail)
                    .orbitaText(.footnote)
                    .foregroundStyle(.orbita(.inkSecondary))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: fact.label))
        .accessibilityValue(Text(verbatim: [fact.spoken, fact.detail].compactMap { $0 }.joined(separator: ", ")))
    }

    private struct Fact {
        var label: String
        var value: String
        /// Lo que dice VoiceOver en lugar de `value` ("16 horas", no "16 h").
        var spoken: String
        var detail: String?

        init(_ label: String, at date: Date) {
            self.label = label
            value = TodayReadout.time(date)
            spoken = value
            detail = TodayReadout.day(date)
        }

        init(_ label: String, lasting seconds: TimeInterval) {
            let minutes = Int(seconds / 60)
            self.label = label
            value = DialFormat.duration(minutes: minutes, width: .abbreviated)
            spoken = DialFormat.duration(minutes: minutes)
        }
    }

    private static func fact(_ entry: TodayCard.Entry) -> Fact {
        switch entry {
        case .start(let date): Fact(String(localized: "Inicio"), at: date)
        case .end(let date): Fact(String(localized: "Fin"), at: date)
        case .goal(let date): Fact(String(localized: "Meta"), at: date)
        case .nextStart(let date): Fact(String(localized: "Siguiente"), at: date)
        case .nextGoal(let date): Fact(String(localized: "Siguiente meta"), at: date)
        case .duration(let seconds): Fact(String(localized: "Duración"), lasting: seconds)
        }
    }
}

/// "Sin horario activo" no tiene botón en Pruebas: la app siempre deja al
/// menos un horario (D-004).
#Preview("Sin horario") {
    TodayPanel(card: .schedules) {}
}
