import SwiftUI
import Foundation
import HealthKit

/// Період групування статистики
enum StatsPeriod: String, CaseIterable, Identifiable {
    case week, month, year
    var id: String { rawValue }

    var title: String {
        switch self {
        case .week: return "Тиждень"
        case .month: return "Місяць"
        case .year: return "Рік"
        }
    }

    var component: Calendar.Component {
        switch self {
        case .week: return .weekOfYear
        case .month: return .month
        case .year: return .year
        }
    }

    /// Скільки останніх періодів показувати на графіку
    var count: Int {
        switch self {
        case .week: return 8
        case .month: return 6
        case .year: return 4
        }
    }
}

/// Сума за один період
struct StatsBucket: Identifiable {
    let start: Date
    var meters = 0.0
    var seconds = 0.0
    var count = 0
    var id: Date { start }
}

struct StatsView: View {
    @EnvironmentObject private var model: WorkoutStore
    @State private var period: StatsPeriod = .week
    @State private var filter: ActivityFilter = .cycling
    @State private var selectedStart: Date?

    private var buckets: [StatsBucket] {
        let cal = Fmt.calendar
        guard let current = cal.dateInterval(of: period.component, for: Date())?.start else { return [] }

        // Порожні кошики для останніх N періодів (від старого до нового)
        var result: [StatsBucket] = (0..<period.count).reversed().compactMap { back in
            cal.date(byAdding: period.component, value: -back, to: current).map { StatsBucket(start: $0) }
        }
        let index = Dictionary(uniqueKeysWithValues: result.enumerated().map { ($0.element.start, $0.offset) })

        for w in model.workouts where filter.matches(w.workoutActivityType) {
            guard let start = cal.dateInterval(of: period.component, for: w.startDate)?.start,
                  let i = index[start] else { continue }
            result[i].meters += w.meters ?? 0
            result[i].seconds += w.duration
            result[i].count += 1
        }
        return result
    }

    var body: some View {
        let data = buckets
        let selected = data.first { $0.start == selectedStart } ?? data.last

        NavigationView {
            List {
                Section {
                    Picker("Період", selection: $period) {
                        ForEach(StatsPeriod.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)

                    Picker("Вид", selection: $filter) {
                        ForEach(ActivityFilter.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))

                if let selected {
                    Section(header: Text(periodLabel(selected.start, long: true))) {
                        HStack {
                            BigStat(title: "Дистанція", value: Fmt.distanceShort(selected.meters))
                            BigStat(title: "Час", value: Fmt.hoursMinutes(selected.seconds))
                            BigStat(title: "Тренувань", value: "\(selected.count)")
                        }
                        .padding(.vertical, 6)
                    }
                }

                Section(header: Text("Дистанція по періодах"),
                        footer: Text("Натисни на стовпчик, щоб побачити підсумок за той період.")) {
                    BarChart(buckets: data, selected: selected?.start, label: { periodLabel($0, long: false) }) {
                        selectedStart = $0
                    }
                    .frame(height: 200)
                    .padding(.vertical, 8)
                }

                Section(header: Text("Усього за завантажений час")) {
                    let all = model.workouts.filter { filter.matches($0.workoutActivityType) }
                    InfoRow(label: "Тренувань", value: "\(all.count)")
                    InfoRow(label: "Дистанція", value: Fmt.distanceShort(all.reduce(0) { $0 + ($1.meters ?? 0) }))
                    InfoRow(label: "Час", value: Fmt.hoursMinutes(all.reduce(0) { $0 + $1.duration }))
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Статистика")
            .onChange(of: period) { _ in selectedStart = nil }
        }
        .navigationViewStyle(.stack)
    }

    private func periodLabel(_ date: Date, long: Bool) -> String {
        let f = DateFormatter()
        f.locale = Fmt.ukrainian
        f.calendar = Fmt.calendar
        switch period {
        case .week:
            f.dateFormat = long ? "'Тиждень з' d MMMM" : "d.MM"
        case .month:
            f.dateFormat = long ? "LLLL yyyy" : "LLL"
        case .year:
            f.dateFormat = "yyyy"
        }
        return f.string(from: date)
    }
}

/// Простий стовпчиковий графік (Swift Charts доступні лише з iOS 16)
struct BarChart: View {
    let buckets: [StatsBucket]
    let selected: Date?
    let label: (Date) -> String
    let onSelect: (Date) -> Void

    var body: some View {
        let maxMeters = max(buckets.map(\.meters).max() ?? 0, 1)

        HStack(alignment: .bottom, spacing: 6) {
            ForEach(buckets) { b in
                VStack(spacing: 4) {
                    Text(b.meters > 0 ? String(format: "%.0f", b.meters / 1000) : "")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    GeometryReader { geo in
                        VStack {
                            Spacer(minLength: 0)
                            RoundedRectangle(cornerRadius: 4)
                                .fill(b.start == selected ? Color.orange : Color.orange.opacity(0.35))
                                .frame(height: max(2, geo.size.height * b.meters / maxMeters))
                        }
                    }
                    Text(label(b.start))
                        .font(.caption2)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
                .contentShape(Rectangle())
                .onTapGesture { onSelect(b.start) }
            }
        }
    }
}
