import Foundation
import Combine

/// Conversation between two partners
struct Conversation: Identifiable, Codable, Equatable {
    let id: UUID
    let partnershipId: UUID
    var title: String?
    let createdAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case partnershipId = "partnership_id"
        case title
        case createdAt = "created_at"
    }
}
