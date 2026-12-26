import OrbitaCore
import OrbitaDesign
import SwiftUI

/// Tarjeta plana con un título en versalitas y su contenido.
struct FastingCard<Content: View>: View {
    let title: Text
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: OrbitaSpace.m) {
            title
                .orbitaText(.eyebrow)
                .foregroundStyle(.orbita(.inkSecondary))
                .accessibilityAddTraits(.isHeader)
            content
        }
        .padding(OrbitaSpace.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .surfaceFlat()
    }
}

/// Línea fina entre filas de una tarjeta.
struct CardDivider: View {
    var body: some View {
        Rectangle()
            .fill(.orbita(.hairline))
            .frame(height: OrbitaSpace.hairline)
            .accessibilityHidden(true)
    }
}

/// Una fila que se toca: ícono, título, detalle y flecha.
struct CardRow: View {
    let icon: String
    let title: Text
    let detail: Text?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            CardRowLabel(icon: icon, title: title, detail: detail)
        }
        .buttonStyle(.orbitaPress)
    }
}

/// Lo que se ve en una fila que se toca. Aparte de `CardRow` para cuando el
/// botón es la tarjeta completa (Hoy).
struct CardRowLabel: View {
    let icon: String
    let title: Text
    let detail: Text?

    var body: some View {
        HStack(spacing: OrbitaSpace.m) {
            Image(systemName: icon)
                .font(.body.weight(.semibold))
                .foregroundStyle(.orbita(.ink))
                .frame(width: FastingMetrics.iconTile, height: FastingMetrics.iconTile)
                .background(.orbita(.surfaceRaised), in: RoundedRectangle(cornerRadius: FastingMetrics.iconRadius, style: .continuous))
                // El cuadro no crece: un ícono más grande se saldría.
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: OrbitaSpace.xxs) {
                title
                    .orbitaText(.bodyEmphasized)
                    .foregroundStyle(.orbita(.ink))
                if let detail {
                    detail
                        .orbitaText(.footnote)
                        .foregroundStyle(.orbita(.inkSecondary))
                }
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.orbita(.inkSecondary))
                .accessibilityHidden(true)
        }
        .frame(minHeight: OrbitaSpace.minControl)
        .contentShape(Rectangle())
    }
}

/// La fila de cada ajuste del día, con su texto según el momento.
struct AdjustmentRow: View {
    let adjustment: FastAdjustment
    let state: TodayState
    let now: Date
    let action: () -> Void

    var body: some View {
        switch adjustment {
        case .startedLate:
            CardRow(icon: "clock.arrow.circlepath", title: Text("Empecé más tarde"), detail: Text("Mueve el inicio a tu último bocado real."), action: action)
        case .endNow(_, let credit):
            let elapsed = DialFormat.duration(minutes: Int(now.timeIntervalSince(state.occurrence?.start ?? now) / 60), width: .abbreviated)
            CardRow(
                icon: "stop.circle",
                title: Text("Terminar ahora"),
                detail: Text("Recibes crédito por \(elapsed) (\(credit.formatted(.percent.precision(.fractionLength(0))))).") ,
                action: action
            )
        case .skip:
            CardRow(icon: "moon.zzz", title: Text("Hoy no ayuno"), detail: Text("Día de descanso: tu racha no se rompe."), action: action)
        case .unskip:
            CardRow(icon: "arrow.uturn.backward", title: Text("Ayunar hoy de todos modos"), detail: Text("Deshace el día de descanso."), action: action)
        case .continuePastPlan:
            CardRow(icon: "arrow.forward.circle", title: Text("Sigo ayunando"), detail: Text("Si no has comido desde tu meta, las horas extra cuentan."), action: action)
        case .endExtra:
            CardRow(icon: "stop.circle", title: Text("Terminar ayuno"), detail: Text("Guarda tus horas extra. Terminar no quita nada."), action: action)
        }
    }
}

/// "Qué pasa en tu cuerpo": los hitos del ayuno, con los que ya pasaste
/// rellenos y los que faltan con el círculo vacío, sin atenuar el texto
/// (D-081). Las horas son aproximadas y la tarjeta lo dice.
struct BodyTimelineCard: View {
    let milestones: [BodyMilestone]
    /// Inicio del ayuno, para decir a qué hora cae cada hito.
    let start: Date

