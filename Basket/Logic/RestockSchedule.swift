import Foundation

/// When restocked items come back (US-25 / US-26).
enum RestockSchedule {
    static let quickChoices = [3, 7, 10, 14]
    static let returnHour = 8

    /// 08:00 local time, `days` days after `from`.
    static func date(days: Int, from: Date, calendar: Calendar = .current) -> Date {
        let start = calendar.startOfDay(for: from)
        let day = calendar.date(byAdding: .day, value: days, to: start) ?? from
        return calendar.date(bySettingHour: returnHour, minute: 0, second: 0, of: day) ?? day
    }

    /// Items whose restock time has passed (the app brings them back if the server hasn't yet).
    static func dueItems(_ items: [Item], now: Date) -> [Item] {
        items.filter { $0.isBought && ($0.restockAt.map { $0 <= now } ?? false) }
    }

    /// "back Tue 14"
    static func backLabel(_ date: Date) -> String {
        let day = date.formatted(.dateTime.weekday(.abbreviated).day())
        return String(localized: "back \(day)")
    }
}
