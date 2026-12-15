import Foundation
import Observation

/// Small on-device preferences, kept in UserDefaults. Nothing here is sent anywhere.
@Observable
final class AppSettings {
    private enum Key {
        static let language = "settings.language"
        static let country = "settings.country"
        static let welcomeSeen = "settings.welcomeSeen"
        static let reminder = "settings.reminder"
        static let health = "settings.health"
        /// The company code the person entered.
        static let company = "settings.company"
        static let all = [language, country, welcomeSeen, reminder, health, company]
    }

    private let defaults: UserDefaults
    private let deviceLanguage: () -> AppLanguage
    private let deviceRegion: () -> String?

    /// nil means "follow the device".
    var languageOverride: AppLanguage? {
        didSet { defaults.set(languageOverride?.rawValue, forKey: Key.language) }
    }
    /// A region code such as "BE", or `Countries.otherCode`. nil means "follow the iPhone's region".
    var countryOverride: String? {
        didSet { defaults.set(countryOverride, forKey: Key.country) }
    }
    var welcomeSeen: Bool {
        didSet { defaults.set(welcomeSeen, forKey: Key.welcomeSeen) }
    }
    var reminderEnabled: Bool {
        didSet { defaults.set(reminderEnabled, forKey: Key.reminder) }
    }
    /// The person chose to connect Apple Health. Only this choice is stored, never a Health
    /// value. The permission itself stays under iOS control.
    var healthConnected: Bool {
        didSet { defaults.set(healthConnected, forKey: Key.health) }
    }
    /// The code of the person's company, as entered. It only chooses which
    /// support the app shows; it is never sent anywhere.
    var companyCode: String? {
        didSet { defaults.set(companyCode, forKey: Key.company) }
    }

    init(defaults: UserDefaults = .standard,
         deviceLanguage: @escaping () -> AppLanguage = { AppLanguage.fromDevice() },
         deviceRegion: @escaping () -> String? = { Countries.deviceRegion() }) {
        self.defaults = defaults
        self.deviceLanguage = deviceLanguage
        self.deviceRegion = deviceRegion
        languageOverride = defaults.string(forKey: Key.language).flatMap(AppLanguage.init(rawValue:))
        countryOverride = defaults.string(forKey: Key.country)
        welcomeSeen = defaults.bool(forKey: Key.welcomeSeen)
        reminderEnabled = defaults.bool(forKey: Key.reminder)
        healthConnected = defaults.bool(forKey: Key.health)
        companyCode = defaults.string(forKey: Key.company)
    }

    var language: AppLanguage { languageOverride ?? deviceLanguage() }

    /// The chosen country, else the iPhone's region. nil when that country has no numbers in
    /// the app yet: the Support tab then shows the "another country" page.
    var country: Country? {
        if let countryOverride { return Countries.country(code: countryOverride) }
        return Countries.country(code: deviceRegion())
    }

    /// The value the country picker shows: a code from `Countries.all` or `Countries.otherCode`.
    var countrySelection: String {
        get { country?.code ?? Countries.otherCode }
        set { countryOverride = newValue }
    }

    /// The company of the entered code, if the app knows it.
    var company: Company? { Companies.company(code: companyCode) }

    /// The company's support (services, the service for each result, local lines), in any country.
    var institution: Institution? { company?.support }

    /// The helpline to offer first: the first one in the app language, else the country's first.
    var firstHelpLine: HelpLine? {
        guard let lines = country?.lines else { return nil }
        let code = language.rawValue
        return lines.first { $0.languages.isEmpty || $0.languages.contains(code) } ?? lines.first
    }

    func text(_ key: S) -> String { key.text(language) }
    func text(_ key: S, _ args: CVarArg...) -> String {
        String(format: key.text(language), locale: language.locale, arguments: args)
    }

    /// Back to a fresh install: language and country follow the device, no company code, no reminder,
    /// Apple Health not connected (the iOS permission itself is managed in Settings).
    /// The welcome screen is not shown again, so the person sees the "deleted" confirmation.
    func reset() {
        languageOverride = nil
        countryOverride = nil
        reminderEnabled = false
        healthConnected = false
        companyCode = nil
        Key.all.forEach(defaults.removeObject(forKey:))
        defaults.set(welcomeSeen, forKey: Key.welcomeSeen)
    }
}