    var body: some View {
        FastingCard(title: Text("Qué pasa en tu cuerpo · aproximado")) {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(milestones.enumerated()), id: \.element.id) { index, milestone in
                    row(milestone, isLast: index == milestones.count - 1)
                }
            }
            Text("Son tiempos típicos; cada cuerpo va a su ritmo.")
                .orbitaText(.footnote)
                .foregroundStyle(.orbita(.inkSecondary))
        }
    }

    private func row(_ milestone: BodyMilestone, isLast: Bool) -> some View {
        HStack(alignment: .top, spacing: OrbitaSpace.m) {
            VStack(spacing: 0) {
                Circle()
                    .fill(.orbita(milestone.isReached ? .fast : .surfaceRaised))
                    .overlay(Circle().strokeBorder(.orbita(milestone.isReached ? .fast : .inkSecondary), lineWidth: OrbitaSpace.hairline))
                    .frame(width: FastingMetrics.dot, height: FastingMetrics.dot)
                if !isLast {
                    Rectangle()
                        .fill(.orbita(.hairline))
                        .frame(width: FastingMetrics.dotLine)
                        .frame(maxHeight: .infinity)
                }
            }
            .padding(.top, OrbitaSpace.xs)
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: OrbitaSpace.xxs) {
                Text(verbatim: "\(Self.hours(milestone.offset)) · \(TodayReadout.time(start.addingTimeInterval(milestone.offset)))")
                    .orbitaText(.footnote)
                    .monospacedDigit()
                    .foregroundStyle(.orbita(.inkSecondary))
                Self.title(milestone.kind)
                    .orbitaText(.bodyEmphasized)
                    .foregroundStyle(.orbita(.ink))
                Self.detail(milestone.kind)
                    .orbitaText(.footnote)
                    .foregroundStyle(.orbita(.inkSecondary))
            }
            .padding(.bottom, isLast ? 0 : OrbitaSpace.m)
            .accessibilityElement(children: .combine)
            .accessibilityHint(milestone.isReached ? Text("Ya llegaste") : Text("Todavía no llegas"))
        }
    }

    /// "4 h"; el inicio es "0 h".
    static func hours(_ offset: TimeInterval) -> String {
        offset < 60
            ? Duration.zero.formatted(.units(allowed: [.hours], width: .abbreviated, zeroValueUnits: .show(length: 1)))
            : DialFormat.duration(minutes: Int(offset / 60), width: .abbreviated)
    }

    static func title(_ kind: BodyMilestone.Kind) -> Text {
        switch kind {
        case .start: Text("Empieza tu ayuno")
        case .digestion: Text("Termina la digestión")
        case .reserves: Text("Usas tus reservas")
        case .fat: Text("Más grasa como energía")
        case .goal: Text("Tu meta de hoy")
        }
    }

    static func detail(_ kind: BodyMilestone.Kind) -> Text {
        switch kind {
        case .start: Text("Tu última comida.")
        case .digestion: Text("El cuerpo deja de procesar tu última comida.")
        case .reserves: Text("Bajan la insulina y el azúcar en sangre.")
        case .fat: Text("Las reservas de glucógeno van bajando.")
        case .goal: Text("Ayuno cumplido. Lo que siga es extra.")
        }
    }
}

enum FastingCardMetrics {
    static let cardMoonInset: CGFloat = 7
}

/// "¿Momento difícil?": la entrada a "Respira con la luna" mientras ayunas.
struct HardMomentCard: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: OrbitaSpace.m) {
                // Sobre un cielo nocturno chico: en modo claro la luna sola no
                // se distinguiría del fondo de la tarjeta.
                MoonSphere(angle: MoonSphere.gibbous)
                    .padding(FastingCardMetrics.cardMoonInset)
                    .background(.orbita(.glassTint), in: RoundedRectangle(cornerRadius: FastingMetrics.iconRadius, style: .continuous))
                    .frame(width: FastingMetrics.iconTile, height: FastingMetrics.iconTile)
                VStack(alignment: .leading, spacing: OrbitaSpace.xxs) {
                    Text("¿Momento difícil?")
                        .orbitaText(.bodyEmphasized)
                        .foregroundStyle(.orbita(.ink))
                    Text("Respira con la luna: en 10 minutos el antojo casi siempre mengua.")
                        .orbitaText(.footnote)
                        .foregroundStyle(.orbita(.inkSecondary))
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.orbita(.inkSecondary))
                    .accessibilityHidden(true)
            }
            .padding(OrbitaSpace.cardPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .surfaceFlat()
            .contentShape(Rectangle())
        }
        .buttonStyle(.orbitaPress)
    }
}
