import Foundation

public struct DaySection: Identifiable, Equatable, Sendable {
    public let id: String
    public let title: String
    public let items: [ClipItem]

    public init(id: String, title: String, items: [ClipItem]) {
        self.id = id
        self.title = title
        self.items = items
    }
}

/// Pure functions over the history list: grouping, search, retention.
public enum History {
    public static func filtered(_ items: [ClipItem], filter: ClipFilter, query: String) -> [ClipItem] {
        let q = query.trimmingCharacters(in: .whitespaces)
        return items.filter { item in
            filter.matches(item) && (q.isEmpty || item.searchableText.localizedCaseInsensitiveContains(q))
        }
    }

    /// Pinned items first, then one section per day, newest first.
    public static func sections(_ items: [ClipItem], now: Date = Date(), calendar: Calendar = .current) -> [DaySection] {
        var result: [DaySection] = []
        let pinned = items.filter(\.pinned)
        if !pinned.isEmpty { result.append(DaySection(id: "pinned", title: "Pinned", items: pinned)) }
        var order: [Date] = []
        var byDay: [Date: [ClipItem]] = [:]
        for item in items where !item.pinned {
            let day = calendar.startOfDay(for: item.createdAt)
            if byDay[day] == nil { order.append(day) }
            byDay[day, default: []].append(item)
        }
        for day in order.sorted(by: >) {
            result.append(DaySection(id: "\(day.timeIntervalSince1970)", title: dayTitle(day, now: now, calendar: calendar), items: byDay[day] ?? []))
        }
        return result
    }

    public static func dayTitle(_ date: Date, now: Date = Date(), calendar: Calendar = .current) -> String {
        if calendar.isDate(date, inSameDayAs: now) { return "Today" }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now), calendar.isDate(date, inSameDayAs: yesterday) { return "Yesterday" }
        let f = DateFormatter()
        f.calendar = calendar
        f.locale = Locale(identifier: "en_US_POSIX")
        let daysAgo = calendar.dateComponents([.day], from: calendar.startOfDay(for: date), to: calendar.startOfDay(for: now)).day ?? 0
        f.dateFormat = daysAgo < 7 ? "EEEE" : "d MMM"
        return f.string(from: date)
    }

    /// Item counts per day for the last `days` days, oldest first, today last.
    public static func dailyCounts(_ items: [ClipItem], days: Int, now: Date = Date(), calendar: Calendar = .current) -> [Int] {
        let today = calendar.startOfDay(for: now)
        var counts = Array(repeating: 0, count: days)
        for item in items {
            let d = calendar.dateComponents([.day], from: calendar.startOfDay(for: item.createdAt), to: today).day ?? .max
            if d >= 0 && d < days { counts[days - 1 - d] += 1 }
        }
        return counts
    }

    /// Items older than the retention window, except pinned items and favorites.
    public static func expired(_ items: [ClipItem], days: Int, now: Date = Date()) -> [ClipItem] {
        let cutoff = now.addingTimeInterval(-Double(days) * 86_400)
        return items.filter { !$0.pinned && !$0.favorite && $0.createdAt < cutoff }
    }

    /// Short time label: "now", "12 min", "3 h" today, otherwise "21:40".
    public static func timeLabel(_ date: Date, now: Date = Date(), calendar: Calendar = .current) -> String {
        let seconds = now.timeIntervalSince(date)
        if calendar.isDate(date, inSameDayAs: now) {
            if seconds < 60 { return "now" }
            if seconds < 3600 { return "\(Int(seconds / 60)) min" }
            return "\(Int(seconds / 3600)) h"
        }
        let f = DateFormatter()
        f.calendar = calendar
        f.dateFormat = "HH:mm"
        return f.string(from: date)
    }
}
