# CalmTeams by CalmCampus (iOS)

This public repository is the CalmTeams iOS app: a weekly check-in for people at work, SwiftUI + SwiftData, XcodeGen, in `ios/`. It was split from the student app [CalmCampus-FV/CalmCampus](https://github.com/CalmCampus-FV/CalmCampus) at 8bdd281 (15 Dec 2026) and keeps that history. The two apps share their design and most of their logic (check-in, scoring, Apple Health, week marks, support by country, reminder, delete) but no code: a fix to a shared part is made in both repositories. The website lives in [CalmCampus-FV/CalmWeb](https://github.com/CalmCampus-FV/CalmWeb), company demos in [CalmCampus-FV/CalmBiz](https://github.com/CalmCampus-FV/CalmBiz), the privacy policy at docs.calmcampus.app/teams/privacy/ ([CalmCampus-FV/CalmDocs](https://github.com/CalmCampus-FV/CalmDocs)).

This repository is public, so anything in `Support/Companies.swift` (company codes and support contacts) is visible to anyone. The codes ship inside the app anyway: they choose which company's version to show and are not passwords. Add a company only with its written agreement to be listed.

## Layout

- `ios/CalmTeams/`: the app. `Weekly/` (questions, scoring, language, pure and unit-tested), `Data/` (`WeeklyAnswer`, one row per question per week; `WeeklyTag`, the week marks), `Localization/Strings.swift` (all copy in en/fr/nl, one table), `Support/` (`Countries.swift`: emergency number and checked national helplines per country, the country follows the iPhone's region until the person picks one, any other country gets a Find A Helpline pointer, re-check every number before each release; `Companies.swift`: the companies and their support; `SupportModels.swift`), `Reminder/` (local weekly notification), `Health/` (optional Apple Health data: `HealthMetric` lists the types, `HealthSignals` reads, `WeekPicture` compares the daily average of the 7 days ending yesterday with the 21 days before, `HealthModel` holds it in memory, `DayLength` computes day length from the capital's latitude), `Views/` (`Theme.swift` holds the look: paper, ink, sage and terracotta colours with dark values, serif headings, cards and button styles; `CompanyViews.swift` holds the wordmark and the company code screens). `App/DebugScreens.swift` is Debug only (`#if DEBUG`): launch arguments such as `-ccTab support`, `-ccScreen flow|result|resultcare|health|healthstep|tags`, `-ccExampleWeeks YES`, `-ccExampleHealth YES` and settings such as `-settings.company EXAMPLE` or `-settings.country US`. `Resources/<lang>.lproj/InfoPlist.strings` holds the Health permission text in en/nl/fr.
- `ios/CalmTeamsTests/`: unit tests, including the wording rules.
- `design/brand/logo/calmteams/`: the app icon as SVG and 1024 px PNG (two rings sharing a tangent on the right and a terracotta dot, on ink). The mark in the app (`BrandMark` in the asset catalog) is the same drawing on a clear background, sage rings on light screens and cream on dark.
- `appstore/`: the App Store listing draft (`listing.md`: name, subtitle, keywords, descriptions in en/nl/fr, App Privacy, age rating, review notes, screenshot plan) and `check_listing.py`, which checks it against Apple's limits and the wording rules. Run it after every change to the listing. The store page names no company.
- `reports/`: the research behind the Apple Health set and the week marks.

## The app

- The first screen asks for a company code (never a list of companies, so there is no public customer list and nobody lands on a company's support by picking a name). "I don't have a code" goes on with the national helplines only. The code can be entered, changed or removed later in Support and About.
- A company is a code plus an `Institution` (services, the service for each result, local lines), shown in Support and on the result screen. `Companies.listed` holds only companies that agreed in writing (today BubblyDoo, code BUBBLYDOO), and its contacts are only those it gives. Debug builds add an example company (code EXAMPLE) with no contacts.
- The employer never sees answers, the week or Health data, and the app sends nothing anywhere. No reports to companies, not even group totals.
- Four skippable yes/no questions about the past week (sleep, planning work, energy, avoiding friends, colleagues or plans), then an optional step marking what shaped the week (deadlines or a busy period, feeling ill, travelled, a big social event, nothing special), then a result, My weeks, Support and About. Marks are stored per week, shown next to the result and the Health numbers, removed by Delete my data, and never part of the result.
- Languages: English, French ("tu") and Dutch ("je"). Default to the device language when it is one of those three.
- Disclaimer on every screen: we are students, not medical professionals; CalmTeams does not diagnose or treat; we strongly suggest a doctor or the support the company offers. Answers stay on the phone.
- Apple Health, read only and optional: sleep, sleep regularity, steps, State of Mind (iOS 18+), resting heart rate, exercise minutes, time in daylight, mindful minutes and heart rate variability, the set and order in `HealthMetric`. Asked for only when the person taps "Connect Apple Health (optional)", processed only on the phone and never stored (only the `settings.health` choice is saved). It never changes the check-in result. Do not add walking distance, active energy, average heart rate, respiratory rate, wrist temperature, blood oxygen or VO2 max (see `reports/`).
- Stored settings: language, country, company code, reminder, Health choice, welcome seen. The privacy policy at docs.calmcampus.app/teams/privacy/ (CalmDocs) lists them and the Health types: update it before storing or reading anything new.
- No accounts, no analytics, no tracking. No detection or "early signs" claims, no claim the app finds burnout, and no claim it gets people to seek help.
- User-facing copy: no em dashes or en dashes, keep the ù in Braùn, and nothing that talks about studies outside the disclaimer. `WordingTests` and `CalmTeamsTests` enforce the banned words (detect, diagnosis, early signs, burnout, time in seconds), both dashes and the study words across all three languages; add new copy to `Strings.swift` so it is checked.
- Scoring counts yes answers only (0 steady, 1 notice, 2 support, 3+ care). Never show a count like "3 of 4".

## Commands

```bash
cd ios && xcodegen generate && open -a Xcode CalmTeams.xcodeproj
xcodebuild test -project ios/CalmTeams.xcodeproj -scheme CalmTeams \
  -destination 'platform=iOS Simulator,name=CC Test iPhone' CODE_SIGNING_ALLOWED=NO
```

`.xcodeproj` files are generated from `project.yml` (XcodeGen) and gitignored. Edit `project.yml`, not the project. Raise `CURRENT_PROJECT_VERSION` by 1 before every TestFlight upload (build 1 is uploaded). Bundle id `app.calmcampus.teams`; App Store Connect app "CalmTeams by CalmCampus".

CI (`.github/workflows/ci.yml`) runs the unit tests on `macos-15` with `CODE_SIGNING_ALLOWED=NO`.

## Principles

- **All data stays on-device.** No cloud AI or analytics.
- **No synthetic data in the product.** Every signal is real, missing, or unavailable; never fabricated.
- **Check-in questions:** never change a question `id`; bump `version` when wording or options change. No clinical screeners (PHQ/GAD, scored cutoffs) or self-harm items. Every question is skippable.
- **Wellness wording, not medical claims** ("supports", not "detects burnout"): EU MDR risk, and Apple guideline 1.4.1.
