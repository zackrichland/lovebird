import Foundation
import Combine

/// User profile stored in Supabase (extends auth.users)
struct Profile: Identifiable, Codable, Equatable {
    let id: UUID
    var displayName: String
    var avatarUrl: String?
    let createdAt: Date
    var updatedAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case displayName = "display_name"
        case avatarUrl = "avatar_url"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

/// Insert payload for creating/updating profile
struct ProfileUpdate: Codable {
    var displayName: String?
    var avatarUrl: String?
    
    enum CodingKeys: String, CodingKey {
        case displayName = "display_name"
        case avatarUrl = "avatar_url"
    }
}

