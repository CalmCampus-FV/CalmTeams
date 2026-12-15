import Foundation

/// A national helpline. Names are proper nouns and stay as the service writes them; the rest of
/// the description is built from `S` keys so it is translated and checked by the wording tests.
struct HelpLine: Identifiable, Equatable {
    enum Kind: Equatable {
        /// For moments that feel like too much, including thoughts of suicide.
        case crisis
        /// Someone to talk to, about anything.
        case listening
    }

    let id: String
    let name: String
    /// As people write it in that country.
    let number: String
    let kind: Kind
    /// Open 24 hours a day, every day.
    var always = true
    /// Opening hours when the line is not always open.
    var hours: LocalizedText? = nil
    var free = true
    /// The number also takes text messages.
    var text = false
    /// Spoken languages, as ISO codes, shown when the country has more than one language.
    var languages: [String] = []

    /// Digits (and a leading +) for the tel: link.
    var tel: String { number.filter { $0.isNumber || $0 == "+" } }
}

/// Emergency number and national helplines for one country.
struct Country: Identifiable, Equatable {
    /// ISO 3166 region code, such as "BE".
    let code: String
    let emergency: String
    let lines: [HelpLine]

    var id: String { code }

    /// The country's name in the app language, from iOS.
    func name(_ language: AppLanguage) -> String {
        language.locale.localizedString(forRegionCode: code) ?? code
    }
}

/// Countries with checked numbers. Anyone elsewhere sees the "another country" page, which
/// points to their local emergency number and to Find A Helpline.
///
/// Checked on 14 December 2026 against each service's own site or a government page.
/// Re-check every number before each release.
enum Countries {
    /// Stored as the country choice when the person picks a country that is not in the list.
    static let otherCode = "other"
    /// A free directory of checked helplines in many countries, run by ThroughLine.
    static let findAHelpline = "https://findahelpline.com"

    static let all: [Country] = [
        Country(code: "AT", emergency: "112", lines: [
            HelpLine(id: "at-telefonseelsorge", name: "TelefonSeelsorge", number: "142", kind: .listening),
        ]),
        Country(code: "AU", emergency: "000", lines: [
            HelpLine(id: "au-lifeline", name: "Lifeline", number: "13 11 14", kind: .crisis),
        ]),
        Country(code: "BE", emergency: "112", lines: [
            HelpLine(id: "be-zelfmoordlijn", name: "Zelfmoordlijn 1813", number: "1813", kind: .crisis, languages: ["nl"]),
            HelpLine(id: "be-cps", name: "Centre de Prévention du Suicide", number: "0800 32 123", kind: .crisis, languages: ["fr"]),
            HelpLine(id: "be-tele-onthaal", name: "Tele-Onthaal", number: "106", kind: .listening, languages: ["nl"]),
            HelpLine(id: "be-tele-accueil", name: "Télé-Accueil", number: "107", kind: .listening, languages: ["fr"]),
        ]),
        Country(code: "CA", emergency: "911", lines: [
            HelpLine(id: "ca-988", name: "9-8-8 Suicide Crisis Helpline", number: "988", kind: .crisis, text: true,
                     languages: ["en", "fr"]),
        ]),
        Country(code: "CH", emergency: "112", lines: [
            HelpLine(id: "ch-143", name: "Die Dargebotene Hand / La Main Tendue", number: "143", kind: .listening),
        ]),
        Country(code: "DE", emergency: "112", lines: [
            HelpLine(id: "de-telefonseelsorge", name: "TelefonSeelsorge", number: "0800 111 0 111", kind: .listening),
        ]),
        Country(code: "ES", emergency: "112", lines: [
            HelpLine(id: "es-024", name: "Línea 024", number: "024", kind: .crisis),
        ]),
        Country(code: "FR", emergency: "112", lines: [
            HelpLine(id: "fr-3114", name: "3114", number: "3114", kind: .crisis),
            // The national line for students, from 1 July 2026 (etudiant.gouv.fr/fr/3040).
            HelpLine(id: "fr-3040", name: "3040, ligne étudiante", number: "3040", kind: .listening, always: false,
                     hours: LocalizedText(en: "Monday to Friday from 10:00 to 21:00, Saturday from 10:00 to 14:00",
                                          nl: "Maandag tot vrijdag van 10 tot 21 uur, zaterdag van 10 tot 14 uur",
                                          fr: "Du lundi au vendredi de 10 h à 21 h, le samedi de 10 h à 14 h")),
        ]),
        Country(code: "GB", emergency: "999", lines: [
            HelpLine(id: "gb-samaritans", name: "Samaritans", number: "116 123", kind: .listening),
        ]),
        Country(code: "IE", emergency: "112", lines: [
            HelpLine(id: "ie-pieta", name: "Pieta", number: "1800 247 247", kind: .crisis),
            HelpLine(id: "ie-samaritans", name: "Samaritans", number: "116 123", kind: .listening),
        ]),
        Country(code: "IT", emergency: "112", lines: [
            HelpLine(id: "it-telefono-amico", name: "Telefono Amico", number: "02 2327 2327", kind: .listening, always: false,
                     hours: LocalizedText(en: "Every day from 9:00 to midnight", nl: "Elke dag van 9 tot 24 uur",
                                          fr: "Tous les jours de 9 h à minuit"),
                     free: false),
        ]),
        Country(code: "LU", emergency: "112", lines: [
            HelpLine(id: "lu-sos-detresse", name: "SOS Détresse", number: "45 45 45", kind: .listening, always: false,
                     hours: LocalizedText(en: "Every day from 11:00 to 23:00, later at weekends",
                                          nl: "Elke dag van 11 tot 23 uur, in het weekend langer",
                                          fr: "Tous les jours de 11 h à 23 h, plus tard le week-end")),
        ]),
        Country(code: "NL", emergency: "112", lines: [
            HelpLine(id: "nl-113", name: "113 Zelfmoordpreventie", number: "113", kind: .crisis),
        ]),
        Country(code: "NZ", emergency: "111", lines: [
            HelpLine(id: "nz-1737", name: "1737, Need to talk?", number: "1737", kind: .listening, text: true),
        ]),
        Country(code: "PT", emergency: "112", lines: [
            HelpLine(id: "pt-1411", name: "Linha 1411", number: "1411", kind: .crisis),
        ]),
        Country(code: "US", emergency: "911", lines: [
            HelpLine(id: "us-988", name: "988 Suicide & Crisis Lifeline", number: "988", kind: .crisis, text: true),
        ]),
    ]

    static func country(code: String?) -> Country? {
        guard let code else { return nil }
        return all.first { $0.code == code.uppercased() }
    }

    /// Countries in alphabetical order for the app language.
    static func sorted(for language: AppLanguage) -> [Country] {
        all.sorted { $0.name(language).compare($1.name(language), locale: language.locale) == .orderedAscending }
    }

    /// The iPhone's region, such as "BE", or nil when iOS has none.
    static func deviceRegion() -> String? { Locale.current.region?.identifier }
}
