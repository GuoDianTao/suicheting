import CoreImage
import CoreImage.CIFilterBuiltins
import SwiftUI

extension Color {
    init(rgb: UInt32) {
        self.init(
            .sRGB, red: Double((rgb >> 16) & 255) / 255, green: Double((rgb >> 8) & 255) / 255,
            blue: Double(rgb & 255) / 255, opacity: 1)
    }
}
let ink = Color(rgb: 0x142e34)
let muted = Color(rgb: 0x52686b)
let teal = Color(rgb: 0x006960)
let paper = Color(rgb: 0xf6f7f4)
let line = Color(rgb: 0xdfe6e2)
let songLink = "https://music.apple.com/cn/album/%E6%88%91%E8%BF%98%E6%83%B3%E5%A5%B9/1071752047?i=1071752122"
let kuLink = "https://www.kugou.com/mixsong/j3bxc86.html"

func qrImage(_ string: String) -> NSImage? {
    let filter = CIFilter.qrCodeGenerator()
    filter.message = Data(string.utf8)
    filter.correctionLevel = "M"
    guard let output = filter.outputImage else { return nil }
    let scaled = output.transformed(by: .init(scaleX: 8, y: 8))
    let context = CIContext(options: [.useSoftwareRenderer: true])
    guard let image = context.createCGImage(scaled, from: scaled.extent) else { return nil }
    return NSImage(cgImage: image, size: scaled.extent.size)
}

