import Foundation

/// Links two users together as partners
struct Partnership: Identifiable, Codable, Equatable {
    let id: UUID
    let user1Id: UUID
    let user2Id: UUID
    var anniversaryDate: Date?
    let createdAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case user1Id = "user1_id"
        case user2Id = "user2_id"
        case anniversaryDate = "anniversary_date"
        case createdAt = "created_at"
    }
    
    /// Get the partner's ID given your own user ID
    func partnerId(for userId: UUID) -> UUID {
        userId == user1Id ? user2Id : user1Id
    }
}

