import SwiftUI
import Foundation

struct SettingsView: View {
    @EnvironmentObject private var model: WorkoutStore
    @AppStorage(SettingsKey.loadLimit) private var loadLimit = 300
    @AppStorage(SettingsKey.hideNoDistance) private var hideNoDistance = false

    private var version: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "?"
        return "\(v) (\(b))"
    }

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Дані"),
                        footer: Text("Більше тренувань — довша статистика, але повільніше завантаження.")) {
                    Picker("Завантажувати тренувань", selection: $loadLimit) {
                        Text("100").tag(100)
                        Text("300").tag(300)
                        Text("1000").tag(1000)
                        Text("Усі").tag(HKObjectQueryNoLimitValue)
                    }
                    Toggle("Ховати тренування без дистанції", isOn: $hideNoDistance)

                    Button {
                        Task { await model.reload(limit: loadLimit) }
                    } label: {
                        HStack {
                            Text("Оновити зараз")
                            Spacer()
                            if model.isLoading { ProgressView() }
                        }
                    }
                    .disabled(model.isLoading)

                    InfoRow(label: "Завантажено", value: "\(model.workouts.count)")
                }

                Section(header: Text("Доступ до Health"),
                        footer: Text("Дозволи змінюються в програмі Здоров'я: профіль → Програми → Trekr. Trekr тільки читає дані й нічого не записує та нікуди не надсилає.")) {
                    Label("Тренування", systemImage: "figure.walk")
                    Label("Маршрути тренувань", systemImage: "map")
                }

                Section(header: Text("Про програму")) {
                    InfoRow(label: "Версія", value: version)
                    Link(destination: URL(string: "https://github.com/vsavchenko2408/trekr")!) {
                        Label("Код на GitHub", systemImage: "chevron.left.forwardslash.chevron.right")
                    }
                }
            }
            .navigationTitle("Налаштування")
            .onChange(of: loadLimit) { newValue in
                Task { await model.reload(limit: newValue) }
            }
        }
        .navigationViewStyle(.stack)
    }
}

/// HKObjectQueryNoLimit (= 0) як звичайне Int для Picker
let HKObjectQueryNoLimitValue = 0