struct Coast: View {
    var body: some View {
        Canvas { c, size in
            c.scaleBy(x: size.width / 760, y: size.height / 200)
            func p(_ x: Double, _ y: Double) -> CGPoint { .init(x: x, y: y) }
            func fill(_ path: Path, _ color: UInt32) { c.fill(path, with: .color(Color(rgb: color))) }
            func poly(_ pts: [(Double, Double)], _ color: UInt32) {
                var path = Path()
                for (i, a) in pts.enumerated() {
                    if i == 0 { path.move(to: p(a.0, a.1)) } else { path.addLine(to: p(a.0, a.1)) }
                }
                path.closeSubpath()
                fill(path, color)
            }
            func stroke(_ a: CGPoint, _ b: CGPoint, _ width: Double, _ color: UInt32) {
                var path = Path()
                path.move(to: a)
                path.addLine(to: b)
                c.stroke(path, with: .color(Color(rgb: color)), lineWidth: width)
            }
            func rect(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> Path {
                Path(CGRect(x: x, y: y, width: w, height: h))
            }
            c.fill(
                rect(0, 0, 760, 200),
                with: .linearGradient(
                    Gradient(colors: [Color(rgb: 0x457689), Color(rgb: 0xf0ab84), Color(rgb: 0xffcc8b)]),
                    startPoint: p(0, -6), endPoint: p(0, 115)))
            fill(Path(ellipseIn: CGRect(x: 548, y: 37, width: 74, height: 74)), 0xffe1a2)
            for (x, y, w) in [
                (413.0, 66.0, 59.0), (501, 77, 80), (525, 81, 67), (608, 58, 74), (602, 61, 31), (665, 37, 56),
            ] {
                poly([(x, y), (x + w * 0.64, y - 1.3), (x + w, y), (x + w * 0.82, y + 1.1)], 0xf8c49b)
            }
            poly(
                [
                    (315, 112), (353, 62), (412, 70), (462, 89), (500, 83), (519, 92), (532, 89), (564, 103),
                    (600, 99), (632, 88), (653, 91), (696, 77), (760, 71), (760, 124), (300, 125),
                ], 0xab8581)
            poly(
                [
                    (548, 113), (601, 110), (632, 103), (659, 103), (683, 93), (715, 91), (735, 81), (760, 86),
                    (760, 120),
                ], 0x786e77)
            c.fill(
                rect(0, 114, 760, 86),
                with: .linearGradient(
                    Gradient(colors: [Color(rgb: 0xecac89), Color(rgb: 0x6b8d91), Color(rgb: 0x385e6a)]),
                    startPoint: p(0, 114), endPoint: p(0, 184)))
            for n in 0..<50 {
                let i = Double(n)
                let x = 480 + (i * 73).truncatingRemainder(dividingBy: 270)
                let y = 115 + (i * 31).truncatingRemainder(dividingBy: 59)
                stroke(p(x, y), p(x + 3 + (i * 11).truncatingRemainder(dividingBy: 36), y), 0.7, 0xedb797)
            }
            for n in 0..<19 {
                let i = Double(n)
                let x = 565 + 9 * sin(i * 6.9) - 0.45 * i
                stroke(p(x, 115 + i * 2.1), p(x + 39 - 0.7 * i, 115 + i * 2.1), 1.1, 0xffdb99)
            }
            poly(
                [
                    (270, 20), (353, 47), (407, 75), (445, 77), (490, 103), (544, 114), (481, 118), (480, 131),
                    (300, 145),
                ], 0x486471)
            poly(
                [
                    (214, 0), (306, 23), (364, 39), (401, 81), (433, 113), (467, 123), (506, 128), (489, 148),
                    (368, 200), (237, 200),
                ], 0x255268)
            poly(
                [
                    (300, 38), (372, 87), (416, 128), (463, 130), (488, 136), (529, 138), (560, 148), (540, 168),
                    (444, 200), (290, 200),
                ], 0x183f4a)
            poly([(760, 136), (730, 141), (701, 158), (665, 161), (616, 184), (600, 200), (760, 200)], 0x1d454b)
            var shoulder = Path()
            shoulder.move(to: p(391, 200))
            shoulder.addCurve(to: p(501, 137), control1: p(385, 161), control2: p(608, 145))
            shoulder.addCurve(to: p(475, 130), control1: p(439, 136), control2: p(458, 130))
            shoulder.addCurve(to: p(534, 138), control1: p(435, 135), control2: p(505, 134))
            shoulder.addCurve(to: p(683, 200), control1: p(621, 151), control2: p(467, 170))
            shoulder.closeSubpath()
            fill(shoulder, 0xd98a5a)
            var road = Path()
            road.move(to: p(405, 200))
            road.addCurve(to: p(504, 137), control1: p(407, 161), control2: p(609, 146))
            road.addCurve(to: p(475, 130), control1: p(442, 136), control2: p(456, 130))
            road.addCurve(to: p(531, 138), control1: p(440, 135), control2: p(497, 134))
            road.addCurve(to: p(650, 200), control1: p(621, 151), control2: p(446, 173))
            road.closeSubpath()
            fill(road, 0x253745)
            var stripe = Path()
            stripe.move(to: p(519, 200))
            stripe.addCurve(to: p(541, 141), control1: p(452, 166), control2: p(603, 151))
            stripe.addCurve(to: p(532, 200), control1: p(606, 151), control2: p(446, 166))
            fill(stripe, 0xffcb80)
            for x in [420.0, 455.0, 478.0, 494.0, 505.0] {
                let y = 147 + pow((x - 520) / 20, 2)
                stroke(p(x, y), p(x, y - (520 - x) * 0.14), 2, 0x112d39)
                stroke(p(x, y - (520 - x) * 0.14), p(x, y - (520 - x) * 0.14 + 2), 2.5, 0xffcb7d)
            }
            for (x, y, h) in [(369.0, 186.0, 150.0), (426, 152, 77), (459, 145, 48), (480, 140, 28)] {
                stroke(p(x, y), p(x + 2, y - h), h * 0.035, 0x132f3b)
                stroke(p(x - h / 9, y - h * 0.91), p(x + h / 8, y - h * 0.91), h * 0.021, 0x132f3b)
            }
            for o in [-1.0, 1.0] {
                var wire = Path()
                wire.move(to: p(315, -2))
                wire.addQuadCurve(to: p(369 + o * 14, 49), control: p(340 + o * 14, 47))
                wire.addQuadCurve(to: p(426 + o * 7, 82), control: p(392 + o * 10, 79))
                wire.addQuadCurve(to: p(459 + o * 4, 101), control: p(440 + o * 5, 98))
                wire.addQuadCurve(to: p(480 + o * 2, 114.5), control: p(467 + o * 2, 108))
                c.stroke(wire, with: .color(Color(rgb: 0x132f3b)), lineWidth: 0.9)
            }
            for (x, y, w) in [(659.0, 42.0, 7.0), (676, 34, 4.5), (687, 44, 4)] {
                var bird = Path()
                bird.move(to: p(x - w, y - 3))
                bird.addQuadCurve(to: p(x, y), control: p(x - 3, y - 4))
                bird.addQuadCurve(to: p(x + w, y - 3), control: p(x + 3, y - 4))
                c.stroke(bird, with: .color(Color(rgb: 0x263e47)), lineWidth: 1.25)
            }
            c.fill(
                rect(0, 0, 760, 200),
                with: .linearGradient(
                    Gradient(colors: [
                        Color(rgb: 0x102e38), Color(rgb: 0x102e38), Color(rgb: 0x102e38).opacity(0.88),
                        Color(rgb: 0x102e38).opacity(0),
                    ]), startPoint: p(25, 115), endPoint: p(470, 129)))
        }
    }
}
