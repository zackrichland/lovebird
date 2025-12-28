//
//  AppGroupManager.swift
//  LoveNote
//
//  Manages data sharing between main app and widget via App Group container
//

import Foundation
import UIKit
import WidgetKit

// MARK: - FileManager Extension for File Sync

extension FileManager {
    /// Forces file data to be written to disk immediately using F_FULLFSYNC
    func sync(url: URL) throws {
        let fd = open(url.path, O_RDONLY)
        guard fd != -1 else {
            throw NSError(domain: NSPOSIXErrorDomain, code: Int(errno), userInfo: [NSLocalizedDescriptionKey: "Failed to open file for sync"])
        }
        defer { close(fd) }

        guard fcntl(fd, F_FULLFSYNC) != -1 else {
            throw NSError(domain: NSPOSIXErrorDomain, code: Int(errno), userInfo: [NSLocalizedDescriptionKey: "Failed to sync file to disk"])
        }
    }
}

/// Manages reading and writing to the shared App Group container
final class AppGroupManager {
    
    // MARK: - Singleton
    
    static let shared = AppGroupManager()
    
    private init() {}
    
    // MARK: - Constants
    
    /// App Group identifier - must match entitlements
    private let appGroupIdentifier = "group.com.zack.lovebird"
    
    // MARK: - Container Access
    
