import Foundation
import GRDB

enum ApplicationStatus: String, Codable, CaseIterable, Identifiable {
    case accepted = "Accepted"
    case offered = "Offered"
    case rejected = "Rejected"
    case withdrawn = "Withdrawn"
    case declined = "Declined"
    case interviewing = "Interviewing"
    case pending = "Pending"
    case ghosted = "Ghosted"
    
    var id: String { rawValue }

    var isActive: Bool {
        switch self {
        case .offered, .interviewing, .pending:
            return true
        case .accepted, .declined, .withdrawn, .rejected, .ghosted:
            return false
        }
    }
}

struct ApplicationStatusRecord: FetchableRecord, Decodable, Identifiable {
    var id: Int64 { applicationId }
    
    let applicationId: Int64
    let companyName: String
    let role: String
    let roleExtraNotes: String?
    let duration: String?
    let location: String?
    let season: String?
    let notes: String?
    let numInterviews: Int
    let numOAs: Int
    let appliedAt: Date?
    let lastUpdated: Date?
    let statusRaw: String
    
    var sortLocation: String { location ?? "" }
    var sortRoleExtraNotes: String { roleExtraNotes ?? "" }
    var sortDuration: String { duration ?? "" }
    var sortSeason: String { season ?? "" }
    var sortNotes: String { notes ?? "" }
    var sortAppliedAt: Date { appliedAt ?? Date.distantPast }
    var sortLastUpdated: Date { lastUpdated ?? Date.distantPast }
    
    enum CodingKeys: String, CodingKey {
        case applicationId = "application_id"
        case companyName = "company_name"
        case role
        case roleExtraNotes = "role_extra_notes"
        case duration
        case location
        case season
        case notes
        case numInterviews
        case numOAs
        case appliedAt
        case lastUpdated
        case statusRaw
    }
    
    var status: ApplicationStatus {
        ApplicationStatus(rawValue: statusRaw) ?? .pending
    }
}

enum ApplicationSortOption: String, CaseIterable, Identifiable {
    case lastUpdated = "Last Updated"
    case company = "Company"
    case role = "Role"
    case appliedAt = "Applied Date"
    case applicationId = "ID"

    var id: String { rawValue }

    var defaultAscending: Bool {
        switch self {
        case .lastUpdated, .appliedAt:
            return false
        case .company, .role, .applicationId:
            return true
        }
    }
}

extension ApplicationStatusRecord {
    static func sorted(
        _ records: [ApplicationStatusRecord],
        by option: ApplicationSortOption,
        ascending: Bool
    ) -> [ApplicationStatusRecord] {
        records.sorted { lhs, rhs in
            let comparison: ComparisonResult
            switch option {
            case .lastUpdated:
                comparison = compareDates(lhs.sortLastUpdated, rhs.sortLastUpdated)
            case .company:
                comparison = lhs.companyName.localizedCaseInsensitiveCompare(rhs.companyName)
            case .role:
                comparison = lhs.role.localizedCaseInsensitiveCompare(rhs.role)
            case .appliedAt:
                comparison = compareDates(lhs.sortAppliedAt, rhs.sortAppliedAt)
            case .applicationId:
                comparison = compareIds(lhs.applicationId, rhs.applicationId)
            }

            if comparison != .orderedSame {
                return ascending ? (comparison == .orderedAscending) : (comparison == .orderedDescending)
            }

            // Deterministic tie-breakers: company -> role -> applicationId
            let companyCmp = lhs.companyName.localizedCaseInsensitiveCompare(rhs.companyName)
            if companyCmp != .orderedSame {
                return companyCmp == .orderedAscending
            }
            let roleCmp = lhs.role.localizedCaseInsensitiveCompare(rhs.role)
            if roleCmp != .orderedSame {
                return roleCmp == .orderedAscending
            }
            return lhs.applicationId < rhs.applicationId
        }
    }

    private static func compareDates(_ lhs: Date, _ rhs: Date) -> ComparisonResult {
        if lhs < rhs { return .orderedAscending }
        if lhs > rhs { return .orderedDescending }
        return .orderedSame
    }

    private static func compareIds(_ lhs: Int64, _ rhs: Int64) -> ComparisonResult {
        if lhs < rhs { return .orderedAscending }
        if lhs > rhs { return .orderedDescending }
        return .orderedSame
    }
}
