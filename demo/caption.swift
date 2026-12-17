// Renders a transparent 1920x1080 PNG overlay: an optional platform tag and a caption bar at the bottom,
// or (with --card) a centered title card on an opaque background.
// Usage: caption <out.png> <tag> <text>            (caption bar; tag may be "")
//        caption <out.png> --card <title> <subtitle>
import AppKit

let args = CommandLine.arguments
guard args.count >= 4 else { FileHandle.standardError.write("usage: caption <out.png> <tag|--card> <text> [subtitle]\n".data(using: .utf8)!); exit(2) }
let (out, W, H) = (args[1], 1920, 1080)
let card = args[2] == "--card"

let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: W, pixelsHigh: H, bitsPerSample: 8, samplesPerPixel: 4,
                           hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
let size = CGSize(width: W, height: H)

func attributed(_ s: String, _ font: NSFont, _ color: NSColor) -> NSAttributedString {
    let p = NSMutableParagraphStyle(); p.alignment = .center; p.lineBreakMode = .byWordWrapping
    return NSAttributedString(string: s, attributes: [.font: font, .foregroundColor: color, .paragraphStyle: p])
}
func draw(_ s: NSAttributedString, centerY: CGFloat, width: CGFloat) -> CGRect {
    let bounds = s.boundingRect(with: CGSize(width: width, height: 1000), options: [.usesLineFragmentOrigin, .usesFontLeading])
    let r = CGRect(x: (size.width - width) / 2, y: centerY - bounds.height / 2, width: width, height: ceil(bounds.height))
    s.draw(with: r, options: [.usesLineFragmentOrigin, .usesFontLeading])
    return r
}

if card {
    let gradient = NSGradient(starting: NSColor(calibratedRed: 0.05, green: 0.07, blue: 0.12, alpha: 1),
                              ending: NSColor(calibratedRed: 0.13, green: 0.10, blue: 0.24, alpha: 1))!
    gradient.draw(in: CGRect(origin: .zero, size: size), angle: 60)
    _ = draw(attributed(args[3], .systemFont(ofSize: 96, weight: .bold), .white), centerY: 600, width: 1600)
    if args.count > 4 {
        _ = draw(attributed(args[4], .systemFont(ofSize: 44, weight: .regular), NSColor(white: 1, alpha: 0.75)), centerY: 450, width: 1500)
    }
} else {
    let text = attributed(args[3], .systemFont(ofSize: 40, weight: .medium), .white)
    let bounds = text.boundingRect(with: CGSize(width: 1500, height: 1000), options: [.usesLineFragmentOrigin, .usesFontLeading])
    let pill = CGRect(x: (size.width - bounds.width) / 2 - 36, y: 44, width: bounds.width + 72, height: bounds.height + 36)
    NSColor(white: 0, alpha: 0.72).setFill()
    NSBezierPath(roundedRect: pill, xRadius: 22, yRadius: 22).fill()
    _ = draw(text, centerY: pill.midY, width: bounds.width + 2)
    if !args[2].isEmpty {
        let tag = attributed(args[2], .systemFont(ofSize: 30, weight: .semibold), .white)
        let tb = tag.size()
        let tr = CGRect(x: 48, y: size.height - 48 - tb.height - 20, width: tb.width + 44, height: tb.height + 20)
        NSColor(calibratedRed: 0.36, green: 0.33, blue: 0.95, alpha: 0.9).setFill()
        NSBezierPath(roundedRect: tr, xRadius: tr.height / 2, yRadius: tr.height / 2).fill()
        tag.draw(at: CGPoint(x: tr.minX + 22, y: tr.minY + 10))
    }
}
NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