    /// Returns the URL of the shared App Group container
    var containerURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier)
    }
    
    // MARK: - Save Doodle
    
    /// Saves a doodle image and metadata to the shared container
    /// - Parameters:
    ///   - imageData: PNG data of the doodle
    ///   - metadata: Metadata about the doodle
    /// - Returns: True if save was successful
    @discardableResult
    func saveLatestDoodle(imageData: Data, metadata: SharedDoodleData) -> Bool {
        guard let containerURL = containerURL else {
            WidgetLogger.logError("Failed to get container URL")
            print("AppGroupManager: Failed to get container URL")
            return false
        }

        do {
            // Save image
            let imageURL = containerURL.appendingPathComponent(SharedDoodleData.defaultImageFileName)
            try imageData.write(to: imageURL)
            WidgetLogger.logFileWrite(fileName: SharedDoodleData.defaultImageFileName, size: imageData.count)

            // Save metadata
            let metadataURL = containerURL.appendingPathComponent(SharedDoodleData.metadataFileName)
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            let metadataData = try encoder.encode(metadata)
            try metadataData.write(to: metadataURL)
            WidgetLogger.logFileWrite(fileName: SharedDoodleData.metadataFileName, size: metadataData.count)

            // CRITICAL: Force file sync before widget refresh
            try FileManager.default.sync(url: imageURL)
            try FileManager.default.sync(url: metadataURL)
            WidgetLogger.logFileSync(fileName: "all files")

            print("AppGroupManager: Saved doodle to shared container")
            print("AppGroupManager: Metadata - senderName: \(metadata.senderName), isFromPartner: \(metadata.isFromPartner)")

            // Verify by reading back
            if let readBack = loadLatestDoodleMetadata() {
                print("AppGroupManager: Verified read-back - senderName: \(readBack.senderName)")
            } else {
                print("AppGroupManager: WARNING - Could not read back metadata!")
            }

            return true
        } catch {
            WidgetLogger.logError("Failed to save doodle - \(error)")
            print("AppGroupManager: Failed to save doodle - \(error)")
            return false
        }
    }
    
    /// Convenience method to save a UIImage
    @discardableResult
    func saveLatestDoodle(image: UIImage, metadata: SharedDoodleData) -> Bool {
        guard let pngData = image.pngData() else {
            print("AppGroupManager: Failed to convert image to PNG")
            return false
        }
        return saveLatestDoodle(imageData: pngData, metadata: metadata)
    }
    
    // MARK: - Load Doodle
    
    /// Loads the latest doodle metadata from the shared container
    /// - Returns: The metadata if available, nil otherwise
    func loadLatestDoodleMetadata() -> SharedDoodleData? {
        guard let containerURL = containerURL else {
            return nil
        }
        
        let metadataURL = containerURL.appendingPathComponent(SharedDoodleData.metadataFileName)
        
        do {
            let data = try Data(contentsOf: metadataURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            return try decoder.decode(SharedDoodleData.self, from: data)
        } catch {
            print("AppGroupManager: Failed to load metadata - \(error)")
            return nil
        }
    }
    
    /// Loads the latest doodle image from the shared container
    /// - Returns: The image data if available, nil otherwise
    func loadLatestDoodleImageData() -> Data? {
        guard let containerURL = containerURL else {
            return nil
        }
        
        let imageURL = containerURL.appendingPathComponent(SharedDoodleData.defaultImageFileName)
        
        do {
            return try Data(contentsOf: imageURL)
        } catch {
            print("AppGroupManager: Failed to load image - \(error)")
            return nil
        }
    }
    
    /// Loads the latest doodle image as UIImage
    /// - Returns: The UIImage if available, nil otherwise
    func loadLatestDoodleImage() -> UIImage? {
        guard let data = loadLatestDoodleImageData() else {
            return nil
        }
        return UIImage(data: data)
    }
    
    /// Returns the file URL for the latest doodle image (for widget Image view)
    func latestDoodleImageURL() -> URL? {
        guard let containerURL = containerURL else {
            return nil
        }
        let url = containerURL.appendingPathComponent(SharedDoodleData.defaultImageFileName)
        
        // Only return if file exists
        if FileManager.default.fileExists(atPath: url.path) {
            return url
        }
        return nil
    }
    
    // MARK: - Clear Data
    
    /// Clears the shared doodle data
    func clearLatestDoodle() {
        guard let containerURL = containerURL else { return }
        
        let imageURL = containerURL.appendingPathComponent(SharedDoodleData.defaultImageFileName)
        let metadataURL = containerURL.appendingPathComponent(SharedDoodleData.metadataFileName)
        
        try? FileManager.default.removeItem(at: imageURL)
        try? FileManager.default.removeItem(at: metadataURL)
    }
    
    // MARK: - Widget Refresh
    
    /// Triggers a widget timeline refresh
    func refreshWidgets() {
        print("AppGroupManager: Requesting widget timeline refresh...")
        WidgetLogger.logWidgetRefresh()
        DispatchQueue.main.async {
            WidgetCenter.shared.reloadAllTimelines()
            print("AppGroupManager: Widget refresh requested on main thread")
            WidgetLogger.logWidgetRefresh()
        }
    }
    
    /// Saves doodle and refreshes widgets in one call
    @discardableResult
    func saveAndRefresh(imageData: Data, metadata: SharedDoodleData) -> Bool {
        let success = saveLatestDoodle(imageData: imageData, metadata: metadata)
        if success {
            refreshWidgets()
        }
        return success
    }
    
    // MARK: - Background Color Detection
    
    /// Detects the background color of a doodle image by sampling the corner pixel.
    /// This works because doodles have a solid background color baked in.
    /// - Parameter imageData: The PNG data of the doodle
    /// - Returns: The detected background color, or a default cream color if detection fails
    func detectBackgroundColor(from imageData: Data) -> UIColor {
        let defaultColor = UIColor(red: 247/255, green: 243/255, blue: 236/255, alpha: 1.0) // Default cream
        
        guard let image = UIImage(data: imageData),
              let cgImage = image.cgImage else {
            print("AppGroupManager: Failed to create image for color detection, using default")
            return defaultColor
        }
        
        let width = cgImage.width
        let height = cgImage.height
        
        guard width > 0 && height > 0 else {
            return defaultColor
        }
        
        // Create a bitmap context for the full image to sample a pixel
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bytesPerPixel = 4
        let bytesPerRow = bytesPerPixel * width
        let bitsPerComponent = 8
        
        var rawData = [UInt8](repeating: 0, count: width * height * bytesPerPixel)
        
        guard let context = CGContext(
            data: &rawData,
            width: width,
            height: height,
            bitsPerComponent: bitsPerComponent,
            bytesPerRow: bytesPerRow,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue
        ) else {
            return defaultColor
        }
        
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        
        // Sample top-left corner pixel (index 0)
        let red = CGFloat(rawData[0]) / 255.0
        let green = CGFloat(rawData[1]) / 255.0
        let blue = CGFloat(rawData[2]) / 255.0
        let alpha = CGFloat(rawData[3]) / 255.0
        
        return UIColor(red: red, green: green, blue: blue, alpha: alpha > 0 ? 1.0 : 1.0)
    }
    
    // MARK: - Square Image for Widget
    
    /// Creates a square image from a portrait image by centering it on a matching background.
    /// This ensures the widget displays the full doodle without cropping.
    /// Also resizes to widget-friendly dimensions to avoid iOS "image too large" errors.
    /// - Parameters:
    ///   - portraitData: The original portrait PNG data
    ///   - backgroundColor: The background color to fill the sides with
    /// - Returns: Square PNG data, or nil if conversion fails
    func createSquareImageForWidget(from portraitData: Data, backgroundColor: UIColor) -> Data? {
        guard let portraitImage = UIImage(data: portraitData) else {
            print("AppGroupManager: Failed to create UIImage from portrait data")
            return nil
        }

        // Max size for widget images (iOS limits widget image area to ~5M pixels)
        // 800x800 = 640K pixels, plenty of room and looks sharp on all widgets
        let maxWidgetSize: CGFloat = 800

        // Determine the square size (use the larger dimension)
        let originalSquareSize = max(portraitImage.size.width, portraitImage.size.height)

        // Scale down if needed to fit widget limits
        let scale = originalSquareSize > maxWidgetSize ? maxWidgetSize / originalSquareSize : 1.0
        let finalSize = originalSquareSize * scale

        let squareBounds = CGRect(origin: .zero, size: CGSize(width: finalSize, height: finalSize))

        // Force 1x scale to avoid Retina multiplier (3x would make 800x800 into 2400x2400)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        let renderer = UIGraphicsImageRenderer(size: squareBounds.size, format: format)

        let squareImage = renderer.image { context in
            // 1. Fill the entire square with the background color
            backgroundColor.setFill()
            context.fill(squareBounds)

            // 2. Calculate scaled and centered position for the portrait image
            let scaledWidth = portraitImage.size.width * scale
            let scaledHeight = portraitImage.size.height * scale
            let x = (finalSize - scaledWidth) / 2
            let y = (finalSize - scaledHeight) / 2

            // 3. Draw the portrait image centered and scaled
            portraitImage.draw(in: CGRect(x: x, y: y, width: scaledWidth, height: scaledHeight))
        }

        print("AppGroupManager: Created widget image at \(Int(finalSize))x\(Int(finalSize)) (scaled from \(Int(originalSquareSize)))")

        return squareImage.pngData()
    }
    
    /// Saves doodle as a square image (for widget display) and refreshes widgets.
    /// The portrait doodle is centered on the background color to create a seamless square.
    /// - Parameters:
    ///   - portraitImageData: Original portrait PNG data from the canvas
    ///   - backgroundColor: The background color the user selected (to fill the sides)
    ///   - metadata: Doodle metadata
    /// - Returns: True if save was successful
    @discardableResult
    func saveSquareAndRefresh(portraitImageData: Data, backgroundColor: UIColor, metadata: SharedDoodleData) -> Bool {
        guard let squareData = createSquareImageForWidget(from: portraitImageData, backgroundColor: backgroundColor) else {
            print("AppGroupManager: Failed to create square image, falling back to portrait")
            // Fallback to original portrait if square conversion fails
            return saveAndRefresh(imageData: portraitImageData, metadata: metadata)
        }
        
        return saveAndRefresh(imageData: squareData, metadata: metadata)
    }
    
    /// Saves a received doodle to widget by auto-detecting the background color.
    /// Downloads the image, detects corner pixel color, creates square, and saves.
    /// - Parameters:
    ///   - imageData: The downloaded PNG data from the doodle URL
    ///   - metadata: Doodle metadata
    /// - Returns: True if save was successful
    @discardableResult
    func saveReceivedDoodleToWidget(imageData: Data, metadata: SharedDoodleData) -> Bool {
        // Detect background color from corner pixel
        let backgroundColor = detectBackgroundColor(from: imageData)

        // Create square image and save
        return saveSquareAndRefresh(portraitImageData: imageData, backgroundColor: backgroundColor, metadata: metadata)
    }

    // MARK: - Current User Management

    /// Saves the currently logged-in user to shared container
    func saveCurrentUser(userId: UUID, displayName: String) -> Bool {
        guard let containerURL = containerURL else {
            print("AppGroupManager: Failed to get container URL for saving current user")
            return false
        }

        let userData = CurrentUserData(userId: userId, displayName: displayName)
        let fileURL = containerURL.appendingPathComponent(CurrentUserData.fileName)

        do {
            let encoder = JSONEncoder()
            let data = try encoder.encode(userData)
            try data.write(to: fileURL)
            print("AppGroupManager: Saved current user: \(displayName) (\(userId))")
            return true
        } catch {
            print("AppGroupManager: Failed to save current user - \(error)")
            return false
        }
    }

    /// Loads the currently logged-in user from shared container
    func loadCurrentUser() -> CurrentUserData? {
        guard let containerURL = containerURL else { return nil }
        let fileURL = containerURL.appendingPathComponent(CurrentUserData.fileName)

        do {
            let data = try Data(contentsOf: fileURL)
            let decoder = JSONDecoder()
            let userData = try decoder.decode(CurrentUserData.self, from: data)
            print("AppGroupManager: Loaded current user: \(userData.displayName)")
            return userData
        } catch {
            print("AppGroupManager: No current user found or failed to load - \(error)")
            return nil
        }
    }

    /// Clears current user (on logout)
    func clearCurrentUser() {
        guard let containerURL = containerURL else { return }
        let fileURL = containerURL.appendingPathComponent(CurrentUserData.fileName)
        try? FileManager.default.removeItem(at: fileURL)
        print("AppGroupManager: Cleared current user")
    }
}

