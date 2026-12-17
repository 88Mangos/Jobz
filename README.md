<p align="center">
  <img alt="Jobz app icon" src="Jobz/Assets.xcassets/AppIcon.appiconset/app_icon_128x128.png" width="128" height="128" />
</p>

# Jobz

Jobz is a native macOS app for tracking job applications, recording their event history, and exploring application data with charts and read-only SQL queries. Data is stored locally in SQLite through [GRDB.swift](https://github.com/groue/GRDB.swift).

## Features

- Application, ledger, and derived-status tables with search and filtering
- Timeline details and quick entry for application events
- Application-volume and journey visualizations
- CSV import, CSV export, and database backups
- A read-only SQL lab with saved queries
- Per-application scratchpads

## Project layout

```text
Jobz/
├── Database/   # GRDB setup and schema migrations
├── Models/     # Application, ledger, journey, and query records
├── Services/   # Persistence, metrics, CSV, and backup operations
└── Views/      # SwiftUI screens and reusable components
Vendor/Sankey/  # Bundled SwiftUI Sankey implementation
```

The database schema and status derivation live in `Jobz/Database/Migrations.swift`. Event types and their display colors live in `Jobz/Models/LedgerEntry.swift`; application-status colors live in `Jobz/Views/Components/StatusBadgeView.swift`.

## Build

The current project targets macOS 15.7 and includes a local Swift 6.2 Sankey package.

```sh
xcodebuild -project Jobz.xcodeproj -scheme Jobz build
```

Pass `-useTestDB` when launching the app during development to use `Jobz_Test.sqlite` instead of the live database.

## License

Jobz is available under the [MIT License](LICENSE). Third-party license texts and copyright notices are in [ACKNOWLEDGEMENTS.md](ACKNOWLEDGEMENTS.md) and the app's About & Licenses screen.

## AI Disclosure
I don't know a lick of Swift. Sorry [SwiftCoderJoe](https://github.com/SwiftCoderJoe). In case the clearly vibecoded README hasn't made it obvious yet, this entire app is coded with Gemini + Antigravity, and the icons were also AI-generated.

So how bloated did AI make this repo?
```sh
# run cloc, respecting .gitignore, ignoring tests and injected Sankey
cloc --vcs=git --exclude-dir=JobzTests,Vendor .
```

Honestly not too bad. 5300 lines of Swift for a very nicely working app seems good to me!
