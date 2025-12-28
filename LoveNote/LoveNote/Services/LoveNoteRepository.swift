import Foundation
import Combine
import SwiftUI
import Supabase

// MARK: - Repository Protocol

protocol LoveNoteRepositoryProtocol: Sendable {
    // Doodles
    func fetchDoodles(conversationId: UUID) async throws -> [Doodle]
    func uploadDoodle(imageData: Data, conversationId: UUID, senderId: UUID) async throws -> Doodle
    func subscribeToDoodles(conversationId: UUID) -> AsyncStream<Doodle>
    
    // Conversations
    func fetchConversation(for userId: UUID) async throws -> Conversation?
    
    // Partnerships
    func fetchPartnership(for userId: UUID) async throws -> Partnership?
    func disconnectPartnership(userId: UUID) async throws -> DisconnectPartnershipResponse
    
    // Invite Codes
    func createInviteCode(for userId: UUID) async throws -> InviteCode
    func fetchInviteCode(for userId: UUID) async throws -> InviteCode?
    func redeemInviteCode(_ code: String, redeemerId: UUID) async throws -> RedeemInviteCodeResponse
    
    // Profiles
    func fetchProfile(userId: UUID) async throws -> Profile?
    func updateProfile(userId: UUID, update: ProfileUpdate) async throws -> Profile
    
    // Device Tokens
    func registerDeviceToken(_ token: String, userId: UUID) async throws
}

// MARK: - Backend Environment

@MainActor
class BackendEnvironment: ObservableObject {
    let repository: LoveNoteRepositoryProtocol
    
    init(repository: LoveNoteRepositoryProtocol? = nil) {
        self.repository = repository ?? SupabaseLoveNoteRepository()
    }
}

// MARK: - Supabase Repository Implementation

final class SupabaseLoveNoteRepository: LoveNoteRepositoryProtocol, @unchecked Sendable {
    
    private let client = SupabaseConfig.client
    private let storageBucket = "doodles"
    
    // MARK: - Doodles
    
    func fetchDoodles(conversationId: UUID) async throws -> [Doodle] {
        let doodles: [Doodle] = try await client
            .from("doodles")
            .select()
            .eq("conversation_id", value: conversationId.uuidString)
            .order("created_at", ascending: false)
            .execute()
            .value
        
        return doodles
    }
    
    func uploadDoodle(imageData: Data, conversationId: UUID, senderId: UUID) async throws -> Doodle {
        let doodleId = UUID()
        // Use lowercased UUIDs to match PostgreSQL's uuid::text format
        let fileName = "\(conversationId.uuidString.lowercased())/\(doodleId.uuidString.lowercased()).png"
        
        // 1. Upload image to storage
        try await client.storage
            .from(storageBucket)
            .upload(fileName, data: imageData, options: FileOptions(contentType: "image/png"))
        
        // 2. Get public URL
        let imageUrl = try client.storage
            .from(storageBucket)
            .getPublicURL(path: fileName)
            .absoluteString
        
        // 3. Insert doodle record
        let insert = DoodleInsert(
            conversationId: conversationId,
            senderId: senderId,
            imageUrl: imageUrl
        )
        
        let doodle: Doodle = try await client
            .from("doodles")
            .insert(insert)
            .select()
            .single()
            .execute()
            .value
        
        return doodle
    }
    
    func subscribeToDoodles(conversationId: UUID) -> AsyncStream<Doodle> {
        AsyncStream { continuation in
            let channel = client.realtimeV2.channel("doodles-\(conversationId.uuidString)")
            
            // Create decoder outside the closure
            let decoder = Self.makeSupabaseDecoder()
            
            _ = channel.onPostgresChange(
                InsertAction.self,
                schema: "public",
                table: "doodles",
                filter: "conversation_id=eq.\(conversationId.uuidString)"
            ) { insert in
                if let doodle = try? insert.decodeRecord(as: Doodle.self, decoder: decoder) {
                    continuation.yield(doodle)
                }
            }
            
            Task {
                await channel.subscribe()
            }
            
            continuation.onTermination = { _ in
                Task {
                    await channel.unsubscribe()
                }
            }
        }
    }
    
