import Foundation
import XCTest
import GRDB
@testable import Jobz

final class JobzTests: XCTestCase {

    func testSeasonOptionsSortReverseChronologically() {
        let seasons = [
            "Fall 2025",
            "Summer 2027",
            "Winter 2027",
            "Spring 2026",
            "Fall 2026",
            "Evergreen"
        ]

        XCTAssertEqual(
            seasons.sorted(by: SeasonOptionSort.reverseChronological),
            [
                "Summer 2027",
                "Winter 2027",
                "Fall 2026",
                "Spring 2026",
                "Fall 2025",
                "Evergreen"
            ]
        )
    }

    func testUpdatingSavedApplicationDoesNotCreateDuplicate() throws {
        let dbQueue = try DatabaseQueue()
        try AppDatabase.setupMigrations(dbQueue)
        let service = ApplicationService(dbQueue: dbQueue)

        var application = JobApplication(companyName: "Original Company", role: "Engineer")
        let originalDate = Date(timeIntervalSince1970: 1_800_000_000)
        let updatedDate = originalDate.addingTimeInterval(3_600)
        try service.createApplication(
            &application,
            initialEventDate: originalDate,
            timezone: "America/New_York"
        )
        let applicationId = try XCTUnwrap(application.id)

        application.companyName = "Updated Company"
        application.roleExtraNotes = "Platform team"
        try service.updateApplication(
            application,
            initialEventDate: updatedDate,
            timezone: "UTC"
        )

        let applications = try service.fetchRawApplications()
        XCTAssertEqual(applications.count, 1)
        XCTAssertEqual(applications.first?.id, applicationId)
        XCTAssertEqual(applications.first?.companyName, "Updated Company")
        XCTAssertEqual(applications.first?.roleExtraNotes, "Platform team")
        let ledgerEntries = try service.fetchLedgerEntries(for: applicationId)
        XCTAssertEqual(ledgerEntries.count, 1)
        XCTAssertEqual(ledgerEntries.first?.createdAt, updatedDate)
        XCTAssertEqual(ledgerEntries.first?.timezone, "UTC")
    }

    func testActiveApplicationStatuses() {
        XCTAssertTrue(ApplicationStatus.pending.isActive)
        XCTAssertTrue(ApplicationStatus.interviewing.isActive)
        XCTAssertTrue(ApplicationStatus.offered.isActive)

        XCTAssertFalse(ApplicationStatus.accepted.isActive)
        XCTAssertFalse(ApplicationStatus.declined.isActive)
        XCTAssertFalse(ApplicationStatus.withdrawn.isActive)
        XCTAssertFalse(ApplicationStatus.rejected.isActive)
        XCTAssertFalse(ApplicationStatus.ghosted.isActive)
    }

    func testExplicitTerminalApplicationStatuses() throws {
        let dbQueue = try DatabaseQueue()
        try AppDatabase.setupMigrations(dbQueue)
        let service = ApplicationService(dbQueue: dbQueue)
        let start = Date(timeIntervalSince1970: 1_800_000_000)

        var withdrawnApp = JobApplication(companyName: "Withdraw Corp", role: "Engineer")
        try service.createApplication(&withdrawnApp, initialEventDate: start)
        var withdrawn = LedgerEntry(
            createdAt: start.addingTimeInterval(60),
            type: .withdrawn,
            applicationId: try XCTUnwrap(withdrawnApp.id),
            update: nil
        )
        try service.addLedgerEntry(&withdrawn)

        var declinedApp = JobApplication(companyName: "Decline Corp", role: "Engineer")
        try service.createApplication(&declinedApp, initialEventDate: start)
        let declinedAppId = try XCTUnwrap(declinedApp.id)
        var offer = LedgerEntry(
            createdAt: start.addingTimeInterval(60),
            type: .offer,
            applicationId: declinedAppId,
            update: nil
        )
        try service.addLedgerEntry(&offer)
        XCTAssertEqual(
            try service.fetchApplications().first { $0.applicationId == declinedAppId }?.status,
            .offered
        )
        var declined = LedgerEntry(
            createdAt: start.addingTimeInterval(120),
            type: .declined,
            applicationId: declinedAppId,
            update: nil
        )
        try service.addLedgerEntry(&declined)

        let records = try service.fetchApplications()
        XCTAssertEqual(records.first { $0.applicationId == withdrawnApp.id }?.status, .withdrawn)
        XCTAssertEqual(records.first { $0.applicationId == declinedApp.id }?.status, .declined)
    }

