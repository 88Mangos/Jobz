import SwiftUI

struct SummaryTableView: View {
    @State private var applications: [ApplicationStatusRecord] = []
    private let applicationService = ApplicationService()
    
    @Binding private var selection: ApplicationStatusRecord.ID?
    @State private var sortOrder = [KeyPathComparator(\ApplicationStatusRecord.sortLastUpdated, order: .reverse)]
    @State private var isFiltering = false
    
    @State private var filterCompanies = Set<String>()
    @State private var filterRoles = Set<String>()
    @State private var filterStatuses = Set<String>()
    
    @State private var showingInspector = false

    init(selection: Binding<ApplicationStatusRecord.ID?> = .constant(nil)) {
        _selection = selection
    }
    
    var uniqueCompanies: [String] { Set(applications.map { $0.companyName }).sorted() }
    var uniqueRoles: [String] { Set(applications.map { $0.role }).sorted() }
    var uniqueStatuses: [String] { Set(applications.map { $0.statusRaw }).sorted() }
    
    var sortedApplications: [ApplicationStatusRecord] {
        var filtered = applications
        if isFiltering {
            if !filterCompanies.isEmpty {
                filtered = filtered.filter { filterCompanies.contains($0.companyName) }
            }
            if !filterRoles.isEmpty {
                filtered = filtered.filter { filterRoles.contains($0.role) }
            }
            if !filterStatuses.isEmpty {
                filtered = filtered.filter { filterStatuses.contains($0.statusRaw) }
            }
        }
        return filtered.sorted(using: sortOrder)
    }
    
    var body: some View {
        VStack(spacing: 0) {
                if isFiltering {
                    HStack(spacing: 16) {
                        MultiSelectMenu(title: "Company", options: uniqueCompanies, selectedOptions: $filterCompanies)
                        MultiSelectMenu(title: "Role", options: uniqueRoles, selectedOptions: $filterRoles)
                        MultiSelectMenu(title: "Status", options: uniqueStatuses, selectedOptions: $filterStatuses)
                        
                        Spacer()
                        
                        Button("Clear Filters") {
                            filterCompanies.removeAll()
                            filterRoles.removeAll()
                            filterStatuses.removeAll()
                        }
                        .buttonStyle(.plain)
                        .foregroundColor(.red)
                        .disabled(filterCompanies.isEmpty && filterRoles.isEmpty && filterStatuses.isEmpty)
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 8)
                    .background(Color(NSColor.controlBackgroundColor))
                    Divider()
                }
                
                Table(sortedApplications, selection: $selection, sortOrder: $sortOrder) {
                TableColumn("Company", value: \.companyName) { app in
                    HStack(spacing: 6) {
                        if app.status.isActive {
                            Circle()
                                .fill(.green)
                                .frame(width: 7, height: 7)
                                .accessibilityLabel("Active application")
                        }
                        Text(app.companyName)
                            .fontWeight(app.status.isActive ? .semibold : .regular)
                    }
                }
                TableColumn("Role", value: \.role)
                TableColumn("Status", value: \.statusRaw) { app in
                    StatusBadgeView(status: app.status)
                }
                TableColumn("Interviews", value: \.numInterviews) { app in
                    Text("\(app.numInterviews)")
                }
                TableColumn("Assessments", value: \.numOAs) { app in
                    Text("\(app.numOAs)")
                }
                TableColumn("Applied At", value: \.sortAppliedAt) { app in
                    if let date = app.appliedAt {
                        Text(date, style: .date)
                    } else {
                        Text("-")
                    }
                }
                TableColumn("Last Updated", value: \.sortLastUpdated) { app in
                    if let date = app.lastUpdated {
                        Text(date, style: .date)
                    } else {
                        Text("-")
                    }
                }
            } // End Table
            } // End VStack
            .navigationTitle("Summary")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Toggle(isOn: $isFiltering) {
                        Label("Filter: \(isFiltering ? "On" : "Off")", systemImage: isFiltering ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                    }
                    .toggleStyle(.button)
                    .labelStyle(.titleAndIcon)
                }
                ToolbarItem(placement: .primaryAction) {
                    Button(action: { exportCSV() }) {
                        Label("Export CSV", systemImage: "square.and.arrow.up")
                    }
                    .labelStyle(.titleAndIcon)
                }
        }
        .inspector(isPresented: $showingInspector) {
            Group {
                if let selectedId = selection {
                    SummaryDetailView(applicationId: selectedId)
                } else {
                    Text("Select an application to view details")
                        .foregroundColor(.secondary)
                        .padding()
                }
            }
            .inspectorColumnWidth(min: 320, ideal: 420, max: 600)
        }
        .onChange(of: selection) { _, newValue in
            showingInspector = newValue != nil
        }
        .onAppear {
            loadApplications()
            showingInspector = selection != nil
        }
    }
    
    private func loadApplications() {
        do {
            applications = try applicationService.fetchApplications()
        } catch {
            print("Error loading applications: \(error)")
        }
    }
    
    private func exportCSV() {
        let headers = ["application_id", "company_name", "role", "role_extra_notes", "duration", "location", "season", "notes", "num_interviews", "num_oas", "applied_at", "last_updated", "status"]
        
        let formatter = ISO8601DateFormatter()
        let rows = applications.map { app in
            [
                String(app.applicationId),
                app.companyName,
                app.role,
                app.roleExtraNotes ?? "",
                app.duration ?? "",
                app.location ?? "",
                app.season ?? "",
                app.notes ?? "",
                String(app.numInterviews),
                String(app.numOAs),
                app.appliedAt.map { formatter.string(from: $0) } ?? "",
                app.lastUpdated.map { formatter.string(from: $0) } ?? "",
                app.statusRaw
            ]
        }
        
        let csvString = CSVExporter.generateCSV(headers: headers, rows: rows)
        let filename = CSVExporter.generateFilename(prefix: "Summary")
        CSVExporter.exportToFile(csvString: csvString, defaultFilename: filename)
    }
}
