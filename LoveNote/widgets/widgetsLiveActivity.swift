//
//  widgetsLiveActivity.swift
//  widgets
//
//  Lovebird Live Activity for lock screen and Dynamic Island
//

import ActivityKit
import WidgetKit
import SwiftUI

// MARK: - Activity Attributes

struct DoodleActivityAttributes: ActivityAttributes {
    /// Static properties that don't change during the activity
    let partnerName: String
    let conversationId: UUID
    
    /// Dynamic properties that can be updated
    struct ContentState: Codable, Hashable {
        var status: DoodleActivityStatus
        var timestamp: Date
        var message: String
        
        enum DoodleActivityStatus: String, Codable {
            case drawing    // Partner is currently drawing
            case sent       // New doodle received
            case delivered  // Doodle delivered successfully
        }
    }
}

// MARK: - Live Activity Widget

struct DoodleLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: DoodleActivityAttributes.self) { context in
            // Lock screen / banner UI
            LockScreenLiveActivityView(context: context)
                .activityBackgroundTint(Color(hex: "F7F3EC"))
                .activitySystemActionForegroundColor(Color(hex: "FF5C7C"))
            
        } dynamicIsland: { context in
            DynamicIsland {
                // Expanded regions
                DynamicIslandExpandedRegion(.leading) {
                    ExpandedLeadingView(context: context)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    ExpandedTrailingView(context: context)
                }
                DynamicIslandExpandedRegion(.center) {
                    ExpandedCenterView(context: context)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    ExpandedBottomView(context: context)
                }
            } compactLeading: {
                // Compact leading (left side of pill)
                CompactLeadingView(context: context)
            } compactTrailing: {
                // Compact trailing (right side of pill)
                CompactTrailingView(context: context)
            } minimal: {
                // Minimal (when competing with other activities)
                MinimalView(context: context)
            }
            .widgetURL(URL(string: "lovebird://activity"))
            .keylineTint(Color(hex: "FF5C7C"))
        }
    }
}

// MARK: - Lock Screen Live Activity View

struct LockScreenLiveActivityView: View {
    let context: ActivityViewContext<DoodleActivityAttributes>
    
    var body: some View {
        HStack(spacing: 16) {
            // Left: Icon/Animation
            ZStack {
                Circle()
                    .fill(Color(hex: "FF5C7C").opacity(0.15))
                    .frame(width: 50, height: 50)
                
                statusIcon
                    .font(.system(size: 24))
                    .foregroundColor(Color(hex: "FF5C7C"))
            }
            
            // Center: Info
            VStack(alignment: .leading, spacing: 4) {
                Text(statusTitle)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundColor(.primary)
                
                Text(context.state.message)
                    .font(.system(size: 13, weight: .regular, design: .rounded))
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            // Right: Time
            VStack(alignment: .trailing, spacing: 2) {
                Text(timeAgo)
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundColor(.secondary)
                
                Text("💕")
                    .font(.system(size: 20))
            }
        }
        .padding(16)
    }
    
    private var statusIcon: some View {
        Group {
            switch context.state.status {
            case .drawing:
                Image(systemName: "pencil.and.scribble")
            case .sent:
                Image(systemName: "heart.text.square.fill")
            case .delivered:
                Image(systemName: "checkmark.circle.fill")
            }
        }
    }
    
    private var statusTitle: String {
        switch context.state.status {
        case .drawing:
            return "\(context.attributes.partnerName) is drawing..."
        case .sent:
            return "New LoveNote!"
        case .delivered:
            return "LoveNote Delivered"
        }
    }
    
    private var timeAgo: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: context.state.timestamp, relativeTo: Date())
    }
}

// MARK: - Dynamic Island Expanded Views

struct ExpandedLeadingView: View {
    let context: ActivityViewContext<DoodleActivityAttributes>
    
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: statusIcon)
                .font(.system(size: 16))
                .foregroundColor(Color(hex: "FF5C7C"))
            
            Text(context.attributes.partnerName)
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .lineLimit(1)
        }
    }
    
    private var statusIcon: String {
        switch context.state.status {
        case .drawing: return "pencil.and.scribble"
        case .sent: return "heart.fill"
        case .delivered: return "checkmark.circle.fill"
        }
    }
}