    func testLatestTerminalEventWinsAndPersistsAcrossUpdates() throws {
        let dbQueue = try DatabaseQueue()
        try AppDatabase.setupMigrations(dbQueue)
        let service = ApplicationService(dbQueue: dbQueue)
        let start = Date(timeIntervalSince1970: 1_800_000_000)

        var app = JobApplication(companyName: "Terminal Corp", role: "Engineer")
        try service.createApplication(&app, initialEventDate: start)
        let appId = try XCTUnwrap(app.id)

        for (offset, type) in [
            (60.0, EventType.offer),
            (120.0, .rejection)
        ] {
            var entry = LedgerEntry(
                createdAt: start.addingTimeInterval(offset),
                type: type,
                applicationId: appId,
                update: nil
            )
            try service.addLedgerEntry(&entry)
        }

        XCTAssertEqual(
            try service.fetchApplications().first { $0.applicationId == appId }?.status,
            .rejected
        )

        var update = LedgerEntry(
            createdAt: start.addingTimeInterval(180),
            type: .update,
            applicationId: appId,
            update: "Follow-up note"
        )
        try service.addLedgerEntry(&update)
        XCTAssertEqual(
            try service.fetchApplications().first { $0.applicationId == appId }?.status,
            .rejected
        )

        var withdrawn = LedgerEntry(
            createdAt: start.addingTimeInterval(240),
            type: .withdrawn,
            applicationId: appId,
            update: nil
        )
        try service.addLedgerEntry(&withdrawn)
        XCTAssertEqual(
            try service.fetchApplications().first { $0.applicationId == appId }?.status,
            .withdrawn
        )
    }

    func testApplicationJourneyMetrics() throws {
        let dbQueue = try DatabaseQueue()
        try AppDatabase.setupMigrations(dbQueue)
        let service = ApplicationService(dbQueue: dbQueue)
        let metricsService = MetricsService(dbQueue: dbQueue)
        let recent = Date().addingTimeInterval(-3_600)
        let old = Date().addingTimeInterval(-61 * 24 * 60 * 60)

        let screened = try addJourneyApplication(
            service: service, name: "Screened", start: recent,
            events: [(60, .rejection)]
        )
        let respondedRejected = try addJourneyApplication(
            service: service, name: "Responded Rejected", start: recent,
            events: [(60, .chat), (120, .rejection)]
        )
        let directInterview = try addJourneyApplication(
            service: service, name: "Direct Interview", start: recent,
            events: [(60, .interview)]
        )
        let assessmentWithdrawal = try addJourneyApplication(
            service: service, name: "Assessment Withdrawal", start: recent,
            events: [(60, .assessmentReceived), (120, .interview), (180, .withdrawn)]
        )
        let earlyWithdrawal = try addJourneyApplication(
            service: service, name: "Early Withdrawal", start: recent,
            events: [(60, .withdrawn)]
        )
        let ghosted = try addJourneyApplication(
            service: service, name: "Ghosted", start: old,
            events: []
        )
        let accepted = try addJourneyApplication(
            service: service, name: "Accepted", start: recent,
            events: [(60, .offer), (120, .accepted)]
        )
        let declined = try addJourneyApplication(
            service: service, name: "Declined", start: recent,
            events: [(60, .offer), (120, .declined)]
        )
        let activeAssessment = try addJourneyApplication(
            service: service, name: "Active Assessment", start: recent,
            events: [(60, .assessmentReceived)]
        )
        _ = try addJourneyApplication(
            service: service, name: "Direct Interview Two", start: recent,
            events: [(60, .interview)]
        )
        let postOfferRejected = try addJourneyApplication(
            service: service, name: "Post Offer Rejected", start: recent,
            events: [(60, .offer), (120, .rejection)]
        )

        let metrics = try metricsService.fetchApplicationJourneyMetrics()
        let paths = Dictionary(uniqueKeysWithValues: metrics.journeys.map {
            ($0.applicationId, $0.nodes)
        })

        XCTAssertEqual(metrics.applicationCount, 11)
        XCTAssertEqual(paths[screened], [.applied, .screened])
        XCTAssertEqual(paths[respondedRejected], [.applied, .responded, .rejected])
        XCTAssertEqual(paths[directInterview], [.applied, .responded, .interview])
        XCTAssertEqual(
            paths[assessmentWithdrawal],
            [.applied, .responded, .onlineAssessment, .interview, .withdrawn]
        )
        XCTAssertEqual(paths[earlyWithdrawal], [.applied, .withdrawn])
        XCTAssertEqual(paths[ghosted], [.applied, .ghosted])
        XCTAssertEqual(paths[accepted], [.applied, .responded, .offer, .accepted])
        XCTAssertEqual(paths[declined], [.applied, .responded, .offer, .declined])
        XCTAssertEqual(paths[activeAssessment], [.applied, .responded, .onlineAssessment])
        XCTAssertEqual(
            paths[postOfferRejected],
            [.applied, .responded, .offer, .rejected]
        )

        XCTAssertEqual(journeyLinkCount(metrics, from: .responded, to: .interview), 2)
        XCTAssertEqual(journeyLinkCount(metrics, from: .applied, to: .screened), 1)
        XCTAssertEqual(journeyLinkCount(metrics, from: .applied, to: .withdrawn), 1)
        XCTAssertEqual(journeyLinkCount(metrics, from: .onlineAssessment, to: .interview), 1)
        XCTAssertTrue(metrics.links.allSatisfy { $0.count > 0 })
        XCTAssertEqual(Set(metrics.journeys.map(\.applicationId)).count, metrics.applicationCount)
        XCTAssertEqual(metrics.count(for: .applied), 11)
        XCTAssertEqual(metrics.count(for: .screened), 1)
        XCTAssertEqual(metrics.count(for: .interview), 3)
        XCTAssertTrue(ApplicationJourneyNode.allCases.allSatisfy { !$0.summary.isEmpty })
    }

