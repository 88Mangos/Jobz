import SwiftUI
import GRDB
import Textual

struct ScratchpadView: View {
    @State private var applications: [ApplicationStatusRecord] = []
    @State private var timeline: [LedgerEntry] = []
    
    @State private var selectedApplicationId: Int64? = nil
    @State private var sortOption: ApplicationSortOption = .lastUpdated
    @State private var sortAscending: Bool = ApplicationSortOption.lastUpdated.defaultAscending
    @State private var editingEntry: LedgerEntry? = nil
    @State private var date = Date()
    @State private var timezone: String? = ScratchpadView.defaultTimezone
    @State private var type: EventType = .update
    @State private var notes = ""
    
    private let applicationService = ApplicationService()
    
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
    
    var body: some View {
        VStack(spacing: 0) {
            // Header Bar
            VStack(spacing: 12) {
                HStack(spacing: 16) {
                    Picker("Application", selection: $selectedApplicationId) {
                        Text("Select Application").tag(Int64?.none)
                        ForEach(sortedApplications) { app in
                            Text("\(app.companyName) (ID: \(app.applicationId)) - \(app.role)").tag(Int64?.some(app.applicationId))
                        }
                    }
                    .pickerStyle(.menu)
                    .frame(width: 280)

                    Menu {
                        Picker("Sort By", selection: Binding(
                            get: { sortOption },
                            set: { newValue in
                                sortOption = newValue
                                sortAscending = newValue.defaultAscending
                            }
                        )) {
                            ForEach(ApplicationSortOption.allCases) { option in
                                Text(option.rawValue).tag(option)
                            }
                        }
                        Divider()
                        Picker("Order", selection: $sortAscending) {
                            Text("Ascending").tag(true)
                            Text("Descending").tag(false)
                        }
                    } label: {
                        Label(sortOption.rawValue, systemImage: "arrow.up.arrow.down")
                    }
                    .fixedSize()
                    .help("Sort applications (\(sortOption.rawValue), \(sortAscending ? "Ascending" : "Descending"))")
                    
                    Picker("Event Type", selection: $type) {
                        ForEach(EventType.allCases) { t in
                            Text(t.rawValue).tag(t)
                        }
                    }
                    .frame(width: 150)
                    
                    DatePicker("", selection: $date, displayedComponents: [.date, .hourAndMinute])
                        .labelsHidden()
                    
                    Picker("Timezone", selection: $timezone) {
                        Text("None").tag(String?.none)
                        ForEach(supportedTimezones, id: \.self) { tzId in
                            Text(TimeZone.formattedLabel(for: tzId, date: date)).tag(String?.some(tzId))
                        }
                    }
                    .frame(width: 150)
                    
                    Spacer()
                    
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
                
                if selectedApplicationId != nil {
                    Divider()
                    ScrollView(.horizontal, showsIndicators: false) {
                        if timeline.isEmpty {
                            Text("No timeline events yet")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .padding()
                        } else {
                            HStack(spacing: 0) {
                                let chronologicalTimeline = Array(timeline.reversed())
                                ForEach(Array(chronologicalTimeline.enumerated()), id: \.element.sortId) { index, entry in
                                    let isSelected = editingEntry?.ledgerId != nil && editingEntry?.ledgerId == entry.ledgerId
                                    VStack(alignment: .center, spacing: 4) {
                                        Text(entry.type.rawValue)
                                            .font(.caption)
                                            .bold()
                                            .foregroundColor(entry.type.color)
                                            .lineLimit(1)
                                        
                                        ZStack(alignment: .center) {
                                            GeometryReader { geometry in
                                                Path { path in
                                                    let startX: CGFloat = (index == 0) ? geometry.size.width / 2 : 0
                                                    let endX: CGFloat = (index == chronologicalTimeline.count - 1) ? geometry.size.width / 2 : geometry.size.width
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
                            }
                            .padding(.vertical, 6)
                            .padding(.horizontal, 4)
                        }
                    }
                    .frame(height: 78)
                }
            }
            .padding()
            .background(Color.gray.opacity(0.05))
            
            Divider()
            
            // Editor and Preview
            GeometryReader { geometry in
                HStack(spacing: 0) {
                    TextEditor(text: $notes)
                        .font(.system(.body, design: .monospaced))
                        .padding()
                        .frame(width: geometry.size.width / 2)
                    
                    Divider()
                    
                    ScrollView {
                        VStack(alignment: .leading) {
                            StructuredText(markdown: notes)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .textual.textSelection(.enabled)
                                .padding()
                        }
                    }
                    .frame(width: geometry.size.width / 2)
                    .background(Color.gray.opacity(0.02))
                }
            }
        }
        .navigationTitle("Edit Application")
        .onAppear {
            loadApplications()
        }
        .task(id: selectedApplicationId) {
            resetToNewEvent()
            loadTimeline(for: selectedApplicationId)
        }
    }
    
    
    private func loadApplications() {
        do {
            applications = try applicationService.fetchApplications()
        } catch {
            print("Failed to load applications: \(error)")
        }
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
