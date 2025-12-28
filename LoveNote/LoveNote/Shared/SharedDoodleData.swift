//
//  SharedDoodleData.swift
//  LoveNote
//
//  Shared data model for widget communication
//

import Foundation

/// Metadata about the latest doodle, shared between main app and widget
struct SharedDoodleData: Codable {
    /// Filename of the doodle image in the App Group container
    let imageFileName: String
    
    /// Name of the sender (e.g., "Partner" or actual display name)
    let senderName: String
    
    /// When the doodle was created/received
    let timestamp: Date
    
    /// Whether this doodle is from the partner (vs sent by current user)
    let isFromPartner: Bool
    
    /// Optional emoji to display (e.g., "💕")
    let partnerAvatarEmoji: String?
    
    /// Conversation ID for deep linking
    let conversationId: UUID?
    
    // MARK: - Convenience
    
    /// Default filename for the latest doodle image
    static let defaultImageFileName = "latest_doodle.png"
    
    /// Filename for the metadata JSON
    static let metadataFileName = "doodle_metadata.json"
    
    /// Creates a placeholder for widget previews
    static var placeholder: SharedDoodleData {
        SharedDoodleData(
            imageFileName: defaultImageFileName,
            senderName: "...",
            timestamp: Date(),
            isFromPartner: true,
            partnerAvatarEmoji: "💕",
            conversationId: nil
        )
    }
}

/// Status of a doodle for Live Activity
enum DoodleStatus: String, Codable {
    case drawing    // Partner is currently drawing
    case sent       // New doodle received, not yet viewed
    case viewed     // Doodle has been viewed
}

/// Tracks which user is currently logged in (for widget)
struct CurrentUserData: Codable {
    let userId: UUID
    let displayName: String

    static let fileName = "current_user.json"
}