    private func addJourneyApplication(
        service: ApplicationService,
        name: String,
        start: Date,
        events: [(TimeInterval, EventType)]
    ) throws -> Int64 {
        var application = JobApplication(companyName: name, role: "Engineer")
        try service.createApplication(&application, initialEventDate: start)
        let applicationId = try XCTUnwrap(application.id)

        for (offset, type) in events {
            var entry = LedgerEntry(
                createdAt: start.addingTimeInterval(offset),
                type: type,
                applicationId: applicationId,
                update: nil
            )
            try service.addLedgerEntry(&entry)
        }
        return applicationId
    }

    private func journeyLinkCount(
        _ metrics: ApplicationJourneyMetrics,
        from source: ApplicationJourneyNode,
        to target: ApplicationJourneyNode
    ) -> Int {
        metrics.links.first { $0.source == source && $0.target == target }?.count ?? 0
    }

    func testCSVExporterFormatting() throws {
        // Plain text
        XCTAssertEqual(CSVExporter.formatField("Hello"), "Hello")
        
        // Field with comma
        XCTAssertEqual(CSVExporter.formatField("Hello, world"), "\"Hello, world\"")
        
        // Field with quotes
        XCTAssertEqual(CSVExporter.formatField("He said \"Hello\""), "\"He said \"\"Hello\"\"\"")
        
        // Field with newlines
        XCTAssertEqual(CSVExporter.formatField("Line 1\nLine 2"), "\"Line 1\nLine 2\"")
        
        // Field with comma, quotes, and newlines
        XCTAssertEqual(CSVExporter.formatField("Note: \"Quote\", with, comma\nSecond line"), "\"Note: \"\"Quote\"\", with, comma\nSecond line\"")
    }

    func testCSVImporterParsing() throws {
        let csvText = "application_id,company_name,role,role_extra_notes,duration,season,location,notes\n1,Acme \"Corp\",Software Engineer,\"Note with \"\"quotes\"\" and , commas\",\"Full-time\",Fall 2026,\"San Francisco, CA\",\"Ginormous Note:\n- Bullet 1: line with comma, and \"\"quote\"\"\n- Bullet 2: line with space\n\n- Line after empty line in note.\"\n2,Beta,Designer,,,,\"NY\",\"Simple note\""
        
        let rows = CSVImporter.parseCSV(csvText)
        XCTAssertEqual(rows.count, 3)
        
        let headerRow = rows[0]
        XCTAssertEqual(headerRow, ["application_id", "company_name", "role", "role_extra_notes", "duration", "season", "location", "notes"])
        
        let firstRow = rows[1]
        XCTAssertEqual(firstRow[0], "1")
        XCTAssertEqual(firstRow[1], "Acme \"Corp\"")
        XCTAssertEqual(firstRow[2], "Software Engineer")
        XCTAssertEqual(firstRow[3], "Note with \"quotes\" and , commas")
        XCTAssertEqual(firstRow[4], "Full-time")
        XCTAssertEqual(firstRow[5], "Fall 2026")
        XCTAssertEqual(firstRow[6], "San Francisco, CA")
        
        let expectedNotes = "Ginormous Note:\n- Bullet 1: line with comma, and \"quote\"\n- Bullet 2: line with space\n\n- Line after empty line in note."
        XCTAssertEqual(firstRow[7], expectedNotes)
        
        let secondRow = rows[2]
        XCTAssertEqual(secondRow[0], "2")
        XCTAssertEqual(secondRow[1], "Beta")
        XCTAssertEqual(secondRow[7], "Simple note")
    }

