import OrbitaCore
import OrbitaDesign
import SwiftUI

/// La tarjeta de arriba del historial: promedio, cumplidos y total del
/// periodo, y una barra por día. Sin XP hasta M3 (D-070).
struct HistorySummaryCard: View {
    let summary: HistorySummary
    let period: HistoryModel.Period

    var body: some View {
        FastingCard(title: title) {
            if summary.isEmpty {
                Text("Tu gráfica aparece con el primer ayuno.")
                    .orbitaText(.body)
                    .foregroundStyle(.orbita(.inkSecondary))
            } else {
                stats
                HistoryBars(summary: summary, period: period)
                legend
            }
        }
    }

    private var title: Text {
        guard let first = summary.days.first?.day, let last = summary.days.last?.day else { return Text("Últimos días") }
        let range = HistoryFormat.range(first, last)
        switch period {
        case .week: return Text("Últimos 7 días · \(range)")
        case .month: return Text("Últimos 30 días · \(range)")
        }
    }

    // MARK: - Números

    private var stats: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top, spacing: OrbitaSpace.l) { statItems }
            VStack(alignment: .leading, spacing: OrbitaSpace.m) { statItems }
        }
    }

    @ViewBuilder
    private var statItems: some View {
        stat(
            value: HistoryFormat.hours(summary.averageHours ?? 0),
            unit: Text("h"),
            label: Text("promedio"),
            numeric: summary.averageHours ?? 0
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Promedio"))
        .accessibilityValue(Text("\(HistoryFormat.hours(summary.averageHours ?? 0)) horas"))

        stat(
            value: summary.completedCount.formatted(),
            unit: Text("de \(summary.fastCount)"),
            label: Text("cumplidos"),
            numeric: Double(summary.completedCount)
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Cumplidos"))
        .accessibilityValue(Text("\(summary.completedCount) de \(summary.fastCount)"))

        stat(
            value: summary.totalHours.formatted(.number.precision(.fractionLength(0))),
            unit: Text("h"),
            label: Text("en total"),
            numeric: summary.totalHours.rounded()
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("En total"))
        .accessibilityValue(Text("\(summary.totalHours.formatted(.number.precision(.fractionLength(0)))) horas"))
    }

    private func stat(value: String, unit: Text, label: Text, numeric: Double) -> some View {
        VStack(alignment: .leading, spacing: OrbitaSpace.xxs) {
            HStack(alignment: .firstTextBaseline, spacing: OrbitaSpace.xs) {
                Text(verbatim: value)
                    .font(.largeTitle.weight(.semibold))
                    .monospacedDigit()
                    .orbitaNumeric(value: numeric)
                    .foregroundStyle(.orbita(.ink))
                unit
                    .orbitaText(.footnote)
                    .foregroundStyle(.orbita(.inkSecondary))
            }
            label
                .orbitaText(.footnote)
                .foregroundStyle(.orbita(.inkSecondary))
        }
    }

    // MARK: - Leyenda

    private var legend: some View {
        VStack(alignment: .leading, spacing: OrbitaSpace.s) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: OrbitaSpace.m) { legendItems }
                VStack(alignment: .leading, spacing: OrbitaSpace.s) { legendItems }
            }
            if let goal = summary.goalHours {
                HStack(spacing: OrbitaSpace.s) {
                    DashedLine()
                        .stroke(.orbita(.inkSecondary), style: HistoryMetrics.dash)
                        .frame(width: HistoryMetrics.swatch * 1.5, height: OrbitaSpace.hairline)
                    Text("Meta \(HistoryFormat.duration(goal * 3600))")
                }
            }
        }
        .orbitaText(.footnote)
        .foregroundStyle(.orbita(.inkSecondary))
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var legendItems: some View {
        legendItem(Text("Cumplido")) {
            RoundedRectangle(cornerRadius: HistoryMetrics.swatchRadius).fill(.orbita(.fast))
        }
        legendItem(Text("Horas extra")) {
            RoundedRectangle(cornerRadius: HistoryMetrics.swatchRadius).fill(.orbita(.starDeep))
        }
        legendItem(Text("Terminado antes")) {
            RoundedRectangle(cornerRadius: HistoryMetrics.swatchRadius)
                .strokeBorder(.orbita(.fast), lineWidth: OrbitaSpace.selectedBorder)
        }
    }

    private func legendItem(_ label: Text, @ViewBuilder swatch: () -> some View) -> some View {
        HStack(spacing: OrbitaSpace.xs) {
            swatch().frame(width: HistoryMetrics.swatch, height: HistoryMetrics.swatch)
            label
        }
    }
}

