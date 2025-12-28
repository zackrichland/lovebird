//
//  widgets.swift
//  widgets
//
//  Lovebird home screen and lock screen widgets
//

import WidgetKit
import SwiftUI
import OSLog

// MARK: - Color Extensions (Widget)

extension Color {
    static let loveNotePink = Color(hex: "FF5C7C")
    static let loveNoteBackground = Color(hex: "F5F3F7")
    static let envelopePaperLight = Color(hex: "F7F3EC")
    static let envelopePaper = Color(hex: "FCFAF6")
    static let envelopePaperDark = Color(hex: "F0EBE0")
    
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 255, 255, 255)
        }
        self.init(.sRGB, red: Double(r) / 255, green: Double(g) / 255, blue: Double(b) / 255, opacity: Double(a) / 255)
    }
}

// MARK: - Widget Logger (Duplicated for Widget Target)

struct WidgetLogger {
    static let subsystem = "com.zack.lovebird"
    static let category = "widget"
    static let logger = Logger(subsystem: subsystem, category: category)

    static func logFileWrite(fileName: String, size: Int) {
        logger.info("Widget: Writing file '\(fileName)' (\(size) bytes)")
    }

    static func logFileSync(fileName: String) {
        logger.info("Widget: Syncing file '\(fileName)' to disk")
    }

    static func logWidgetRefresh() {
        logger.info("Widget: Requesting timeline reload")
    }

    static func logTimelineEntry(hasDoodle: Bool, senderName: String) {
        logger.info("Widget: Timeline entry loaded - hasDoodle: \(hasDoodle), sender: \(senderName)")
    }

    static func logError(_ message: String) {
        logger.error("Widget Error: \(message)")
    }
}

// MARK: - Shared Data (Duplicated for Widget Target)

struct WidgetDoodleData: Codable {
    let imageFileName: String
    let senderName: String
    let timestamp: Date
    let isFromPartner: Bool
    let partnerAvatarEmoji: String?
    let conversationId: UUID?

    static let defaultImageFileName = "latest_doodle.png"
    static let metadataFileName = "doodle_metadata.json"

    static var placeholder: WidgetDoodleData {
        WidgetDoodleData(
            imageFileName: defaultImageFileName,
            senderName: "...",
            timestamp: Date(),
            isFromPartner: true,
            partnerAvatarEmoji: "💕",
            conversationId: nil
        )
    }
}

struct WidgetCurrentUserData: Codable {
    let userId: UUID
    let displayName: String

    static let fileName = "current_user.json"
}

// MARK: - Widget App Group Manager

struct WidgetAppGroupManager {
    static let appGroupIdentifier = "group.com.zack.lovebird"

    static var containerURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier)
    }

    static func loadCurrentUser() -> WidgetCurrentUserData? {
        guard let containerURL = containerURL else { return nil }
        let fileURL = containerURL.appendingPathComponent(WidgetCurrentUserData.fileName)

        do {
            let data = try Data(contentsOf: fileURL)
            let decoder = JSONDecoder()
            return try decoder.decode(WidgetCurrentUserData.self, from: data)
        } catch {
            return nil
        }
    }

    static func loadMetadata() -> WidgetDoodleData? {
        guard let containerURL = containerURL else {
            WidgetLogger.logError("DEBUG: Container URL is nil - App Group not accessible!")
            return nil
        }

        // DEBUG: Log container path (REMOVE AFTER DEBUGGING)
        WidgetLogger.logger.info("DEBUG Widget: Container path: \(containerURL.path)")

        let metadataURL = containerURL.appendingPathComponent(WidgetDoodleData.metadataFileName)

        // DEBUG: Check if file exists (REMOVE AFTER DEBUGGING)
        let exists = FileManager.default.fileExists(atPath: metadataURL.path)
        WidgetLogger.logger.info("DEBUG Widget: Metadata file exists: \(exists)")

        if !exists {
            // List container contents for debugging
            if let contents = try? FileManager.default.contentsOfDirectory(at: containerURL, includingPropertiesForKeys: nil) {
                let files = contents.map { $0.lastPathComponent }.joined(separator: ", ")
                WidgetLogger.logger.info("DEBUG Widget: Container contents: \(files)")
            }
            return nil
        }

        do {
            let data = try Data(contentsOf: metadataURL)
            WidgetLogger.logger.info("DEBUG Widget: Loaded metadata, size: \(data.count) bytes")
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            return try decoder.decode(WidgetDoodleData.self, from: data)
        } catch {
            WidgetLogger.logError("DEBUG Widget: Failed to decode metadata: \(error)")
            return nil
        }
    }

    static func loadImage() -> UIImage? {
        guard let containerURL = containerURL else { return nil }
        let imageURL = containerURL.appendingPathComponent(WidgetDoodleData.defaultImageFileName)

        guard let data = try? Data(contentsOf: imageURL) else { return nil }
        return UIImage(data: data)
    }
}