    func testCSVRoundtripApplications() throws {
        let headers = ["application_id", "company_name", "role", "role_extra_notes", "duration", "season", "location", "notes"]
        
        let originalRows = [
            [
                "101",
                "Google, Inc. \"Alphabet\"",
                "Senior Systems Engineer (L5)",
                "Focus on \"Kernel & Memory Management\", C++, Rust\nSalary: $200,000",
                "Full-time",
                "Summer 2026",
                "Mountain View, CA / Remote",
                "Ginormous notes:\n1. Had screen with Recruiter (nice, talked about team)\n2. Technical interview 1: \"Design a lock-free queue, with O(1) ops\"\n3. System Design: Scalable logging system for 10M events/sec.\n\nPassed all rounds!"
            ],
            [
                "102",
                "Startup, LLC",
                "Founding Engineer",
                "",
                "",
                "Fall 2026",
                "New York, NY",
                "Short note with \"quotes\" & commas, plus newline\nEnd of note."
            ]
        ]
        
        let generatedCSV = CSVExporter.generateCSV(headers: headers, rows: originalRows)
        let parsedRows = CSVImporter.parseCSV(generatedCSV)
        
        XCTAssertEqual(parsedRows.count, 3)
        XCTAssertEqual(parsedRows[0], headers)
        XCTAssertEqual(parsedRows[1], originalRows[0])
        XCTAssertEqual(parsedRows[2], originalRows[1])
    }

    func testLocationParserParsing() throws {
        let defaultOptions = [
            "Remote",
            "San Francisco, CA",
            "New York, NY",
            "Seattle, WA",
            "Austin, TX",
            "Boston, MA",
            "Los Angeles, CA",
            "Chicago, IL"
        ]
        
        // Nil and empty
        XCTAssertEqual(LocationParser.parseLocations(from: nil), [])
        XCTAssertEqual(LocationParser.parseLocations(from: ""), [])
        XCTAssertEqual(LocationParser.parseLocations(from: "   "), [])
        
        // Single location with comma inside (city, state)
        let single = LocationParser.parseLocations(from: "San Francisco, CA", knownOptions: defaultOptions)
        XCTAssertEqual(single, ["San Francisco, CA"])
        
        // Multiple locations semicolon separated
        let semi = LocationParser.parseLocations(from: "San Francisco, CA; New York, NY; Remote", knownOptions: defaultOptions)
        XCTAssertEqual(semi, ["San Francisco, CA", "New York, NY", "Remote"])
        
        // Multiple locations slash separated
        let slash = LocationParser.parseLocations(from: "Mountain View, CA / Remote", knownOptions: defaultOptions)
        XCTAssertEqual(slash, ["Mountain View, CA", "Remote"])
        
        // Multiple locations comma separated using known options
        let comma = LocationParser.parseLocations(from: "San Francisco, CA, New York, NY, Austin, TX", knownOptions: defaultOptions)
        XCTAssertEqual(comma, ["San Francisco, CA", "New York, NY", "Austin, TX"])
        
        // Custom location with default options
        let customWithKnown = LocationParser.parseLocations(from: "London, UK; Remote", knownOptions: defaultOptions)
        XCTAssertEqual(customWithKnown, ["London, UK", "Remote"])
    }

    func testLocationParserFormatting() throws {
        let options = ["Remote", "San Francisco, CA", "New York, NY", "Seattle, WA"]
        
        // Empty set
        XCTAssertNil(LocationParser.formatLocations([], sortedBy: options))
        
        // Single location
        let singleResult = LocationParser.formatLocations(["San Francisco, CA"], sortedBy: options)
        XCTAssertEqual(singleResult, "San Francisco, CA")
        
        // Multiple locations preserve option order
        let multiResult = LocationParser.formatLocations(["New York, NY", "Remote", "San Francisco, CA"], sortedBy: options)
        XCTAssertEqual(multiResult, "Remote; San Francisco, CA; New York, NY")
        
        // Custom location appended
        let customResult = LocationParser.formatLocations(["Remote", "London, UK"], sortedBy: options)
        XCTAssertEqual(customResult, "Remote; London, UK")
    }

