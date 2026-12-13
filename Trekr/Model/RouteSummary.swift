import Foundation
import CoreLocation

/// Підсумок GPS-маршруту, порахований один раз після завантаження.
/// Раніше ці числа перераховувались при кожному перемальовуванні екрана.
struct RouteSummary {
    /// Спрощений трек для карти (не більше ~1500 точок — карта малює швидше)
    let coordinates: [CLLocationCoordinate2D]
    let maxSpeedKmh: Double?
    let elevationGain: Double?
    let pointCount: Int

    var hasRoute: Bool { coordinates.count > 1 }

    init(locations: [CLLocation]) {
        pointCount = locations.count
        coordinates = Self.simplify(locations.map(\.coordinate), maxPoints: 1500)

        // Максимальна швидкість (від'ємна = невідомо)
        let speeds = locations.map(\.speed).filter { $0 >= 0 }
        if let max = speeds.max(), max > 0 {
            maxSpeedKmh = max * 3.6
        } else {
            maxSpeedKmh = nil
        }

        // Набір висоти; коливання до 1 м вважаємо шумом GPS
        let alts = locations.filter { $0.verticalAccuracy >= 0 }.map(\.altitude)
        if alts.count > 1 {
            var gain = 0.0
            var base = alts[0]
            for a in alts.dropFirst() {
                if a - base > 1 { gain += a - base; base = a }
                else if a < base { base = a }
            }
            elevationGain = gain
        } else {
            elevationGain = nil
        }
    }

    /// Беремо кожну n-ту точку, завжди залишаючи першу та останню.
    private static func simplify(_ coords: [CLLocationCoordinate2D], maxPoints: Int) -> [CLLocationCoordinate2D] {
        guard coords.count > maxPoints, let last = coords.last else { return coords }
        let step = Int((Double(coords.count) / Double(maxPoints)).rounded(.up))
        var result = stride(from: 0, to: coords.count, by: step).map { coords[$0] }
        result.append(last)
        return result
    }
}
