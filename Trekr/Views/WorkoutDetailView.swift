import SwiftUI
import Foundation
import UIKit
import HealthKit

struct WorkoutDetailView: View {
    let workout: HKWorkout
    @EnvironmentObject private var model: WorkoutStore

    @State private var summary: RouteSummary?
    @State private var routeMessage = "Завантажую маршрут…"

    var body: some View {
        let type = workout.workoutActivityType

        List {
            // Карта
            Section {
                if let summary, summary.hasRoute {
                    RouteMapView(id: workout.uuid, coordinates: summary.coordinates, color: UIColor(type.color))
                        .frame(height: 320)
                        .listRowInsets(EdgeInsets())
                } else {
                    HStack(spacing: 10) {
                        if summary == nil { ProgressView() }
                        Text(routeMessage).foregroundStyle(.secondary)
                    }
                }
            }

            // Головні цифри
            Section {
                HStack {
                    BigStat(title: "Дистанція", value: workout.meters.map(Fmt.distance) ?? "—")
                    BigStat(title: "Час", value: Fmt.duration(workout.duration))
                    BigStat(title: type.usesSpeed ? "Швидкість" : "Темп", value: workout.paceOrSpeed ?? "—")
                }
                .padding(.vertical, 6)
            }

            Section("Деталі") {
                InfoRow(label: "Початок", value: Fmt.date(workout.startDate))
                InfoRow(label: "Кінець", value: Fmt.date(workout.endDate))
                if let max = summary?.maxSpeedKmh {
                    InfoRow(label: "Макс. швидкість", value: String(format: "%.1f км/год", max))
                }
                if let gain = summary?.elevationGain {
                    InfoRow(label: "Набір висоти", value: String(format: "%.0f м", gain))
                }
                if let kcal = workout.kcal, kcal > 0 {
                    InfoRow(label: "Активні калорії", value: String(format: "%.0f ккал", kcal))
                }
            }

            Section("Джерело") {
                InfoRow(label: "Записано", value: workout.sourceRevision.source.name)
                // Код типу допоможе дати назви тренуванням «Інше»
                InfoRow(label: "Код типу", value: "\(type.rawValue)")
                if let n = summary?.pointCount, n > 0 {
                    InfoRow(label: "GPS-точок", value: "\(n)")
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(type.name)
        .navigationBarTitleDisplayMode(.inline)
        .task { await loadRoute() }
    }

    private func loadRoute() async {
        guard summary == nil else { return }
        do {
            let result = try await model.routeSummary(for: workout)
            summary = result
            if !result.hasRoute {
                routeMessage = "Маршруту немає (тренування без GPS або доступ до маршрутів не надано)"
            }
        } catch {
            routeMessage = "Помилка маршруту: \(error.localizedDescription)"
        }
    }
}

/// Велике число з підписом (як на картці тренування в Strava)
struct BigStat: View {
    let title: String
    let value: String

    var body: some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.headline)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
    }
}

struct InfoRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
            Spacer()
            Text(value).foregroundStyle(.secondary)
        }
    }
}