    func testSemicolonLocationsWithCommasCSVHandling() throws {
        let originalApps = [
            JobApplication(
                id: 1,
                companyName: "Apple Inc.",
                role: "iOS Engineer",
                roleExtraNotes: "Swift, SwiftUI",
                duration: "Full-time",
                season: "Fall 2026",
                location: "Cupertino, CA; Seattle, WA; Remote",
                notes: "Top choice"
            ),
            JobApplication(
                id: 2,
                companyName: "Meta",
                role: "Research Scientist",
                roleExtraNotes: "AI/ML",
                duration: "Summer 2026",
                season: "Summer 2026",
                location: "Menlo Park, CA; New York, NY; London, UK",
                notes: "Interesting team"
            )
        ]
        
        let csv = CSVExporter.generateApplicationsCSV(originalApps)
        let parsed = try CSVImporter.parseApplications(from: csv)
        
        XCTAssertEqual(parsed.count, 2)
        XCTAssertEqual(parsed[0].location, "Cupertino, CA; Seattle, WA; Remote")
        XCTAssertEqual(parsed[1].location, "Menlo Park, CA; New York, NY; London, UK")
    }

    func testPureZipArchive() throws {
        let entry1 = ZipEntry(name: "test1.txt", data: Data("Hello World 123".utf8))
        let entry2 = ZipEntry(name: "nested/test2.json", data: Data("{\"key\": \"value\"}".utf8))
        
        let zip = ZipArchive.createZip(entries: [entry1, entry2])
        XCTAssertGreaterThan(zip.count, 0)
        
        let extracted = try ZipArchive.extractZip(from: zip)
        XCTAssertEqual(extracted.count, 2)
        XCTAssertEqual(extracted[0].name, "test1.txt")
        XCTAssertEqual(String(data: extracted[0].data, encoding: .utf8), "Hello World 123")
        XCTAssertEqual(extracted[1].name, "test2.json")
        XCTAssertEqual(String(data: extracted[1].data, encoding: .utf8), "{\"key\": \"value\"}")
    }

    func testBackupExportAndInspectRoundtrip() throws {
        let dbQueue = try DatabaseQueue()
        try AppDatabase.setupMigrations(dbQueue)
        let service = ApplicationService(dbQueue: dbQueue)
        
        UserDefaults.standard.set("## My Musings\n- Thoughts on system architecture.", forKey: "musingsNotesTab")
        UserDefaults.standard.set("Quick python snippet:\n```python\nprint('hello')\n```", forKey: "homePageNotesDump")
        UserDefaults.standard.set("Denver, CO|Boulder, CO", forKey: "customLocations")
        
        let testQuery = SavedQuery(name: "Test Query", sql: "SELECT * FROM application;")
        let queryData = try JSONEncoder().encode([testQuery])
        UserDefaults.standard.set(String(data: queryData, encoding: .utf8)!, forKey: "savedSQLQueriesData")
        
        let (zipURL, metadata) = try BackupService.createBackupZip(using: service)
        XCTAssertTrue(FileManager.default.fileExists(atPath: zipURL.path))
        XCTAssertTrue(metadata.hasMusings)
        XCTAssertTrue(metadata.hasDashboardNotes)
        XCTAssertGreaterThanOrEqual(metadata.customLocationsCount, 2)
        XCTAssertGreaterThanOrEqual(metadata.savedQueriesCount, 1)
        
        let (_, inspected, cleanup) = try BackupService.inspectBackup(from: zipURL)
        defer { cleanup() }
        
        XCTAssertEqual(inspected.hasMusings, true)
        XCTAssertEqual(inspected.hasDashboardNotes, true)
        XCTAssertEqual(inspected.savedQueriesCount, metadata.savedQueriesCount)
        XCTAssertEqual(inspected.customLocationsCount, metadata.customLocationsCount)
    }

