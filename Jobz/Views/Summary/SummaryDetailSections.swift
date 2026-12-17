import SwiftUI

struct ApplicationSummaryHeader: View {
    let application: JobApplication
    @Binding var editingField: EditableApplicationField?
    @Binding var notesDraft: String
    @Binding var locationDraft: String?
    let onSaveNotes: () -> Void
    let onSaveLocation: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(application.companyName)
                .font(.largeTitle.bold())

            Text(application.expandedRole)
                .font(.title2)
                .foregroundStyle(.secondary)

            if let roleNotes = application.roleExtraNotes, !roleNotes.isEmpty {
                Text(roleNotes)
                    .foregroundStyle(.secondary)
            }

            notes
            location
        }
        .padding(.bottom)
    }

    @ViewBuilder
    private var notes: some View {
        if editingField == .notes {
            VStack(alignment: .leading, spacing: 4) {
                TextField("Application notes", text: $notesDraft, axis: .vertical)
                    .textFieldStyle(.roundedBorder)
                EditActions(onSave: onSaveNotes, onCancel: stopEditing)
            }
        } else {
            EditableValue(
                value: application.notes,
                placeholder: "No application notes",
                isSecondary: true,
                onEdit: {
                    notesDraft = application.notes ?? ""
                    editingField = .notes
                }
            )
        }
    }

    @ViewBuilder
    private var location: some View {
        if editingField == .location {
            HStack {
                MultiSelectLocationMenu(selectedLocationsStr: $locationDraft)
                    .padding(.trailing, 8)
                EditActions(onSave: onSaveLocation, onCancel: stopEditing)
            }
        } else {
            EditableValue(
                value: application.location,
                placeholder: "No location",
                onEdit: {
                    locationDraft = application.location
                    editingField = .location
                }
            )
        }
    }

    private func stopEditing() {
        editingField = nil
    }
}

private struct EditableValue: View {
    let value: String?
    let placeholder: String
    var isSecondary = false
    let onEdit: () -> Void

    var body: some View {
        HStack(alignment: .top) {
            if let value, !value.isEmpty {
                Text(value)
                    .foregroundStyle(isSecondary ? .secondary : .primary)
            } else {
                Text(placeholder)
                    .foregroundStyle(.secondary)
                    .italic()
            }

            Button(action: onEdit) {
                Image(systemName: "pencil")
                    .foregroundStyle(.secondary)
                    .imageScale(.small)
            }
            .buttonStyle(.plain)
        }
    }
}

private struct EditActions: View {
    let onSave: () -> Void
    let onCancel: () -> Void

    var body: some View {
        HStack {
            Button("Save", action: onSave)
                .buttonStyle(.borderedProminent)
            Button("Cancel", action: onCancel)
                .buttonStyle(.bordered)
        }
        .controlSize(.small)
    }
}

struct ApplicationTimeline: View {
    let entries: [LedgerEntry]
    let onAdd: () -> Void
    let onSelect: (LedgerEntry) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Timeline")
                    .font(.title2.bold())
                Spacer()
                Button("Add Update", action: onAdd)
            }

            if entries.isEmpty {
                Text("No updates recorded yet.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(entries.enumerated()), id: \.element.sortId) { index, entry in
                        TimelineEntryRow(
                            entry: entry,
                            isFirst: index == entries.startIndex,
                            isLast: index == entries.index(before: entries.endIndex),
                            onSelect: { onSelect(entry) }
                        )
                    }
                }
            }
        }
    }
}

private struct TimelineEntryRow: View {
    let entry: LedgerEntry
    let isFirst: Bool
    let isLast: Bool
    let onSelect: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            TimelineMarker(color: entry.type.color, isFirst: isFirst, isLast: isLast)

            VStack(alignment: .leading, spacing: 4) {
                Text(entry.type.rawValue)
                    .font(.headline)
                Text(entry.createdAt, style: .date)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if let update = entry.update, !update.isEmpty {
                    ExpandableEventNote(text: update)
                        .padding(.top, 2)
                }
            }
            .padding(.bottom, 16)

            Spacer()
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: onSelect)
    }
}

private struct TimelineMarker: View {
    let color: Color
    let isFirst: Bool
    let isLast: Bool

    var body: some View {
        ZStack(alignment: .top) {
            GeometryReader { geometry in
                Path { path in
                    path.move(to: CGPoint(x: geometry.size.width / 2, y: isFirst ? 10 : 0))
                    path.addLine(to: CGPoint(x: geometry.size.width / 2, y: isLast ? 10 : geometry.size.height))
                }
                .stroke(Color.gray.opacity(0.35), lineWidth: 2)
            }
            .frame(width: 12)

            Circle()
                .fill(color)
                .frame(width: 10, height: 10)
                .padding(.top, 5)
        }
        .frame(width: 12)
    }
}

struct ExpandableEventNote: View {
    let text: String
    @State private var isExpanded = false

    private var needsExpansionControl: Bool {
        text.count > 150 || text.filter { $0 == "\n" }.count >= 4
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(text)
                .lineLimit(isExpanded ? nil : 4)

            if needsExpansionControl {
                Button(isExpanded ? "Show Less" : "Show More") {
                    withAnimation { isExpanded.toggle() }
                }
                .font(.caption)
                .buttonStyle(.plain)
                .foregroundStyle(.blue)
            }
        }
    }
}

private extension JobApplication {
    var expandedRole: String {
        let trimmedRole = role.trimmingCharacters(in: .whitespacesAndNewlines)
        let expansions = [
            "MLE": "Machine Learning Engineer",
            "AIE": "AI Engineer",
            "SWE": "Software Engineer",
            "IT": "Information Technology",
            "DS": "Data Science",
            "QT": "Quant Trader",
            "QR": "Quant Researcher"
        ]

        if trimmedRole.uppercased() == "OTHER" {
            return "Other"
        }
        guard let expansion = expansions[trimmedRole.uppercased()] else {
            return trimmedRole
        }
        return "\(trimmedRole) - \(expansion)"
    }
}
