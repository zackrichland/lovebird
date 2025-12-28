import Foundation

/// Subscription status enum matching database
enum SubscriptionStatus: String, Codable {
    case active
    case expired
    case cancelled
    case trial
    case gracePeriod = "grace_period"
    case paused
}

/// Subscription record (managed by RevenueCat webhooks)
struct Subscription: Identifiable, Codable, Equatable {
    let id: UUID
    let partnershipId: UUID
    let purchaserId: UUID
    let revenuecatCustomerId: String
    let productId: String
    var status: SubscriptionStatus
    var currentPeriodEnd: Date?
    let createdAt: Date
    var updatedAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case partnershipId = "partnership_id"
        case purchaserId = "purchaser_id"
        case revenuecatCustomerId = "revenuecat_customer_id"
        case productId = "product_id"
        case status
        case currentPeriodEnd = "current_period_end"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
    
    /// Check if subscription is currently active
    var isActive: Bool {
        switch status {
        case .active, .trial, .gracePeriod:
            if let end = currentPeriodEnd {
                return end > Date()
            }
            return true
        case .expired, .cancelled, .paused:
            return false
        }
    }
}

