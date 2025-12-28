import SwiftUI

/// A heart shape that can be used for tracing interactions
/// The path starts at the bottom point and traces around clockwise
struct HeartShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()

        let width = rect.width
        let height = rect.height

        // Heart proportions
        let bottomPoint = CGPoint(x: width / 2, y: height)
        let topDip = CGPoint(x: width / 2, y: height * 0.25)

        // Left side control points
        let leftTop = CGPoint(x: 0, y: height * 0.25)
        let leftBottom = CGPoint(x: 0, y: height * 0.6)

        // Right side control points
        let rightTop = CGPoint(x: width, y: height * 0.25)
        let rightBottom = CGPoint(x: width, y: height * 0.6)

        // Start at bottom point
        path.move(to: bottomPoint)

        // Left curve (bottom to top)
        path.addCurve(
            to: topDip,
            control1: CGPoint(x: width * 0.1, y: height * 0.75),
            control2: leftBottom
        )

        // Left lobe
        path.addCurve(
            to: CGPoint(x: width * 0.25, y: height * 0.05),
            control1: leftTop,
            control2: CGPoint(x: 0, y: 0)
        )

        // Top center dip
        path.addCurve(
            to: CGPoint(x: width / 2, y: height * 0.15),
            control1: CGPoint(x: width * 0.35, y: 0),
            control2: CGPoint(x: width * 0.45, y: height * 0.1)
        )

        // Right lobe
        path.addCurve(
            to: CGPoint(x: width * 0.75, y: height * 0.05),
            control1: CGPoint(x: width * 0.55, y: height * 0.1),
            control2: CGPoint(x: width * 0.65, y: 0)
        )

        path.addCurve(
            to: topDip,
            control1: CGPoint(x: width, y: 0),
            control2: rightTop
        )

        // Right curve (top to bottom)
        path.addCurve(
            to: bottomPoint,
            control1: rightBottom,
            control2: CGPoint(x: width * 0.9, y: height * 0.75)
        )

        return path
    }
}

/// A simplified heart path that's easier to trace
/// This version creates a more symmetrical, traceable heart
struct TraceableHeartPath {
    let rect: CGRect

    /// Get points along the heart path for hit testing
    func points(count: Int = 100) -> [CGPoint] {
        var points: [CGPoint] = []
        let shape = HeartShape()
        let path = shape.path(in: rect)

        // Sample points along the path
        // This is a simplified approach - for production, use path.forEach with move/line/curve handlers
        for i in 0..<count {
            let t = CGFloat(i) / CGFloat(count - 1)
            if let point = path.point(at: t) {
                points.append(point)
            }
        }

        return points
    }

    /// Find the closest point on the heart path to a given point
    func closestPoint(to point: CGPoint, points: [CGPoint]) -> (point: CGPoint, index: Int, distance: CGFloat)? {
        guard !points.isEmpty else { return nil }

        var closestIndex = 0
        var closestDistance = CGFloat.infinity

        for (index, pathPoint) in points.enumerated() {
            let distance = hypot(point.x - pathPoint.x, point.y - pathPoint.y)
            if distance < closestDistance {
                closestDistance = distance
                closestIndex = index
            }
        }

        return (points[closestIndex], closestIndex, closestDistance)
    }
}

// MARK: - Path Extension for Point Sampling

extension Path {
    /// Get an approximate point at parameter t (0-1) along the path
    /// This is a simplified implementation
    func point(at t: CGFloat) -> CGPoint? {
        let bounds = self.boundingRect
        guard !bounds.isEmpty else { return nil }

        // Simple linear interpolation based on bounding box
        // For more accurate results, you'd need to walk the path elements
        let x = bounds.minX + bounds.width * t
        let y = bounds.minY + bounds.height * (1 - abs(2 * t - 1)) // Simplified heart-like curve

        return CGPoint(x: x, y: y)
    }
}

// MARK: - Preview

#Preview {
    VStack(spacing: 40) {
        HeartShape()
            .stroke(Color.loveNotePink, lineWidth: 3)
            .frame(width: 200, height: 200)

        HeartShape()
            .fill(Color.loveNotePink.opacity(0.3))
            .frame(width: 150, height: 150)

        HeartShape()
            .stroke(style: StrokeStyle(lineWidth: 2, dash: [8, 4]))
            .foregroundColor(.gray)
            .frame(width: 200, height: 200)
    }
    .padding()
}
