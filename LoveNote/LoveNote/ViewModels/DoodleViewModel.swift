import Foundation
import Combine
import PencilKit
import SwiftUI
import WidgetKit

@MainActor
class DoodleViewModel: ObservableObject {
    // Dependencies
    private let repository: LoveNoteRepositoryProtocol
    private let conversationId: UUID
    private let senderId: UUID
    
    // State
    @Published var canvasView = PKCanvasView()
    @Published var currentTool: PKTool = PKInkingTool(.pen, color: .black, width: 5)
    
    // UI State - Brush
    @Published var selectedColor: Color = .black {
        didSet {
            updateTool()
        }
    }
    @Published var brushSize: CGFloat = 5.0
    @Published var showBrushColorPicker = false
    
    // UI State - Background
    @Published var selectedBackgroundColor: Color = Color(hex: "F7F3EC") // Default envelope color
    @Published var showBackgroundColorPicker = false
    
    // Other UI State
    @Published var isSending = false
    @Published var errorMessage: String?
    @Published var canvasIsEmpty = true
    
    // Brush Color Palettes
    let primaryPalette: [Color] = [
        .white,
        .black,
        .blue,
        .green,
        .yellow,
        .orange,
        .red,
        .pink,
        .purple
    ]
    
    let secondaryPalette: [Color] = [
        Color(hue: 0.05, saturation: 0.8, brightness: 1.0),
        Color(hue: 0.12, saturation: 0.7, brightness: 1.0),
        Color(hue: 0.3, saturation: 0.6, brightness: 0.9),
        Color(hue: 0.5, saturation: 0.7, brightness: 0.9),
        Color(hue: 0.6, saturation: 0.6, brightness: 0.8),
        Color(hue: 0.75, saturation: 0.7, brightness: 0.8),
        Color(hue: 0.9, saturation: 0.6, brightness: 0.9),
        Color(hue: 0.0, saturation: 0.0, brightness: 0.5),
    ]
    
    let neutralPalette: [Color] = [
        Color(hue: 0.08, saturation: 0.1, brightness: 0.95),
        Color(hue: 0.08, saturation: 0.2, brightness: 0.85),
        Color(hue: 0.08, saturation: 0.3, brightness: 0.7),
        Color(hue: 0.07, saturation: 0.4, brightness: 0.6),
        Color(hue: 0.05, saturation: 0.5, brightness: 0.5),
        Color(hue: 0.05, saturation: 0.6, brightness: 0.35),
        Color(hue: 0.0, saturation: 0.0, brightness: 0.3),
    ]
    
    // Background Color Palettes (Paper-like colors)
    let backgroundPrimaryPalette: [Color] = [
        Color(hex: "F7F3EC"),  // Envelope (warm cream)
        Color(hex: "FFE4E9"),  // Blush (soft pink)
        Color(hex: "E8E4F0"),  // Lavender (light purple)
        Color(hex: "E4F0E8"),  // Mint (pale green)
        Color(hex: "FFF0E4"),  // Peach (warm coral)
        Color(hex: "E4ECF0"),  // Sky (light blue)
        Color(hex: "FFFFFF"),  // White
    ]
    
    let backgroundSecondaryPalette: [Color] = [
        Color(hex: "F5E6D3"),  // Tan
        Color(hex: "FFD6E0"),  // Rose
        Color(hex: "D4C4E8"),  // Purple
        Color(hex: "C4E8D4"),  // Sage
        Color(hex: "FFE4C4"),  // Apricot
        Color(hex: "C4D4E8"),  // Periwinkle
        Color(hex: "F0F0F0"),  // Light gray
    ]
    
    let backgroundNeutralPalette: [Color] = [
        Color(hex: "2C3E50"),  // Midnight blue
        Color(hex: "34495E"),  // Slate
        Color(hex: "1A1A2E"),  // Dark navy
        Color(hex: "4A4A4A"),  // Charcoal
        Color(hex: "2D2D2D"),  // Dark gray
        Color(hex: "1C1C1C"),  // Near black
    ]
    
    @Published var favoriteColors: [Color] = []
    
    init(repository: LoveNoteRepositoryProtocol, conversationId: UUID, senderId: UUID) {
        self.repository = repository
        self.conversationId = conversationId
        self.senderId = senderId
        updateTool()
    }
    
    func selectColor(_ color: Color) {
        selectedColor = color
    }
    
    func selectBackgroundColor(_ color: Color) {
        selectedBackgroundColor = color
    }
    
    func updateBrushSize(_ size: CGFloat) {
        brushSize = size
        updateTool()
    }
    
    private func updateTool() {
        let uiColor = UIColor(selectedColor)
        currentTool = PKInkingTool(.pen, color: uiColor, width: brushSize)
    }
    
    func onCanvasChanged() {
        canvasIsEmpty = canvasView.isEmpty
    }
    
    func undo() {
        canvasView.undoManager?.undo()
        onCanvasChanged()
    }
    
    func clear() {
        canvasView.drawing = PKDrawing()
        onCanvasChanged()
    }
    
    func beautify() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
    }
    
    /// Dismiss all color pickers
    func dismissAllPickers() {
        showBrushColorPicker = false
        showBackgroundColorPicker = false
    }
    
    func sendDoodle(onSuccess: @escaping () -> Void) {
        guard !canvasView.isEmpty else { return }
        
        // Export PNG with background color baked in
        let bgUIColor = UIColor(selectedBackgroundColor)
        guard let imageData = canvasView.exportPNGWithBackground(backgroundColor: bgUIColor) else {
            errorMessage = "Failed to generate image"
            return
        }
        
        isSending = true
        
        Task {
            do {
                let doodle = try await repository.uploadDoodle(
                    imageData: imageData,
                    conversationId: conversationId,
                    senderId: senderId
                )

                // Update widget with sent doodle
                let metadata = SharedDoodleData(
                    imageFileName: SharedDoodleData.defaultImageFileName,
                    senderName: "You",
                    timestamp: doodle.createdAt,
                    isFromPartner: false,
                    partnerAvatarEmoji: nil,
                    conversationId: conversationId
                )
                AppGroupManager.shared.saveReceivedDoodleToWidget(imageData: imageData, metadata: metadata)
                print("DoodleViewModel: Updated widget with sent doodle")

                // Update Live Activity to show delivered
                await LiveActivityManager.shared.updateToDelivered()

                isSending = false
                onSuccess()
            } catch {
                isSending = false
                errorMessage = "Failed to send: \(error.localizedDescription)"
            }
        }
    }
}
