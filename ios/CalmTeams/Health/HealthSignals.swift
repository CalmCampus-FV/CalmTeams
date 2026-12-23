import Foundation
import HealthKit

/// One day of Apple Health data, kept in memory only. A missing value always means "no data",
/// never zero.
struct HealthDay: Equatable {
    let day: Date            // start of day
    var values: [HealthMetric: Double] = [:]

    init(day: Date, values: [HealthMetric: Double] = [:]) {
        self.day = day
        self.values = values
    }

    init(day: Date, steps: Int?, asleepHours: Double?) {
        self.init(day: day)
        self.steps = steps
        self.asleepHours = asleepHours
    }

    /// Largest magnitude accepted from Apple Health for any daily value. Far above anything a
    /// person can produce in a day (steps, minutes, hours, beats), far below what overflows `Int`.
    static let maximumMagnitude = 10_000_000.0

    /// False for NaN, infinity and absurdly large numbers, which another app with access to
    /// Apple Health could write. Such values are treated as "no data".
    static func isUsable(_ value: Double) -> Bool {
        value.isFinite && abs(value) <= maximumMagnitude
    }

    var steps: Int? {
        get { values[.steps].flatMap { Self.isUsable($0) ? Int($0) : nil } }
        set { values[.steps] = newValue.map(Double.init) }
    }

    /// The night that ended that morning.
    var asleepHours: Double? {
        get { values[.sleep] }
        set { values[.sleep] = newValue }
    }
}

/// Source of the optional Apple Health data (see `HealthMetric`). Behind a protocol so the
/// app and the tests can run without Apple Health. Read only: nothing is ever written to Health.
/// None of these methods throws or crashes; a failure looks the same as "no data".
protocol HealthSignalProvider {
    /// False on devices without Apple Health (for example some iPads).
    var isAvailable: Bool { get }
    /// True while iOS has not shown its permission sheet for our types yet.
    func needsAuthorizationRequest() async -> Bool
    /// Shows the system sheet if iOS still needs to ask. Only ever called from a button tap.
    func requestAccess() async
    /// One entry per day for the last `days` full days, ending yesterday. Today is left out
    /// because its steps are still partial.
    func dailySummaries(days: Int) async -> [HealthDay]
}

/// Reads the `HealthMetric` types, read only and in the foreground.
///
/// For read only types iOS deliberately does not tell the app whether access was denied: a
/// denied type simply returns no samples. So "denied" and "no data" cannot be told apart, and
/// the UI must treat them the same.
final class HealthKitSignals: HealthSignalProvider {
    private let store = HKHealthStore()
    private let sleep = HKCategoryType(.sleepAnalysis)
    private let mindful = HKCategoryType(.mindfulSession)

    /// Quantity types, how a day is summed up, and the unit the app shows.
    private struct QuantityRead {
        let metric: HealthMetric
        let type: HKQuantityType
        let options: HKStatisticsOptions
        let unit: HKUnit
    }

    private static let perMinute = HKUnit.count().unitDivided(by: .minute())
    private let quantities: [QuantityRead] = [
        QuantityRead(metric: .steps, type: HKQuantityType(.stepCount), options: .cumulativeSum, unit: .count()),
        QuantityRead(metric: .exercise, type: HKQuantityType(.appleExerciseTime), options: .cumulativeSum, unit: .minute()),
        QuantityRead(metric: .daylight, type: HKQuantityType(.timeInDaylight), options: .cumulativeSum, unit: .minute()),
        QuantityRead(metric: .restingHeartRate, type: HKQuantityType(.restingHeartRate), options: .discreteAverage,
                     unit: perMinute),
        QuantityRead(metric: .heartRateVariability, type: HKQuantityType(.heartRateVariabilitySDNN),
                     options: .discreteAverage, unit: .secondUnit(with: .milli)),
    ]

    private var readTypes: Set<HKObjectType> {
        var types: Set<HKObjectType> = [sleep, mindful]
        types.formUnion(quantities.map(\.type))
        if #available(iOS 18.0, *) { types.insert(HKSampleType.stateOfMindType()) }
        return types
    }

    var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    func needsAuthorizationRequest() async -> Bool {
        guard isAvailable else { return false }
        let status = try? await store.statusForAuthorizationRequest(toShare: [], read: readTypes)
        return status == .shouldRequest
    }

    func requestAccess() async {
        guard isAvailable else { return }
        try? await store.requestAuthorization(toShare: [], read: readTypes)
    }

