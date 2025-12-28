import SwiftUI
import PencilKit

struct DrawingPadView: UIViewRepresentable {
    @Binding var tool: PKTool
    let onStrokeChanged: (() -> Void)?
    var backgroundColor: Color = .clear
    
    // We use a binding to the canvas view to allow external control (clear, undo, export)
    // Ideally we might pass a controller object, but passing the view via a coordinator or closure is common.
    // For this simple app, let's expose the canvas via a closure or Binding?
    // Actually, the spec says: "DoodleViewModel owns... Methods to Change color... Undo... Clear".
    // To allow the VM to clear/undo the canvas, we need a reference to it.
    // A common pattern is to pass a `PKCanvasView` instance from the VM or use a coordinator helper.
    // However, `UIViewRepresentable` creates the view.
    
    // Let's pass a `CanvasController` or simply bind the canvasView if possible,
    // but PKCanvasView is a class, so we can pass it in.
    // BUT, SwiftUI re-creates struct wrappers.
    
    // Simplest approach for v1:
    // Pass a `canvasView` from the parent (VM) into this view.
    // The VM holds the source of truth `canvasView`.
    // This is slightly anti-pattern for pure SwiftUI but works well for PKCanvasView which is heavy.
    
    var canvasView: PKCanvasView

    func makeUIView(context: Context) -> PKCanvasView {
        canvasView.drawingPolicy = .anyInput
        canvasView.tool = tool
        canvasView.delegate = context.coordinator
        canvasView.backgroundColor = .clear
        canvasView.isOpaque = false
        return canvasView
    }

    func updateUIView(_ uiView: PKCanvasView, context: Context) {
        uiView.tool = tool
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, PKCanvasViewDelegate {
        let parent: DrawingPadView

        init(_ parent: DrawingPadView) {
            self.parent = parent
        }

        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            parent.onStrokeChanged?()
        }
    }
}

extension PKCanvasView {
    // Helper to export image (original - transparent background)
    func exportPNG(scale: CGFloat = 2.0) -> Data? {
        let image = self.drawing.image(from: self.bounds, scale: scale)
        return image.pngData()
    }
    
    // Export with background color baked in
    func exportPNGWithBackground(backgroundColor: UIColor, scale: CGFloat = 2.0) -> Data? {
        let bounds = self.bounds
        let format = UIGraphicsImageRendererFormat()
        format.scale = scale
        
        let renderer = UIGraphicsImageRenderer(bounds: bounds, format: format)
        
        let image = renderer.image { context in
            // 1. Fill background color
            backgroundColor.setFill()
            context.fill(bounds)
            
            // 2. Draw the strokes on top
            let drawingImage = self.drawing.image(from: bounds, scale: scale)
            drawingImage.draw(in: bounds)
        }
        
        return image.pngData()
    }
    
    var isEmpty: Bool {
        drawing.strokes.isEmpty
    }
}

