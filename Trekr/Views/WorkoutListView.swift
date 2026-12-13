import SwiftUI
import Foundation
import HealthKit

struct WorkoutListView: View {
    @EnvironmentObject private var model: WorkoutStore
    @AppStorage(SettingsKey.listFilter) private var filter: ActivityFilter = .all
    @AppStorage(SettingsKey.hideNoDistance) private var hideNoDistance = false
    @AppStorage(SettingsKey.loadLimit) private var loadLimit = 300

    private var visible: [HKWorkout] {
        model.workouts.filter { w in
            filter.matches(w.workoutActivityType) && (!hideNoDistance || w.hasDistance)
        }
    }

    var body: some View {
        NavigationView {
            List {
                Section {
                    Picker("Вид", selection: $filter) {
                        ForEach(ActivityFilter.allCases) { f in
                            Text(f.title).tag(f)
                        }
                    }
                    .pickerStyle(.segmented)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                }

                Section {
                    ForEach(visible, id: \.uuid) { workout in
                        NavigationLink(destination: WorkoutDetailView(workout: workout)) {
                            WorkoutRow(workout: workout)
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .overlay {
                if visible.isEmpty {
                    if model.isLoading {
                        ProgressView("Завантаження…")
                    } else {
                        Text(model.workouts.isEmpty ? model.status : "Немає тренувань цього виду")
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.secondary)
                            .padding()
                    }
                }
            }
            .navigationTitle("Тренування")
            .refreshable { await model.reload(limit: loadLimit) }   // потягни вниз, щоб оновити
        }
        .navigationViewStyle(.stack)
    }
}

struct WorkoutRow: View {
    let workout: HKWorkout

    var body: some View {
        let type = workout.workoutActivityType
        HStack(spacing: 14) {
            Image(systemName: type.icon)
                .font(.title3)
                .foregroundColor(.white)
                .frame(width: 40, height: 40)
                .background(type.color, in: Circle())

            VStack(alignment: .leading, spacing: 3) {
                Text(type.name)
                    .font(.headline)
                Text(Fmt.date(workout.startDate))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 3) {
                if let m = workout.meters, m > 0 {
                    Text(Fmt.distance(m)).font(.headline)
                }
                Text(Fmt.duration(workout.duration))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }
}
