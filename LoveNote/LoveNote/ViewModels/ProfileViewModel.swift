import SwiftUI
import Combine

@MainActor
class ProfileViewModel: ObservableObject {
    // MARK: - Published Properties
    @Published var displayName: String = "You"
    @Published var partnerName: String?
    @Published var notificationsEnabled: Bool = true
    @Published var anniversaryDate: Date = Date()
    @Published var inviteCode: String?
    @Published var isLoadingCode = false
    @Published var isConnecting = false
    @Published var errorMessage: String?
    @Published var hasPartner = false
    
    // Dependencies
    private let repository: LoveNoteRepositoryProtocol
    private let authService: AuthService
    
    // MARK: - Initialization
    
    init(repository: LoveNoteRepositoryProtocol, authService: AuthService) {
        self.repository = repository
        self.authService = authService
        
        // Load local preferences
        loadLocalPreferences()
    }
    
    private func loadLocalPreferences() {
        let defaults = UserDefaults.standard
        
        if defaults.object(forKey: "notifications_enabled") == nil {
            notificationsEnabled = true
        } else {
            notificationsEnabled = defaults.bool(forKey: "notifications_enabled")
        }
        
        let anniversaryTimestamp = defaults.double(forKey: "anniversary_date")
        if anniversaryTimestamp > 0 {
            anniversaryDate = Date(timeIntervalSince1970: anniversaryTimestamp)
        }
    }
    
    // MARK: - Load Data
    
    func loadData() async {
        guard let userId = authService.state.userId else { return }
        
        // Load profile
        if let profile = authService.profile {
            displayName = profile.displayName
        }
        
        // Load partnership and partner info
        do {
            if let partnership = try await repository.fetchPartnership(for: userId) {
                hasPartner = true
                let partnerId = partnership.partnerId(for: userId)
                
                if let partnerProfile = try await repository.fetchProfile(userId: partnerId) {
                    partnerName = partnerProfile.displayName
                }
                
                if let anniversary = partnership.anniversaryDate {
                    anniversaryDate = anniversary
                }
            } else {
                hasPartner = false
                partnerName = nil
            }
            
            // Load or create invite code
            await loadOrCreateInviteCode(userId: userId)
            
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    private func loadOrCreateInviteCode(userId: UUID) async {
        do {
            if let existingCode = try await repository.fetchInviteCode(for: userId) {
                inviteCode = existingCode.code
            } else {
                isLoadingCode = true
                let newCode = try await repository.createInviteCode(for: userId)
                inviteCode = newCode.code
                isLoadingCode = false
            }
        } catch {
            isLoadingCode = false
            errorMessage = "Failed to load invite code: \(error.localizedDescription)"
        }
    }
    
    // MARK: - Actions
    
    func updateDisplayName(_ name: String) async {
        displayName = name
        await authService.updateDisplayName(name)
    }
    
    /// Saves all pending changes (called when Done is tapped)
    func saveAllPendingChanges() async {
        // Always save the current display name to ensure it persists
        // The displayName binding is updated as user types
        let trimmedName = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedName.isEmpty {
            await authService.updateDisplayName(trimmedName)
        }
    }
    
    func saveNotificationsSetting(_ enabled: Bool) {
        notificationsEnabled = enabled
        UserDefaults.standard.set(enabled, forKey: "notifications_enabled")
    }
    
    func saveAnniversaryDate(_ date: Date) {
        anniversaryDate = date
        UserDefaults.standard.set(date.timeIntervalSince1970, forKey: "anniversary_date")
        // TODO: Update partnership anniversary in Supabase
    }
    
    func connectPartner(code: String) async {
        guard let userId = authService.state.userId else { return }
        guard !code.isEmpty else { return }
        
        isConnecting = true
        errorMessage = nil
        
        do {
            let response = try await repository.redeemInviteCode(code, redeemerId: userId)
            
            if response.success {
                hasPartner = true
                // Reload data to get partner info
                await loadData()
            } else {
                errorMessage = response.error ?? "Failed to connect"
            }
            
            isConnecting = false
        } catch {
            isConnecting = false
            errorMessage = error.localizedDescription
        }
    }
    
    func disconnectPartner() async {
        guard let userId = authService.state.userId else { return }
        
        errorMessage = nil
        
        do {
            let response = try await repository.disconnectPartnership(userId: userId)
            
            if response.success {
                hasPartner = false
                partnerName = nil
                // Reload data to refresh state
                await loadData()
            } else {
                errorMessage = response.error ?? "Failed to disconnect"
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func signOut() async {
        await authService.signOut()
    }
}
