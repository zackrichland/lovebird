import SwiftUI
import PencilKit
import Combine

/// Screen 3: Full doodle canvas - THE ONLY real doodle in onboarding
/// Adapted from DoodleView but without conversation/sender dependencies
struct FullDoodleOnboardingView: View {
    @EnvironmentObject var flowManager: OnboardingFlowManager

    @StateObject private var viewModel = OnboardingDoodleViewModel()
    @State private var contentOpacity: Double = 0
    @State private var showSentAnimation = false
    @State private var doodleContentOpacity: Double = 1.0

    var body: some View {
        ZStack {
            // Background (always visible for smooth transition)
            Color.loveNoteBackground
                .ignoresSafeArea()

            // Doodle content (fades out when sending)
            Group {
                // Tap gesture layer
                Color.clear
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            viewModel.dismissAllPickers()
                        }
                    }

                // Header overlay at top
                VStack {
                // Back button + Header
                HStack {
                    Button {
                        flowManager.goBack()
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(.primary)
                            .frame(width: 44, height: 44)
                            .background(.ultraThinMaterial)
                            .clipShape(Circle())
                    }
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)

                // Prompt
                VStack(spacing: 6) {
                    Text("Share your first LoveNote")
                        .font(.headline)
                        .foregroundColor(.primary)

                    Text("We'll share it with your partner when they join")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding(.top, 4)
                .padding(.bottom, 8)

                Spacer()
            }
            .zIndex(1)

            // Envelope + Canvas
            EnvelopeBackground(backgroundColor: viewModel.selectedBackgroundColor) {
                DrawingPadView(
                    tool: $viewModel.currentTool,
                    onStrokeChanged: viewModel.onCanvasChanged,
                    canvasView: viewModel.canvasView
                )
                .onTapGesture {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        viewModel.dismissAllPickers()
                    }
                }
            }
            .padding(.top, 140)
            .padding(.bottom, 160)
            .padding(.horizontal, 16)

            // Left-Side Slider for Brush Size
            HStack {
                VStack(spacing: 12) {
                    VerticalSlider(value: Binding(
                        get: { viewModel.brushSize },
                        set: { viewModel.updateBrushSize($0) }
                    ), range: 1...40)
                    .frame(width: 44, height: 200)
                    .shadow(color: .black.opacity(0.05), radius: 3, x: 1, y: 1)

                    Image(systemName: "paintbrush.pointed.fill")
                        .font(.system(size: 16))
                        .foregroundColor(.secondary)
                        .frame(width: 32, height: 32)
                        .background(.ultraThinMaterial)
                        .clipShape(Circle())
                }
                .padding(.leading, 16)

                Spacer()
            }

            // Bottom Toolbar
            VStack(spacing: 0) {
                Spacer()

                // Inline Color Pickers
                if viewModel.showBrushColorPicker {
                    InlineColorPicker(
                        selectedColor: Binding(
                            get: { viewModel.selectedColor },
                            set: {
                                viewModel.selectColor($0)
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                    viewModel.showBrushColorPicker = false
                                }
                            }
                        ),
                        primaryPalette: viewModel.primaryPalette,
                        secondaryPalette: viewModel.secondaryPalette,
                        neutralPalette: viewModel.neutralPalette
                    )
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .padding(.bottom, 16)
                }

                if viewModel.showBackgroundColorPicker {
                    InlineColorPicker(
                        selectedColor: Binding(
                            get: { viewModel.selectedBackgroundColor },
                            set: {
                                viewModel.selectBackgroundColor($0)
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                    viewModel.showBackgroundColorPicker = false
                                }
                            }
                        ),
                        primaryPalette: viewModel.backgroundPrimaryPalette,
                        secondaryPalette: viewModel.backgroundSecondaryPalette,
                        neutralPalette: viewModel.backgroundNeutralPalette
                    )
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .padding(.bottom, 16)
                }

                // Bottom Bar with tools
                HStack(spacing: 16) {
                    // Brush Color Picker Button
                    colorPickerButton(
                        icon: "paintbrush.fill",
                        color: viewModel.selectedColor,
                        isActive: viewModel.showBrushColorPicker
                    ) {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            viewModel.showBackgroundColorPicker = false
                            viewModel.showBrushColorPicker.toggle()
                        }
                    }

