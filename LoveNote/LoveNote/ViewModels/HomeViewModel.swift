import Foundation
import Combine
import SwiftUI

@MainActor
class HomeViewModel: ObservableObject {
    @Published var doodles: [Doodle] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var conversation: Conversation?
    @Published var partnership: Partnership?
    @Published var partnerName: String?

    let repository: LoveNoteRepositoryProtocol
    private var realtimeTask: Task<Void, Never>?

    /// The current user's ID, used to detect if doodles are from partner
    private var currentUserId: UUID?
    
    init(repository: LoveNoteRepositoryProtocol) {
        self.repository = repository
    }
    
    deinit {
        realtimeTask?.cancel()
    }
    
    func loadData(for userId: UUID) {
        isLoading = true
        currentUserId = userId

        Task {
            do {
                // Load partnership first
                partnership = try await repository.fetchPartnership(for: userId)

                // Load partner name if partnership exists
                if let partnership = partnership {
                    let partnerId = partnership.partnerId(for: userId)
                    if let profile = try await repository.fetchProfile(userId: partnerId) {
                        partnerName = profile.displayName
                        print("HomeViewModel: Loaded partner name: \(profile.displayName)")
                    }
                }

                // Load conversation
                conversation = try await repository.fetchConversation(for: userId)

                // Load doodles if we have a conversation
                if let conversationId = conversation?.id {
                    doodles = try await repository.fetchDoodles(conversationId: conversationId)
                    subscribeToUpdates(conversationId: conversationId)

                    // Save the latest received doodle to widget on initial load
                    if let latestReceived = doodles.first(where: { $0.senderId != userId }) {
                        await saveReceivedDoodleToWidget(latestReceived)
                    }
                }

                isLoading = false
            } catch {
                isLoading = false
                errorMessage = error.localizedDescription
            }
        }
    }
    
    private func subscribeToUpdates(conversationId: UUID) {
        realtimeTask?.cancel()
        
        realtimeTask = Task {
            let stream = repository.subscribeToDoodles(conversationId: conversationId)
            for await doodle in stream {
                withAnimation {
                    // Insert at top, avoid duplicates
                    if !doodles.contains(where: { $0.id == doodle.id }) {
                        doodles.insert(doodle, at: 0)
                    }
                }
                
                // If this doodle is from partner (not current user), save to widget
                if let userId = currentUserId, doodle.senderId != userId {
                    await saveReceivedDoodleToWidget(doodle)
                }
            }
        }
    }
    
    // MARK: - Widget Integration
    
    /// Downloads a received doodle image and saves it to the widget
    private func saveReceivedDoodleToWidget(_ doodle: Doodle) async {
        guard let imageUrl = doodle.fullImageUrl else {
            print("HomeViewModel: Invalid doodle image URL")
            return
        }
        
        do {
            // Download the image
            let (data, _) = try await URLSession.shared.data(from: imageUrl)
            
            // Get sender's display name directly from doodle.senderId
            let senderName = await fetchSenderName(senderId: doodle.senderId)
            
            // Create metadata
            let metadata = SharedDoodleData(
                imageFileName: SharedDoodleData.defaultImageFileName,
                senderName: senderName,
                timestamp: doodle.createdAt,
                isFromPartner: true,
                partnerAvatarEmoji: "💕",
                conversationId: conversation?.id
            )
            
            // Save to widget (auto-detects background color and creates square)
            AppGroupManager.shared.saveReceivedDoodleToWidget(imageData: data, metadata: metadata)

            print("HomeViewModel: Saved received doodle to widget from \(senderName)")

            // DEBUG: Verify files exist in container (REMOVE AFTER DEBUGGING)
            if let containerURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.com.zack.lovebird") {
                let metadataPath = containerURL.appendingPathComponent("doodle_metadata.json").path
                let imagePath = containerURL.appendingPathComponent("latest_doodle.png").path
                print("DEBUG: Container path: \(containerURL.path)")
                print("DEBUG: Metadata exists: \(FileManager.default.fileExists(atPath: metadataPath))")
                print("DEBUG: Image exists: \(FileManager.default.fileExists(atPath: imagePath))")
            } else {
                print("DEBUG: ERROR - Could not access App Group container!")
            }
        } catch {
            print("HomeViewModel: Failed to download doodle for widget - \(error)")
        }
    }
    
    /// Fetches the sender's display name for widget metadata
    private func fetchSenderName(senderId: UUID) async -> String {
        // If it's the partner and we have cached name, use it
        if let partnership = partnership,
           senderId == partnership.partnerId(for: currentUserId ?? UUID()) {
            if let name = partnerName {
                print("HomeViewModel: Using cached partner name: \(name)")
                return name
            }
        }

        // Otherwise fetch from repository
        do {
            if let profile = try await repository.fetchProfile(userId: senderId) {
                print("HomeViewModel: Fetched sender profile: \(profile.displayName)")
                return profile.displayName
            } else {
                print("HomeViewModel: No profile found for sender \(senderId)")
                return "Partner"
            }
        } catch {
            print("HomeViewModel: Failed to fetch sender profile - \(error)")
            return "Partner"
        }
    }
    
    func refresh(for userId: UUID) {
        loadData(for: userId)
    }
    
    /// Check if user has a partner connected
    var hasPartner: Bool {
        partnership != nil
    }
    
    /// Get partner's ID
    func partnerId(for userId: UUID) -> UUID? {
        partnership?.partnerId(for: userId)
    }
}
