import SwiftUI
import UIKit

/// Hex palette: one graphite ramp and a single red that means "record".
/// Red appears only on the record affordance, nowhere else.
enum HexPalette {
    static let background = dynamic(light: 0xF4F4F5, dark: 0x111113)
    static let surface = dynamic(light: 0xFFFFFF, dark: 0x1B1B1E)
    static let hairline = dynamic(light: 0x000000, dark: 0xFFFFFF, alpha: 0.08)

    static let textPrimary = dynamic(light: 0x18181B, dark: 0xEDEDEF)
    static let textSecondary = dynamic(light: 0x4F4F56, dark: 0xA6A6AE)
    /// 4.5:1 or better on `background` and `surface` in both appearances.
    static let textMuted = dynamic(light: 0x6E6E75, dark: 0x85858D)

    /// White glyph on this red clears 4.5:1 in light mode and 3:1 (icon) in dark.
    static let record = dynamic(light: 0xD92D20, dark: 0xE5483D)

    static let widgetBackground = dynamic(light: 0xFAFAFA, dark: 0x1C1C1F)

    private static func dynamic(light: UInt32, dark: UInt32, alpha: CGFloat = 1) -> Color {
        Color(uiColor: UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(
                red: CGFloat((hex >> 16) & 0xFF) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: alpha
            )
        })
    }
}

/// Pointy-top hexagon with softened corners. `cornerFraction` is relative to the
/// circumradius so the shape reads the same at 16pt on the Lock Screen and 88pt in the app.
struct Hexagon: Shape {
    var cornerFraction: CGFloat = 0.16

    func path(in rect: CGRect) -> Path {
        let radius = min(rect.height / 2, rect.width / CGFloat(3).squareRoot())
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let vertices: [CGPoint] = (0..<6).map { index in
            let angle = (Double(index) * 60 - 90) * Double.pi / 180
            return CGPoint(
                x: center.x + radius * CGFloat(cos(angle)),
                y: center.y + radius * CGFloat(sin(angle))
            )
        }

        var path = Path()
        let cornerRadius = radius * cornerFraction
        guard cornerRadius > 0 else {
            path.addLines(vertices)
            path.closeSubpath()
            return path
        }

        let last = vertices[5]
        let first = vertices[0]
        path.move(to: CGPoint(x: (last.x + first.x) / 2, y: (last.y + first.y) / 2))
        for index in 0..<6 {
            path.addArc(
                tangent1End: vertices[index],
                tangent2End: vertices[(index + 1) % 6],
                radius: cornerRadius
            )
        }
        path.closeSubpath()
        return path
    }
}

/// The record affordance: a red hexagon carrying a mic.
///
/// `.filled` is the full-color mark. `.outline` is for monochrome renderings
/// (Lock Screen vibrant, tinted and clear Home Screen) where a filled shape with a
/// glyph on top collapses into a single blob of tint.
struct HexRecordMark: View {
    enum Style {
        case filled
        case outline
    }

    var size: CGFloat
    var style: Style = .filled

    var body: some View {
        ZStack {
            switch style {
            case .filled:
                Hexagon().fill(HexPalette.record)
                Image(systemName: "mic.fill")
                    .font(.system(size: size * 0.38, weight: .semibold))
                    .foregroundStyle(Color.white)
            case .outline:
                Hexagon().stroke(lineWidth: max(1.25, size * 0.07))
                Image(systemName: "mic.fill")
                    .font(.system(size: size * 0.40, weight: .semibold))
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
