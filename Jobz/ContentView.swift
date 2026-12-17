import SwiftUI

struct ContentView: View {
    @State private var selection: SidebarItem? = .dashboard
    
    enum SidebarItem: Hashable {
        case dashboard
        case summary
        case applications
        case ledger
        case editApplication
        case sqlLab
        case newApplication
        case backup
        case about
    }
    
    var body: some View {
        NavigationSplitView {
            List(selection: $selection) {
                Section("Main") {
                    NavigationLink(value: SidebarItem.dashboard) {
                        Label("Dashboard", systemImage: "house")
                    }
                    NavigationLink(value: SidebarItem.summary) {
                        Label("Summary", systemImage: "chart.bar.doc.horizontal")
                    }
                    NavigationLink(value: SidebarItem.sqlLab) {
                        Label("SQL Lab", systemImage: "server.rack")
                    }
                }
                
                Section("Application") {
                    NavigationLink(value: SidebarItem.newApplication) {
                        Label("New", systemImage: "plus")
                    }
                    NavigationLink(value: SidebarItem.editApplication) {
                        Label("Edit", systemImage: "square.and.pencil")
                    }
                }
                
                Section("Raw Spreadsheets") {
                    NavigationLink(value: SidebarItem.applications) {
                        Label("Applications", systemImage: "tablecells")
                    }
                    NavigationLink(value: SidebarItem.ledger) {
                        Label("Ledger", systemImage: "text.book.closed")
                    }
                }
                
                Section("Information") {
                    NavigationLink(value: SidebarItem.backup) {
                        Label("Backup & Restore", systemImage: "externaldrive")
                    }
                    NavigationLink(value: SidebarItem.about) {
                        Label("About & Licenses", systemImage: "info.circle")
                    }
                }
            }
            .navigationTitle("Jobz")
        } detail: {
            NavigationStack {
                switch selection {
                case .dashboard:
                    DashboardView()
                case .summary:
                    SummaryTableView()
                case .applications:
                    ApplicationTableView()
                case .ledger:
                    LedgerTableView()
                case .editApplication:
                    ScratchpadView()
                case .newApplication:
                    QuickAddView()
                case .sqlLab:
                    SQLLabView()
                case .backup:
                    BackupView()
                case .about:
                    AboutView()
                case nil:
                    Text("Select an item from the sidebar")
                }
            }
        }
    }
}

#Preview {
    ContentView()
}
