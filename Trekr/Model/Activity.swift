import SwiftUI
import HealthKit

// MARK: - Назви, іконки та кольори видів активності

extension HKWorkoutActivityType {
    var name: String {
        switch self {
        case .running: return "Біг"
        case .walking: return "Ходьба"
        case .cycling: return "Велосипед"
        case .hiking: return "Похід"
        case .swimming: return "Плавання"
        case .rowing: return "Веслування"
        case .elliptical: return "Еліпсоїд"
        case .yoga: return "Йога"
        case .traditionalStrengthTraining, .functionalStrengthTraining: return "Силове"
        case .highIntensityIntervalTraining: return "HIIT"
        default: return "Інше"
        }
    }

    /// Символи, які є вже в iOS 15
    var icon: String {
        switch self {
        case .running: return "hare.fill"
        case .walking, .hiking: return "figure.walk"
        case .cycling: return "bicycle"
        case .swimming: return "drop.fill"
        case .traditionalStrengthTraining, .functionalStrengthTraining: return "dumbbell.fill"
        default: return "flame.fill"
        }
    }

    var color: Color {
        switch self {
        case .cycling: return .orange
        case .running: return .red
        case .walking, .hiking: return .green
        case .swimming: return .blue
        default: return .purple
        }
    }

    /// Для велосипеда показуємо швидкість, для решти — темп
    var usesSpeed: Bool { self == .cycling }
}

// MARK: - Фільтр для списку та статистики

enum ActivityFilter: String, CaseIterable, Identifiable {
    case all, cycling, running, walking, other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: return "Усі"
        case .cycling: return "Вело"
        case .running: return "Біг"
        case .walking: return "Ходьба"
        case .other: return "Інше"
        }
    }

    func matches(_ type: HKWorkoutActivityType) -> Bool {
        switch self {
        case .all: return true
        case .cycling: return type == .cycling
        case .running: return type == .running
        case .walking: return type == .walking || type == .hiking
        case .other: return ![.cycling, .running, .walking, .hiking].contains(type)
        }
    }
}

// MARK: - Зручні властивості тренування

extension HKWorkout {
    var meters: Double? { totalDistance?.doubleValue(for: .meter()) }
    var kcal: Double? { totalEnergyBurned?.doubleValue(for: .kilocalorie()) }
    var hasDistance: Bool { (meters ?? 0) > 0 }

    var paceOrSpeed: String? {
        guard let m = meters, m > 0 else { return nil }
        return workoutActivityType.usesSpeed
            ? Fmt.speed(seconds: duration, meters: m)
            : Fmt.pace(seconds: duration, meters: m)
    }
}
