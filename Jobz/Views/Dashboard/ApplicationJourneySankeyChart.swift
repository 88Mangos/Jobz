import SwiftUI
import Sankey

struct ApplicationJourneySankeyChart: View {
    let metrics: ApplicationJourneyMetrics
    @State private var selectedNodeID: String?
    @State private var showNumbers = true

    private var data: SankeyData {
        SankeyData(
            nodes: metrics.nodes.map { node in
                SankeyNode(
                    node.id,
                    label: showNumbers
                        ? "\(node.label) (\(metrics.count(for: node)))"
                        : node.label,
                    color: node.color
                )
            },
            links: metrics.links.map {
                SankeyLink(Double($0.count), from: $0.source.id, to: $0.target.id)
            }
        )
    }

    private var selectedNode: ApplicationJourneyNode? {
        selectedNodeID.flatMap(ApplicationJourneyNode.init(rawValue:))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ApplicationJourneyChartHeader(
                subtitle: selectedNode?.summary
                    ?? "Click any flow's classification tag for its definition and to focus on it and incoming/outgoing flows.",
                selectedNode: selectedNode,
                selectedCount: selectedNode.map(metrics.count) ?? 0,
                applicationCount: metrics.applicationCount,
                showNumbers: $showNumbers,
                onClearSelection: { selectedNodeID = nil }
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
}