    // MARK: - Conversations
    
    func fetchConversation(for userId: UUID) async throws -> Conversation? {
        // First get the partnership
        guard let partnership = try await fetchPartnership(for: userId) else {
            return nil
        }
        
        let conversations: [Conversation] = try await client
            .from("conversations")
            .select()
            .eq("partnership_id", value: partnership.id.uuidString)
            .limit(1)
            .execute()
            .value
        
        return conversations.first
    }
    
    // MARK: - Partnerships
    
    func fetchPartnership(for userId: UUID) async throws -> Partnership? {
        // Check user1_id
        var partnerships: [Partnership] = try await client
            .from("partnerships")
            .select()
            .eq("user1_id", value: userId.uuidString)
            .execute()
            .value
        
        if let partnership = partnerships.first {
            return partnership
        }
        
        // Check user2_id
        partnerships = try await client
            .from("partnerships")
            .select()
            .eq("user2_id", value: userId.uuidString)
            .execute()
            .value
        
        return partnerships.first
    }
    
    func disconnectPartnership(userId: UUID) async throws -> DisconnectPartnershipResponse {
        let response: DisconnectPartnershipResponse = try await client
            .rpc("disconnect_partnership", params: [
                "requesting_user_id": userId.uuidString
            ])
            .execute()
            .value
        
        return response
    }
    
    // MARK: - Invite Codes
    
    func createInviteCode(for userId: UUID) async throws -> InviteCode {
        // Generate unique code via RPC
        let code: String = try await client
            .rpc("generate_invite_code")
            .execute()
            .value
        
        // Insert the invite code
        let insert = InviteCodeInsert(code: code, creatorId: userId)
        
        let inviteCode: InviteCode = try await client
            .from("invite_codes")
            .insert(insert)
            .select()
            .single()
            .execute()
            .value
        
        return inviteCode
    }
    
    func fetchInviteCode(for userId: UUID) async throws -> InviteCode? {
        let codes: [InviteCode] = try await client
            .from("invite_codes")
            .select()
            .eq("creator_id", value: userId.uuidString)
            .order("created_at", ascending: false)
            .limit(1)
            .execute()
            .value
        
        return codes.first
    }
    
    func redeemInviteCode(_ code: String, redeemerId: UUID) async throws -> RedeemInviteCodeResponse {
        let response: RedeemInviteCodeResponse = try await client
            .rpc("redeem_invite_code", params: [
                "invite_code": code,
                "redeemer_id": redeemerId.uuidString
            ])
            .execute()
            .value
        
        return response
    }
    
    // MARK: - Profiles
    
    func fetchProfile(userId: UUID) async throws -> Profile? {
        let profiles: [Profile] = try await client
            .from("profiles")
            .select()
            .eq("id", value: userId.uuidString)
            .limit(1)
            .execute()
            .value
        
        return profiles.first
    }
    
    func updateProfile(userId: UUID, update: ProfileUpdate) async throws -> Profile {
        let profile: Profile = try await client
            .from("profiles")
            .update(update)
            .eq("id", value: userId.uuidString)
            .select()
            .single()
            .execute()
            .value
        
        return profile
    }
    
    // MARK: - Device Tokens
    
    func registerDeviceToken(_ token: String, userId: UUID) async throws {
        let insert = DeviceTokenInsert(userId: userId, apnsToken: token)
        
        // Upsert to handle existing tokens
        try await client
            .from("device_tokens")
            .upsert(insert, onConflict: "user_id,apns_token")
            .execute()
    }
    
    // MARK: - Helpers
    
    private static func makeSupabaseDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let dateString = try container.decode(String.self)
            
            // Try ISO8601 with fractional seconds
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            if let date = formatter.date(from: dateString) {
                return date
            }
            
