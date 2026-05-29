import AppKit
import Foundation

public enum TextAlignment: String, Codable, CaseIterable, Sendable {
    case left
    case center
    case right

    public var title: String {
        switch self {
        case .left: return "Left"
        case .center: return "Center"
        case .right: return "Right"
        }
    }

    var nsTextAlignment: NSTextAlignment {
        switch self {
        case .left: return .left
        case .center: return .center
        case .right: return .right
        }
    }
}

public struct ToolSettings: Codable, Equatable, Sendable {
    public var tool: PaintTool
    public var primaryColor: RGBAColor
    public var secondaryColor: RGBAColor
    public var strokeWidth: Double
    public var brushKind: BrushKind
    public var opacity: Double
    public var fillTolerance: Double
    public var outlineStyle: OutlineStyle
    public var fillStyle: FillStyle
    public var fontName: String
    public var fontSize: Double
    public var bold: Bool
    public var italic: Bool
    public var underline: Bool
    public var textAlignment: TextAlignment
    public var textOpaqueBackground: Bool
    public var transparentSelection: Bool

    public init() {
        tool = .pencil
        primaryColor = .black
        secondaryColor = .white
        strokeWidth = 2
        brushKind = .brush
        opacity = 1
        fillTolerance = 0
        outlineStyle = .solid
        fillStyle = .none
        fontName = NSFont.systemFont(ofSize: 20).fontName
        fontSize = 20
        bold = false
        italic = false
        underline = false
        textAlignment = .left
        textOpaqueBackground = false
        transparentSelection = false
    }

    public var activeStrokeWidth: CGFloat {
        switch tool {
        case .brush:
            return CGFloat(max(strokeWidth * 2.5, 3))
        case .eraser:
            return CGFloat(max(strokeWidth * 4, 6))
        default:
            return CGFloat(max(strokeWidth, 1))
        }
    }

    public func textAttributes() -> [NSAttributedString.Key: Any] {
        var font = NSFont(name: fontName, size: fontSize) ?? NSFont.systemFont(ofSize: fontSize)
        let manager = NSFontManager.shared
        if bold {
            font = manager.convert(font, toHaveTrait: .boldFontMask)
        }
        if italic {
            font = manager.convert(font, toHaveTrait: .italicFontMask)
        }
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = textAlignment.nsTextAlignment
        var attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: primaryColor.nsColor,
            .paragraphStyle: paragraph
        ]
        if underline {
            attributes[.underlineStyle] = NSUnderlineStyle.single.rawValue
        }
        return attributes
    }
}
