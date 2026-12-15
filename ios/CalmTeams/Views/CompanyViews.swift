import SwiftUI

/// The app's name at the top of a screen: the mark and "CalmTeams by CalmCampus".
struct ProductWordmark: View {
    var maxWidth: CGFloat = 260
    @Environment(AppSettings.self) private var settings

    var body: some View {
        HStack(spacing: 12) {
            BrandMark(size: maxWidth / 5)
            VStack(alignment: .leading, spacing: 0) {
                Text("CalmTeams").font(.ccDisplay)
                Text(settings.text(.companyByline)).font(.subheadline).foregroundStyle(Color.ccMuted)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// Type the company code, or go on without one. Used on the first screen and in About.
struct CompanyCodeForm: View {
    /// Called with the company once a known code is entered, or nil for "I don't have a code".
    let onDone: (Company?) -> Void

    @Environment(AppSettings.self) private var settings
    @State private var code = ""
    @State private var unknown = false
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            TextField(settings.text(.companyField), text: $code)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .textContentType(.oneTimeCode)
                .submitLabel(.continue)
                .focused($focused)
                .onSubmit(check)
                .font(.title3)
                .padding(.horizontal, 16)
                .frame(minHeight: 54)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.ccCard))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(unknown ? Color.ccTerracotta : Color.ccLine, lineWidth: 1.5))
                .onChange(of: code) { _, _ in unknown = false }
            if unknown {
                Text(settings.text(.companyUnknown))
                    .font(.footnote)
                    .foregroundStyle(Color.ccTerracotta)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Button(settings.text(.companyContinue), action: check)
                .buttonStyle(.ccPrimary)
                .disabled(Companies.normalized(code).isEmpty)
            Button(settings.text(.companyNoCode)) { onDone(nil) }
                .buttonStyle(.ccQuiet)
        }
    }

    private func check() {
        guard let company = Companies.company(code: code) else {
            unknown = !Companies.normalized(code).isEmpty
            return
        }
        focused = false
        onDone(company)
    }
}

/// CalmTeams' first screen: which company the person works at, by code.
struct CompanyCodeStep: View {
    @Environment(AppSettings.self) private var settings
    @State private var showWelcome = false

    var body: some View {
        Screen(spacing: 24) {
            ProductWordmark().padding(.top, 24)
            VStack(alignment: .leading, spacing: 12) {
                Text(settings.text(.companyTitle))
                    .font(.ccTitle)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                Text(settings.text(.companyLead))
                    .foregroundStyle(Color.ccMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            CompanyCodeForm { company in
                settings.companyCode = company?.code
                showWelcome = true
            }
            Label {
                Text(settings.text(.companyPrivacy)).fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: "lock").foregroundStyle(Color.ccSage)
            }
            .font(.footnote)
        }
        .disclaimerFooter()
        .toolbar(.hidden, for: .navigationBar)
        .navigationDestination(isPresented: $showWelcome) { WelcomeIntro() }
    }
}

/// The company's support in the Support tab, or what to ask for without a code.
struct CompanySupportSection: View {
    @Environment(AppSettings.self) private var settings
    @State private var entering = false

    var body: some View {
        Section {
            if let company = settings.company {
                ForEach(company.support.services) { ServiceCard(service: $0) }
                ForEach(company.support.campusLines) { LineCard(line: $0) }
            } else {
                Card {
                    Text(settings.text(.companyNoneAdvice)).fixedSize(horizontal: false, vertical: true)
                    Button(settings.text(.companyEnter)) { entering = true }
                        .buttonStyle(.ccQuiet)
                }
            }
        } header: {
            SectionTitle(text: settings.company.map { $0.name.resolve(settings.language) } ?? settings.text(.companyHeading))
        }
        .sheet(isPresented: $entering) { CompanyCodeSheet() }
    }
}

/// Enter or change the company code later, from Support or About.
struct CompanyCodeSheet: View {
    @Environment(AppSettings.self) private var settings
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Screen(spacing: 20) {
                Text(settings.text(.companyLead))
                    .foregroundStyle(Color.ccMuted)
                    .fixedSize(horizontal: false, vertical: true)
                CompanyCodeForm { company in
                    if let company { settings.companyCode = company.code }
                    dismiss()
                }
                Text(settings.text(.companyPrivacy))
                    .font(.footnote)
                    .foregroundStyle(Color.ccMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .navigationTitle(settings.text(.companyTitle))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(settings.text(.deleteCancel)) { dismiss() }
                }
            }
        }
        .environment(\.locale, settings.language.locale)
    }
}