                    // Background Color Picker Button
                    colorPickerButton(
                        icon: "doc.fill",
                        color: viewModel.selectedBackgroundColor,
                        isActive: viewModel.showBackgroundColorPicker
                    ) {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            viewModel.showBrushColorPicker = false
                            viewModel.showBackgroundColorPicker.toggle()
                        }
                    }

                    Spacer()

                    // Actions
                    HStack(spacing: 16) {
                        // Undo
                        toolButton(icon: "arrow.uturn.backward", isDisabled: viewModel.canvasIsEmpty) {
                            let generator = UIImpactFeedbackGenerator(style: .light)
                            generator.impactOccurred()
                            viewModel.undo()
                        }

                        // Clear
                        toolButton(icon: "trash", color: .red.opacity(0.8), isDisabled: viewModel.canvasIsEmpty) {
                            let generator = UIImpactFeedbackGenerator(style: .medium)
                            generator.impactOccurred()
                            viewModel.clear()
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 8)

                // Send Button
                Button {
                    let generator = UIImpactFeedbackGenerator(style: .medium)
                    generator.impactOccurred()
                    sendDoodle()
                } label: {
                    Text("Send")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(
                            viewModel.canvasIsEmpty
                                ? Color.secondary.opacity(0.35)
                                : Color.loveNotePink
                        )
                        .cornerRadius(16)
                }
                .disabled(viewModel.canvasIsEmpty)
                .padding(.horizontal, 40)
                .padding(.bottom, 30)
            }
            } // End of Group (doodle content)
            .opacity(doodleContentOpacity)

            // Sent Animation Overlay
            sentAnimationOverlay
        }
        .opacity(contentOpacity)
        .onAppear {
            withAnimation(.easeOut(duration: 0.4)) {
                contentOpacity = 1
            }
            // Restore draft if exists
            if flowManager.loadDraftDoodle() != nil {
                // Note: We can't restore PKDrawing from PNG directly
                // The draft data is stored for crash recovery
                // Just continue with a fresh canvas
            }
        }
    }

    // MARK: - Helpers

    @ViewBuilder
    private func colorPickerButton(
        icon: String,
        color: Color,
        isActive: Bool,
        action: @escaping () -> Void
    ) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.secondary)

            Button(action: action) {
                Circle()
                    .fill(color)
                    .frame(width: 36, height: 36)
                    .overlay(
                        Circle()
                            .strokeBorder(Color.white, lineWidth: 3)
                            .shadow(color: .black.opacity(0.1), radius: 2)
                    )
                    .overlay(
                        Circle()
                            .strokeBorder(Color.loveNotePink, lineWidth: isActive ? 2 : 0)
                    )
                    .scaleEffect(isActive ? 1.15 : 1.0)
                    .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isActive)
            }
        }
        .padding(6)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
    }

    @ViewBuilder
    private func toolButton(
        icon: String,
        color: Color = .primary,
        isDisabled: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundColor(color)
                .frame(width: 44, height: 44)
                .background(.ultraThinMaterial)
                .clipShape(Circle())
                .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
        }
        .disabled(isDisabled)
        .opacity(isDisabled ? 0.5 : 1.0)
    }

    // MARK: - Actions

    private func sendDoodle() {
        // Export doodle image
        guard let imageData = viewModel.canvasView.exportPNGWithBackground(
            backgroundColor: UIColor(viewModel.selectedBackgroundColor)
        ) else {
            return
        }

        // Save to flow manager
        flowManager.doodleImageData = imageData
        flowManager.doodleBackgroundColor = viewModel.selectedBackgroundColor
        flowManager.saveDraftDoodle(imageData)

        // Fade out doodle content, then show animation
        withAnimation(.easeOut(duration: 0.4)) {
            doodleContentOpacity = 0.0
        }

        // Show animation after fade out completes
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            showSentAnimation = true
        }
    }
}

// MARK: - Sent Animation Extension
extension FullDoodleOnboardingView {
    @ViewBuilder
    var sentAnimationOverlay: some View {
        if showSentAnimation {
            SentAnimationView {
                // Advance to paywall FIRST, then hide animation
                // This ensures navigation happens before the view updates
                flowManager.advance()

                // Small delay to let navigation start before hiding overlay
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    showSentAnimation = false
                }
            }
            .ignoresSafeArea()
        }
    }
}

// MARK: - Onboarding Doodle ViewModel

