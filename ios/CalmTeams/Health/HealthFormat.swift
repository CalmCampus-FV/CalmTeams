import Foundation

/// Turns Apple Health numbers into short, rounded, localised text. Pure and testable.
enum HealthFormat {
    /// `value / step` rounded, times `step`, as an `Int`. Never traps: NaN, infinity and huge
    /// values are limited to the accepted range first.
    private static func roundedInt(_ value: Double, toNearest step: Int) -> Int {
        guard value.isFinite else { return 0 }
        let limit = HealthDay.maximumMagnitude
        let limited = min(max(value, -limit), limit)
        return Int((limited / Double(step)).rounded()) * step
    }

    /// "6 h 45 min", rounded to the nearest 5 minutes.
    static func sleep(hours: Double, language: AppLanguage) -> String {
        let minutes = roundedInt(hours.isFinite ? hours * 60 : 0, toNearest: 5)
        return String(format: S.healthHoursMinutes.text(language), locale: language.locale,
                      minutes / 60, minutes % 60)
    }

    /// "7,210" in English, rounded to the nearest ten, with the language's thousands separator.
    static func steps(_ count: Double, language: AppLanguage) -> String {
        let rounded = roundedInt(count, toNearest: 10)
        let formatter = NumberFormatter()
        formatter.locale = language.locale
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = true
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: rounded)) ?? String(rounded)
    }

    static func relation(_ relation: WeekPicture.Relation) -> S {
        switch relation {
        case .lower: .healthLower
        case .about: .healthAbout
        case .higher: .healthHigher
        }
    }

    static func relation(_ relation: WeekPicture.Relation, for metric: HealthMetric) -> S {
        switch (metric, relation) {
        case (_, .about): .healthAbout
        case (.stateOfMind, .lower): .healthMoodLower
        case (.stateOfMind, .higher): .healthMoodHigher
        case (.sleepRegularity, .lower): .healthRegularityLower
        case (.sleepRegularity, .higher): .healthRegularityHigher
        default: self.relation(relation)
        }
    }

    /// "35 min" or "1 h 10 min", rounded to the nearest 5 minutes.
    static func duration(minutes: Double, language: AppLanguage) -> String {
        let rounded = roundedInt(minutes, toNearest: 5)
        if rounded < 60 {
            return String(format: S.healthMinutes.text(language), locale: language.locale, String(rounded))
        }
        return String(format: S.healthHoursMinutes.text(language), locale: language.locale, rounded / 60, rounded % 60)
    }

    /// The sentence a value sits in, for example "Steps: about %@ a day".
    static func line(_ metric: HealthMetric) -> S {
        switch metric {
        case .sleep: .healthSleepLine
        case .sleepRegularity: .healthRegularityLine
        case .steps: .healthStepsLine
        case .exercise: .healthExerciseLine
        case .daylight: .healthDaylightLine
        case .mindful: .healthMindfulLine
        case .restingHeartRate: .healthRestingLine
        case .heartRateVariability: .healthVariabilityLine
        case .stateOfMind: .healthMoodLine
        }
    }

    static func usualLine(_ metric: HealthMetric) -> S {
        metric == .stateOfMind ? .healthMoodUsualLine : .healthUsualLine
    }

    /// One value, rounded and with its unit, in the person's language.
    static func value(_ metric: HealthMetric, _ value: Double, language: AppLanguage) -> String {
        func unit(_ key: S, _ number: String) -> String {
            String(format: key.text(language), locale: language.locale, number)
        }
        switch metric {
        case .sleep: return sleep(hours: value, language: language)
        case .sleepRegularity: return duration(minutes: value, language: language)
        case .steps: return steps(value, language: language)
        case .exercise, .daylight, .mindful:
            return unit(.healthMinutes, number(value.rounded(), fractionDigits: 0, language: language))
        case .restingHeartRate:
            return unit(.healthBeatsPerMinute, number(value.rounded(), fractionDigits: 0, language: language))
        case .heartRateVariability:
            return unit(.healthMilliseconds, number(value.rounded(), fractionDigits: 0, language: language))
        case .stateOfMind:
            return mood(valence: value).text(language)
        }
    }

    /// Apple's seven valence classes, from very unpleasant to very pleasant: -1 to 1 cut into
    /// seven equal parts.
    static func mood(valence: Double) -> S {
        let labels: [S] = [.healthMood1, .healthMood2, .healthMood3, .healthMood4, .healthMood5, .healthMood6, .healthMood7]
        let clamped = valence.isFinite ? min(max(valence, -1), 1) : 0
        let index = Int(((clamped + 1) / 2 * 7).rounded(.down))
        return labels[min(index, labels.count - 1)]
    }

    static func number(_ value: Double, fractionDigits: Int, language: AppLanguage) -> String {
        let formatter = NumberFormatter()
        formatter.locale = language.locale
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = true
        formatter.minimumFractionDigits = fractionDigits
        formatter.maximumFractionDigits = fractionDigits
        return formatter.string(from: NSNumber(value: value)) ?? String(value)
    }
}

extension HealthMetric {
    /// The short name shown on a Health row.
    var name: S {
        switch self {
        case .sleep: .healthNameSleep
        case .sleepRegularity: .healthNameRegularity
        case .steps: .healthNameSteps
        case .exercise: .healthNameExercise
        case .daylight: .healthNameDaylight
        case .mindful: .healthNameMindful
        case .restingHeartRate: .healthNameResting
        case .heartRateVariability: .healthNameVariability
        case .stateOfMind: .healthNameMood
        }
    }

    /// What the number is per, shown under the value.
    var period: S {
        switch self {
        case .sleep: .healthPerNight
        case .mindful: .healthPerSession
        case .sleepRegularity: .healthNightToNight
        case .steps, .exercise, .daylight: .healthPerDay
        case .restingHeartRate, .heartRateVariability, .stateOfMind: .healthOnAverage
        }
    }

    /// An SF Symbol close to the one Apple Health uses.
    var symbol: String {
        switch self {
        case .sleep: "bed.double.fill"
        case .sleepRegularity: "clock.arrow.circlepath"
        case .steps: "figure.walk"
        case .exercise: "stopwatch.fill"
        case .daylight: "sun.max.fill"
        case .mindful: "brain.head.profile"
        case .restingHeartRate: "heart.circle.fill"
        case .heartRateVariability: "waveform.path.ecg"
        case .stateOfMind: "face.smiling"
        }
    }
}
