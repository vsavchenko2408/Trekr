import Foundation

/// Форматування чисел і дат українською — незалежно від мови проєкту.
enum Fmt {
    static let ukrainian = Locale(identifier: "uk_UA")

    /// Календар, у якому тиждень починається з понеділка
    static let calendar: Calendar = {
        var cal = Calendar(identifier: .gregorian)
        cal.locale = ukrainian
        cal.firstWeekday = 2
        return cal
    }()

    private static let dateTimeStyle = Date.FormatStyle.dateTime
        .day().month(.abbreviated).year().hour().minute()
        .locale(ukrainian)

    static func date(_ d: Date) -> String {
        d.formatted(dateTimeStyle)
    }

    static func duration(_ seconds: TimeInterval) -> String {
        let t = Int(seconds)
        let h = t / 3600, m = (t % 3600) / 60, s = t % 60
        return h > 0
            ? String(format: "%d:%02d:%02d", h, m, s)
            : String(format: "%d:%02d", m, s)
    }

    /// Тривалість для підсумків: «12 год 05 хв»
    static func hoursMinutes(_ seconds: TimeInterval) -> String {
        let t = Int(seconds)
        let h = t / 3600, m = (t % 3600) / 60
        return h > 0 ? String(format: "%d год %02d хв", h, m) : "\(m) хв"
    }

    static func distance(_ meters: Double) -> String {
        String(format: "%.2f км", meters / 1000)
    }

    static func distanceShort(_ meters: Double) -> String {
        let km = meters / 1000
        return km >= 100 ? String(format: "%.0f км", km) : String(format: "%.1f км", km)
    }

    static func pace(seconds: TimeInterval, meters: Double) -> String {
        guard meters > 0 else { return "—" }
        let secPerKm = Int(seconds / (meters / 1000))
        return String(format: "%d:%02d /км", secPerKm / 60, secPerKm % 60)
    }

    static func speed(seconds: TimeInterval, meters: Double) -> String {
        guard seconds > 0 else { return "—" }
        return String(format: "%.1f км/год", (meters / 1000) / (seconds / 3600))
    }
}
