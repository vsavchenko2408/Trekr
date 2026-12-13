import SwiftUI
import Foundation

/// Головний екран з вкладками внизу.
struct RootView: View {
    @EnvironmentObject private var model: WorkoutStore
    @AppStorage(SettingsKey.loadLimit) private var loadLimit = 300

    var body: some View {
        TabView {
            WorkoutListView()
                .tabItem { Label("Тренування", systemImage: "list.bullet") }

            StatsView()
                .tabItem { Label("Статистика", systemImage: "chart.bar.fill") }

            SettingsView()
                .tabItem { Label("Налаштування", systemImage: "gearshape.fill") }
        }
        .tint(.orange)
        // Дані вантажаться один раз на запуск програми, а не при кожному поверненні на екран
        .task { await model.loadIfNeeded(limit: loadLimit) }
    }
}
