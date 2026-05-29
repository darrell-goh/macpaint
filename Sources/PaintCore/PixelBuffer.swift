import AppKit
import CoreGraphics
import Foundation

public struct PixelBuffer: Equatable, Sendable {
    public private(set) var width: Int
    public private(set) var height: Int
    public var pixels: [UInt8]

    public init(width: Int, height: Int, fill: RGBAColor = .clear) {
        self.width = max(1, width)
        self.height = max(1, height)
        self.pixels = Array(repeating: 0, count: self.width * self.height * 4)
        fillAll(fill)
    }

    public init(width: Int, height: Int, pixels: [UInt8]) {
        self.width = max(1, width)
        self.height = max(1, height)
        let expected = self.width * self.height * 4
        if pixels.count == expected {
            self.pixels = pixels
        } else {
            self.pixels = Array(repeating: 0, count: expected)
        }
    }

    public static func from(cgImage: CGImage) -> PixelBuffer {
        var buffer = PixelBuffer(width: cgImage.width, height: cgImage.height, fill: .clear)
        let width = buffer.width
        let height = buffer.height
        buffer.pixels.withUnsafeMutableBytes { raw in
            guard let context = PixelBuffer.makeContext(data: raw.baseAddress, width: width, height: height) else { return }
            context.interpolationQuality = .high
            context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        }
        return buffer
    }

    public static func from(nsImage: NSImage) -> PixelBuffer? {
        guard let cgImage = nsImage.cgImage(forProposedRect: nil, context: nil, hints: nil) else { return nil }
        return PixelBuffer.from(cgImage: cgImage)
    }

    public func cgImage() -> CGImage? {
        var copy = pixels
        let width = width
        let height = height
        return copy.withUnsafeMutableBytes { raw in
            PixelBuffer.makeContext(data: raw.baseAddress, width: width, height: height)?.makeImage()
        }
    }

    public func nsImage() -> NSImage {
        let image = NSImage(size: CGSize(width: width, height: height))
        if let cgImage = cgImage() {
            image.addRepresentation(NSBitmapImageRep(cgImage: cgImage))
        }
        return image
    }

    public func pngData() -> Data? {
        guard let cgImage = cgImage() else { return nil }
        let rep = NSBitmapImageRep(cgImage: cgImage)
        return rep.representation(using: .png, properties: [:])
    }

    public func imageData(fileType: NSBitmapImageRep.FileType, background: RGBAColor? = nil) -> Data? {
        let output: PixelBuffer
        if let background {
            var flattened = PixelBuffer(width: width, height: height, fill: background)
            flattened.blend(buffer: self, atX: 0, y: 0)
            output = flattened
        } else {
            output = self
        }
        guard let cgImage = output.cgImage() else { return nil }
        let rep = NSBitmapImageRep(cgImage: cgImage)
        let props: [NSBitmapImageRep.PropertyKey: Any] = fileType == .jpeg ? [.compressionFactor: 0.92] : [:]
        return rep.representation(using: fileType, properties: props)
    }

    public func colorAt(x: Int, y: Int) -> RGBAColor {
        guard x >= 0, y >= 0, x < width, y < height else { return .clear }
        let idx = index(x: x, y: y)
        return RGBAColor(r: pixels[idx], g: pixels[idx + 1], b: pixels[idx + 2], a: pixels[idx + 3])
    }

    public mutating func setColor(_ color: RGBAColor, x: Int, y: Int) {
        guard x >= 0, y >= 0, x < width, y < height else { return }
        let idx = index(x: x, y: y)
        pixels[idx] = color.r
        pixels[idx + 1] = color.g
        pixels[idx + 2] = color.b
        pixels[idx + 3] = color.a
    }

    public mutating func blendColor(_ color: RGBAColor, x: Int, y: Int) {
        guard x >= 0, y >= 0, x < width, y < height else { return }
        setColor(color.blended(over: colorAt(x: x, y: y)), x: x, y: y)
    }

    public mutating func fillAll(_ color: RGBAColor) {
        for y in 0..<height {
            for x in 0..<width {
                setColor(color, x: x, y: y)
            }
        }
    }

