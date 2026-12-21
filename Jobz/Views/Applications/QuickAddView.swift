import SwiftUI

struct QuickAddView: View {
    var onGoToSummary: (Int64) -> Void = { _ in }

    @State private var existingCompanies: [String] = []
    @State private var existingRoles: [String] = []
    @State private var existingSeasons: [String] = []
    @State private var existingDurations: [String] = []
    @State private var existingLocations: [String] = []
    
    @State private var company = ""
    @State private var role = ""
    
    @State private var roleExtraNotes = ""
    
    @State private var season = ""
    
    @State private var duration = ""
    @State private var location: String? = nil
    
    @State private var notes = ""
    @State private var date = Date()
    @State private var timezone: String? = {
        let currentId = TimeZone.current.identifier
        let supported = ["America/New_York", "America/Chicago", "America/Los_Angeles", "UTC"]
        return supported.contains(currentId) ? currentId : "America/New_York"
    }()
    @State private var savedApplicationId: Int64?
    @State private var lastSavedSnapshot: FormSnapshot?
    @State private var newFormBaseline: FormSnapshot?
    
    private let defaultDurations = ["Full-time", "Internship", "Co-op", "Part-time", "Contract"]
    
    private var availableDurations: [String] {
        var list = defaultDurations
        for d in existingDurations {
            if !list.contains(d) {
                list.append(d)
            }
        }
        return list
    }
    
    private var supportedTimezones: [String] {
        var zones = ["America/New_York", "America/Chicago", "America/Los_Angeles", "UTC"]
        let current = TimeZone.current.identifier
        if !zones.contains(current) {
            zones.insert(current, at: 0)
        }
        return zones
    }
    
