import SwiftUI

struct LocationParser {
    static func parseLocations(from rawString: String?, knownOptions: [String] = []) -> Set<String> {
        guard let raw = rawString?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else {
            return []
        }
        
        // 1. Semicolon separated (e.g. "San Francisco, CA; New York, NY")
        if raw.contains(";") {
            let items = raw.components(separatedBy: ";")
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
            return Set(items)
        }
        
        // 2. Slash separated (e.g. "Mountain View, CA / Remote")
        if raw.contains(" / ") {
            let items = raw.components(separatedBy: " / ")
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
            return Set(items)
        }
        
        // 3. Pipe separated (e.g. "San Francisco, CA|New York, NY")
        if raw.contains("|") {
            let items = raw.components(separatedBy: "|")
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
            return Set(items)
        }
        
        // 4. Comma separated matching against known options
        var result = Set<String>()
        var workingString = raw
        let sortedKnown = knownOptions.filter { !$0.isEmpty }.sorted { $0.count > $1.count }
        
        for option in sortedKnown {
            if let range = workingString.range(of: option) {
                result.insert(option)
                workingString.removeSubrange(range)
            }
        }
        
        let leftovers = workingString.components(separatedBy: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        
        if result.isEmpty {
            return Set([raw])
        }
        
        for left in leftovers {
            result.insert(left)
        }
        
        return result
    }
    
    static func formatLocations(_ locations: Set<String>, sortedBy allOptions: [String]) -> String? {
        if locations.isEmpty {
            return nil
        }
        var sorted: [String] = []
        for option in allOptions {
            if locations.contains(option) {
                sorted.append(option)
            }
        }
        let customLeft = locations.subtracting(Set(allOptions)).sorted()
        sorted.append(contentsOf: customLeft)
        
        return sorted.joined(separator: "; ")
    }
}

struct MultiSelectLocationMenu: View {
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
    
    @Binding var selectedLocationsStr: String?
    var additionalOptions: [String] = []
    @AppStorage("customLocations") private var customLocationsStr = ""
    @State private var isPresented = false
    @State private var searchText = ""
    @FocusState private var isSearchFocused: Bool
    
    var options: [String] {
        let custom = customLocationsStr.split(separator: "|").map(String.init)
        var all: [String] = []
        var seen = Set<String>()
        for option in defaultOptions + additionalOptions + custom {
            let trimmed = option.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty && seen.insert(trimmed.lowercased()).inserted {
                all.append(trimmed)
            }
        }
        return all.sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }
    
    var selectedLocations: Set<String> {
        LocationParser.parseLocations(from: selectedLocationsStr, knownOptions: options)
    }
    
    var body: some View {
        Button {
            searchText = ""
            isPresented.toggle()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                Text(displayText)
                    .lineLimit(1)
                    .truncationMode(.tail)
                Spacer(minLength: 8)
                Image(systemName: isPresented ? "chevron.up" : "chevron.down")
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
        .frame(width: 280)
        .help("Search or add locations")
        .popover(isPresented: $isPresented, arrowEdge: .top) {
            VStack(alignment: .leading, spacing: 8) {
                TextField("Search locations", text: $searchText)
                    .textFieldStyle(.roundedBorder)
                    .multilineTextAlignment(.leading)
                    .focused($isSearchFocused)

                Text("Search and select one or more existing locations, or type a new one and choose the add option.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)

                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 2) {
                        ForEach(filteredOptions, id: \.self) { option in
                            Button {
                                toggleLocation(option)
                            } label: {
                                HStack {
                                    Text(option)
                                    Spacer()
                                    if selectedLocations.contains(option) {
                                        Image(systemName: "checkmark")
                                            .foregroundStyle(.tint)
                                    }
                                }
                                .contentShape(Rectangle())
                                .padding(.horizontal, 8)
                                .padding(.vertical, 5)
                            }
                            .buttonStyle(.plain)
                        }

                        if !trimmedSearch.isEmpty && !hasExactMatch {
                            if !filteredOptions.isEmpty { Divider() }
                            Button {
                                addCustomLocation(trimmedSearch)
                            } label: {
                                Label("Add new location: “\(trimmedSearch)”", systemImage: "plus.circle")
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.vertical, 5)
                            }
                            .buttonStyle(.plain)
                            .keyboardShortcut(.defaultAction)
                            .accessibilityLabel("Add new location, \(trimmedSearch)")
                        }
                    }
                }
                .frame(maxHeight: 240)

                if !selectedLocations.isEmpty {
                    Divider()
                    Button("Clear All", role: .destructive) {
                        selectedLocationsStr = nil
                    }
                }
            }
            .padding(12)
            .frame(width: 420, height: 360)
            .task { isSearchFocused = true }
        }
    }
    
    private var displayText: String {
        guard let str = selectedLocationsStr, !str.isEmpty else {
            return "Select Locations"
        }
        return str
    }
    
    private func toggleLocation(_ option: String) {
        var current = selectedLocations
        if current.contains(option) {
            current.remove(option)
        } else {
            current.insert(option)
        }
        selectedLocationsStr = LocationParser.formatLocations(current, sortedBy: options)
    }
    
    private var trimmedSearch: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var filteredOptions: [String] {
        guard !trimmedSearch.isEmpty else { return options }
        return options.filter { $0.localizedCaseInsensitiveContains(trimmedSearch) }
    }

    private var hasExactMatch: Bool {
        options.contains {
            $0.compare(trimmedSearch, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
        }
    }

    private func addCustomLocation(_ value: String) {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        
        let currentCustom = customLocationsStr.split(separator: "|").map(String.init)
        if !currentCustom.contains(trimmed) && !defaultOptions.contains(trimmed) {
            let newCustom = currentCustom + [trimmed]
            customLocationsStr = newCustom.joined(separator: "|")
        }
        
        var current = selectedLocations
        current.insert(trimmed)
        
        var all = defaultOptions + additionalOptions
        for c in customLocationsStr.split(separator: "|").map(String.init) {
            if !all.contains(c) {
                all.append(c)
            }
        }
        all.sort { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
        selectedLocationsStr = LocationParser.formatLocations(current, sortedBy: all)
        searchText = ""
    }
}