    func testBackupReplaceAllIdempotency() throws {
        let dbQueue = try DatabaseQueue()
        try AppDatabase.setupMigrations(dbQueue)
        let service = ApplicationService(dbQueue: dbQueue)
        
        // Prepare mock applications & ledger
        var app1 = JobApplication(
            id: 991,
            companyName: "Idempotency Corp",
            role: "Site Reliability Engineer",
            roleExtraNotes: "High availability",
            duration: "Full-time",
            season: "Spring 2027",
            location: "Austin, TX; Remote",
            notes: "Initial note"
        )
        try service.createApplication(&app1, skipLedger: true)
        
        var entry1 = LedgerEntry(
            ledgerId: 9901,
            createdAt: Date(timeIntervalSince1970: 1700000000),
            type: .applied,
            applicationId: 991,
            update: "Applied via referral",
            timezone: "America/Chicago"
        )
        try service.addLedgerEntry(&entry1)
        
        UserDefaults.standard.set("Idempotent Musing Note", forKey: "musingsNotesTab")
        UserDefaults.standard.set("Idempotent Dashboard Note", forKey: "homePageNotesDump")
        UserDefaults.standard.set("Miami, FL|Toronto, Canada", forKey: "customLocations")
        
        // Export to zip
        let (zipURL, _) = try BackupService.createBackupZip(using: service)
        
        // Run import in replaceAll mode multiple times sequentially
        for _ in 1...3 {
            let result = try BackupService.importBackup(from: zipURL, mode: .replaceAll, using: service)
            XCTAssertGreaterThanOrEqual(result.applicationsCount, 1)
            XCTAssertGreaterThanOrEqual(result.ledgerCount, 1)
            
            let restoredApp = try service.fetchApplication(id: 991)
            XCTAssertNotNil(restoredApp)
            XCTAssertEqual(restoredApp?.companyName, "Idempotency Corp")
            XCTAssertEqual(restoredApp?.location, "Austin, TX; Remote")
            
            let musings = UserDefaults.standard.string(forKey: "musingsNotesTab")
            XCTAssertEqual(musings, "Idempotent Musing Note")
            
            let notes = UserDefaults.standard.string(forKey: "homePageNotesDump")
            XCTAssertEqual(notes, "Idempotent Dashboard Note")
            
            let locations = UserDefaults.standard.string(forKey: "customLocations")
            XCTAssertEqual(locations, "Miami, FL|Toronto, Canada")
        }
        
        // Cleanup test entries
        try service.deleteApplications(ids: [991])
        try service.deleteLedgerEntries(ids: [9901])
    }

    func testBackupMergeMode() throws {
        let dbQueue = try DatabaseQueue()
        try AppDatabase.setupMigrations(dbQueue)
        let service = ApplicationService(dbQueue: dbQueue)
        
        // Create initial local application
        var existingApp = JobApplication(
            id: 881,
            companyName: "Local Co",
            role: "Frontend Dev",
            roleExtraNotes: nil,
            duration: "Full-time",
            season: "Fall 2026",
            location: "San Francisco, CA",
            notes: "Local note"
        )
        try service.createApplication(&existingApp, skipLedger: true)
        
        // Set local preferences
        UserDefaults.standard.set("Local Musings", forKey: "musingsNotesTab")
        UserDefaults.standard.set("Tokyo, Japan", forKey: "customLocations")
        
        // Create a backup archive from modified state
        var backupApp = JobApplication(
            id: 882,
            companyName: "Remote Co",
            role: "Backend Dev",
            roleExtraNotes: nil,
            duration: "Full-time",
            season: "Fall 2026",
            location: "Remote",
            notes: "Backup note"
        )
        try service.createApplication(&backupApp, skipLedger: true)
        UserDefaults.standard.set("Paris, France", forKey: "customLocations")
        UserDefaults.standard.set("Backup Musings", forKey: "musingsNotesTab")
        
        let (zipURL, _) = try BackupService.createBackupZip(using: service)
        
        // Now reset local to only having existingApp and Tokyo
        try service.deleteApplications(ids: [882])
        UserDefaults.standard.set("Tokyo, Japan", forKey: "customLocations")
        UserDefaults.standard.set("Local Musings", forKey: "musingsNotesTab")
        
        // Merge backup
        _ = try BackupService.importBackup(from: zipURL, mode: .merge, using: service)
        
        // Check that both applications exist
        let app881 = try service.fetchApplication(id: 881)
        let app882 = try service.fetchApplication(id: 882)
        XCTAssertNotNil(app881)
        XCTAssertNotNil(app882)
        
        // Check locations merged
        let mergedLocations = (UserDefaults.standard.string(forKey: "customLocations") ?? "").split(separator: "|").map(String.init)
        XCTAssertTrue(mergedLocations.contains("Tokyo, Japan"))
        XCTAssertTrue(mergedLocations.contains("Paris, France"))
        
        // Cleanup test entries
        try service.deleteApplications(ids: [881, 882])
    }

