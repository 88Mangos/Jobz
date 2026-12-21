import SwiftUI
import GRDB
import Textual

struct ScratchpadView: View {
    @State private var applications: [ApplicationStatusRecord] = []
    @State private var timeline: [LedgerEntry] = []
    
    @State private var selectedApplicationId: Int64? = nil
    @State private var applicationSearch = ""
    @State private var isApplicationPickerPresented = false
    @State private var sortOption: ApplicationSortOption = .lastUpdated
    @State private var sortAscending = false
    @State private var selectedApplication: JobApplication? = nil
    @State private var location: String? = nil
    @State private var roleNotes = ""
    @State private var applicationNotes = ""
    @State private var editingEntry: LedgerEntry? = nil
    @State private var date = Date()
    @State private var timezone: String? = ScratchpadView.defaultTimezone
    @State private var type: EventType = .update
    @State private var notes = ""
    @FocusState private var isApplicationSearchFocused: Bool
    
    private let applicationService = ApplicationService()
    private let compactLayoutBreakpoint: CGFloat = 900
    
    private static var defaultTimezone: String {
        let currentId = TimeZone.current.identifier
        let supported = ["America/New_York", "America/Chicago", "America/Los_Angeles", "UTC"]
        return supported.contains(currentId) ? currentId : "America/New_York"
    }
    
    private var supportedTimezones: [String] {
        var zones = ["America/New_York", "America/Chicago", "America/Los_Angeles", "UTC"]
        let current = TimeZone.current.identifier
        if !zones.contains(current) {
            zones.insert(current, at: 0)
        }
        if let tz = timezone, !tz.isEmpty, !zones.contains(tz) {
            zones.insert(tz, at: 0)
        }
        return zones
    }
    
    private var sortedApplications: [ApplicationStatusRecord] {
        ApplicationStatusRecord.sorted(applications, by: sortOption, ascending: sortAscending)
    }

    private var filteredApplications: [ApplicationStatusRecord] {
        let query = applicationSearch.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return sortedApplications }

