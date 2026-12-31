import CoreGraphics
// Produce the icon set inside the build directory, using only system frameworks.
import Foundation
import ImageIO

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent(".build")
let set = root.appendingPathComponent("AppIcon.iconset", isDirectory: true)
let fm = FileManager.default
try fm.createDirectory(at: set, withIntermediateDirectories: true)
defer { try? fm.removeItem(at: set) }

func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
let space = CGColorSpace(name: CGColorSpace.sRGB)!
func color(_ hex: Int, _ alpha: CGFloat = 1) -> CGColor {
    let c = [16, 8, 0].map { CGFloat((hex >> $0) & 0xff) / 255 }
    return CGColor(colorSpace: space, components: c + [alpha])!
}

func paint(_ dim: Int) -> CGImage {
    let context = CGContext(
        data: nil, width: dim, height: dim, bitsPerComponent: 8, bytesPerRow: 0, space: space,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let scale = CGFloat(dim) / 1024
    context.translateBy(x: 0, y: CGFloat(dim))
    context.scaleBy(x: scale, y: -scale)
    let tile = CGPath(
        roundedRect: CGRect(x: 100, y: 96, width: 824, height: 824), cornerWidth: 193, cornerHeight: 193,
        transform: nil)
    func gradient(_ path: CGPath, _ colors: [Int], _ start: CGPoint, _ end: CGPoint) {
        context.saveGState()
        context.addPath(path)
        context.clip()
        let g = CGGradient(colorsSpace: space, colors: colors.map { color($0) } as CFArray, locations: nil)!
        context.drawLinearGradient(
            g, start: start, end: end, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        context.restoreGState()
    }
    func fill(_ path: CGPath, _ hex: Int) {
        context.setFillColor(color(hex))
        context.addPath(path)
        context.fillPath()
    }
    func polygon(_ pts: [CGPoint]) -> CGPath {
        let a = CGMutablePath()
        a.addLines(between: pts)
        a.closeSubpath()
        return a
    }
    context.saveGState()
    context.setShadow(
        offset: CGSize(width: 0, height: -11 * scale), blur: 22 * scale, color: color(0x091720, 0.32))
    fill(tile, 0x103747)
    context.restoreGState()
    context.addPath(tile)
    context.clip()
    gradient(tile, [0x0b3343, 0x145764, 0x278881], p(495, 108), p(495, 563))
    let sun = CGPath(ellipseIn: CGRect(x: 289, y: 245, width: 446, height: 446), transform: nil)
    gradient(sun, [0xffdb8e, 0xff9859, 0xfe6d44], p(512, 255), p(512, 536))
    if dim >= 48 {
        // Thin bands in the sun echo a radio horizon.
        for (h, width) in [(474.0, 11.0), (514, 16)] {
            context.setFillColor(color(0x22777a))
            context.fill(CGRect(x: 280, y: h, width: 464, height: width))
        }
        for (x, y, w) in [(710.0, 259.0, 41.0), (795, 313, 26)] {
            let bird = CGMutablePath()
            bird.move(to: p(x - w, y - 7))
            bird.addQuadCurve(to: p(x, y + 12), control: p(x - 18, y - 8))
            bird.addQuadCurve(to: p(x + w, y - 17), control: p(x + 11, y - 11))
            context.addPath(bird)
            context.setStrokeColor(color(0xffebbf))
            context.setLineWidth(w * 0.22)
            context.setLineCap(.round)
            context.setLineJoin(.round)
            context.strokePath()
        }
    }
    let far = polygon([
        p(50, 403), p(141, 363), p(267, 445), p(309, 438), p(475, 554), p(605, 551), p(770, 419), p(849, 398),
        p(944, 332), p(966, 899), p(60, 916),
    ])
    gradient(far, [0x123e4b, 0x114353], p(521, 397), p(521, 553))
    let hills = polygon([
        p(86, 412), p(227, 509), p(339, 521), p(437, 562), p(624, 555), p(752, 516), p(820, 507), p(932, 443),
        p(955, 940), p(81, 948),
    ])
    gradient(hills, [0x0d2939, 0x0c3940], p(512, 520), p(512, 926))
    let path = CGMutablePath()
    path.move(to: p(215, 947))
    path.addCurve(to: p(525, 659), control1: p(216, 789), control2: p(377, 712))
    path.addCurve(to: p(433, 555), control1: p(704, 595), control2: p(614, 577))
    path.addCurve(to: p(661, 693), control1: p(739, 551), control2: p(843, 601))
    path.addCurve(to: p(792, 947), control1: p(521, 765), control2: p(467, 800))
    path.closeSubpath()
    gradient(path, [0xfff6da, 0xffebc7], p(512, 554), p(512, 931))
    let stripe = CGMutablePath()
    stripe.move(to: p(445, 945))
    stripe.addCurve(to: p(581, 684), control1: p(372, 812), control2: p(441, 753))
    stripe.addCurve(to: p(501, 945), control1: p(425, 775), control2: p(455, 831))
    stripe.closeSubpath()
    fill(stripe, 0x0e3541)
    if dim >= 48 {
        let stripe2 = CGMutablePath()
        stripe2.move(to: p(609, 672))
        stripe2.addCurve(to: p(644, 596), control1: p(661, 645), control2: p(693, 614))
        stripe2.addCurve(to: p(609, 672), control1: p(703, 615), control2: p(677, 643))
        stripe2.closeSubpath()
        fill(stripe2, 0x0e3541)
        context.addPath(tile)
        context.setStrokeColor(color(0xffffff, 0.19))
        context.setLineWidth(8)
        context.strokePath()
    }
    return context.makeImage()!
}

func write(_ image: CGImage, _ url: URL) {
    let dest = CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, image, nil)
    precondition(CGImageDestinationFinalize(dest))
}

for size in [16, 32, 128, 256, 512] {
    for dpi in 1...2 {
        let icon = paint(size * dpi)
        let file = "icon_\(size)x\(size)" + (dpi == 2 ? "@2x" : "") + ".png"
        write(icon, set.appendingPathComponent(file))
        if size == 256 && dpi == 1 { write(icon, root.appendingPathComponent("AppIcon.png")) }
    }
}
let process = Process()
process.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
process.arguments = ["-c", "icns", set.path, "-o", root.appendingPathComponent("AppIcon.icns").path]
try process.run()
process.waitUntilExit()
precondition(process.terminationStatus == 0)
