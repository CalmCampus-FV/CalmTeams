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
    /// Real companies, each added with its written agreement.
    static let listed: [Company] = [bubblyDoo]

    /// BubblyDoo (Belgium). It has no support team of its own, so its page points to someone
    /// people trust at work, their GP and the external occupational health service every Belgian
    /// employer has. The emergency number and Tele-Onthaal come from the country, as for everyone.
    /// Agreed in writing; added on 18 December 2026.
    static let bubblyDoo = Company(code: "BUBBLYDOO", support: Institution(
        id: "bubblydoo",
        name: LocalizedText(en: "BubblyDoo", nl: "BubblyDoo", fr: "BubblyDoo"),
        hint: nil,
        advice: nil,
        services: [
            SupportService(
                id: "bubblydoo-trust",
                name: LocalizedText(en: "Someone you trust at work", nl: "Iemand die je vertrouwt op het werk",
                                    fr: "Quelqu'un en qui tu as confiance au travail"),
                purpose: LocalizedText(en: "BubblyDoo has no support team of its own. If you want to talk about how work is going, you can turn to your manager or one of the founders.",
                                       nl: "BubblyDoo heeft geen eigen ondersteuningsteam. Wil je praten over hoe het werk gaat, dan kun je terecht bij je manager of een van de oprichters.",
                                       fr: "BubblyDoo n'a pas d'équipe de soutien à elle. Si tu veux parler de la façon dont le travail se passe, tu peux t'adresser à ton ou ta manager ou à l'un des fondateurs ou fondatrices."),
                note: nil, link: nil, email: nil, phone: nil, hours: nil),
            SupportService(
                id: "bubblydoo-gp",
                name: LocalizedText(en: "Your GP", nl: "Je huisarts", fr: "Ton médecin généraliste"),
                purpose: LocalizedText(en: "Your own doctor, for anything that affects how you feel, at work or outside it. What you say stays between the two of you.",
                                       nl: "Je eigen arts, voor alles wat invloed heeft op hoe je je voelt, op het werk of daarbuiten. Wat je vertelt, blijft tussen jullie twee.",
                                       fr: "Ton propre médecin, pour tout ce qui joue sur la façon dont tu te sens, au travail ou en dehors. Ce que tu dis reste entre vous deux."),
                note: nil, link: nil, email: nil, phone: nil, hours: nil),
            SupportService(
                id: "bubblydoo-occupational-health",
                name: LocalizedText(en: "Occupational health service", nl: "Externe dienst voor preventie en bescherming op het werk",
                                    fr: "Service externe de prévention et de protection au travail"),
                purpose: LocalizedText(en: "Every Belgian employer works with one. You can ask for a confidential talk with its occupational doctor or its psychosocial prevention advisor.",
                                       nl: "Elke Belgische werkgever werkt met zo'n dienst. Je kunt er vragen naar een vertrouwelijk gesprek met de arbeidsarts of de preventieadviseur psychosociale aspecten.",
                                       fr: "Chaque employeur belge travaille avec un tel service. Tu peux y demander un entretien confidentiel avec le médecin du travail ou le conseiller en prévention aspects psychosociaux."),
                note: LocalizedText(en: "Ask your manager which service BubblyDoo works with.",
                                    nl: "Vraag aan je manager met welke dienst BubblyDoo werkt.",
                                    fr: "Demande à ton ou ta manager avec quel service BubblyDoo travaille."),
                link: nil, email: nil, phone: nil, hours: nil),
        ],
        serviceForLevel: ["notice": "bubblydoo-trust", "support": "bubblydoo-occupational-health", "care": "bubblydoo-gp"],
        campusLines: []))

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
