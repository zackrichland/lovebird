# Trackpad / DrawingPad Specification

The drawing trackpad is implemented via PencilKit and exposed to SwiftUI.

## Requirements

- Full-screen drawing area (minus safe areas and toolbar).
- Supports finger and Apple Pencil input.
- Color palette: at least 5 preset colors (e.g., white, black, red, pink, blue, yellow).
- Brush size control with 3–4 discrete sizes.
- Undo button:
  - Uses PencilKit's `undoManager` if possible.
- Clear button:
  - Clears entire canvas.
- API to:
  - Get PNG `Data` of current drawing.
  - Check if the canvas is empty (to disable Send button).

## Implementation Details

- Use `PKCanvasView` from PencilKit.
- Wrap it in `UIViewRepresentable`:

```swift
struct DrawingPadView: UIViewRepresentable {
    @Binding var tool: PKTool
    @Binding var canUndo: Bool
    let onStrokeChanged: (() -> Void)?

    func makeUIView(context: Context) -> PKCanvasView {
        let canvas = PKCanvasView()
        canvas.drawingPolicy = .anyInput
        canvas.tool = tool
        canvas.delegate = context.coordinator
        return canvas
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
```

Provide extension methods on PKCanvasView:

```swift
extension PKCanvasView {
    func exportPNG(scale: CGFloat = 2.0) -> Data? { /* render and return PNG */ }
    var isEmpty: Bool { drawing.strokes.isEmpty }
}
```

`DoodleViewModel` owns:
- Current `PKInkingTool` (color + width).
- `canUndo` flag.
- Methods to:
  - Change color.
  - Change width.
  - Undo.
  - Clear.
  - Save/export.

The SwiftUI toolbar binds to these.