    func testCreateApplicationWithoutExplicitIdCreatesAppliedLedgerEntry() throws {
        let dbQueue = try DatabaseQueue()
        try AppDatabase.setupMigrations(dbQueue)
        let service = ApplicationService(dbQueue: dbQueue)
        
        let testDate = Date()
        var app = JobApplication(
            companyName: "Acme Corp",
            role: "Software Engineer",
            roleExtraNotes: "Distributed systems",
            duration: "Full-time",
            season: "Fall 2026",
            location: "San Francisco, CA",
            notes: "Referral applied"
        )
        try service.createApplication(&app, initialEventDate: testDate, timezone: "America/New_York")
        
        // Assert ID was populated upon insert
        guard let appId = app.id else {
            XCTFail("app.id should not be nil after insert")
            return
        }
        XCTAssertGreaterThan(appId, 0)
        
        // Assert Applied ledger entry was created
        let ledgerEntries = try service.fetchLedgerEntries(for: appId)
        XCTAssertEqual(ledgerEntries.count, 1)
        
        let entry = ledgerEntries[0]
        XCTAssertEqual(entry.applicationId, appId)
        XCTAssertEqual(entry.type, .applied)
        XCTAssertEqual(entry.update, "Initial Application")
        XCTAssertEqual(entry.timezone, "America/New_York")
        XCTAssertEqual(entry.createdAt.timeIntervalSince1970, testDate.timeIntervalSince1970, accuracy: 1.0)
        
        // Assert application_status_view derives appliedAt properly
        let statusRecords = try service.fetchApplications()
        let record = statusRecords.first { $0.applicationId == appId }
        XCTAssertNotNil(record)
        XCTAssertEqual(record?.companyName, "Acme Corp")
        XCTAssertEqual(record?.appliedAt?.timeIntervalSince1970 ?? 0, testDate.timeIntervalSince1970, accuracy: 1.0)
        XCTAssertEqual(record?.status, .pending)
    }

    func testCreateApplicationWithExplicitIdCreatesAppliedLedgerEntry() throws {
        let dbQueue = try DatabaseQueue()
        try AppDatabase.setupMigrations(dbQueue)
        let service = ApplicationService(dbQueue: dbQueue)
        
        let testDate = Date(timeIntervalSince1970: 1710000000)
        var app = JobApplication(
            id: 777,
            companyName: "Explicit ID Corp",
            role: "Platform Engineer",
            location: "Remote"
        )
        
        try service.createApplication(&app, initialEventDate: testDate, timezone: "UTC")
        XCTAssertEqual(app.id, 777)
        
        let ledgerEntries = try service.fetchLedgerEntries(for: 777)
        XCTAssertEqual(ledgerEntries.count, 1)
        XCTAssertEqual(ledgerEntries[0].type, .applied)
        XCTAssertEqual(ledgerEntries[0].timezone, "UTC")
    }

    func testCreateApplicationWithSkipLedgerTrue() throws {
        let dbQueue = try DatabaseQueue()
        try AppDatabase.setupMigrations(dbQueue)
        let service = ApplicationService(dbQueue: dbQueue)
        
        var app = JobApplication(
            companyName: "No Ledger Corp",
            role: "QA Engineer"
        )
        
        try service.createApplication(&app, skipLedger: true)
        guard let appId = app.id else {
            XCTFail("app.id should not be nil after insert")
            return
        }
        
        let ledgerEntries = try service.fetchLedgerEntries(for: appId)
        XCTAssertEqual(ledgerEntries.count, 0)
    }

