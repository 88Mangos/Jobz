import SwiftUI

struct ContentView: View {
    @State private var selection: NavigationItem = .dashboard
    @State private var isDataMenuPresented = false
    @State private var summaryApplicationSelection: ApplicationStatusRecord.ID?

    enum NavigationItem: Hashable, CaseIterable {
        case dashboard
        case newApplication
        case editApplication
        case summary
        case sqlLab
        case applications
        case ledger
        case backup
        case about

        var title: String {
            switch self {
            case .dashboard: "Home"
            case .newApplication: "New"
            case .editApplication: "Edit"
            case .summary: "Summary"
            case .sqlLab: "SQL Lab"
            case .applications: "Applications"
            case .ledger: "Ledger"
            case .backup: "Backup"
            case .about: "About"
            }
        }

        var systemImage: String {
            switch self {
            case .dashboard: "house"
            case .newApplication: "plus"
            case .editApplication: "square.and.pencil"
            case .summary: "chart.bar.doc.horizontal"
            case .sqlLab: "server.rack"
            case .applications: "tablecells"
            case .ledger: "text.book.closed"
            case .backup: "externaldrive"
            case .about: "info.circle"
            }
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                topBar
                Divider()
                selectedView
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    private var topBar: some View {
        HStack(spacing: 0) {
            navigationButton(for: .dashboard)
            navigationButton(for: .newApplication)
            navigationButton(for: .editApplication)
            dataNavigationMenu
            navigationButton(for: .backup)
            navigationButton(for: .about)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 4)
        .background(.bar)
    }

    private var dataNavigationMenu: some View {
        Button {
            isDataMenuPresented.toggle()
        } label: {
            HStack(spacing: 0) {
                Label("Data", systemImage: "tablecells.badge.ellipsis")
                    .padding(.leading, 12)
                    .padding(.trailing, 10)

                Rectangle()
                    .fill(isDataNavigationSelected ? Color.white.opacity(0.35) : Color.primary.opacity(0.15))
                    .frame(width: 1)
                    .padding(.vertical, 7)

                Image(systemName: isDataMenuPresented ? "chevron.up" : "chevron.down")
                    .font(.caption.bold())
                    .frame(width: 30)
                    .accessibilityHidden(true)
            }
            .frame(height: 35)
            .foregroundStyle(isDataNavigationSelected ? Color.white : Color.primary)
            .background(isDataNavigationSelected ? Color.accentColor : Color.clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .fixedSize()
        .help("Views, tables, and queries")
        .popover(isPresented: $isDataMenuPresented, arrowEdge: .top) {
            VStack(alignment: .leading, spacing: 0) {
                dataMenuSection(
                    title: "Views",
                    systemImage: "rectangle.grid.1x2",
                    items: [.summary]
                )

                Divider()
                    .padding(.vertical, 4)

                dataMenuSection(
                    title: "Tables",
                    systemImage: "tablecells",
                    items: [.applications, .ledger]
                )

                Divider()
                    .padding(.vertical, 4)

                dataMenuSection(
                    title: "Queries",
                    systemImage: "magnifyingglass",
                    items: [.sqlLab]
                )
            }
            .padding(.vertical, 8)
            .frame(width: 220)
        }
    }

    private var isDataNavigationSelected: Bool {
        [.summary, .applications, .ledger, .sqlLab].contains(selection)
    }

    private func dataMenuSection(
        title: String,
        systemImage: String,
        items: [NavigationItem]
    ) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Label(title, systemImage: systemImage)
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 12)
                .padding(.bottom, 3)

            ForEach(items, id: \.self) { item in
                Button {
                    selection = item
                    isDataMenuPresented = false
                } label: {
                    HStack {
                        Label(item.title, systemImage: item.systemImage)
                        Spacer(minLength: 12)
                        if selection == item {
                            Image(systemName: "checkmark")
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(selection == item ? Color.accentColor.opacity(0.15) : Color.clear)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func navigationButton(for item: NavigationItem) -> some View {
        Button {
            selection = item
        } label: {
            Label(item.title, systemImage: item.systemImage)
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .foregroundStyle(selection == item ? Color.white : Color.primary)
                .background(selection == item ? Color.accentColor : Color.clear)
                .contentShape(Rectangle())
                .overlay(alignment: .trailing) {
                    Rectangle()
                        .fill(Color.primary.opacity(0.15))
                        .frame(width: 1)
                }
                .overlay(alignment: .leading) {
                    if item == .backup {
                        Rectangle()
                            .fill(Color.primary.opacity(0.15))
                            .frame(width: 1)
                    }
                }
        }
        .buttonStyle(.plain)
        .help(item.title)
    }

    @ViewBuilder
    private var selectedView: some View {
        switch selection {
        case .dashboard:
            DashboardView()
        case .summary:
            SummaryTableView(selection: $summaryApplicationSelection)
        case .applications:
            ApplicationTableView()
        case .ledger:
            LedgerTableView()
        case .editApplication:
            ScratchpadView()
        case .newApplication:
            QuickAddView { applicationId in
                summaryApplicationSelection = applicationId
                selection = .summary
            }
        case .sqlLab:
            SQLLabView()
        case .backup:
            BackupView()
        case .about:
            AboutView()
        }
    }
}

#Preview("Half-screen width") {
    ContentView()
        .frame(width: 700, height: 850)
}
