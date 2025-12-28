import Foundation
import Combine

/// Device token for push notifications
struct DeviceToken: Identifiable, Codable, Equatable {
    let id: UUID
    let userId: UUID
    let apnsToken: String
    var isActive: Bool
    let createdAt: Date
    var updatedAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case apnsToken = "apns_token"
        case isActive = "is_active"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

/// Insert payload for registering device token
struct DeviceTokenInsert: Codable {
    let userId: UUID
    let apnsToken: String
    
    enum CodingKeys: String, CodingKey {
        case userId = "user_id"
        case apnsToken = "apns_token"
    }
}