    func testApplicationStatusRecordSorting() {
        let baseDate = Date(timeIntervalSince1970: 1_800_000_000)
        let alpha = ApplicationStatusRecord(
            applicationId: 1,
            companyName: "Alpha",
            role: "Backend Engineer",
            roleExtraNotes: nil,
            duration: nil,
            location: nil,
            season: nil,
            notes: nil,
            numInterviews: 0,
            numOAs: 0,
            appliedAt: baseDate.addingTimeInterval(100),
            lastUpdated: baseDate.addingTimeInterval(300),
            statusRaw: ApplicationStatus.pending.rawValue
        )
        let beta = ApplicationStatusRecord(
            applicationId: 2,
            companyName: "Beta",
            role: "Analytics Engineer",
            roleExtraNotes: nil,
            duration: nil,
            location: nil,
            season: nil,
            notes: nil,
            numInterviews: 0,
            numOAs: 0,
            appliedAt: baseDate.addingTimeInterval(300),
            lastUpdated: baseDate.addingTimeInterval(100),
            statusRaw: ApplicationStatus.pending.rawValue
        )
        let gamma = ApplicationStatusRecord(
            applicationId: 3,
            companyName: "Gamma",
            role: "Systems Engineer",
            roleExtraNotes: nil,
            duration: nil,
            location: nil,
            season: nil,
            notes: nil,
            numInterviews: 0,
            numOAs: 0,
            appliedAt: baseDate.addingTimeInterval(200),
            lastUpdated: baseDate.addingTimeInterval(500),
            statusRaw: ApplicationStatus.pending.rawValue
        )

        let records = [beta, alpha, gamma]

        // Default lastUpdated descending: gamma (500), alpha (300), beta (100)
        XCTAssertEqual(
            ApplicationStatusRecord.sorted(records, by: .lastUpdated, ascending: ApplicationSortOption.lastUpdated.defaultAscending).map(\.applicationId),
            [3, 1, 2]
        )
        XCTAssertEqual(
            ApplicationStatusRecord.sorted(records, by: .lastUpdated, ascending: true).map(\.applicationId),
            [2, 1, 3]
        )

        // Company ascending: Alpha (1), Beta (2), Gamma (3)
        XCTAssertEqual(
            ApplicationStatusRecord.sorted(records, by: .company, ascending: ApplicationSortOption.company.defaultAscending).map(\.applicationId),
            [1, 2, 3]
        )

        // Role ascending: Analytics (2), Backend (1), Systems (3)
        XCTAssertEqual(
            ApplicationStatusRecord.sorted(records, by: .role, ascending: ApplicationSortOption.role.defaultAscending).map(\.applicationId),
            [2, 1, 3]
        )

        // Applied Date descending: Beta (300), Gamma (200), Alpha (100)
        XCTAssertEqual(
            ApplicationStatusRecord.sorted(records, by: .appliedAt, ascending: ApplicationSortOption.appliedAt.defaultAscending).map(\.applicationId),
            [2, 3, 1]
        )

        // ID ascending & descending
        XCTAssertEqual(
            ApplicationStatusRecord.sorted(records, by: .applicationId, ascending: true).map(\.applicationId),
            [1, 2, 3]
        )
        XCTAssertEqual(
            ApplicationStatusRecord.sorted(records, by: .applicationId, ascending: false).map(\.applicationId),
            [3, 2, 1]
        )
    }

    func testChartDateFilterEffectiveRange() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(secondsFromGMT: 0))
        let now = Date(timeIntervalSince1970: 1_800_000_000)

        var filter = ChartDateFilter()
        // Disabled by default
        let disabledRange = filter.effectiveRange(relativeTo: now, calendar: calendar)
        XCTAssertNil(disabledRange.start)
        XCTAssertNil(disabledRange.end)

        // Relative mode: 7 days
        filter.isEnabled = true
        filter.mode = .relative
        filter.relativeCount = 7
        filter.relativeUnit = .day
        let sevenDaysRange = filter.effectiveRange(relativeTo: now, calendar: calendar)
        XCTAssertEqual(sevenDaysRange.start, calendar.date(byAdding: .day, value: -7, to: now))
        XCTAssertEqual(sevenDaysRange.end, now)

        // Relative mode: 2 weeks
        filter.relativeCount = 2
        filter.relativeUnit = .week
        let twoWeeksRange = filter.effectiveRange(relativeTo: now, calendar: calendar)
        XCTAssertEqual(twoWeeksRange.start, calendar.date(byAdding: .weekOfYear, value: -2, to: now))
        XCTAssertEqual(twoWeeksRange.end, now)

        // Relative mode: 3 months
        filter.relativeCount = 3
        filter.relativeUnit = .month
        let threeMonthsRange = filter.effectiveRange(relativeTo: now, calendar: calendar)
        XCTAssertEqual(threeMonthsRange.start, calendar.date(byAdding: .month, value: -3, to: now))
        XCTAssertEqual(threeMonthsRange.end, now)

        // Relative mode: 1 year
        filter.relativeCount = 1
        filter.relativeUnit = .year
        let oneYearRange = filter.effectiveRange(relativeTo: now, calendar: calendar)
        XCTAssertEqual(oneYearRange.start, calendar.date(byAdding: .year, value: -1, to: now))
        XCTAssertEqual(oneYearRange.end, now)

        // Singular / plural unit labels
        XCTAssertEqual(RelativeDateUnit.day.label(for: 1), "day")
        XCTAssertEqual(RelativeDateUnit.day.label(for: 5), "days")
        XCTAssertEqual(RelativeDateUnit.month.label(for: 1), "month")
        XCTAssertEqual(RelativeDateUnit.month.label(for: 6), "months")

        // Fixed date range mode
        let customStart = now.addingTimeInterval(-86_400 * 10)
        let customEnd = now.addingTimeInterval(-86_400)
        filter.mode = .dateRange
        filter.startDate = customStart
        filter.endDate = customEnd
        let customRange = filter.effectiveRange(relativeTo: now, calendar: calendar)
        XCTAssertEqual(customRange.start, customStart)
        XCTAssertEqual(customRange.end, customEnd)
    }
}


