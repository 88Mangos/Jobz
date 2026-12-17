import SwiftUI
import Sankey

struct ApplicationJourneySankeyChart: View {
    let metrics: ApplicationJourneyMetrics
    @State private var selectedNodeID: String?

    private var data: SankeyData {
        SankeyData(
            nodes: metrics.nodes.map { node in
                SankeyNode(node.id, label: node.label, color: node.color)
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
        return metrics.journeys.count { $0.nodes.contains(selectedNode) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Application Journey")
                        .font(.headline)
                    Text("Each application follows one canonical path; Screened means a rejection before any recorded response or progress.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if let selectedNode {
                    Text("\(selectedNode.label): \(selectedCount)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else if metrics.applicationCount > 0 {
                    Text("\(metrics.applicationCount) applications")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            if metrics.applicationCount == 0 {
                ContentUnavailableView(
                    "No Application Data",
                    systemImage: "arrow.triangle.branch",
                    description: Text("Application journeys will appear after you add an application.")
                )
                .frame(maxWidth: .infinity, minHeight: 330)
            } else {
                SankeyDiagram(data)
                    .nodeSelection($selectedNodeID)
                    .nodeAlignment(.left)
                    .nodeWidth(10)
                    .nodePadding(22)
                    .linkOpacity(0.32)
                    .linkColorMode(.gradient)
                    .labelPadding(7)
                    .font(.caption)
                    .frame(maxWidth: .infinity, minHeight: 380)
            }
        }
        .padding()
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(10)
        .shadow(radius: 2)
    }
}

private extension ApplicationJourneyNode {
    var color: Color {
        switch self {
        case .applied: return .blue
        case .responded: return .cyan
        case .onlineAssessment: return .purple
        case .interview: return .orange
        case .offer: return .mint
        case .screened: return .brown
        case .ghosted: return .gray
        case .rejected: return .red
        case .withdrawn: return .secondary
        case .accepted: return .green
        case .declined: return .pink
        }
    }
}