/// Una barra por día del periodo, del más viejo (izquierda) a hoy (derecha).
/// Lleno es cumplido; dorado arriba de la meta, horas extra (la misma
/// estela dorada de Hoy, D-068); hueco, terminado antes.
struct HistoryBars: View {
    let summary: HistorySummary
    let period: HistoryModel.Period

    @Environment(\.dynamicTypeSize) private var typeSize
    /// Alto de una cifra de arriba de las barras.
    @ScaledMetric(relativeTo: .footnote) private var valueHeight = HistoryMetrics.valueHeight

    var body: some View {
        let scale = Self.scale(summary)
        VStack(spacing: OrbitaSpace.s) {
            ZStack(alignment: .bottom) {
                HStack(alignment: .bottom, spacing: spacing) {
                    ForEach(summary.days) { day in
                        bar(day, scale: scale)
                    }
                }
                if let goal = summary.goalHours {
                    GeometryReader { geo in
                        DashedLine()
                            .stroke(.orbita(.inkSecondary), style: HistoryMetrics.dash)
                            .frame(height: OrbitaSpace.hairline)
                            // Desde abajo: las barras miden contra `chartHeight`.
                            .offset(y: geo.size.height - HistoryMetrics.chartHeight * goal / scale)
                    }
                    .accessibilityHidden(true)
                }
            }
            .frame(height: HistoryMetrics.chartHeight + (showsValues ? HistoryMetrics.valueSpace : 0))
            .orbitaAnimation(.reveal, value: summary)

            HStack(spacing: spacing) {
                ForEach(Array(summary.days.enumerated()), id: \.element.id) { index, day in
                    Text(verbatim: label(day, index: index))
                        .orbitaText(.footnote)
                        .foregroundStyle(.orbita(.inkSecondary))
                        .lineLimit(1)
                        .fixedSize()
                        .frame(maxWidth: .infinity)
                }
            }
            .accessibilityHidden(true)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Horas de ayuno por día"))
    }

    private var spacing: CGFloat {
        period == .week ? OrbitaSpace.s : OrbitaSpace.xxs
    }

    /// Los números arriba de cada barra solo caben con 7 días y texto normal.
    private var showsValues: Bool {
        period == .week && !typeSize.isAccessibilitySize
    }

    private func label(_ day: HistoryDay, index: Int) -> String {
        switch period {
        case .week:
            return HistoryFormat.weekdayLetter(day.day)
        case .month:
            // Uno cada siete, contando desde hoy hacia atrás.
            return (summary.days.count - 1 - index) % 7 == 0 ? HistoryFormat.dayNumber(day.day) : ""
        }
    }

    @ViewBuilder
    private func bar(_ day: HistoryDay, scale: Double) -> some View {
        VStack(spacing: OrbitaSpace.xxs) {
            Spacer(minLength: 0)
            if showsValues, day.hours > 0 {
                Text(verbatim: HistoryFormat.hours(day.hours))
                    .orbitaText(.footnote)
                    .monospacedDigit()
                    .foregroundStyle(.orbita(.inkSecondary))
                    .lineLimit(1)
                    .fixedSize()
                    // Si la línea de meta le pasaría por encima, sube hasta
                    // quedar arriba de ella, a la altura de los cumplidos.
                    .padding(.bottom, BarValue.lift(
                        bar: barHeight(day, scale: scale),
                        line: summary.goalHours.map { HistoryMetrics.chartHeight * $0 / scale },
                        value: valueHeight + OrbitaSpace.xxs
                    ))
            }
            shape(day, scale: scale)
                .frame(maxWidth: .infinity)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: HistoryFormat.dayLong(day.day)))
        .accessibilityValue(value(day))
    }

