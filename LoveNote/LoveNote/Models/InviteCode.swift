import Foundation

/// Invite code for pairing partners
struct InviteCode: Identifiable, Codable, Equatable {
    let id: UUID
    let code: String
    let creatorId: UUID
    var redeemedById: UUID?
    var redeemedAt: Date?
    let createdAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case code
        case creatorId = "creator_id"
        case redeemedById = "redeemed_by_id"
        case redeemedAt = "redeemed_at"
        case createdAt = "created_at"
    }
    
    var isRedeemed: Bool {
        redeemedById != nil
    }
}

/// Insert payload for creating invite code
struct InviteCodeInsert: Codable {
    let code: String
    let creatorId: UUID
    
    enum CodingKeys: String, CodingKey {
        case code
        case creatorId = "creator_id"
    }
}

/// Response from redeem_invite_code RPC
struct RedeemInviteCodeResponse: Codable {
    let success: Bool
    let error: String?
    let partnershipId: UUID?
    let conversationId: UUID?
    
    enum CodingKeys: String, CodingKey {
        case success
        case error
        case partnershipId = "partnership_id"
        case conversationId = "conversation_id"
    }
}

/// Response from disconnect_partnership RPC
struct DisconnectPartnershipResponse: Codable {
    let success: Bool
    let error: String?
    let disconnectedFrom: UUID?
    
    enum CodingKeys: String, CodingKey {
        case success
        case error
        case disconnectedFrom = "disconnected_from"
    }
}

