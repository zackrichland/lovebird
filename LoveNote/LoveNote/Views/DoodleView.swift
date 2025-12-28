import SwiftUI
import PencilKit

struct DoodleView: View {
    @StateObject private var viewModel: DoodleViewModel
    @Environment(\.dismiss) var dismiss

    @State private var isDraggingBrushSize = false
    @State private var showSentAnimation = false
    
    init(repository: LoveNoteRepositoryProtocol, conversationId: UUID, senderId: UUID) {
        _viewModel = StateObject(wrappedValue: DoodleViewModel(
            repository: repository,
            conversationId: conversationId,
            senderId: senderId
        ))
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                // 1. Global App Background (behind envelope)
                Color.loveNoteBackground
                    .edgesIgnoringSafeArea(.all)
                    // Dismiss color pickers when tapping background (outside envelope)
                    .onTapGesture {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            viewModel.dismissAllPickers()
                        }
                    }

                // 2. Envelope + Canvas (with user-selected background color)
                // The envelope panel sits in the middle, filling most of vertical space
                EnvelopeBackground(backgroundColor: viewModel.selectedBackgroundColor) {
                    DrawingPadView(
                        tool: $viewModel.currentTool,
                        onStrokeChanged: viewModel.onCanvasChanged,
                        canvasView: viewModel.canvasView
                    )
                    .onTapGesture {
                        // Dismiss pickers when tapping canvas (inside envelope)
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            viewModel.dismissAllPickers()
                        }
                    }
                }
                .padding(.top, 60)      // Space for Nav bar
                .padding(.bottom, 100) // Space for bottom toolbar
                .padding(.horizontal, 16)
                
                // 3. Left-Side Slider for Brush Size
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
                
                // 4. Bottom Toolbar Container
                VStack(spacing: 0) {
                    Spacer()
                    
                    // Inline Color Picker for Brush (Sits above bottom bar)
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
                    
                    // Inline Color Picker for Background (Sits above bottom bar)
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
                    
                    // Bottom Bar
                    HStack(spacing: 16) {
                        // Brush Color Picker Button
                        VStack(spacing: 4) {
                            Image(systemName: "paintbrush.fill")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(.secondary)
                            
                            Button {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                    viewModel.showBackgroundColorPicker = false
                                    viewModel.showBrushColorPicker.toggle()
                                }
                            } label: {
                                Circle()
                                    .fill(viewModel.selectedColor)
                                    .frame(width: 36, height: 36)
                                    .overlay(
                                        Circle()
                                            .strokeBorder(Color.white, lineWidth: 3)
                                            .shadow(color: .black.opacity(0.1), radius: 2)
                                    )
                                    .overlay(
                                        Circle()
                                            .strokeBorder(Color.loveNotePink, lineWidth: viewModel.showBrushColorPicker ? 2 : 0)
                                    )
                                    .scaleEffect(viewModel.showBrushColorPicker ? 1.15 : 1.0)
                                    .animation(.spring(response: 0.3, dampingFraction: 0.7), value: viewModel.showBrushColorPicker)
                            }
                        }
                        .padding(6)
                        .background(.ultraThinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
                        
                        // Background Color Picker Button
                        VStack(spacing: 4) {
                            Image(systemName: "doc.fill")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(.secondary)
                            
                            Button {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                    viewModel.showBrushColorPicker = false
                                    viewModel.showBackgroundColorPicker.toggle()
                                }
                            } label: {
                                Circle()
                                    .fill(viewModel.selectedBackgroundColor)
                                    .frame(width: 36, height: 36)
                                    .overlay(
                                        Circle()
                                            .strokeBorder(Color.white, lineWidth: 3)
                                            .shadow(color: .black.opacity(0.1), radius: 2)
                                    )
                                    .overlay(
                                        Circle()
                                            .strokeBorder(Color.loveNotePink, lineWidth: viewModel.showBackgroundColorPicker ? 2 : 0)
                                    )
                                    .scaleEffect(viewModel.showBackgroundColorPicker ? 1.15 : 1.0)
                                    .animation(.spring(response: 0.3, dampingFraction: 0.7), value: viewModel.showBackgroundColorPicker)
                            }
                        }
                        .padding(6)
                        .background(.ultraThinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
                        
                        Spacer()
                        
                        // Actions
                        HStack(spacing: 16) {
                            // Wand / Beautify
                            Button {
                                let generator = UIImpactFeedbackGenerator(style: .light)
                                generator.impactOccurred()
                                viewModel.beautify()
                            } label: {
                                Image(systemName: "wand.and.stars")
                                    .font(.system(size: 18))
                                    .foregroundColor(.primary)
                                    .frame(width: 44, height: 44)
                                    .background(.ultraThinMaterial)
                                    .clipShape(Circle())
                                    .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
                            }

                            // Undo
                            Button {
                                let generator = UIImpactFeedbackGenerator(style: .light)
                                generator.impactOccurred()
                                viewModel.undo()
                            } label: {
                                Image(systemName: "arrow.uturn.backward")
                                    .font(.system(size: 18))
                                    .foregroundColor(.primary)
                                    .frame(width: 44, height: 44)
                                    .background(.ultraThinMaterial)
                                    .clipShape(Circle())
                                    .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
                            }
                            .disabled(viewModel.canvasIsEmpty)
                            .opacity(viewModel.canvasIsEmpty ? 0.5 : 1.0)
                            
                            // Clear
                            Button {
                                let generator = UIImpactFeedbackGenerator(style: .medium)
                                generator.impactOccurred()
                                viewModel.clear()
                            } label: {
                                Image(systemName: "trash")
                                    .font(.system(size: 18))
                                    .foregroundColor(.red.opacity(0.8))
                                    .frame(width: 44, height: 44)
                                    .background(.ultraThinMaterial)
                                    .clipShape(Circle())
                                    .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
                            }
                            .disabled(viewModel.canvasIsEmpty)
                            .opacity(viewModel.canvasIsEmpty ? 0.5 : 1.0)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.bottom, 8)
                }

                // Loading Overlay
                if viewModel.isSending {
                    ZStack {
                        Color.black.opacity(0.3).edgesIgnoringSafeArea(.all)
                        ProgressView()
                            .scaleEffect(1.5)
                            .tint(.white)
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .alert("Error", isPresented: .constant(viewModel.errorMessage != nil)) {
                Button("OK") {
                    viewModel.errorMessage = nil
                }
            } message: {
                Text(viewModel.errorMessage ?? "Unknown error")
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button(action: {
                        let generator = UIImpactFeedbackGenerator(style: .medium)
                        generator.impactOccurred()
                        viewModel.sendDoodle {
                            // Show the bird animation after successful send
                            showSentAnimation = true
                        }
                    }) {
                        Text("Send")
                            .fontWeight(.semibold)
                            .foregroundColor(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 6)
                            .background(Color.loveNotePink)
                            .clipShape(Capsule())
                    }
                    .disabled(viewModel.canvasIsEmpty || viewModel.isSending)
                    .opacity((viewModel.canvasIsEmpty || viewModel.isSending) ? 0.5 : 1.0)
                }
            }
            .fullScreenCover(isPresented: $showSentAnimation) {
                SentAnimationView {
                    showSentAnimation = false
                    dismiss()
                }
                .ignoresSafeArea()
            }
        }
    }
}