    public mutating func clear(rect: CanvasRect? = nil, mask: SelectionMask? = nil) {
        let target = (rect ?? CanvasRect(x: 0, y: 0, width: width, height: height))
            .intersection(CanvasRect(x: 0, y: 0, width: width, height: height))
        guard !target.isEmpty else { return }
        for y in target.y..<target.maxY {
            for x in target.x..<target.maxX where mask?.allows(canvasX: x, canvasY: y) ?? true {
                setColor(.clear, x: x, y: y)
            }
        }
    }

    public mutating func blend(buffer source: PixelBuffer, atX destX: Int, y destY: Int, mask: SelectionMask? = nil) {
        for sy in 0..<source.height {
            let dy = destY + sy
            guard dy >= 0, dy < height else { continue }
            for sx in 0..<source.width {
                let dx = destX + sx
                guard dx >= 0, dx < width else { continue }
                guard mask?.allows(canvasX: dx, canvasY: dy) ?? true else { continue }
                blendColor(source.colorAt(x: sx, y: sy), x: dx, y: dy)
            }
        }
    }

    public mutating func drawLine(from start: CGPoint, to end: CGPoint, color: RGBAColor, width lineWidth: CGFloat, opacity: Double = 1, erasing: Bool = false) {
        drawInTopLeftContext { context in
            context.setLineCap(.round)
            context.setLineJoin(.round)
            context.setLineWidth(max(1, lineWidth))
            context.setBlendMode(erasing ? .clear : .normal)
            context.setStrokeColor(color.withAlpha(opacity).cgColor)
            context.move(to: start)
            context.addLine(to: end)
            context.strokePath()
        }
    }

    public mutating func drawBrushLine(from start: CGPoint, to end: CGPoint, color: RGBAColor, width lineWidth: CGFloat, kind: BrushKind, opacity: Double = 1) {
        switch kind {
        case .brush:
            drawLine(from: start, to: end, color: color, width: lineWidth, opacity: opacity)
        case .calligraphy:
            let offset = max(1, lineWidth * 0.35)
            drawLine(from: CGPoint(x: start.x - offset, y: start.y + offset), to: CGPoint(x: end.x - offset, y: end.y + offset), color: color, width: max(1, lineWidth * 0.45), opacity: opacity)
            drawLine(from: CGPoint(x: start.x + offset, y: start.y - offset), to: CGPoint(x: end.x + offset, y: end.y - offset), color: color, width: max(1, lineWidth * 0.75), opacity: opacity)
        case .marker:
            drawLine(from: start, to: end, color: color, width: max(2, lineWidth * 1.4), opacity: min(1, opacity * 0.55))
        case .airbrush:
            drawAirbrushLine(from: start, to: end, color: color, radius: max(2, lineWidth * 1.6), opacity: min(1, opacity * 0.45))
        case .watercolor:
            drawLine(from: start, to: end, color: color, width: max(2, lineWidth * 1.25), opacity: min(1, opacity * 0.38))
            drawLine(from: start, to: end, color: color, width: max(1, lineWidth * 0.65), opacity: min(1, opacity * 0.25))
        case .oil:
            drawLine(from: start, to: end, color: color, width: max(2, lineWidth * 1.8), opacity: opacity)
            drawLine(from: CGPoint(x: start.x, y: start.y - lineWidth * 0.2), to: CGPoint(x: end.x, y: end.y - lineWidth * 0.2), color: color.withAlpha(0.55), width: max(1, lineWidth * 0.55), opacity: opacity)
        }
    }

    public mutating func drawPath(_ path: CGPath, stroke: RGBAColor?, fill: RGBAColor?, lineWidth: CGFloat, opacity: Double = 1) {
        drawInTopLeftContext { context in
            context.setLineJoin(.round)
            context.setLineCap(.round)
            context.setLineWidth(max(1, lineWidth))
            context.addPath(path)
            switch (stroke, fill) {
            case let (stroke?, fill?):
                context.setFillColor(fill.withAlpha(opacity).cgColor)
                context.setStrokeColor(stroke.withAlpha(opacity).cgColor)
                context.drawPath(using: .fillStroke)
            case let (stroke?, nil):
                context.setStrokeColor(stroke.withAlpha(opacity).cgColor)
                context.strokePath()
            case let (nil, fill?):
                context.setFillColor(fill.withAlpha(opacity).cgColor)
                context.fillPath()
            case (nil, nil):
                break
            }
        }
    }