// MARK: - Timeline Entry

struct DoodleEntry: TimelineEntry {
    let date: Date
    let doodleImage: UIImage?
    let metadata: WidgetDoodleData?
    let isPlaceholder: Bool
    
    var hasDoodle: Bool {
        doodleImage != nil && metadata != nil
    }
    
    var senderName: String {
        metadata?.senderName ?? "Partner"
    }
    
    var timeAgo: String {
        guard let timestamp = metadata?.timestamp else { return "" }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: timestamp, relativeTo: Date())
    }
    
    static var placeholder: DoodleEntry {
        DoodleEntry(date: Date(), doodleImage: nil, metadata: .placeholder, isPlaceholder: true)
    }
}

// MARK: - Timeline Provider

struct DoodleTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> DoodleEntry {
        WidgetLogger.logger.info("Widget: Placeholder requested")
        return DoodleEntry.placeholder
    }

    func getSnapshot(in context: Context, completion: @escaping (DoodleEntry) -> Void) {
        WidgetLogger.logger.info("Widget: Snapshot requested")
        let entry = loadEntry()
        completion(entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DoodleEntry>) -> Void) {
        WidgetLogger.logger.info("Widget: Timeline requested")
        let entry = loadEntry()
        WidgetLogger.logTimelineEntry(hasDoodle: entry.hasDoodle, senderName: entry.senderName)

        // Never auto-refresh; main app triggers refresh via WidgetCenter
        let timeline = Timeline(entries: [entry], policy: .never)
        completion(timeline)
    }

    private func loadEntry() -> DoodleEntry {
        WidgetLogger.logger.info("Widget: loadEntry() called")

        // Check if there's a current user logged in
        let currentUser = WidgetAppGroupManager.loadCurrentUser()
        if let user = currentUser {
            WidgetLogger.logger.info("Widget: Loading data for user: \(user.displayName)")
        } else {
            WidgetLogger.logger.warning("Widget: No current user found - proceeding anyway for backwards compatibility")
        }

        let metadata = WidgetAppGroupManager.loadMetadata()
        let image = WidgetAppGroupManager.loadImage()

        // Log what was loaded
        if let meta = metadata {
            WidgetLogger.logger.info("Widget: Loaded metadata - sender: \(meta.senderName), timestamp: \(meta.timestamp)")
        } else {
            WidgetLogger.logger.warning("Widget: No metadata found in container")
        }

        if image != nil {
            WidgetLogger.logger.info("Widget: Image loaded successfully")
        } else {
            WidgetLogger.logger.warning("Widget: No image found in container")
        }

        // If no data at all, return placeholder
        if metadata == nil && image == nil {
            WidgetLogger.logger.warning("Widget: Returning placeholder - no data available")
            return DoodleEntry.placeholder
        }

        return DoodleEntry(date: Date(), doodleImage: image, metadata: metadata, isPlaceholder: false)
    }
}

// MARK: - Large Widget View

struct LargeWidgetView: View {
    let entry: DoodleEntry
    
    // Rotating empty state messages
    private var emptyStateMessage: String {
        let messages = [
            "Waiting for love...",
            "Send something sweet 💭",
            "Your canvas awaits ✨",
            "Draw a smile today 🎨"
        ]
        // Use hour of day to rotate messages
        let index = Calendar.current.component(.hour, from: Date()) % messages.count
        return messages[index]
    }
    