/// Simplified DoodleViewModel for onboarding (no conversation/sender)
@MainActor
class OnboardingDoodleViewModel: ObservableObject {
    // Canvas
    @Published var canvasView = PKCanvasView()
    @Published var currentTool: PKTool
    @Published var canvasIsEmpty = true

    // Colors
    @Published var selectedColor: Color = .black
    @Published var selectedBackgroundColor: Color = .envelopePaper
    @Published var brushSize: CGFloat = 5

    // Pickers
    @Published var showBrushColorPicker = false
    @Published var showBackgroundColorPicker = false

    // Color Palettes
    let primaryPalette: [Color] = [
        .white, .black, .blue, .green, .yellow, .orange, .red, .pink, .purple
    ]

    let secondaryPalette: [Color] = [
        Color(hue: 0.0, saturation: 0.8, brightness: 0.9),
        Color(hue: 0.08, saturation: 0.8, brightness: 0.9),
        Color(hue: 0.15, saturation: 0.8, brightness: 0.9),
        Color(hue: 0.33, saturation: 0.8, brightness: 0.9),
        Color(hue: 0.5, saturation: 0.8, brightness: 0.9),
        Color(hue: 0.6, saturation: 0.8, brightness: 0.9),
        Color(hue: 0.75, saturation: 0.8, brightness: 0.9),
        Color(hue: 0.85, saturation: 0.8, brightness: 0.9),
        Color(hue: 0.95, saturation: 0.8, brightness: 0.9)
    ]

    let neutralPalette: [Color] = [
        Color(white: 0.95),
        Color(white: 0.85),
        Color(white: 0.7),
        Color(white: 0.5),
        Color(white: 0.3),
        Color(red: 0.6, green: 0.5, blue: 0.4),
        Color(red: 0.5, green: 0.4, blue: 0.35),
        Color(red: 0.4, green: 0.35, blue: 0.3),
        Color(red: 0.3, green: 0.25, blue: 0.2)
    ]

    // Background palettes
    let backgroundPrimaryPalette: [Color] = [
        Color.envelopePaper,
        Color.envelopePaperLight,
        Color.envelopePaperDark,
        Color(hex: "FFF5F5"),
        Color(hex: "F5FFF5"),
        Color(hex: "F5F5FF"),
        Color(hex: "FFFCF0"),
        Color(hex: "FCF0FF"),
        Color(hex: "F0FFFC")
    ]

    let backgroundSecondaryPalette: [Color] = [
        Color(hex: "FFE4E1"),
        Color(hex: "E1FFE4"),
        Color(hex: "E1E4FF"),
        Color(hex: "FFF0E1"),
        Color(hex: "F0E1FF"),
        Color(hex: "E1FFF0"),
        Color(hex: "FFECD2"),
        Color(hex: "D2ECFF"),
        Color(hex: "ECD2FF")
    ]

    let backgroundNeutralPalette: [Color] = [
        Color(white: 0.98),
        Color(white: 0.95),
        Color(white: 0.92),
        Color(white: 0.88),
        Color(hex: "2C2C2E"),
        Color(hex: "1C1C1E"),
        Color(hex: "3A3A3C"),
        Color(hex: "48484A"),
        Color(hex: "636366")
    ]

    init() {
        // Use default values directly to avoid 'self' access before initialization
        currentTool = PKInkingTool(.pen, color: .black, width: 5)
    }

    // MARK: - Methods

    func onCanvasChanged() {
        canvasIsEmpty = canvasView.drawing.strokes.isEmpty
    }

    func selectColor(_ color: Color) {
        selectedColor = color
        updateTool()
    }

    func selectBackgroundColor(_ color: Color) {
        selectedBackgroundColor = color
    }

    func updateBrushSize(_ size: CGFloat) {
        brushSize = size
        updateTool()
    }

    func undo() {
        canvasView.undoManager?.undo()
        onCanvasChanged()
    }

    func clear() {
        canvasView.drawing = PKDrawing()
        onCanvasChanged()
    }

    func dismissAllPickers() {
        showBrushColorPicker = false
        showBackgroundColorPicker = false
    }

    private func updateTool() {
        let uiColor = UIColor(selectedColor)
        currentTool = PKInkingTool(.pen, color: uiColor, width: brushSize)
    }
}

// MARK: - Preview

#Preview {
    FullDoodleOnboardingView()
        .environmentObject(OnboardingFlowManager())
}