    private let applicationService = ApplicationService()
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {

                Form {
                    Section(header: Text("Core Details")) {
                        SearchableAddPicker(
                            title: "Company Name",
                            options: existingCompanies,
                            selection: $company
                        )

                        SearchableAddPicker(
                            title: "Role",
                            options: existingRoles,
                            selection: $role
                        )
                        
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Role Notes (Optional)")
                                .font(.subheadline)

                            TextEditor(text: $roleExtraNotes)
                                .multilineTextAlignment(.leading)
                                .frame(minHeight: 80, idealHeight: 100, maxHeight: 180)
                                .padding(5)
                                .background(Color.primary.opacity(0.03), in: RoundedRectangle(cornerRadius: 6))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 6)
                                        .stroke(Color.primary.opacity(0.15), lineWidth: 1)
                                }
                                .accessibilityLabel("Role Notes")
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    
                    Section(header: Text("Additional Details")) {
                        SearchableAddPicker(
                            title: "Season",
                            options: existingSeasons,
                            selection: $season,
                            allowsEmpty: true,
                            sort: .seasonReverseChronological
                        )

                        SearchableAddPicker(
                            title: "Job Type",
                            options: availableDurations,
                            selection: $duration,
                            allowsEmpty: true
                        )
                        
                        HStack {
                            Text("Locations")
                            Spacer()
                            MultiSelectLocationMenu(
                                selectedLocationsStr: $location,
                                additionalOptions: existingLocations
                            )
                        }
                    }
                    
                    Section(header: Text("Initial Event")) {
                        DatePicker("Applied Date & Time", selection: $date, displayedComponents: [.date, .hourAndMinute])
                        Picker("Timezone", selection: $timezone) {
                            Text("None").tag(String?.none)
                            ForEach(supportedTimezones, id: \.self) { tzId in
                                Text(TimeZone.formattedLabel(for: tzId, date: date)).tag(String?.some(tzId))
                            }
                        }
                    }
                    
                    Section(header: Text("Notes")) {
                        TextEditor(text: $notes)
                            .frame(minHeight: 100)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color.secondary.opacity(0.2), lineWidth: 1)
                            )
                    }

                    Section {
                        HStack(spacing: 10) {
                            Button("Save") {
                                save(.stay)
                            }
                            .buttonStyle(.borderedProminent)
                            .disabled(isSaveDisabled)

                            Button("Add Another") {
                                save(.addAnother)
                            }
                            .buttonStyle(.bordered)
                            .disabled(isSaveDisabled)

                            Button("Go to Summary") {
                                save(.goToSummary)
                            }
                            .buttonStyle(.bordered)
                            .disabled(isSaveDisabled)

                            Spacer(minLength: 0)

                            Label(saveStatus.text, systemImage: saveStatus.systemImage)
                                .foregroundStyle(saveStatus.color)
                        }
                    }
                }
                .formStyle(.grouped)
                
                Spacer()
            }
            .padding(30)
        }
        .navigationTitle("New Application")
        .onAppear {
            loadExistingData()
            if newFormBaseline == nil {
                newFormBaseline = currentSnapshot
            }
        }
    }
    
    private var isSaveDisabled: Bool {
        company.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
            role.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    private func loadExistingData() {
        do {
            let apps = try applicationService.fetchRawApplications()
            existingCompanies = sortedUnique(apps.map(\.companyName))
            existingRoles = sortedUnique(apps.map(\.role))
            existingSeasons = sortedUnique(apps.compactMap(\.season))
            existingDurations = sortedUnique(apps.compactMap(\.duration))
            existingLocations = sortedUnique(
                apps.compactMap(\.location).flatMap {
                    LocationParser.parseLocations(from: $0)
                }
            )
        } catch {
            print("Failed to load existing data: \(error)")
        }
    }
    
    private enum SaveAction {
        case stay
        case addAnother
        case goToSummary
    }

    private struct FormSnapshot: Equatable {
        let company: String
        let role: String
        let roleExtraNotes: String
        let season: String
        let duration: String
        let location: String?
        let notes: String
        let date: Date
        let timezone: String?
    }

    private var currentSnapshot: FormSnapshot {
        FormSnapshot(
            company: company,
            role: role,
            roleExtraNotes: roleExtraNotes,
            season: season,
            duration: duration,
            location: location,
            notes: notes,
            date: date,
            timezone: timezone
        )
    }

    private var saveStatus: (text: String, systemImage: String, color: Color) {
        if let lastSavedSnapshot, savedApplicationId != nil {
            if lastSavedSnapshot == currentSnapshot {
                return ("Saved", "checkmark.circle.fill", .green)
            }
            return ("Unsaved changes", "circle.fill", .orange)
        }

        if let newFormBaseline, newFormBaseline != currentSnapshot {
            return ("Unsaved changes", "circle.fill", .orange)
        }
        return ("Not saved yet", "circle", .secondary)
    }

    private func save(_ action: SaveAction) {
        let finalCompany = company.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalRole = role.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalSeason = optionalTrimmed(season)
        let finalDuration = optionalTrimmed(duration)
        
        var newApp = JobApplication(
            id: savedApplicationId,
            companyName: finalCompany,
            role: finalRole,
            roleExtraNotes: roleExtraNotes.isEmpty ? nil : roleExtraNotes,
            duration: finalDuration,
            season: finalSeason,
            location: location,
            notes: notes.isEmpty ? nil : notes
        )
        do {
            if savedApplicationId == nil {
                try applicationService.createApplication(&newApp, initialEventDate: date, timezone: timezone)
                savedApplicationId = newApp.id
            } else {
                try applicationService.updateApplication(
                    newApp,
                    initialEventDate: date,
                    timezone: timezone
                )
            }

            guard let applicationId = savedApplicationId else { return }
            lastSavedSnapshot = currentSnapshot
            
            // Reload data to reflect potentially new company/role/season
            loadExistingData()

            switch action {
            case .stay:
                break
            case .addAnother:
                resetForm()
            case .goToSummary:
                onGoToSummary(applicationId)
            }
        } catch {
            print("Failed to save: \(error)")
        }
    }

    private func resetForm() {
        company = ""
        role = ""
        roleExtraNotes = ""
        season = ""
        duration = ""
        location = nil
        notes = ""
        date = Date()
        timezone = {
            let currentId = TimeZone.current.identifier
            let supported = ["America/New_York", "America/Chicago", "America/Los_Angeles", "UTC"]
            return supported.contains(currentId) ? currentId : "America/New_York"
        }()
        savedApplicationId = nil
        lastSavedSnapshot = nil
        newFormBaseline = currentSnapshot
    }

    private func sortedUnique(_ values: [String]) -> [String] {
        var seen = Set<String>()
        return values
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && seen.insert($0.lowercased()).inserted }
            .sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }

    private func optionalTrimmed(_ value: String) -> String? {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}

#Preview {
    QuickAddView()
}
