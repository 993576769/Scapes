import AppKit

enum Viewfinder {
    // Unit coordinates keep the four rounded corners identical in both icons.
    static func frame(in box: CGRect) -> CGPath {
        let path = CGMutablePath()
        for x in [box.minX, box.maxX] {
            for y in [box.minY, box.maxY] {
                let dx = x == box.minX ? box.width : -box.width
                let dy = y == box.minY ? box.height : -box.height
                path.move(to: CGPoint(x: x + 0.27 * dx, y: y))
                path.addLine(to: CGPoint(x: x + 0.16 * dx, y: y))
                path.addCurve(to: CGPoint(x: x, y: y + 0.16 * dy),
                              control1: CGPoint(x: x + 0.05 * dx, y: y),
                              control2: CGPoint(x: x, y: y + 0.05 * dy))
                path.addLine(to: CGPoint(x: x, y: y + 0.27 * dy))
            }
        }
        return path
    }

    static let icon: NSImage = {
        let image = NSImage(size: NSSize(width: 19, height: 17), flipped: false) { _ in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            context.setLineWidth(1.8)
            context.setLineCap(.round)
            context.addPath(frame(in: CGRect(x: 1.5, y: 2, width: 16, height: 13)))
            context.strokePath()
            context.fillEllipse(in: CGRect(x: 7.5, y: 6.5, width: 4, height: 4))
            return true
        }
        image.isTemplate = true
        return image
    }()
}
