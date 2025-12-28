//
//  LiveActivityManager.swift
//  LoveNote
//
//  Manages Live Activities for doodle notifications
//

import Foundation
import Combine
import ActivityKit
import UIKit

/// Attributes for Doodle Live Activity (must match widget extension)
struct DoodleActivityAttributes: ActivityAttributes {
    let partnerName: String
    let conversationId: UUID
    
    struct ContentState: Codable, Hashable {
        var status: DoodleActivityStatus
        var timestamp: Date
        var message: String
        
        enum DoodleActivityStatus: String, Codable {
            case drawing
            case sent
            case delivered
        }
    }
}

/// Manages Live Activities for the app
@MainActor
final class LiveActivityManager: ObservableObject {
    
    // MARK: - Singleton
    
    static let shared = LiveActivityManager()
    
    // MARK: - Properties
    
    @Published private(set) var currentActivity: Activity<DoodleActivityAttributes>?
    
    private init() {}
    
    // MARK: - Check Support
    
    /// Check if Live Activities are supported and enabled
    var areActivitiesEnabled: Bool {
        ActivityAuthorizationInfo().areActivitiesEnabled
    }
    
    // MARK: - Start Activity
    
    /// Starts a Live Activity when partner begins drawing
    func startDrawingActivity(partnerName: String, conversationId: UUID) {
        guard areActivitiesEnabled else {
            print("LiveActivityManager: Activities not enabled")
            return
        }
        
        // End any existing activity first
        endActivity()
        
        let attributes = DoodleActivityAttributes(
            partnerName: partnerName,
            conversationId: conversationId
        )
        
        let contentState = DoodleActivityAttributes.ContentState(
            status: .drawing,
            timestamp: Date(),
            message: "\(partnerName) is creating something special..."
        )
        
        do {
            let activity = try Activity.request(
                attributes: attributes,
                content: .init(state: contentState, staleDate: nil),
                pushType: nil
            )
            currentActivity = activity
            print("LiveActivityManager: Started drawing activity")
        } catch {
            print("LiveActivityManager: Failed to start activity - \(error)")
        }
    }
    
    /// Starts a Live Activity when a new doodle is received
    func startNewDoodleActivity(partnerName: String, conversationId: UUID) {
        guard areActivitiesEnabled else {
            print("LiveActivityManager: Activities not enabled")
            return
        }
        
        // End any existing activity first
        endActivity()
        
        let attributes = DoodleActivityAttributes(
            partnerName: partnerName,
            conversationId: conversationId
        )
        
        let contentState = DoodleActivityAttributes.ContentState(
            status: .sent,
            timestamp: Date(),
            message: "A new doodle is waiting for you!"
        )
        
        do {
            let activity = try Activity.request(
                attributes: attributes,
                content: .init(state: contentState, staleDate: nil),
                pushType: nil
            )
            currentActivity = activity
            print("LiveActivityManager: Started new doodle activity")
        } catch {
            print("LiveActivityManager: Failed to start activity - \(error)")
        }
    }
    
    // MARK: - Update Activity
    
    /// Updates the current activity to show doodle was sent
    func updateToSent(message: String = "A new doodle is waiting for you!") async {
        guard let activity = currentActivity else { return }
        
        let newState = DoodleActivityAttributes.ContentState(
            status: .sent,
            timestamp: Date(),
            message: message
        )
        
        await activity.update(
            ActivityContent(state: newState, staleDate: nil)
        )
        print("LiveActivityManager: Updated activity to sent")
    }
    
    /// Updates the current activity to show doodle was delivered
    func updateToDelivered() async {
        guard let activity = currentActivity else { return }
        
        let newState = DoodleActivityAttributes.ContentState(
            status: .delivered,
            timestamp: Date(),
            message: "Your LoveNote was delivered"
        )
        
        await activity.update(
            ActivityContent(state: newState, staleDate: nil)
        )
        print("LiveActivityManager: Updated activity to delivered")
        
        // End after a short delay
        Task {
            try? await Task.sleep(nanoseconds: 3_000_000_000) // 3 seconds
            endActivity()
        }
    }
    
    // MARK: - End Activity
    
    /// Ends the current Live Activity
    func endActivity(dismissalPolicy: ActivityUIDismissalPolicy = .immediate) {
        guard let activity = currentActivity else { return }
        
        let finalState = DoodleActivityAttributes.ContentState(
            status: .delivered,
            timestamp: Date(),
            message: "Activity ended"
        )
        
        Task {
            await activity.end(
                ActivityContent(state: finalState, staleDate: nil),
                dismissalPolicy: dismissalPolicy
            )
            await MainActor.run {
                currentActivity = nil
            }
            print("LiveActivityManager: Ended activity")
        }
    }
    
    /// Ends all active Live Activities for this app
    func endAllActivities() {
        let finalState = DoodleActivityAttributes.ContentState(
            status: .delivered,
            timestamp: Date(),
            message: "Activity ended"
        )
        
        Task {
            for activity in Activity<DoodleActivityAttributes>.activities {
                await activity.end(
                    ActivityContent(state: finalState, staleDate: nil),
                    dismissalPolicy: .immediate
                )
            }
            await MainActor.run {
                currentActivity = nil
            }
            print("LiveActivityManager: Ended all activities")
        }
    }
}