struct ExpandedTrailingView: View {
    let context: ActivityViewContext<DoodleActivityAttributes>
    
    var body: some View {
        Text("💕")
            .font(.system(size: 20))
    }
}

struct ExpandedCenterView: View {
    let context: ActivityViewContext<DoodleActivityAttributes>
    
    var body: some View {
        Text(statusText)
            .font(.system(size: 15, weight: .semibold, design: .rounded))
            .foregroundColor(.primary)
    }
    
    private var statusText: String {
        switch context.state.status {
        case .drawing:
            return "Drawing a LoveNote..."
        case .sent:
            return "New LoveNote received!"
        case .delivered:
            return "LoveNote delivered"
        }
    }
}

struct ExpandedBottomView: View {
    let context: ActivityViewContext<DoodleActivityAttributes>
    
    var body: some View {
        HStack {
            Text(context.state.message)
                .font(.system(size: 13, weight: .regular, design: .rounded))
                .foregroundColor(.secondary)
            
            Spacer()
            
            if context.state.status == .sent {
                Text("Tap to view")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundColor(Color(hex: "FF5C7C"))
            }
        }
        .padding(.top, 4)
    }
}

// MARK: - Dynamic Island Compact Views

struct CompactLeadingView: View {
    let context: ActivityViewContext<DoodleActivityAttributes>
    
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "heart.fill")
                .font(.system(size: 12))
                .foregroundColor(Color(hex: "FF5C7C"))
        }
    }
}

struct CompactTrailingView: View {
    let context: ActivityViewContext<DoodleActivityAttributes>
    
    var body: some View {
        Text(shortStatus)
            .font(.system(size: 12, weight: .medium, design: .rounded))
            .foregroundColor(.primary)
    }
    
    private var shortStatus: String {
        switch context.state.status {
        case .drawing: return "Drawing..."
        case .sent: return "New!"
        case .delivered: return "Sent ✓"
        }
    }
}

// MARK: - Dynamic Island Minimal View

struct MinimalView: View {
    let context: ActivityViewContext<DoodleActivityAttributes>
    
    var body: some View {
        ZStack {
            if context.state.status == .sent {
                // Show notification dot for new doodle
                ZStack {
                    Image(systemName: "heart.fill")
                        .font(.system(size: 14))
                        .foregroundColor(Color(hex: "FF5C7C"))
                }
            } else {
                Image(systemName: "heart")
                    .font(.system(size: 14))
                    .foregroundColor(Color(hex: "FF5C7C"))
            }
        }
    }
}

// Note: Color.init(hex:) is defined in widgets.swift

// MARK: - Previews

extension DoodleActivityAttributes {
    static var preview: DoodleActivityAttributes {
        DoodleActivityAttributes(
            partnerName: "Partner",
            conversationId: UUID()
        )
    }
}

extension DoodleActivityAttributes.ContentState {
    static var drawing: DoodleActivityAttributes.ContentState {
        DoodleActivityAttributes.ContentState(
            status: .drawing,
            timestamp: Date(),
            message: "Your partner is creating something special..."
        )
    }
    
    static var sent: DoodleActivityAttributes.ContentState {
        DoodleActivityAttributes.ContentState(
            status: .sent,
            timestamp: Date().addingTimeInterval(-60),
            message: "A new doodle is waiting for you!"
        )
    }
    
    static var delivered: DoodleActivityAttributes.ContentState {
        DoodleActivityAttributes.ContentState(
            status: .delivered,
            timestamp: Date().addingTimeInterval(-120),
            message: "Your LoveNote was delivered"
        )
    }
}

#Preview("Lock Screen - Drawing", as: .content, using: DoodleActivityAttributes.preview) {
    DoodleLiveActivity()
} contentStates: {
    DoodleActivityAttributes.ContentState.drawing
}

#Preview("Lock Screen - Sent", as: .content, using: DoodleActivityAttributes.preview) {
    DoodleLiveActivity()
} contentStates: {
    DoodleActivityAttributes.ContentState.sent
}

#Preview("Lock Screen - Delivered", as: .content, using: DoodleActivityAttributes.preview) {
    DoodleLiveActivity()
} contentStates: {
    DoodleActivityAttributes.ContentState.delivered
}
