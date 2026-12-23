import Foundation

/// The past 7 days of each Apple Health value next to the person's own usual. Pure and testable.
/// It only describes numbers; it never feeds into the check-in result.
///
/// "This week" is the daily average of the 7 full days ending yesterday, the same figure Apple
/// Health shows as the average in its week view. "Usual" is the daily average of the 21 days
/// before. Days without a value are left out of both, never counted as zero.
struct WeekPicture: Equatable {
    enum Relation: Equatable { case lower, about, higher }

    struct Metric: Equatable {
        var thisWeek: Double
        var usual: Double?
        var relation: Relation?
    }

    var metrics: [HealthMetric: Metric] = [:]
    /// Each shown metric's value per day of the window, oldest first: 7 entries, nil for a day
    /// without data.
    var daily: [HealthMetric: [Double?]] = [:]
    /// The first day of the window; the window ends yesterday.
    var windowStart: Date?

    init(metrics: [HealthMetric: Metric] = [:]) { self.metrics = metrics }

    init(sleep: Metric?, steps: Metric?) {
        metrics[.sleep] = sleep
        metrics[.steps] = steps
    }

    var sleep: Metric? { metrics[.sleep] }
    var steps: Metric? { metrics[.steps] }
    /// The values to show, in display order.
    var shown: [(metric: HealthMetric, value: Metric)] {
        HealthMetric.allCases.compactMap { kind in metrics[kind].map { (kind, $0) } }
    }

    /// Days in "this week": the 7 full days ending yesterday.
    static let windowDays = 7
    /// Days in "usual": the 21 days before that window.
    static let usualDays = 21
    /// Everything `make` looks at.
    static var daysNeeded: Int { windowDays + usualDays }
    /// A week needs this many days with a real value, else the metric is not shown.
    static let minimumWindowDays = 4
    /// The usual needs this many days with a real value, else there is no comparison.
    static let minimumUsualDays = 7
    /// Within 15 percent of the usual reads as "about your usual". Metrics compared by
    /// difference carry their own tolerance (see `HealthMetric.comparison`).
    static let tolerance = 0.15

    static func make(days: [HealthDay], now: Date, calendar: Calendar) -> WeekPicture {
        let today = calendar.startOfDay(for: now)
        guard let windowStart = calendar.date(byAdding: .day, value: -windowDays, to: today),
              let usualStart = calendar.date(byAdding: .day, value: -usualDays, to: windowStart)
        else { return WeekPicture() }

        // One entry per calendar day; the first one wins if a day appears twice.
        var byDay: [Date: HealthDay] = [:]
        for day in days {
            let key = calendar.startOfDay(for: day.day)
            if byDay[key] == nil { byDay[key] = day }
        }
        let window = byDay.filter { $0.key >= windowStart && $0.key < today }.map(\.value)
        let usual = byDay.filter { $0.key >= usualStart && $0.key < windowStart }.map(\.value)
        let windowDays = (0..<windowDays).compactMap { calendar.date(byAdding: .day, value: $0, to: windowStart) }

        var picture = WeekPicture()
        picture.windowStart = windowStart
        for kind in HealthMetric.allCases {
            // Values that are not finite or implausibly large count as missing days.
            func usable(_ day: HealthDay) -> Double? { day.values[kind].flatMap { HealthDay.isUsable($0) ? $0 : nil } }
            guard let value = metric(window.compactMap(usable), usual.compactMap(usable), comparison: kind.comparison)
            else { continue }
            picture.metrics[kind] = value
            picture.daily[kind] = windowDays.map { byDay[$0].flatMap(usable) }
        }
        return picture
    }

    /// Missing days are simply absent from these arrays: they are never counted as zero.
    static func metric(_ week: [Double], _ usualValues: [Double],
                       comparison: HealthMetric.Comparison = .ratio) -> Metric? {
        guard week.count >= minimumWindowDays, let thisWeek = mean(week) else { return nil }
        guard usualValues.count >= minimumUsualDays, let usual = mean(usualValues) else {
            return Metric(thisWeek: thisWeek, usual: nil, relation: nil)
        }
        let relation = switch comparison {
        case .ratio: relation(thisWeek, usual)
        case .difference(let tolerance): differenceRelation(thisWeek, usual, tolerance: tolerance)
        }
        return Metric(thisWeek: thisWeek, usual: usual, relation: relation)
    }

    static func differenceRelation(_ thisWeek: Double, _ usual: Double, tolerance: Double) -> Relation {
        let epsilon = 1e-9
        if thisWeek < usual - tolerance - epsilon { return .lower }
        if thisWeek > usual + tolerance + epsilon { return .higher }
        return .about
    }

    static func relation(_ thisWeek: Double, _ usual: Double) -> Relation? {
        guard usual > 0 else { return nil }
        let ratio = thisWeek / usual
        // A small epsilon so values exactly on the 0.85 and 1.15 boundaries read as "about".
        let epsilon = 1e-9
        if ratio < 1 - tolerance - epsilon { return .lower }
        if ratio > 1 + tolerance + epsilon { return .higher }
        return .about
    }

    /// The daily average over the days that have a value.
    static func mean(_ values: [Double]) -> Double? {
        let usable = values.filter(HealthDay.isUsable)
        return usable.isEmpty ? nil : usable.reduce(0, +) / Double(usable.count)
    }
}