    public mutating func drawText(_ text: String, in rect: CanvasRect, attributes: [NSAttributedString.Key: Any], background: RGBAColor?) {
        guard !text.isEmpty else { return }
        drawInTopLeftContext { context in
            if let background {
                context.setFillColor(background.cgColor)
                context.fill(rect.cgRect)
            }
            let nsContext = NSGraphicsContext(cgContext: context, flipped: true)
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = nsContext
            (text as NSString).draw(in: rect.cgRect, withAttributes: attributes)
            NSGraphicsContext.restoreGraphicsState()
        }
    }

    private mutating func drawAirbrushLine(from start: CGPoint, to end: CGPoint, color: RGBAColor, radius: CGFloat, opacity: Double) {
        let dx = end.x - start.x
        let dy = end.y - start.y
        let distance = max(1, hypot(dx, dy))
        let steps = max(1, Int(distance / 2))
        let count = max(12, Int(radius * 4))
        for step in 0...steps {
            let t = CGFloat(step) / CGFloat(steps)
            let cx = start.x + dx * t
            let cy = start.y + dy * t
            for i in 0..<count {
                let hash = deterministicHash(step: step, index: i)
                let angle = CGFloat(hash & 1023) / 1024 * .pi * 2
                let spread = CGFloat((hash >> 10) & 1023) / 1023
                let r = radius * sqrt(spread)
                let x = Int((cx + cos(angle) * r).rounded())
                let y = Int((cy + sin(angle) * r).rounded())
                blendColor(color.withAlpha(opacity), x: x, y: y)
            }
        }
    }

    private func deterministicHash(step: Int, index: Int) -> Int {
        let stepComponent = UInt64(bitPattern: Int64(step &* 1_103_515_245))
        let indexComponent = UInt64(bitPattern: Int64(index &* 12_345))
        let widthComponent = UInt64(bitPattern: Int64(width &* 97))
        let heightComponent = UInt64(bitPattern: Int64(height &* 131))
        var value = stepComponent
        value &+= indexComponent
        value &+= widthComponent
        value &+= heightComponent
        value ^= value >> 13
        value &*= 0x5bd1e995
        value ^= value >> 15
        return Int(value & 0x7fff_ffff)
    }

    public func cropped(to rect: CanvasRect) -> PixelBuffer {
        let sourceRect = rect.intersection(CanvasRect(x: 0, y: 0, width: width, height: height))
        var out = PixelBuffer(width: max(1, sourceRect.width), height: max(1, sourceRect.height), fill: .clear)
        for y in 0..<sourceRect.height {
            for x in 0..<sourceRect.width {
                out.setColor(colorAt(x: sourceRect.x + x, y: sourceRect.y + y), x: x, y: y)
            }
        }
        return out
    }

    public func resized(to newWidth: Int, height newHeight: Int) -> PixelBuffer {
        let nw = max(1, newWidth)
        let nh = max(1, newHeight)
        var out = PixelBuffer(width: nw, height: nh, fill: .clear)
        for y in 0..<nh {
            let sy = min(height - 1, Int((Double(y) / Double(nh)) * Double(height)))
            for x in 0..<nw {
                let sx = min(width - 1, Int((Double(x) / Double(nw)) * Double(width)))
                out.setColor(colorAt(x: sx, y: sy), x: x, y: y)
            }
        }
        return out
    }

    public func rotatedRight() -> PixelBuffer {
        var out = PixelBuffer(width: height, height: width, fill: .clear)
        for y in 0..<height {
            for x in 0..<width {
                out.setColor(colorAt(x: x, y: y), x: height - 1 - y, y: x)
            }
        }
        return out
    }

    public func rotatedLeft() -> PixelBuffer {
        var out = PixelBuffer(width: height, height: width, fill: .clear)
        for y in 0..<height {
            for x in 0..<width {
                out.setColor(colorAt(x: x, y: y), x: y, y: width - 1 - x)
            }
        }
        return out
    }

