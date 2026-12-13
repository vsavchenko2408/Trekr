import Foundation
import HealthKit
import CoreLocation
import Combine

/// Єдине місце, де програма спілкується з Apple Health.
/// Завантажує тренування один раз і кешує маршрути, щоб не читати їх повторно.
@MainActor
final class WorkoutStore: ObservableObject {
    @Published private(set) var workouts: [HKWorkout] = []
    @Published private(set) var status = "Завантаження…"
    @Published private(set) var isLoading = false

    private let store = HKHealthStore()
    private var didLoad = false
    private var routeCache: [UUID: RouteSummary] = [:]

    /// Викликається при появі екрана: вантажить дані лише перший раз.
    func loadIfNeeded(limit: Int) async {
        guard !didLoad else { return }
        await reload(limit: limit)
    }

    /// Повне перезавантаження (потягнути список вниз або зміна налаштувань).
    func reload(limit: Int) async {
        guard !isLoading else { return }
        guard HKHealthStore.isHealthDataAvailable() else {
            status = "Health недоступний на цьому пристрої"
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            try await requestAccess()
            workouts = try await fetchWorkouts(limit: limit)
            didLoad = true
            status = workouts.isEmpty
                ? "Тренувань не знайдено.\nПеревір дозвіл: Health → профіль → Програми → Trekr."
                : ""
        } catch {
            status = "Помилка: \(error.localizedDescription)"
        }
    }

    /// Маршрут тренування: GPS-точки читаються один раз, далі береться з кешу.
    func routeSummary(for workout: HKWorkout) async throws -> RouteSummary {
        if let cached = routeCache[workout.uuid] { return cached }
        let locations = try await fetchRouteLocations(for: workout)
        let summary = RouteSummary(locations: locations)
        routeCache[workout.uuid] = summary
        return summary
    }

    // MARK: - HealthKit

    private func requestAccess() async throws {
        let types: Set<HKObjectType> = [
            HKObjectType.workoutType(),
            HKSeriesType.workoutRoute()
        ]
        try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Error>) in
            store.requestAuthorization(toShare: nil, read: types) { _, error in
                if let error { cont.resume(throwing: error) } else { cont.resume() }
            }
        }
    }

    private func fetchWorkouts(limit: Int) async throws -> [HKWorkout] {
        try await withCheckedThrowingContinuation { cont in
            let sort = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)
            let query = HKSampleQuery(
                sampleType: HKObjectType.workoutType(),
                predicate: nil,
                limit: limit,
                sortDescriptors: [sort]
            ) { _, samples, error in
                if let error {
                    cont.resume(throwing: error)
                } else {
                    cont.resume(returning: (samples as? [HKWorkout]) ?? [])
                }
            }
            store.execute(query)
        }
    }

    private func fetchRouteLocations(for workout: HKWorkout) async throws -> [CLLocation] {
        // 1. Об'єкти маршруту, прив'язані до тренування
        let routes: [HKWorkoutRoute] = try await withCheckedThrowingContinuation { cont in
            let query = HKSampleQuery(
                sampleType: HKSeriesType.workoutRoute(),
                predicate: HKQuery.predicateForObjects(from: workout),
                limit: HKObjectQueryNoLimit,
                sortDescriptors: nil
            ) { _, samples, error in
                if let error {
                    cont.resume(throwing: error)
                } else {
                    cont.resume(returning: (samples as? [HKWorkoutRoute]) ?? [])
                }
            }
            store.execute(query)
        }

        // 2. Точки кожного маршруту приходять порціями
        var all: [CLLocation] = []
        for route in routes {
            let points: [CLLocation] = try await withCheckedThrowingContinuation { cont in
                let box = RouteCollector()
                let query = HKWorkoutRouteQuery(route: route) { _, locations, done, error in
                    box.handle(locations: locations, done: done, error: error, continuation: cont)
                }
                store.execute(query)
            }
            all.append(contentsOf: points)
        }
        return all.sorted { $0.timestamp < $1.timestamp }
    }
}

/// HealthKit викликає обробник маршруту кілька разів на фоновому потоці,
/// тому точки збираються тут, а результат віддається рівно один раз.
nonisolated final class RouteCollector: @unchecked Sendable {
    private var locations: [CLLocation] = []
    private var finished = false
    private let lock = NSLock()

    func handle(locations new: [CLLocation]?,
                done: Bool,
                error: Error?,
                continuation: CheckedContinuation<[CLLocation], Error>) {
        lock.lock()
        defer { lock.unlock() }
        guard !finished else { return }

        if let error {
            finished = true
            continuation.resume(throwing: error)
            return
        }
        locations.append(contentsOf: new ?? [])
        if done {
            finished = true
            continuation.resume(returning: locations)
        }
    }
}
