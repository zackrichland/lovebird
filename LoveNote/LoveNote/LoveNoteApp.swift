import SwiftUI
import UserNotifications

@main
struct LoveNoteApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var authService = AuthService()
    @StateObject private var backend = BackendEnvironment()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(authService)
                .environmentObject(backend)
                .onAppear {
                    // Share auth service with app delegate for token registration
                    appDelegate.authService = authService
                    appDelegate.repository = backend.repository
                }
        }
    }
}

// MARK: - App Delegate for Push Notifications

class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    var authService: AuthService?
    var repository: LoveNoteRepositoryProtocol?
    
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        // Set notification delegate
        UNUserNotificationCenter.current().delegate = self
        
        // Request notification permissions
        requestNotificationPermission()
        
        return true
    }
    
    // MARK: - Request Permission
    
    private func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(
            options: [.alert, .badge, .sound]
        ) { granted, error in
            if let error = error {
                print("❌ Notification permission error: \(error)")
                return
            }
            
            if granted {
                print("✅ Notification permission granted")
                DispatchQueue.main.async {
                    UIApplication.shared.registerForRemoteNotifications()
                }
            } else {
                print("⚠️ Notification permission denied")
            }
        }
    }
    
    // MARK: - Device Token Registration
    
    func application(
        _ application: UIApplication,
        didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
    ) {
        // Convert token to string
        let tokenString = deviceToken.map { String(format: "%02.2hhx", $0) }.joined()
        print("📱 Device token: \(tokenString)")
        
        // Register with Supabase
        Task {
            await registerDeviceToken(tokenString)
        }
    }
    
    func application(
        _ application: UIApplication,
        didFailToRegisterForRemoteNotificationsWithError error: Error
    ) {
        print("❌ Failed to register for remote notifications: \(error)")
    }
    
    private func registerDeviceToken(_ token: String) async {
        guard let userId = await MainActor.run(body: { authService?.state.userId }) else {
            print("⚠️ No user ID available for token registration")
            return
        }
        
        do {
            try await repository?.registerDeviceToken(token, userId: userId)
            print("✅ Device token registered with Supabase")
        } catch {
            print("❌ Failed to register device token: \(error)")
        }
    }
    
    // MARK: - Handle Notifications
    
    // Called when notification is received while app is in foreground
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        // Show banner and play sound even when app is open
        completionHandler([.banner, .sound, .badge])
    }
    
    // Called when user taps on notification
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let userInfo = response.notification.request.content.userInfo
        
        // Handle deep linking based on notification data
        if let type = userInfo["type"] as? String {
            switch type {
            case "new_doodle":
                // Could navigate to conversation
                if let conversationId = userInfo["conversation_id"] as? String {
                    print("📬 Open conversation: \(conversationId)")
                    // TODO: Implement deep link navigation
                }
            default:
                break
            }
        }
        
        completionHandler()
    }
}

// MARK: - Content View

struct ContentView: View {
    @EnvironmentObject var authService: AuthService
    @EnvironmentObject var backend: BackendEnvironment

    var body: some View {
        Group {
            switch authService.state {
            case .loading:
                LoadingView()
            case .unauthenticated:
                // NEW: Show magical onboarding flow
                OnboardingFlowContainer()
                    .environmentObject(authService)
                    .environmentObject(backend)
            case .needsOnboarding(let userId):
                // User is authenticated but needs to complete partner setup
                // Route to invite partner step in the onboarding flow
                OnboardingFlowContainer(startingStep: .invitePartner, userId: userId)
                    .environmentObject(authService)
                    .environmentObject(backend)
            case .authenticated(let userId):
                HomeView(
                    repository: backend.repository,
                    userId: userId
                )
            }
        }
        .animation(.easeInOut, value: authService.state)
    }
}

// MARK: - Loading View

struct LoadingView: View {
    var body: some View {
        ZStack {
            Color.loveNoteBackground
                .ignoresSafeArea()
            
            VStack(spacing: 16) {
                ProgressView()
                    .scaleEffect(1.2)
                
                Text("Loading...")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(AuthService())
        .environmentObject(BackendEnvironment())
}