// MARK: - Inline Color Picker (Refined)
struct InlineColorPicker: View {
    @Binding var selectedColor: Color
    let primaryPalette: [Color]
    let secondaryPalette: [Color]
    let neutralPalette: [Color]
    
    var body: some View {
        VStack(spacing: 0) {
            TabView {
                // Page 1
                ColorGridPage(colors: primaryPalette, selectedColor: $selectedColor)
                    .tag(0)
                
                // Page 2
                ColorGridPage(colors: secondaryPalette, selectedColor: $selectedColor)
                    .tag(1)
                
                // Page 3
                ColorGridPage(colors: neutralPalette, selectedColor: $selectedColor)
                    .tag(2)
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .frame(height: 80)
            .onAppear {
                UIPageControl.appearance().currentPageIndicatorTintColor = .gray
                UIPageControl.appearance().pageIndicatorTintColor = .gray.withAlphaComponent(0.3)
            }
        }
        .background(Color.white.opacity(0.01))
    }
}

struct ColorGridPage: View {
    let colors: [Color]
    @Binding var selectedColor: Color
    
    var body: some View {
        VStack {
            HStack(spacing: 14) {
                ForEach(colors, id: \.self) { color in
                    Button {
                        let generator = UISelectionFeedbackGenerator()
                        generator.selectionChanged()
                        selectedColor = color 
                    } label: {
                        Circle()
                            .fill(color)
                            .frame(width: 30, height: 30)
                            .overlay(
                                Circle()
                                    .strokeBorder(Color.white, lineWidth: 2)
                                    .opacity(selectedColor == color ? 1.0 : 0.0)
                            )
                            .shadow(color: .black.opacity(0.1), radius: 2, x: 0, y: 1)
                            .scaleEffect(selectedColor == color ? 1.2 : 1.0)
                            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: selectedColor)
                    }
                }
            }
            .padding(.top, 10)
            
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Vertical Slider
struct VerticalSlider: View {
    @Binding var value: CGFloat
    var range: ClosedRange<CGFloat>
    
    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .bottom) {
                // 1. Hit Area
                Rectangle()
                    .fill(Color.clear)
                    .contentShape(Rectangle())
                
                // 2. Track Background
                Capsule()
                    .fill(Color.secondary.opacity(0.2))
                    .frame(width: 6)
                    .padding(.vertical, 16)
                
                // 3. Track Fill
                let trackHeight = geometry.size.height - 32
                let normalizedValue = (value - range.lowerBound) / (range.upperBound - range.lowerBound)
                let fillHeight = max(0, trackHeight * normalizedValue)
                
                Capsule()
                    .fill(Color.primary.opacity(0.8))
                    .frame(width: 6, height: fillHeight)
                    .offset(y: -16)
                    .allowsHitTesting(false)
                
                // 4. Knob
                Circle()
                    .fill(Color.white)
                    .frame(width: 28, height: 28)
                    .shadow(color: .black.opacity(0.2), radius: 3, x: 0, y: 1)
                    .offset(y: -(fillHeight + 16 - 14))
                    .allowsHitTesting(false)
            }
            .highPriorityGesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { drag in
                        let h = geometry.size.height - 32
                        let touchY = drag.location.y
                        let clampedY = min(max(touchY, 16), geometry.size.height - 16)
                        let distanceFromBottom = (geometry.size.height - 16) - clampedY
                        let percent = distanceFromBottom / h
                        let newValue = range.lowerBound + (range.upperBound - range.lowerBound) * percent
                        value = min(max(newValue, range.lowerBound), range.upperBound)
                    }
            )
        }
    }
}