    var body: some View {
        VStack(spacing: 8) {
            // Doodle image - displayed directly (background color is baked into the image)
            if let image = entry.doodleImage {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .shadow(color: .black.opacity(0.08), radius: 4, x: 0, y: 2)
            } else {
                // Empty state
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.envelopePaperLight)
                    .overlay(
                        VStack(spacing: 12) {
                            Image(systemName: "heart.text.square.fill")
                                .font(.system(size: 48))
                                .foregroundStyle(
                                    LinearGradient(
                                        colors: [.loveNotePink.opacity(0.6), .loveNotePink.opacity(0.3)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                            Text(emptyStateMessage)
                                .font(.system(size: 14, weight: .medium, design: .rounded))
                                .foregroundColor(.secondary)
                        }
                    )
                    .aspectRatio(1, contentMode: .fit)
            }

            Spacer()

            // Footer: "From Partner 💕 4m" - kept exactly as before
            HStack(spacing: 6) {
                if entry.hasDoodle {
                    Text("From \(entry.senderName)")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundColor(.primary.opacity(0.8))

                    Text("💕")
                        .font(.system(size: 14))

                    Text(entry.timeAgo)
                        .font(.system(size: 13, weight: .regular, design: .rounded))
                        .foregroundColor(.secondary)

                    Spacer()

                    // Tap to reply hint
                    Text("Tap to reply")
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundColor(.loveNotePink.opacity(0.7))
                } else {
                    Text(emptyStateMessage)
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundColor(.secondary)

                    Spacer()
                }
            }
            .padding(.horizontal, 4)
        }
        .padding(16)
    }
}

// MARK: - Medium Widget View

struct MediumWidgetView: View {
    let entry: DoodleEntry

    private var emptyStateMessage: String {
        let messages = ["Waiting for love...", "Send something sweet 💭", "Your canvas awaits ✨"]
        let index = Calendar.current.component(.hour, from: Date()) % messages.count
        return messages[index]
    }

    var body: some View {
        GeometryReader { geometry in
            let padding: CGFloat = 8
            let spacing: CGFloat = 10
            let doodleSize = geometry.size.height - (padding * 2)

            HStack(spacing: spacing) {
                // Doodle - square, fills full height
                if let image = entry.doodleImage {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(1, contentMode: .fill)
                        .frame(width: doodleSize, height: doodleSize)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .shadow(color: .black.opacity(0.08), radius: 3, x: 0, y: 1)
                } else {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color.envelopePaperLight)
                        .frame(width: doodleSize, height: doodleSize)
                        .overlay(
                            Image(systemName: "heart.text.square.fill")
                                .font(.system(size: 28))
                                .foregroundStyle(
                                    LinearGradient(
                                        colors: [.loveNotePink.opacity(0.5), .loveNotePink.opacity(0.2)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                        )
                }

                // Text - compact, vertically centered
                VStack(alignment: .leading, spacing: 4) {
                    if entry.hasDoodle {
                        Text("\(entry.senderName) 💕 \(entry.timeAgo)")
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundColor(.primary.opacity(0.8))
                            .lineLimit(1)

                        Text("Tap to reply")
                            .font(.system(size: 9, weight: .medium, design: .rounded))
                            .foregroundColor(.loveNotePink.opacity(0.7))
                    } else {
                        Text(emptyStateMessage)
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundColor(.secondary)
                    }
                }
                .frame(maxHeight: .infinity)

                Spacer()
            }
            .padding(padding)
        }
    }
}

// MARK: - Small Widget View

struct SmallWidgetView: View {
    let entry: DoodleEntry

    var body: some View {
        GeometryReader { geometry in
            // Small widget is roughly square, so use the smaller dimension
            // with minimal padding for a nice inset
            let padding: CGFloat = 3
            let doodleSize = min(geometry.size.width, geometry.size.height) - (padding * 2)

            ZStack {
                if let image = entry.doodleImage {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(1, contentMode: .fill)
                        .frame(width: doodleSize, height: doodleSize)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .shadow(color: .black.opacity(0.08), radius: 3, x: 0, y: 2)
                } else {
                    // Empty state - just a subtle heart
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color.envelopePaperLight)
                        .frame(width: doodleSize, height: doodleSize)
                        .overlay(
                            Image(systemName: "heart.fill")
                                .font(.system(size: 32))
                                .foregroundStyle(
                                    LinearGradient(
                                        colors: [.loveNotePink.opacity(0.4), .loveNotePink.opacity(0.2)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                        )
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
    }
}

// MARK: - Lock Screen Rectangular Widget

struct LockScreenRectangularView: View {
    let entry: DoodleEntry
    
    var body: some View {
        HStack(spacing: 8) {
            // Small thumbnail
            ZStack {
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color.white.opacity(0.2))
                
                if let image = entry.doodleImage {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                        .padding(2)
                } else {
                    Image(systemName: "heart.fill")
                        .font(.system(size: 14))
                }
            }
            .frame(width: 40, height: 40)
            
            VStack(alignment: .leading, spacing: 2) {
                if entry.hasDoodle {
                    Text("New LoveNote")
                        .font(.system(size: 13, weight: .semibold))
                    Text("From \(entry.senderName) • \(entry.timeAgo)")
                        .font(.system(size: 11))
                        .opacity(0.7)
                } else {
                    Text("Lovebird")
                        .font(.system(size: 13, weight: .semibold))
                    Text("No new notes")
                        .font(.system(size: 11))
                        .opacity(0.7)
                }
            }
            
            Spacer()
        }
    }
}

// MARK: - Lock Screen Circular Widget

struct LockScreenCircularView: View {
    let entry: DoodleEntry
    
    var body: some View {
        ZStack {
            AccessoryWidgetBackground()
            
            if entry.hasDoodle {
                // Show heart with notification dot
                ZStack(alignment: .topTrailing) {
                    Image(systemName: "heart.fill")
                        .font(.system(size: 22))
                    
                    Circle()
                        .fill(Color.red)
                        .frame(width: 8, height: 8)
                        .offset(x: 2, y: -2)
                }
            } else {
                Image(systemName: "heart")
                    .font(.system(size: 22))
            }
        }
    }
}

// MARK: - Lock Screen Inline Widget

struct LockScreenInlineView: View {
    let entry: DoodleEntry
    
    var body: some View {
        if entry.hasDoodle {
            Label("New LoveNote from \(entry.senderName)", systemImage: "heart.fill")
        } else {
            Label("Lovebird", systemImage: "heart")
        }
    }
}

// MARK: - Main Widget Entry View

struct DoodleWidgetEntryView: View {
    @Environment(\.widgetFamily) var widgetFamily
    var entry: DoodleEntry
    
    var body: some View {
        switch widgetFamily {
        case .systemSmall:
            SmallWidgetView(entry: entry)
        case .systemMedium:
            MediumWidgetView(entry: entry)
        case .systemLarge:
            LargeWidgetView(entry: entry)
        case .accessoryRectangular:
            LockScreenRectangularView(entry: entry)
        case .accessoryCircular:
            LockScreenCircularView(entry: entry)
        case .accessoryInline:
            LockScreenInlineView(entry: entry)
        default:
            MediumWidgetView(entry: entry)
        }
    }
}

// MARK: - Widget Configuration

struct LovebirdWidget: Widget {
    let kind: String = "LovebirdWidget"
    
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: DoodleTimelineProvider()) { entry in
            DoodleWidgetEntryView(entry: entry)
                .containerBackground(Color.envelopePaper, for: .widget)
        }
        .configurationDisplayName("Lovebird")
        .description("See the latest doodle from your partner")
        .supportedFamilies([
            .systemSmall,
            .systemMedium,
            .systemLarge,
            .accessoryRectangular,
            .accessoryCircular,
            .accessoryInline
        ])
    }
}

// MARK: - Previews

#Preview("Small", as: .systemSmall) {
    LovebirdWidget()
} timeline: {
    DoodleEntry(date: .now, doodleImage: nil, metadata: .placeholder, isPlaceholder: false)
}

#Preview("Medium", as: .systemMedium) {
    LovebirdWidget()
} timeline: {
    DoodleEntry(date: .now, doodleImage: nil, metadata: .placeholder, isPlaceholder: false)
}

#Preview("Large", as: .systemLarge) {
    LovebirdWidget()
} timeline: {
    DoodleEntry(date: .now, doodleImage: nil, metadata: .placeholder, isPlaceholder: false)
}

#Preview("Lock Screen Rectangular", as: .accessoryRectangular) {
    LovebirdWidget()
} timeline: {
    DoodleEntry(date: .now, doodleImage: nil, metadata: .placeholder, isPlaceholder: false)
}

#Preview("Lock Screen Circular", as: .accessoryCircular) {
    LovebirdWidget()
} timeline: {
    DoodleEntry(date: .now, doodleImage: nil, metadata: .placeholder, isPlaceholder: false)
}
