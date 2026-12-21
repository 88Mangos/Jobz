import SwiftUI

enum SearchablePickerSort {
    case alphabetical
    case seasonReverseChronological
}

enum SeasonOptionSort {
    nonisolated static func reverseChronological(_ lhs: String, _ rhs: String) -> Bool {
        let lhsKey = key(for: lhs)
        let rhsKey = key(for: rhs)

        switch (lhsKey, rhsKey) {
        case let (.some(left), .some(right)):
            if left.year != right.year { return left.year > right.year }
            if left.termRank != right.termRank { return left.termRank > right.termRank }
            return lhs.localizedCaseInsensitiveCompare(rhs) == .orderedAscending
        case (.some, .none):
            return true
        case (.none, .some):
            return false
        case (.none, .none):
            return lhs.localizedCaseInsensitiveCompare(rhs) == .orderedAscending
        }
    }

    nonisolated private static func key(for value: String) -> (year: Int, termRank: Int)? {
        let words = value.lowercased().split {
            !$0.isLetter && !$0.isNumber
        }
        guard let year = words.compactMap({ Int($0) }).first(where: { (1900...3000).contains($0) }),
              let termRank = words.compactMap({ termRank(for: String($0)) }).first else {
            return nil
        }
        return (year, termRank)
    }

    nonisolated private static func termRank(for word: String) -> Int? {
        switch word {
        case "winter": 0
        case "spring": 1
        case "summer": 2
        case "fall", "autumn": 3
        default: nil
        }
    }
}

struct SearchableAddPicker: View {
    let title: String
    let options: [String]
    @Binding var selection: String
    var allowsEmpty = false
    var sort: SearchablePickerSort = .alphabetical

    @State private var isPresented = false
    @State private var searchText = ""
    @FocusState private var isSearchFocused: Bool

    private var sortedOptions: [String] {
        var seen = Set<String>()
        let uniqueOptions = options
            .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            .filter { seen.insert($0.lowercased()).inserted }
        switch sort {
        case .alphabetical:
            return uniqueOptions.sorted {
                $0.localizedCaseInsensitiveCompare($1) == .orderedAscending
            }
        case .seasonReverseChronological:
            return uniqueOptions.sorted(by: SeasonOptionSort.reverseChronological)
        }
    }

    private var trimmedSearch: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var filteredOptions: [String] {
        guard !trimmedSearch.isEmpty else { return sortedOptions }
        return sortedOptions.filter {
            $0.localizedCaseInsensitiveContains(trimmedSearch)
        }
    }

    private var hasExactMatch: Bool {
        sortedOptions.contains {
            $0.compare(trimmedSearch, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
        }
    }

    var body: some View {
        LabeledContent(title) {
            Button {
                searchText = ""
                isPresented.toggle()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                    Text(selection.isEmpty ? "Select or add…" : selection)
                        .lineLimit(1)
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
            .help("Search or add \(title.lowercased())")
            .popover(isPresented: $isPresented, arrowEdge: .top) {
                pickerContent
            }
        }
    }

    private var pickerContent: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField("Search \(title.lowercased())", text: $searchText)
                .textFieldStyle(.roundedBorder)
                .multilineTextAlignment(.leading)
                .focused($isSearchFocused)

            Text("Search and select from existing options, or type a new one and choose the add option.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 2) {
                    if allowsEmpty && trimmedSearch.isEmpty {
                        optionButton(label: "None", value: "")
                        Divider()
                    }

                    if filteredOptions.isEmpty && trimmedSearch.isEmpty {
                        ContentUnavailableView(
                            "No \(title.lowercased()) yet",
                            systemImage: "magnifyingglass",
                            description: Text("Type a new value above to add your first option.")
                        )
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 24)
                    } else {
                        ForEach(filteredOptions, id: \.self) { option in
                            optionButton(label: option, value: option)
                        }
                    }

                    if !trimmedSearch.isEmpty && !hasExactMatch {
                        if !filteredOptions.isEmpty {
                            Divider()
                        }
                        Button {
                            selection = trimmedSearch
                            isPresented = false
                        } label: {
                            Label("Add new \(title.lowercased()): “\(trimmedSearch)”", systemImage: "plus.circle")
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, 5)
                        }
                        .buttonStyle(.plain)
                        .keyboardShortcut(.defaultAction)
                        .accessibilityLabel("Add new \(title), \(trimmedSearch)")
                    }
                }
            }
            .frame(maxHeight: 240)
        }
        .padding(12)
        .frame(width: 420, height: 360)
        .task { isSearchFocused = true }
    }

    private func optionButton(label: String, value: String) -> some View {
        Button {
            selection = value
            isPresented = false
        } label: {
            HStack {
                Text(label)
                Spacer()
                if selection == value {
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
}
