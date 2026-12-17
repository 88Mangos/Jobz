import SwiftUI
import GRDB

struct SummaryDetailView: View {
    let applicationId: Int64

    @State private var application: JobApplication?
    @State private var ledgerEntries: [LedgerEntry] = []
    @State private var presentedSheet: PresentedSheet?
    @State private var editingField: EditableApplicationField?
    @State private var notesDraft = ""
    @State private var locationDraft: String?

    private let applicationService = ApplicationService()

    var body: some View {
        ScrollView {
            Group {
                if let application {
                    VStack(alignment: .leading, spacing: 20) {
                        ApplicationSummaryHeader(
                            application: application,
                            editingField: $editingField,
                            notesDraft: $notesDraft,
                            locationDraft: $locationDraft,
                            onSaveNotes: { save(.notes, for: application) },
                            onSaveLocation: { save(.location, for: application) }
                        )

                        Divider()

                        ApplicationTimeline(
                            entries: ledgerEntries,
                            onAdd: { presentedSheet = .addEntry },
                            onSelect: { presentedSheet = .editEntry($0) }
                        )
                    }
                } else {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                }
            }
            .padding()
        }
        .task(id: applicationId) { loadData() }
        .sheet(item: $presentedSheet) { sheet in
            switch sheet {
            case .addEntry:
                AddLedgerEventForm(applicationId: applicationId, onSave: loadData)
            case .editEntry(let entry):
                EditLedgerEventForm(entry: entry, onSave: loadData)
            }
        }
    }

    private func loadData() {
        do {
            application = try applicationService.fetchApplication(id: applicationId)
            ledgerEntries = try applicationService.fetchLedgerEntries(for: applicationId)
        } catch {
            print("Error loading application details: \(error)")
        }
    }

    private func save(_ field: EditableApplicationField, for application: JobApplication) {
        var updatedApplication = application

        switch field {
        case .notes:
            updatedApplication.notes = notesDraft.nilIfEmpty
        case .location:
            updatedApplication.location = locationDraft?.nilIfEmpty
        }

        do {
            try applicationService.dbQueue.write { db in
                try updatedApplication.update(db)
            }
            self.application = updatedApplication
            editingField = nil
        } catch {
            print("Failed to save \(field): \(error)")
        }
    }
}

private enum PresentedSheet: Identifiable {
    case addEntry
    case editEntry(LedgerEntry)

    var id: String {
        switch self {
        case .addEntry: "add-entry"
        case .editEntry(let entry): "edit-entry-\(entry.sortId)"
        }
    }
}

enum EditableApplicationField {
    case notes
    case location
}

private extension String {
    var nilIfEmpty: String? {
        isEmpty ? nil : self
    }
}
