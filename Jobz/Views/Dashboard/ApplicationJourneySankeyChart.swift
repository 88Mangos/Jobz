import SwiftUI
import Sankey

struct ApplicationJourneySankeyChart: View {
    let metrics: ApplicationJourneyMetrics
    @State private var selectedNodeID: String?
    @State private var showNumbers = true

    private var data: SankeyData {
        SankeyData(
            nodes: metrics.nodes.map { node in
                let label = showNumbers
                    ? "\(node.label) (\(metrics.count(for: node)))"
                    : node.label
                return SankeyNode(node.id, label: label, color: node.color)
            },
            links: metrics.links.map { link in
                SankeyLink(
                    Double(link.count),
                    from: link.source.id,
                    to: link.target.id
                )
            }
        )
    }

    private var selectedNode: ApplicationJourneyNode? {
        guard let selectedNodeID else { return nil }
        return ApplicationJourneyNode(rawValue: selectedNodeID)
    }

    private var selectedCount: Int {
        guard let selectedNode else { return 0 }
        return metrics.count(for: selectedNode)
    }

    private var subtitleText: String {
        selectedNode?.summary ?? "Click any status to focus its flow and see what it means."
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ApplicationJourneyChartHeader(
                subtitle: subtitleText,
                selectedNode: selectedNode,
                selectedCount: selectedCount,
                applicationCount: metrics.applicationCount,
                showNumbers: $showNumbers,
                onClearSelection: clearSelection
            )

            ApplicationJourneyChartContent(
                data: data,
                selectedNodeID: $selectedNodeID,
                hasApplications: metrics.applicationCount > 0
            )
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(10)
        .shadow(radius: 2)
    }

    private func clearSelection() {
        selectedNodeID = nil
    }
}

/// Header for the Application Journey Sankey Chart 
///
/// When no node is selected, shows aggregate statistics on all applications
/// When a node is selected, describes what the node's label means and shows
/// label-specific statistics.
private struct ApplicationJourneyChartHeader: View {
    let subtitle: String
    let selectedNode: ApplicationJourneyNode?
    let selectedCount: Int
    let applicationCount: Int
    @Binding var showNumbers: Bool
    let onClearSelection: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Application Journey")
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

/// Application Journey Sankey Chart 
///
/// Renders by label, e.g., screened, ghosted, accepted.
private struct ApplicationJourneyChartContent: View {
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

/// Count Statistic Badge for Application Journey Sankey Chart 
///
/// Used in the chart's Header struct ApplicationJourneyChartHeader above.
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
                .foregroundStyle(.primary)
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

private extension ApplicationJourneyNode {
    var color: Color {
        switch self {
        case .applied: return .gray
        case .responded: return .purple
        case .onlineAssessment: return .blue
        case .interview: return .cyan
        case .offer: return .mint
        case .screened: return .red
        case .ghosted: return .red
        case .rejected: return .red
        case .withdrawn: return .pink
        case .accepted: return .green
        case .declined: return .pink
        }
    }
}
