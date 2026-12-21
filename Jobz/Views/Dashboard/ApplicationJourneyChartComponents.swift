import SwiftUI
import Sankey

struct ApplicationJourneyChartHeader: View {
    let subtitle: String
    let selectedNode: ApplicationJourneyNode?
    let selectedCount: Int
    let applicationCount: Int
    @Binding var showNumbers: Bool
    let onClearSelection: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Application Journey: A Sankey Diagram")
                    .font(.headline)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(selectedNode == nil ? .secondary : .primary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 12)

            if applicationCount > 0 {
                VStack(spacing: 12) {
                    ApplicationJourneyCountBadge(
                        selectedNode: selectedNode,
                        selectedCount: selectedCount,
                        applicationCount: applicationCount,
                        onClearSelection: onClearSelection
                    )

                    Toggle("Show Label Counts", isOn: $showNumbers)
                        .toggleStyle(.switch)
                        .controlSize(.small)
                        .font(.caption)
                }
            }
        }
    }
}

struct ApplicationJourneyChartContent: View {
    let data: SankeyData
    @Binding var selectedNodeID: String?
    let hasApplications: Bool

    @ViewBuilder
    var body: some View {
        if hasApplications {
            SankeyDiagram(data)
                .nodeSelection($selectedNodeID)
                .nodeAlignment(.left)
                .nodeWidth(10)
                .nodePadding(22)
                .linkOpacity(0.32)
                .linkColorMode(.gradient)
                .labelPadding(7)
                .font(.caption)
                .minimumScaleFactor(0.75)
                .frame(maxWidth: .infinity, minHeight: 380)
        } else {
            ContentUnavailableView(
                "No Application Data",
                systemImage: "arrow.triangle.branch",
                description: Text(
                    "Application journeys will appear after you add an application."
                )
            )
            .frame(maxWidth: .infinity, minHeight: 330)
        }
    }
}

private struct ApplicationJourneyCountBadge: View {
    let selectedNode: ApplicationJourneyNode?
    let selectedCount: Int
    let applicationCount: Int
    let onClearSelection: () -> Void

    @ViewBuilder
    var body: some View {
        if let selectedNode {
            HStack(spacing: 6) {
                Circle()
                    .fill(selectedNode.color)
                    .frame(width: 8, height: 8)
                Text("\(selectedNode.label): \(selectedCount)")
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                Button(action: onClearSelection) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help("Clear selection")
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(selectedNode.color.opacity(0.16), in: Capsule())
            .overlay {
                Capsule()
                    .strokeBorder(selectedNode.color.opacity(0.55), lineWidth: 1)
            }
        } else {
            Text("\(applicationCount) applications")
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.secondary.opacity(0.14), in: Capsule())
                .overlay {
                    Capsule()
                        .strokeBorder(Color.secondary.opacity(0.28), lineWidth: 1)
                }
        }
    }
}

extension ApplicationJourneyNode {
    // Customize journey colors here; the diagram, selection badge, and links share them.
    var color: Color {
        switch self {
        case .applied: .gray
        case .responded: .purple
        case .onlineAssessment: .blue
        case .interview: .cyan
        case .offer: .mint
        case .screened, .ghosted, .rejected: .red
        case .withdrawn, .declined: .pink
        case .accepted: .green
        }
    }
}
