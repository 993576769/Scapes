import AppKit

// Generate the icon family with make icons. Drawing coordinates run from 0 to 100.
@main
enum Icons {
    static func draw(_ c: CGContext) {
        let mask = CGMutablePath()
        mask.move(to: CGPoint(x: 9, y: 50))
        for i in 0..<4 {
            let t = CGAffineTransform(translationX: 50, y: 50).rotated(by: CGFloat(i) * .pi/2)
            mask.addLine(to: CGPoint(x: -41, y: -14), transform: t)
            mask.addCurve(to: CGPoint(x: -14, y: -41), control1: CGPoint(x: -41, y: -34),
                          control2: CGPoint(x: -34, y: -41), transform: t)
            mask.addLine(to: .init(x: 0, y: -41), transform: t)
        }
        mask.closeSubpath()
        c.saveGState()
        c.setShadow(offset: CGSize(width: 0, height: -1.2), blur: 2.5,
                    color: NSColor.black.withAlphaComponent(0.25).cgColor)
        c.addPath(mask)
        c.fillPath()
        c.restoreGState()
        c.addPath(mask)
        c.clip()
        func gradient(_ colors: [Int], from start: CGPoint, to end: CGPoint) {
            let stops = colors.map {
                NSColor(srgbRed: CGFloat($0 >> 16)/255, green: CGFloat($0 >> 8 & 255)/255,
                        blue: CGFloat($0 & 255)/255, alpha: 1).cgColor
            }
            let ramp = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  colors: stops as CFArray, locations: nil)!
            c.drawLinearGradient(ramp, start: start, end: end, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        }
        gradient([0x275ee8, 0x759afe, 0xf7b3bc, 0xffcb82], from: .init(x: 44,y: 8), to: .init(x: 62,y: 68))
        c.saveGState()
        c.move(to: CGPoint(x: 6, y: 63))
        c.addCurve(to: CGPoint(x: 95, y: 31), control1: CGPoint(x: 52, y: 60),
                   control2: CGPoint(x: 52, y: 39))
        c.addLine(to: CGPoint(x: 95, y: 94))
        c.addLine(to: CGPoint(x: 6, y: 94))
        c.closePath()
        c.clip()
        gradient([0x83deff, 0x286aff, 0x2720a7], from: .init(x: 24,y: 42), to: .init(x: 50,y: 95))
        c.restoreGState()
        c.addPath(mask)
        c.setStrokeColor(NSColor.white.withAlphaComponent(0.36).cgColor)
        c.setLineWidth(0.75)
        c.strokePath()
        c.setShadow(offset: CGSize(width: 0, height: -0.8), blur: 1.7,
                    color: NSColor.black.withAlphaComponent(0.16).cgColor)
        c.setLineWidth(5)
        c.setLineCap(.round)
        c.addPath(Viewfinder.frame(in: CGRect(x: 26, y: 28, width: 48, height: 44)))
        c.setStrokeColor(NSColor.white.cgColor)
        c.strokePath()
    }

    static func main() throws {
        let directory = URL(fileURLWithPath: ".build/Scapes.iconset")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        for size in [16, 32, 128, 256, 512] {
            for scale in [1, 2] {
                let pixels = size * scale
                let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
                    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
                let ctx = NSGraphicsContext(bitmapImageRep: bitmap)!.cgContext
                ctx.translateBy(x: 0, y: CGFloat(pixels))
                ctx.scaleBy(x: CGFloat(pixels)/100, y: -CGFloat(pixels)/100)
                draw(ctx)
                let suffix = scale == 2 ? "@2x" : ""
                let url = directory.appending(path: "icon_\(size)x\(size)\(suffix).png")
                try bitmap.representation(using: .png, properties: [:])!.write(to: url)
            }
        }
    }
}