    public func rotated180() -> PixelBuffer {
        var out = PixelBuffer(width: width, height: height, fill: .clear)
        for y in 0..<height {
            for x in 0..<width {
                out.setColor(colorAt(x: x, y: y), x: width - 1 - x, y: height - 1 - y)
            }
        }
        return out
    }

    public func flippedHorizontal() -> PixelBuffer {
        var out = PixelBuffer(width: width, height: height, fill: .clear)
        for y in 0..<height {
            for x in 0..<width {
                out.setColor(colorAt(x: x, y: y), x: width - 1 - x, y: y)
            }
        }
        return out
    }

    public func flippedVertical() -> PixelBuffer {
        var out = PixelBuffer(width: width, height: height, fill: .clear)
        for y in 0..<height {
            for x in 0..<width {
                out.setColor(colorAt(x: x, y: y), x: x, y: height - 1 - y)
            }
        }
        return out
    }

    public func skewed(horizontalDegrees: Double, verticalDegrees: Double, background: RGBAColor = .clear) -> PixelBuffer {
        let hx = tan(horizontalDegrees * .pi / 180)
        let vy = tan(verticalDegrees * .pi / 180)
        let extraW = Int(abs(hx) * Double(height)).roundedUp()
        let extraH = Int(abs(vy) * Double(width)).roundedUp()
        var out = PixelBuffer(width: width + extraW, height: height + extraH, fill: background)
        let xOffset = hx < 0 ? extraW : 0
        let yOffset = vy < 0 ? extraH : 0
        for y in 0..<height {
            for x in 0..<width {
                let nx = x + Int((Double(y) * hx).rounded()) + xOffset
                let ny = y + Int((Double(x) * vy).rounded()) + yOffset
                out.blendColor(colorAt(x: x, y: y), x: nx, y: ny)
            }
        }
        return out
    }

    @discardableResult
    public mutating func floodFill(startX: Int, startY: Int, replacement: RGBAColor, tolerancePercent: Double, mask: SelectionMask? = nil) -> Bool {
        guard startX >= 0, startY >= 0, startX < width, startY < height else { return false }
        guard mask?.allows(canvasX: startX, canvasY: startY) ?? true else { return false }
        let target = colorAt(x: startX, y: startY)
        let threshold = sqrt(4 * pow(255.0, 2)) * (max(0, min(100, tolerancePercent)) / 100)
        guard target.distance(to: replacement) > 0.5 else { return false }

        func matches(_ x: Int, _ y: Int) -> Bool {
            guard x >= 0, y >= 0, x < width, y < height else { return false }
            guard mask?.allows(canvasX: x, canvasY: y) ?? true else { return false }
            return colorAt(x: x, y: y).distance(to: target) <= threshold
        }

        var stack = [(startX, startY)]
        var changed = false
        while let (x, y) = stack.popLast() {
            guard matches(x, y) else { continue }
            var left = x
            var right = x
            while matches(left - 1, y) { left -= 1 }
            while matches(right + 1, y) { right += 1 }
            for px in left...right {
                setColor(replacement, x: px, y: y)
                changed = true
                if matches(px, y - 1) { stack.append((px, y - 1)) }
                if matches(px, y + 1) { stack.append((px, y + 1)) }
            }
        }
        return changed
    }

    public mutating func drawInTopLeftContext(_ draw: (CGContext) -> Void) {
        let width = width
        let height = height
        pixels.withUnsafeMutableBytes { raw in
            guard let context = PixelBuffer.makeContext(data: raw.baseAddress, width: width, height: height) else { return }
            context.interpolationQuality = .none
            context.translateBy(x: 0, y: CGFloat(height))
            context.scaleBy(x: 1, y: -1)
            draw(context)
        }
    }

    private func index(x: Int, y: Int) -> Int {
        (y * width + x) * 4
    }

    private static func makeContext(data: UnsafeMutableRawPointer?, width: Int, height: Int) -> CGContext? {
        CGContext(
            data: data,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )
    }
}

extension Int {
    fileprivate func roundedUp() -> Int { self }
}