            // Try ISO8601 without fractional seconds
            formatter.formatOptions = [.withInternetDateTime]
            if let date = formatter.date(from: dateString) {
                return date
            }
            
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Cannot decode date: \(dateString)"
            )
        }
        return decoder
    }
}

// MARK: - Mock Repository (For Testing/Previews)

final class MockLoveNoteRepository: LoveNoteRepositoryProtocol, @unchecked Sendable {
    
    private var doodles: [Doodle] = []
    private var mockUserId = UUID()
    private var mockPartnerId = UUID()
    private var mockPartnershipId = UUID()
    private var mockConversationId = UUID()
    
    init() {
        // Seed with dummy data
        let sampleDate = Date().addingTimeInterval(-3600)
        doodles = [
            Doodle(
                id: UUID(),
                conversationId: mockConversationId,
                senderId: mockPartnerId,
                imageUrl: "https://placehold.co/600x400/png",
                createdAt: sampleDate
            )
        ]
    }
    
    func fetchDoodles(conversationId: UUID) async throws -> [Doodle] {
        try? await Task.sleep(nanoseconds: 500_000_000)
        return doodles.sorted(by: { $0.createdAt > $1.createdAt })
    }
    
    func uploadDoodle(imageData: Data, conversationId: UUID, senderId: UUID) async throws -> Doodle {
        try? await Task.sleep(nanoseconds: 1_000_000_000)
        
        let id = UUID()
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent("\(id).png")
        try imageData.write(to: tempURL)
        
        let newDoodle = Doodle(
            id: id,
            conversationId: conversationId,
            senderId: senderId,
            imageUrl: tempURL.absoluteString,
            createdAt: Date()
        )
        
        doodles.insert(newDoodle, at: 0)
        return newDoodle
    }
    
    func subscribeToDoodles(conversationId: UUID) -> AsyncStream<Doodle> {
        AsyncStream { _ in }
    }
    
    func fetchConversation(for userId: UUID) async throws -> Conversation? {
        Conversation(
            id: mockConversationId,
            partnershipId: mockPartnershipId,
            title: "Love Notes",
            createdAt: Date()
        )
    }
    
    func fetchPartnership(for userId: UUID) async throws -> Partnership? {
        Partnership(
            id: mockPartnershipId,
            user1Id: mockUserId,
            user2Id: mockPartnerId,
            anniversaryDate: nil,
            createdAt: Date()
        )
    }
    
    func disconnectPartnership(userId: UUID) async throws -> DisconnectPartnershipResponse {
        DisconnectPartnershipResponse(
            success: true,
            error: nil,
            disconnectedFrom: mockPartnerId
        )
    }
    
    func createInviteCode(for userId: UUID) async throws -> InviteCode {
        InviteCode(
            id: UUID(),
            code: "ABC123",
            creatorId: userId,
            redeemedById: nil,
            redeemedAt: nil,
            createdAt: Date()
        )
    }
    
    func fetchInviteCode(for userId: UUID) async throws -> InviteCode? {
        InviteCode(
            id: UUID(),
            code: "ABC123",
            creatorId: userId,
            redeemedById: nil,
            redeemedAt: nil,
            createdAt: Date()
        )
    }
    
    func redeemInviteCode(_ code: String, redeemerId: UUID) async throws -> RedeemInviteCodeResponse {
        RedeemInviteCodeResponse(
            success: true,
            error: nil,
            partnershipId: mockPartnershipId,
            conversationId: mockConversationId
        )
    }
    
    func fetchProfile(userId: UUID) async throws -> Profile? {
        Profile(
            id: userId,
            displayName: "You",
            avatarUrl: nil,
            createdAt: Date(),
            updatedAt: Date()
        )
    }
    
    func updateProfile(userId: UUID, update: ProfileUpdate) async throws -> Profile {
        Profile(
            id: userId,
            displayName: update.displayName ?? "You",
            avatarUrl: update.avatarUrl,
            createdAt: Date(),
            updatedAt: Date()
        )
    }
    
    func registerDeviceToken(_ token: String, userId: UUID) async throws {
        // No-op for mock
    }
}
