import Foundation

/// A single doodle/drawing sent between partners
struct Doodle: Identifiable, Codable, Equatable {
    let id: UUID
    let conversationId: UUID
    let senderId: UUID
    let imageUrl: String
    let createdAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case conversationId = "conversation_id"
        case senderId = "sender_id"
        case imageUrl = "image_url"
        case createdAt = "created_at"
    }
}

/// Insert payload for creating a doodle
struct DoodleInsert: Codable {
    let conversationId: UUID
    let senderId: UUID
    let imageUrl: String
    
    enum CodingKeys: String, CodingKey {
        case conversationId = "conversation_id"
        case senderId = "sender_id"
        case imageUrl = "image_url"
    }
}

extension Doodle {
    /// Full URL for the doodle image
    var fullImageUrl: URL? {
        URL(string: imageUrl)
    }
}
