// Draw the app icon: a location pin sending a signal to both sides.
import AppKit
let n = 1024, c = CGFloat(512), space = CGColorSpace(name: CGColorSpace.sRGB)!
let g = CGContext(data: nil, width: n, height: n, bitsPerComponent: 8, bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
func color(_ hex: Int, _ a: CGFloat = 1) -> CGColor {
    CGColor(colorSpace: space, components: [CGFloat(hex >> 16 & 255) / 255, CGFloat(hex >> 8 & 255) / 255, CGFloat(hex & 255) / 255, a])!
}
let sky = CGGradient(colorsSpace: space, colors: [color(0x123B5D), color(0x0E8C8C)] as CFArray, locations: [0, 1])!
g.drawLinearGradient(sky, start: CGPoint(x: 0, y: 1024), end: CGPoint(x: 1024, y: 0), options: [])
let head = CGPoint(x: c, y: 590), r = CGFloat(190), tip = CGPoint(x: c, y: 215)
g.setLineCap(.round); g.setLineWidth(46)
for (radius, alpha) in [(CGFloat(290), CGFloat(0.95)), (385, 0.5)] {
    g.setStrokeColor(color(0xBFF3E4, alpha))
    for middle in [CGFloat(0), .pi] {
        g.addArc(center: head, radius: radius, startAngle: middle - 0.62, endAngle: middle + 0.62, clockwise: false); g.strokePath()
    }
}
// Straight sides meet the round head at its tangent points.
let a = acos(r / (head.y - tip.y)), pin = CGMutablePath()
pin.move(to: tip)
pin.addArc(center: head, radius: r, startAngle: -.pi / 2 + a, endAngle: -.pi / 2 - a, clockwise: false)
pin.closeSubpath()
g.setShadow(offset: CGSize(width: 0, height: -14), blur: 36, color: color(0x06202F, 0.45))
g.beginTransparencyLayer(auxiliaryInfo: nil) // One shadow for fill and outline together.
g.setFillColor(color(0xFFC24B)); g.setStrokeColor(color(0xFFC24B)); g.setLineJoin(.round); g.setLineWidth(26)
g.addPath(pin); g.drawPath(using: .fillStroke)
g.endTransparencyLayer()
g.setShadow(offset: .zero, blur: 0, color: nil)
g.setFillColor(color(0x123B5D)); g.fillEllipse(in: CGRect(x: c - 84, y: head.y - 84, width: 168, height: 168))
try! NSBitmapImageRep(cgImage: g.makeImage()!).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