    func dailySummaries(days: Int) async -> [HealthDay] {
        guard isAvailable, days > 0 else { return [] }
        let calendar = Calendar.current
        let end = calendar.startOfDay(for: .now) // start of today: today is left out
        guard let start = calendar.date(byAdding: .day, value: -days, to: end) else { return [] }
        let range = HKQuery.predicateForSamples(withStart: start, end: end)

        var byDay: [Date: HealthDay] = [:]
        for offset in 0..<days {
            if let day = calendar.date(byAdding: .day, value: offset, to: start) {
                byDay[day] = HealthDay(day: day)
            }
        }

        for read in quantities {
            let query = HKStatisticsCollectionQueryDescriptor(
                predicate: .quantitySample(type: read.type, predicate: range),
                options: read.options, anchorDate: start, intervalComponents: DateComponents(day: 1))
            guard let collection = try? await query.result(for: store) else { continue }
            collection.enumerateStatistics(from: start, to: end) { stats, _ in
                let quantity = read.options == .cumulativeSum ? stats.sumQuantity() : stats.averageQuantity()
                if let quantity {
                    let value = quantity.doubleValue(for: read.unit)
                    // An implausible value counts as "no data", never as zero.
                    if HealthDay.isUsable(value) {
                        byDay[stats.startDate]?.values[read.metric] = value
                    }
                }
            }
        }

        // Sleep: a night that ends this morning belongs to today and is left out with it.
        let asleep = Set(HKCategoryValueSleepAnalysis.allAsleepValues.map(\.rawValue))
        let asleepSegments = await categorySegments(sleep, range: range) { asleep.contains($0.value) }
        let sleepSegments = asleepSegments
            .map { SleepSegment(day: calendar.startOfDay(for: $0.endDate), source: $0.source, hours: $0.hours) }
        for (day, hours) in SleepSegment.nightlyTotals(sleepSegments) where byDay[day] != nil {
            byDay[day]?.asleepHours = hours
        }

        // How regular sleep was: from the same asleep samples, nothing new is read.
        let periods = asleepSegments.map { SleepRegularity.Period(start: $0.startDate, end: $0.endDate, source: $0.source) }
        let shifts = SleepRegularity.nightlyShifts(SleepRegularity.midpoints(periods, calendar: calendar), calendar: calendar)
        for (day, minutes) in shifts where byDay[day] != nil {
            byDay[day]?.values[.sleepRegularity] = minutes
        }

        // Mindful minutes, counted on the day a session started, without double counting sources.
        let mindfulSegments = await categorySegments(mindful, range: range) { _ in true }
            .map { SleepSegment(day: calendar.startOfDay(for: $0.startDate), source: $0.source, hours: $0.hours) }
        for (day, hours) in SleepSegment.nightlyTotals(mindfulSegments) where byDay[day] != nil {
            byDay[day]?.values[.mindful] = hours * 60
        }

        // State of Mind: the average valence (-1 to 1) of what the person logged that day.
        if #available(iOS 18.0, *) {
            let query = HKSampleQueryDescriptor(predicates: [.stateOfMind(range)],
                                                sortDescriptors: [SortDescriptor(\.startDate)])
            if let samples = try? await query.result(for: store) {
                let perDay = Dictionary(grouping: samples) { calendar.startOfDay(for: $0.startDate) }
                for (day, logs) in perDay where byDay[day] != nil && !logs.isEmpty {
                    let valence = logs.map(\.valence).reduce(0, +) / Double(logs.count)
                    if HealthDay.isUsable(valence) { byDay[day]?.values[.stateOfMind] = valence }
                }
            }
        }

        return byDay.values.sorted { $0.day < $1.day }
    }

    private struct Segment {
        let startDate: Date
        let endDate: Date
        let source: String
        var hours: Double { endDate.timeIntervalSince(startDate) / 3600 }
    }

    private func categorySegments(_ type: HKCategoryType, range: NSPredicate,
                                  keep: (HKCategorySample) -> Bool) async -> [Segment] {
        let query = HKSampleQueryDescriptor(predicates: [.categorySample(type: type, predicate: range)],
                                            sortDescriptors: [SortDescriptor(\.startDate)])
        guard let samples = try? await query.result(for: store) else { return [] }
        return samples.filter(keep).map {
            Segment(startDate: $0.startDate, endDate: $0.endDate, source: $0.sourceRevision.source.bundleIdentifier)
        }
    }
}

/// For previews, unit tests and devices without Apple Health: no data at all.
struct NoHealthSignals: HealthSignalProvider {
    var isAvailable: Bool { false }
    func needsAuthorizationRequest() async -> Bool { false }
    func requestAccess() async {}
    func dailySummaries(days: Int) async -> [HealthDay] { [] }
}