        return sortedApplications.filter { application in
            application.companyName.localizedCaseInsensitiveContains(query)
                || application.role.localizedCaseInsensitiveContains(query)
                || String(application.applicationId).localizedCaseInsensitiveContains(query)
        }
    }

    private var applicationDetailsChanged: Bool {
        guard let selectedApplication else { return false }
        return normalized(location) != normalized(selectedApplication.location)
            || normalized(roleNotes) != normalized(selectedApplication.roleExtraNotes)
            || normalized(applicationNotes) != normalized(selectedApplication.notes)
    }

    private var existingLocations: [String] {
        Array(Set(applications.compactMap(\.location).flatMap {
            LocationParser.parseLocations(from: $0)
        }))
        .sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }
    
    var body: some View {
        GeometryReader { windowGeometry in
            scratchpadContent(
                isCompact: windowGeometry.size.width <= compactLayoutBreakpoint
            )
        }
        .navigationTitle("Edit Application")
        .onAppear {
            loadApplications()
        }
        .task(id: selectedApplicationId) {
            resetToNewEvent()
            loadApplicationDetails(for: selectedApplicationId)
            loadTimeline(for: selectedApplicationId)
        }
    }

    private func scratchpadContent(isCompact: Bool) -> some View {
        VStack(spacing: 0) {
            VStack(spacing: 12) {
                applicationControls

                if selectedApplicationId != nil {
                    Divider()
                    applicationDetails(isCompact: isCompact)
                    Divider()
                    timelineView
                    Divider()
                    eventControls(isCompact: isCompact)
                }
            }
            .padding()
            .background(Color.gray.opacity(0.05))

            if selectedApplicationId != nil {
                Divider()
                editorAndPreview(isCompact: isCompact)
            }
        }
    }

    private func editorAndPreview(isCompact: Bool) -> some View {
        GeometryReader { geometry in
            if isCompact {
                VStack(spacing: 0) {
                    editor
                        .frame(height: geometry.size.height / 2)
                    Divider()
                    markdownPreview
                        .frame(height: geometry.size.height / 2)
                }
            } else {
                HStack(spacing: 0) {
                    editor
                        .frame(width: geometry.size.width / 2)
                    Divider()
                    markdownPreview
                        .frame(width: geometry.size.width / 2)
                }
            }
        }
    }

    private var timelineView: some View {
        ScrollView(.horizontal, showsIndicators: true) {
            if timeline.isEmpty {
                Text("No timeline events yet")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding()
            } else {
                HStack(spacing: 0) {
                    let chronologicalTimeline = Array(timeline.reversed())
                    ForEach(Array(chronologicalTimeline.enumerated()), id: \.element.sortId) { index, entry in
                        timelineEntry(
                            entry,
                            index: index,
                            count: chronologicalTimeline.count
                        )
                    }
                }
                .padding(.vertical, 6)
                .padding(.horizontal, 4)
            }
        }
        .scrollIndicators(.visible)
        .frame(height: 78)
    }

    private func timelineEntry(_ entry: LedgerEntry, index: Int, count: Int) -> some View {
        let isSelected = editingEntry?.ledgerId != nil && editingEntry?.ledgerId == entry.ledgerId

        return VStack(alignment: .center, spacing: 4) {
            Text(entry.type.rawValue)
                .font(.caption)
                .bold()
                .foregroundColor(entry.type.color)
                .lineLimit(1)

            ZStack(alignment: .center) {
                GeometryReader { geometry in
                    Path { path in
                        let startX: CGFloat = index == 0 ? geometry.size.width / 2 : 0
                        let endX: CGFloat = index == count - 1 ? geometry.size.width / 2 : geometry.size.width
                        path.move(to: CGPoint(x: startX, y: geometry.size.height / 2))
                        path.addLine(to: CGPoint(x: endX, y: geometry.size.height / 2))
                    }
                    .stroke(Color.gray.opacity(0.35), lineWidth: 2)
                }
                .frame(height: 16)

                if isSelected {
                    Circle()
                        .stroke(entry.type.color.opacity(0.4), lineWidth: 4)
                        .frame(width: 15, height: 15)
                }

                Circle()
                    .fill(entry.type.color)
                    .frame(width: isSelected ? 12 : 10, height: isSelected ? 12 : 10)
            }
            .frame(height: 16)

            Text(entry.createdAt, style: .date)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .frame(width: 120)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(isSelected ? entry.type.color.opacity(0.1) : Color.clear)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(isSelected ? entry.type.color.opacity(0.5) : Color.clear, lineWidth: 1)
        )
        .contentShape(Rectangle())
        .onTapGesture {
            if isSelected {
                resetToNewEvent()
            } else {
                selectEntryForEditing(entry)
            }
        }
    }

    private var applicationControls: some View {
        HStack(spacing: 16) {
            applicationPicker
                .frame(width: 280)
            sortPicker
            sortOrderButton
            Spacer(minLength: 0)
        }
    }

    @ViewBuilder
    private func applicationDetails(isCompact: Bool) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Text("Application Details")
                    .font(.headline)

                MultiSelectLocationMenu(
                    selectedLocationsStr: $location,
                    additionalOptions: existingLocations
                )

                Spacer(minLength: 0)

                Button(action: resetApplicationDetails) {
                    Label("Reset", systemImage: "arrow.counterclockwise")
                }
                .buttonStyle(.bordered)
                .disabled(!applicationDetailsChanged)

                Button(action: saveApplicationDetails) {
                    Label("Save Details", systemImage: "checkmark")
                }
                .buttonStyle(.borderedProminent)
                .disabled(!applicationDetailsChanged)
            }

            if isCompact {
                VStack(spacing: 10) {
                    applicationMarkdownField(title: "Role Notes", text: $roleNotes)
                    applicationMarkdownField(title: "Notes", text: $applicationNotes)
                }
            } else {
                HStack(spacing: 12) {
                    applicationMarkdownField(title: "Role Notes", text: $roleNotes)
                    applicationMarkdownField(title: "Notes", text: $applicationNotes)
                }
            }
        }
    }

    private func applicationMarkdownField(title: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.subheadline.bold())

            HStack(spacing: 0) {
                TextEditor(text: text)
                    .font(.system(.caption, design: .monospaced))
                    .padding(6)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                Divider()

                ScrollView {
                    if text.wrappedValue.isEmpty {
                        Text("No \(title.lowercased())")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .italic()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(8)
                    } else {
                        StructuredText(markdown: text.wrappedValue)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .textual.textSelection(.enabled)
                            .padding(8)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.gray.opacity(0.02))
            }
            .frame(height: 112)
            .background(Color.primary.opacity(0.025))
            .clipShape(RoundedRectangle(cornerRadius: 6))
            .overlay {
                RoundedRectangle(cornerRadius: 6)
                    .stroke(Color.primary.opacity(0.12), lineWidth: 1)
            }
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private func eventControls(isCompact: Bool) -> some View {
        if isCompact {
            compactEventControls
        } else {
            HStack(spacing: 12) {
                eventTypePicker
                DatePicker("", selection: $date, displayedComponents: [.date, .hourAndMinute])
                    .labelsHidden()
                timezonePicker
                Spacer(minLength: 0)
                actionButtons
            }
        }
    }

    private var compactEventControls: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) {
                eventTypePicker
                compactDatePicker
                timezonePicker
                Spacer(minLength: 0)
                actionButtons
            }

            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    eventTypePicker
                    compactDatePicker
                    timezonePicker
                    Spacer(minLength: 0)
                }

                HStack(spacing: 12) {
                    Spacer(minLength: 0)
                    actionButtons
                }
            }
        }
    }

    private var compactDatePicker: some View {
        DatePicker("Datetime", selection: $date, displayedComponents: [.date, .hourAndMinute])
            .fixedSize(horizontal: true, vertical: false)
            .labelsHidden()
    }

    private var applicationPicker: some View {
        Button {
            applicationSearch = ""
            isApplicationPickerPresented.toggle()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                Text(selectedApplicationLabel)
                    .lineLimit(1)
                Spacer(minLength: 8)
                Image(systemName: isApplicationPickerPresented ? "chevron.up" : "chevron.down")
                    .font(.caption)
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 6))
            .overlay {
                RoundedRectangle(cornerRadius: 6)
                    .stroke(Color.primary.opacity(0.15), lineWidth: 1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("Search for an application")
        .popover(isPresented: $isApplicationPickerPresented, arrowEdge: .top) {
            VStack(spacing: 8) {
                TextField("Search company, role, or ID", text: $applicationSearch)
                    .textFieldStyle(.roundedBorder)
                    .focused($isApplicationSearchFocused)

                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 2) {
                        if selectedApplicationId != nil {
                            applicationSelectionButton(
                                title: "Clear selection",
                                systemImage: "xmark.circle",
                                applicationId: nil
                            )
                            Divider()
                                .padding(.vertical, 3)
                        }

                        if filteredApplications.isEmpty {
                            ContentUnavailableView.search(text: applicationSearch)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 24)
                        } else {
                            ForEach(filteredApplications) { application in
                                applicationSelectionButton(
                                    title: applicationLabel(application),
                                    systemImage: selectedApplicationId == application.applicationId
                                        ? "checkmark.circle.fill"
                                        : "briefcase",
                                    applicationId: application.applicationId
                                )
                            }
                        }
                    }
                }
            }
            .padding(12)
            .frame(width: 420, height: 360)
            .task {
                isApplicationSearchFocused = true
            }
        }
    }

    private var selectedApplicationLabel: String {
        guard let selectedApplicationId,
              let application = applications.first(where: { $0.applicationId == selectedApplicationId }) else {
            return "Select Application"
        }
        return applicationLabel(application)
    }

    private func applicationLabel(_ application: ApplicationStatusRecord) -> String {
        "\(application.companyName) (ID: \(application.applicationId)) - \(application.role)"
    }

    private func applicationSelectionButton(
        title: String,
        systemImage: String,
        applicationId: Int64?
    ) -> some View {
        Button {
            selectedApplicationId = applicationId
            applicationSearch = ""
            isApplicationPickerPresented = false
        } label: {
            Label(title, systemImage: systemImage)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var sortPicker: some View {
        Picker("Sort By", selection: Binding(
            get: { sortOption },
            set: { newValue in
                sortOption = newValue
            }
        )) {
            ForEach(ApplicationSortOption.allCases) { option in
                Text(option.rawValue).tag(option)
            }
        }
        .pickerStyle(.menu)
        .fixedSize()
        .help("Sort applications by \(sortOption.rawValue)")
    }

    private var sortOrderButton: some View {
        Button {
            sortAscending.toggle()
        } label: {
            Label(
                sortAscending ? "Ascending" : "Descending",
                systemImage: sortAscending ? "arrow.up" : "arrow.down"
            )
            .frame(width: 100, alignment: .leading)
        }
        .buttonStyle(.bordered)
        .fixedSize()
        .help(sortAscending ? "Switch to descending" : "Switch to ascending")
    }

    private var eventTypePicker: some View {
        Picker("Event Type", selection: $type) {
            ForEach(EventType.allCases) { eventType in
                Text(eventType.rawValue).tag(eventType)
            }
        }
        .frame(width: 150)
        .labelsHidden()
    }

    private var timezonePicker: some View {
        Picker("Timezone", selection: $timezone) {
            Text("None").tag(String?.none)
            ForEach(supportedTimezones, id: \.self) { timezoneID in
                Text(TimeZone.formattedLabel(for: timezoneID, date: date))
                    .tag(String?.some(timezoneID))
            }
        }
        .pickerStyle(.menu)
        .frame(minWidth: 260, alignment: .leading)
        .fixedSize(horizontal: true, vertical: false)
        .layoutPriority(1)
        .labelsHidden()
    }

    @ViewBuilder
    private var actionButtons: some View {
        if editingEntry != nil {
            Button(action: resetToNewEvent) {
                Label("New Event", systemImage: "plus")
            }
            .buttonStyle(.bordered)
        }

        Button(action: saveNote) {
            Label(
                editingEntry != nil ? "Update Event" : "Add to Timeline",
                systemImage: editingEntry != nil ? "checkmark.circle" : "square.and.arrow.down"
            )
        }
        .buttonStyle(.borderedProminent)
        .disabled(selectedApplicationId == nil)
    }

    private var editor: some View {
        TextEditor(text: $notes)
            .font(.system(.body, design: .monospaced))
            .padding()
    }

    private var markdownPreview: some View {
        ScrollView {
            StructuredText(markdown: notes)
                .frame(maxWidth: .infinity, alignment: .leading)
                .textual.textSelection(.enabled)
                .padding()
        }
        .background(Color.gray.opacity(0.02))
    }

    private func loadApplications() {
        do {
            applications = try applicationService.fetchApplications()
        } catch {
            print("Failed to load applications: \(error)")
        }
    }

    private func loadApplicationDetails(for appId: Int64?) {
        guard let appId else {
            selectedApplication = nil
            location = nil
            roleNotes = ""
            applicationNotes = ""
            return
        }

        do {
            selectedApplication = try applicationService.fetchApplication(id: appId)
            resetApplicationDetails()
        } catch {
            print("Failed to load application details: \(error)")
        }
    }

    private func resetApplicationDetails() {
        location = selectedApplication?.location
        roleNotes = selectedApplication?.roleExtraNotes ?? ""
        applicationNotes = selectedApplication?.notes ?? ""
    }

    private func saveApplicationDetails() {
        guard var application = selectedApplication else { return }

        application.location = normalized(location)
        application.roleExtraNotes = normalized(roleNotes)
        application.notes = normalized(applicationNotes)

        do {
            try applicationService.updateApplication(application)
            selectedApplication = application
            resetApplicationDetails()
            loadApplications()
        } catch {
            print("Failed to save application details: \(error)")
        }
    }

    private func normalized(_ value: String?) -> String? {
        guard let value else { return nil }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : value
    }
    
    private func loadTimeline(for appId: Int64?) {
        guard let appId = appId else {
            timeline = []
            return
        }
        do {
            timeline = try applicationService.fetchLedgerEntries(for: appId)
        } catch {
            print("Failed to load timeline: \(error)")
        }
    }
    
    private func selectEntryForEditing(_ entry: LedgerEntry) {
        editingEntry = entry
        type = entry.type
        date = entry.createdAt
        timezone = entry.timezone
        notes = entry.update ?? ""
    }
    
    private func resetToNewEvent() {
        editingEntry = nil
        type = .update
        date = Date()
        timezone = Self.defaultTimezone
        notes = ""
    }
    
    private func saveNote() {
        guard let appId = selectedApplicationId else { return }
        
        do {
            if var existing = editingEntry {
                existing.type = type
                existing.createdAt = date
                existing.update = notes.isEmpty ? nil : notes
                existing.timezone = timezone
                try applicationService.updateLedgerEntry(existing)
            } else {
                var entry = LedgerEntry(
                    createdAt: date,
                    type: type,
                    applicationId: appId,
                    update: notes.isEmpty ? nil : notes,
                    timezone: timezone
                )
                try applicationService.addLedgerEntry(&entry)
            }
            resetToNewEvent()
            loadApplications()
            loadTimeline(for: appId)
        } catch {
            print("Failed to save note: \(error)")
        }
    }
}
