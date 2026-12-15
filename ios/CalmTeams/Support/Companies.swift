import Foundation

/// A company whose people use CalmTeams. Its version of the app is chosen with a code the
/// company hands out, never from a public list, so the app shows no list of companies and nobody
/// lands on a company's support by picking a name. Support uses the same shape as a university:
/// services, the service that fits each result, and local lines.
/// A company is listed only with its written agreement, and its contacts only as it gives them.
struct Company: Identifiable, Equatable {
    /// What people type: letters and digits, compared without case, spaces or dashes.
    let code: String
    let support: Institution

    var id: String { code }
    var name: LocalizedText { support.name }
}

enum Companies {
    /// Real companies. Empty until a company agrees in writing.
    static let listed: [Company] = []

    static var all: [Company] {
        #if DEBUG
        listed + [example]
        #else
        listed
        #endif
    }

    /// Upper case, without spaces, dashes or dots, so "abc-123" and "ABC 123" match.
    static func normalized(_ code: String) -> String {
        code.uppercased().filter { $0.isLetter || $0.isNumber }
    }

    static func company(code: String?) -> Company? {
        guard let code else { return nil }
        let wanted = normalized(code)
        guard !wanted.isEmpty else { return nil }
        return all.first { normalized($0.code) == wanted }
    }

    #if DEBUG
    /// Debug builds only, to look at a company's version in the simulator. Labelled as an
    /// example, with no phone number, email or link, and never in a Release build.
    static let example = Company(code: "EXAMPLE", support: Institution(
        id: "company-example",
        name: LocalizedText(en: "Example company", nl: "Voorbeeldbedrijf", fr: "Entreprise exemple"),
        hint: nil,
        advice: nil,
        services: [SupportService(
            id: "company-example-support",
            name: LocalizedText(en: "Confidential support (example)", nl: "Vertrouwelijke ondersteuning (voorbeeld)",
                                fr: "Soutien confidentiel (exemple)"),
            purpose: LocalizedText(en: "Example text, shown only in test builds. A company's own support, such as an employee assistance programme, would be listed here with the contacts it gives.",
                                   nl: "Voorbeeldtekst, alleen in testversies. De eigen ondersteuning van een bedrijf, zoals een programma voor werknemersondersteuning, zou hier staan met de contactgegevens die het bedrijf geeft.",
                                   fr: "Texte d'exemple, visible seulement dans les versions de test. Le soutien propre à une entreprise, comme un programme d'aide aux employé·es, serait indiqué ici avec les contacts qu'elle donne."),
            note: nil, link: nil, email: nil, phone: nil, hours: nil)],
        serviceForLevel: [:],
        campusLines: []))
    #endif
}
