import AppKit
import Foundation

let scriptURL = URL(fileURLWithPath: CommandLine.arguments[0]).standardizedFileURL
let root = scriptURL.deletingLastPathComponent().deletingLastPathComponent()
let iconset = root.appendingPathComponent("Resources/AppIcon.iconset", isDirectory: true)
try? FileManager.default.removeItem(at: iconset)
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)

let specs: [(String, Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024)
]

func drawIcon(size: Int) -> NSImage {
    let image = NSImage(size: CGSize(width: size, height: size))
    image.lockFocus()
    let rect = CGRect(x: 0, y: 0, width: size, height: size)
    NSColor.clear.setFill()
    rect.fill()

    let corner = CGFloat(size) * 0.18
    let body = NSBezierPath(roundedRect: rect.insetBy(dx: CGFloat(size) * 0.08, dy: CGFloat(size) * 0.08), xRadius: corner, yRadius: corner)
    NSColor(calibratedRed: 0.94, green: 0.97, blue: 1.0, alpha: 1).setFill()
    body.fill()
    NSColor(calibratedRed: 0.08, green: 0.18, blue: 0.28, alpha: 1).setStroke()
    body.lineWidth = max(1, CGFloat(size) * 0.018)
    body.stroke()

    let palette = NSBezierPath(ovalIn: rect.insetBy(dx: CGFloat(size) * 0.22, dy: CGFloat(size) * 0.24))
    NSColor(calibratedRed: 0.99, green: 0.82, blue: 0.36, alpha: 1).setFill()
    palette.fill()
    NSColor(calibratedRed: 0.13, green: 0.17, blue: 0.2, alpha: 1).setStroke()
    palette.lineWidth = max(1, CGFloat(size) * 0.018)
    palette.stroke()

    let thumb = NSBezierPath(ovalIn: CGRect(x: CGFloat(size) * 0.52, y: CGFloat(size) * 0.33, width: CGFloat(size) * 0.18, height: CGFloat(size) * 0.18))
    NSColor(calibratedRed: 0.94, green: 0.97, blue: 1.0, alpha: 1).setFill()
    thumb.fill()

    let colors: [(NSColor, CGFloat, CGFloat)] = [
        (NSColor.systemRed, 0.34, 0.61),
        (NSColor.systemBlue, 0.48, 0.68),
        (NSColor.systemGreen, 0.65, 0.59),
        (NSColor.systemPurple, 0.34, 0.42)
    ]
    for (color, x, y) in colors {
        color.setFill()
        NSBezierPath(ovalIn: CGRect(x: CGFloat(size) * x, y: CGFloat(size) * y, width: CGFloat(size) * 0.105, height: CGFloat(size) * 0.105)).fill()
    }

    let brush = NSBezierPath()
    brush.move(to: CGPoint(x: CGFloat(size) * 0.62, y: CGFloat(size) * 0.16))
    brush.line(to: CGPoint(x: CGFloat(size) * 0.82, y: CGFloat(size) * 0.36))
    brush.line(to: CGPoint(x: CGFloat(size) * 0.76, y: CGFloat(size) * 0.42))
    brush.line(to: CGPoint(x: CGFloat(size) * 0.56, y: CGFloat(size) * 0.22))
    brush.close()
    NSColor(calibratedRed: 0.12, green: 0.20, blue: 0.26, alpha: 1).setFill()
    brush.fill()

    let bristles = NSBezierPath()
    bristles.move(to: CGPoint(x: CGFloat(size) * 0.52, y: CGFloat(size) * 0.18))
    bristles.curve(to: CGPoint(x: CGFloat(size) * 0.62, y: CGFloat(size) * 0.16), controlPoint1: CGPoint(x: CGFloat(size) * 0.56, y: CGFloat(size) * 0.07), controlPoint2: CGPoint(x: CGFloat(size) * 0.60, y: CGFloat(size) * 0.09))
    bristles.line(to: CGPoint(x: CGFloat(size) * 0.56, y: CGFloat(size) * 0.22))
    bristles.close()
    NSColor(calibratedRed: 0.96, green: 0.36, blue: 0.24, alpha: 1).setFill()
    bristles.fill()

    image.unlockFocus()
    return image
}

for (name, size) in specs {
    let image = drawIcon(size: size)
    guard let tiff = image.tiffRepresentation,
          let rep = NSBitmapImageRep(data: tiff),
          let data = rep.representation(using: .png, properties: [:]) else {
        fatalError("Could not encode \(name)")
    }
    try data.write(to: iconset.appendingPathComponent(name))
}

let icnsEntries: [(String, String)] = [
    ("icp4", "icon_16x16.png"),
    ("icp5", "icon_32x32.png"),
    ("icp6", "icon_32x32@2x.png"),
    ("ic07", "icon_128x128.png"),
    ("ic08", "icon_256x256.png"),
    ("ic09", "icon_512x512.png"),
    ("ic10", "icon_512x512@2x.png"),
    ("ic11", "icon_16x16@2x.png"),
    ("ic12", "icon_32x32@2x.png"),
    ("ic13", "icon_128x128@2x.png"),
    ("ic14", "icon_256x256@2x.png")
]

func appendFourCC(_ string: String, to data: inout Data) {
    data.append(contentsOf: string.utf8.prefix(4))
}

func appendUInt32(_ value: UInt32, to data: inout Data) {
    var bigEndian = value.bigEndian
    withUnsafeBytes(of: &bigEndian) { data.append(contentsOf: $0) }
}

var body = Data()
for (type, fileName) in icnsEntries {
    let payload = try Data(contentsOf: iconset.appendingPathComponent(fileName))
    appendFourCC(type, to: &body)
    appendUInt32(UInt32(payload.count + 8), to: &body)
    body.append(payload)
}

var icns = Data()
appendFourCC("icns", to: &icns)
appendUInt32(UInt32(body.count + 8), to: &icns)
icns.append(body)
try icns.write(to: root.appendingPathComponent("Resources/AppIcon.icns"))
