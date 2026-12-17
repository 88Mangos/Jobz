import Foundation

enum ApplicationJourneyNode: String, CaseIterable, Identifiable {
    case applied
    case responded
    case onlineAssessment
    case interview
    case offer
    case screened
    case ghosted
    case rejected
    case withdrawn
    case accepted
    case declined

    var id: String { rawValue }

    var label: String {
        switch self {
        case .applied: return "Applied"
        case .responded: return "Responded"
        case .onlineAssessment: return "Online Assessment"
        case .interview: return "Interview"
        case .offer: return "Offer"
        case .screened: return "Screened"
        case .ghosted: return "Ghosted"
        case .rejected: return "Rejected"
        case .withdrawn: return "Withdrawn"
        case .accepted: return "Accepted"
        case .declined: return "Declined"
        }
    }

    var summary: String {
        switch self {
        case .applied:
            return "Every application starts here when created."
        case .responded:
            return "Applications with a recorded response or progress (chat, OA, interview, or offer) before a terminal outcome."
        case .onlineAssessment:
            return "Applications with a recorded online assessment (assessment received or OA)."
        case .interview:
            return "Applications that reached at least one interview stage."
        case .offer:
            return "Applications that received an offer."
        case .screened:
            return "Rejected before any recorded response or progress (resume/application screen)."
        case .ghosted:
            return "Applications marked as ghosted after receiving no further response."
        case .rejected:
            return "Rejected after receiving a response or progressing to an assessment, interview, or offer."
        case .withdrawn:
            return "Applications you intentionally withdrew from."
        case .accepted:
            return "Offers you accepted."
        case .declined:
            return "Offers you declined."
        }
    }

    fileprivate var sortOrder: Int {
        switch self {
        case .applied: return 0
        case .responded: return 1
        case .onlineAssessment: return 2
        case .interview: return 3
        case .offer: return 4
        case .screened: return 5
        case .ghosted: return 6
        case .rejected: return 7
        case .withdrawn: return 8
        case .accepted: return 9
        case .declined: return 10
        }
    }
}

struct ApplicationJourney {
    let applicationId: Int64
    let nodes: [ApplicationJourneyNode]
}

struct ApplicationJourneyLink: Hashable, Identifiable {
    let source: ApplicationJourneyNode
    let target: ApplicationJourneyNode
    let count: Int

    var id: String { "\(source.id)-to-\(target.id)" }
}

struct ApplicationJourneyMetrics {
    let journeys: [ApplicationJourney]
    let links: [ApplicationJourneyLink]

    static let empty = ApplicationJourneyMetrics(journeys: [], links: [])

    var applicationCount: Int { journeys.count }

    var nodes: [ApplicationJourneyNode] {
        let referenced = Set(journeys.flatMap(\.nodes))
        return ApplicationJourneyNode.allCases.filter(referenced.contains)
    }

    func count(for node: ApplicationJourneyNode) -> Int {
        journeys.count { $0.nodes.contains(node) }
    }

    static func build(
        statusRecords: [ApplicationStatusRecord],
        ledgerEntries: [LedgerEntry]
    ) -> ApplicationJourneyMetrics {
        let entriesByApplication = Dictionary(grouping: ledgerEntries, by: \.applicationId)
        let journeys = statusRecords.map { record in
            ApplicationJourney(
                applicationId: record.applicationId,
                nodes: path(for: record, entries: entriesByApplication[record.applicationId] ?? [])
            )
        }

        var counts: [Transition: Int] = [:]
        for journey in journeys {
            for (source, target) in zip(journey.nodes, journey.nodes.dropFirst()) {
                counts[Transition(source: source, target: target), default: 0] += 1
            }
        }

        let links = counts.map { transition, count in
            ApplicationJourneyLink(
                source: transition.source,
                target: transition.target,
                count: count
            )
        }
        .sorted {
            ($0.source.sortOrder, $0.target.sortOrder) < ($1.source.sortOrder, $1.target.sortOrder)
        }

        return ApplicationJourneyMetrics(journeys: journeys, links: links)
    }

    private struct Transition: Hashable {
        let source: ApplicationJourneyNode
        let target: ApplicationJourneyNode
    }

    private static let terminalTypes: Set<EventType> = [
        .accepted, .declined, .withdrawn, .rejection
    ]

    private static let responseTypes: Set<EventType> = [
        .assessmentReceived, .oa, .chat, .interview, .offer
    ]

    private static func path(
        for record: ApplicationStatusRecord,
        entries: [LedgerEntry]
    ) -> [ApplicationJourneyNode] {
        let orderedEntries = entries.sorted(by: occursBefore)
        let latestTerminalIndex = orderedEntries.lastIndex { terminalTypes.contains($0.type) }
        let relevantEntries: ArraySlice<LedgerEntry>
        if let latestTerminalIndex {
            relevantEntries = orderedEntries[...latestTerminalIndex]
        } else {
            relevantEntries = orderedEntries[...]
        }

        if record.status == .rejected,
           let terminalIndex = latestTerminalIndex,
           orderedEntries[terminalIndex].type == .rejection,
           !orderedEntries[..<terminalIndex].contains(where: { responseTypes.contains($0.type) }) {
            return [.applied, .screened]
        }

        let relevantTypes = Set(relevantEntries.map(\.type))
        let hasAssessment = relevantTypes.contains(.assessmentReceived) || relevantTypes.contains(.oa)
        let hasInterview = relevantTypes.contains(.interview)
        let hasOffer = relevantTypes.contains(.offer)
            || record.status == .offered
            || record.status == .accepted
            || record.status == .declined
        let hasResponse = !responseTypes.isDisjoint(with: relevantTypes)
            || hasAssessment
            || hasInterview
            || hasOffer

        var nodes: [ApplicationJourneyNode] = [.applied]
        if hasResponse { nodes.append(.responded) }
        if hasAssessment { nodes.append(.onlineAssessment) }
        if hasInterview { nodes.append(.interview) }
        if hasOffer { nodes.append(.offer) }

        if let outcome = outcomeNode(for: record.status) {
            nodes.append(outcome)
        }
        return nodes
    }

    private static func outcomeNode(for status: ApplicationStatus) -> ApplicationJourneyNode? {
        switch status {
        case .accepted: return .accepted
        case .declined: return .declined
        case .withdrawn: return .withdrawn
        case .rejected: return .rejected
        case .ghosted: return .ghosted
        case .offered, .interviewing, .pending: return nil
        }
    }

    private nonisolated static func occursBefore(_ lhs: LedgerEntry, _ rhs: LedgerEntry) -> Bool {
        if lhs.createdAt != rhs.createdAt {
            return lhs.createdAt < rhs.createdAt
        }
        return lhs.id < rhs.id
    }
}