    private func barHeight(_ day: HistoryDay, scale: Double) -> Double {
        let height = HistoryMetrics.chartHeight * day.hours / scale
        return day.outcome == .endedEarly ? max(HistoryMetrics.emptyBar, height) : height
    }

    @ViewBuilder
    private func shape(_ day: HistoryDay, scale: Double) -> some View {
        let height = HistoryMetrics.chartHeight
        let radius = period == .week ? HistoryMetrics.barRadius : HistoryMetrics.thinBarRadius
        switch day.outcome {
        case .completed?:
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(.orbita(.fast))
                .frame(height: barHeight(day, scale: scale))
        case .extra?:
            let goal = min(day.goalHours, day.hours)
            VStack(spacing: 0) {
                Rectangle().fill(.orbita(.starDeep))
                    .frame(height: height * (day.hours - goal) / scale)
                Rectangle().fill(.orbita(.fast))
                    .frame(height: height * goal / scale)
            }
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
        case .endedEarly?:
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(.orbita(.surfaceRaised))
                .strokeBorder(.orbita(.fast), lineWidth: period == .week ? OrbitaSpace.selectedBorder : OrbitaSpace.hairline)
                .frame(height: barHeight(day, scale: scale))
        case .notFasted?, nil:
            // Sin ayuno: una marca baja, para que el día no parezca faltante.
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(.orbita(.surfaceRaised))
                .frame(height: HistoryMetrics.emptyBar)
        }
    }

    private func value(_ day: HistoryDay) -> Text {
        let hours = HistoryFormat.hours(day.hours)
        switch day.outcome {
        case .completed?: return Text("\(hours) horas, cumplido")
        case .extra?: return Text("\(hours) horas, con horas extra")
        case .endedEarly?: return Text("\(hours) horas, terminado antes")
        case .notFasted?: return Text("No ayunaste")
        case nil: return Text("Sin ayuno")
        }
    }

    /// La altura que llena la gráfica: el día más largo o la meta, con aire arriba.
    static func scale(_ summary: HistorySummary) -> Double {
        let top = max(summary.days.map(\.hours).max() ?? 0, summary.goalHours ?? 0, 1)
        return top * HistoryMetrics.headroom
    }
}

/// Una línea horizontal para la meta.
struct DashedLine: Shape {
    nonisolated func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        return path
    }
}

/// Medidas del historial que no son tokens generales.
enum HistoryMetrics {
    /// Alto del área de barras.
    static let chartHeight: CGFloat = 140
    /// Alto de un número de arriba de las barras (Footnote, tamaño normal).
    static let valueHeight: CGFloat = 18
    /// Espacio extra para los números de arriba de las barras.
    static let valueSpace: CGFloat = 22
    /// Aire arriba de la barra más alta.
    static let headroom: Double = 1.1
    /// Alto de un día sin ayuno.
    static let emptyBar: CGFloat = 6
    static let barRadius: CGFloat = 8
    static let thinBarRadius: CGFloat = 3
    /// Cuadro de cada color en la leyenda.
    static let swatch: CGFloat = 12
    static let swatchRadius: CGFloat = 3
    /// La línea punteada de la meta.
    static let dash = StrokeStyle(lineWidth: 1, dash: [4, 4])
    /// Barra de inicio a fin en el detalle.
    static let detailBar: CGFloat = 10
}
