import Foundation

/// How long the days are in the chosen country, from the date and the latitude of its capital.
/// Pure and testable: no permission, no network, nothing stored. It explains why time in
/// daylight and activity often fall in autumn and rise in spring; it says nothing about the person.
enum DayLength {
    /// Latitude of each listed country's capital. Countries that span many latitudes (Australia,
    /// Canada, the United States) are left out: one number would not fit most people there.
    static let capitalLatitude: [String: Double] = [
        "AT": 48.21, // Vienna
        "BE": 50.85, // Brussels
        "CH": 46.95, // Bern
        "DE": 52.52, // Berlin
        "ES": 40.42, // Madrid
        "FR": 48.86, // Paris
        "GB": 51.51, // London
        "IE": 53.35, // Dublin
        "IT": 41.90, // Rome
        "LU": 49.61, // Luxembourg
        "NL": 52.37, // Amsterdam
        "NZ": -41.29, // Wellington
        "PT": 38.72, // Lisbon
    ]

    /// Hours from sunrise to sunset on `date`, with the usual -0.833 degree sun altitude for
    /// refraction and the sun's size. The sun's declination uses the NOAA series.
    static func hours(latitude: Double, on date: Date, calendar: Calendar) -> Double {
        let dayOfYear = Double(calendar.ordinality(of: .day, in: .year, for: date) ?? 1)
        let daysInYear = Double(calendar.range(of: .day, in: .year, for: date)?.count ?? 365)
        let g = 2 * Double.pi / daysInYear * (dayOfYear - 0.5)
        let declination = 0.006918 - 0.399912 * cos(g) + 0.070257 * sin(g) - 0.006758 * cos(2 * g)
            + 0.000907 * sin(2 * g) - 0.002697 * cos(3 * g) + 0.00148 * sin(3 * g)
        let phi = latitude * .pi / 180
        let altitude = -0.833 * .pi / 180
        let cosHourAngle = (sin(altitude) - sin(phi) * sin(declination)) / (cos(phi) * cos(declination))
        if cosHourAngle <= -1 { return 24 }
        if cosHourAngle >= 1 { return 0 }
        return 2 * acos(cosHourAngle) * 180 / .pi / 15
    }

    struct Change: Equatable {
        /// Minutes of daylight today.
        let now: Double
        /// Today minus four weeks ago, in minutes.
        let change: Double
    }

    /// Four weeks: the span the Health card compares, the past 7 days with the 21 before.
    static let compareDays = 28

    /// Today's day length in the country and how it changed over four weeks, or nil for a
    /// country without a capital in the list.
    static func change(country: String?, on date: Date, calendar: Calendar) -> Change? {
        guard let country, let latitude = capitalLatitude[country],
              let before = calendar.date(byAdding: .day, value: -compareDays, to: date) else { return nil }
        let now = hours(latitude: latitude, on: date, calendar: calendar) * 60
        let then = hours(latitude: latitude, on: before, calendar: calendar) * 60
        return Change(now: now, change: now - then)
    }

    /// Changes smaller than this read as "about the same".
    static let sameMinutes = 5.0
}
