import Foundation

struct SleepSegment: Equatable {
    let day: Date
    let source: String
    let hours: Double

    /// Total time per day (sleep per night, also mindful minutes). When several sources recorded the same night
    /// (Watch + WHOOP + iPhone), adding them up would double count, so per
    /// night we take the single source with the most recorded sleep.
    static func nightlyTotals(_ segments: [SleepSegment]) -> [Date: Double] {
        var perSource: [Date: [String: Double]] = [:]
        for s in segments {
            perSource[s.day, default: [:]][s.source, default: 0] += s.hours
        }
        return perSource.mapValues { $0.values.max() ?? 0 }
    }
}

/// How regular sleep was: how far the middle of the night moved from one night to the next.
/// Pure and testable. Research in students finds that irregular sleep goes with worse mood about
/// as much as short sleep does, and that it is a separate thing from how long someone sleeps.
enum SleepRegularity {
    /// One asleep period with its clock times.
    struct Period: Equatable {
        let start: Date
        let end: Date
        let source: String
    }

    /// Only periods whose middle falls between 18:00 the evening before and 15:00 count as the
    /// night, so an afternoon nap does not move it.
    static let eveningHour = 18
    static let afternoonHour = 15

    /// The middle of each night's sleep, in minutes after midnight on the day the night ended
    /// (negative before midnight), keyed by that day. A night uses the one source that recorded
    /// the most sleep, as for the totals, and each period counts by its length.
    static func midpoints(_ periods: [Period], calendar: Calendar) -> [Date: Double] {
        var perNight: [Date: [String: [Period]]] = [:]
        for period in periods where period.end > period.start {
            let middle = period.start.addingTimeInterval(period.end.timeIntervalSince(period.start) / 2)
            // The night a period belongs to: the day it ends, or the next day if it is in the evening.
            let sameDay = calendar.startOfDay(for: middle)
            let hour = calendar.component(.hour, from: middle)
            let night: Date
            if hour >= eveningHour {
                guard let next = calendar.date(byAdding: .day, value: 1, to: sameDay) else { continue }
                night = next
            } else if hour < afternoonHour {
                night = sameDay
            } else {
                continue // an afternoon nap
            }
            perNight[night, default: [:]][period.source, default: []].append(period)
        }

        var result: [Date: Double] = [:]
        for (night, sources) in perNight {
            guard let chosen = sources.values.max(by: { hours($0) < hours($1) }), hours(chosen) > 0
            else { continue }
            var weighted = 0.0
            var total = 0.0
            for period in chosen {
                let length = period.end.timeIntervalSince(period.start)
                let middle = period.start.addingTimeInterval(length / 2)
                weighted += clockMinutes(middle, night: night, calendar: calendar) * length
                total += length
            }
            result[night] = weighted / total
        }
        return result
    }

    /// For each night, how many minutes its middle moved from the night before. A night without
    /// the night before has no value: a gap, never zero.
    static func nightlyShifts(_ midpoints: [Date: Double], calendar: Calendar) -> [Date: Double] {
        var result: [Date: Double] = [:]
        for (night, middle) in midpoints {
            guard let before = calendar.date(byAdding: .day, value: -1, to: night),
                  let previous = midpoints[before] else { continue }
            result[night] = abs(middle - previous)
        }
        return result
    }

    private static func hours(_ periods: [Period]) -> Double {
        periods.reduce(0) { $0 + $1.end.timeIntervalSince($1.start) } / 3600
    }

    /// Clock time in minutes after midnight on `night`, negative for the evening before. Uses
    /// the clock, so a change to or from summer time does not look like a shift.
    private static func clockMinutes(_ date: Date, night: Date, calendar: Calendar) -> Double {
        let parts = calendar.dateComponents([.hour, .minute, .second], from: date)
        let minutes = Double((parts.hour ?? 0) * 60 + (parts.minute ?? 0)) + Double(parts.second ?? 0) / 60
        return calendar.startOfDay(for: date) < night ? minutes - 24 * 60 : minutes
    }
}
