// アプリのアイコン（1024 × 1024 の3枚）を描く。リポジトリの直下で次のように実行する
// swift tools/app-icon/make_icon.swift Apps/Software/Assets.xcassets/AppIcon.appiconset
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let size: CGFloat = 1024
let space = CGColorSpace(name: CGColorSpace.sRGB)!

func color(_ hex: UInt32) -> CGColor {
    CGColor(colorSpace: space, components: [16, 8, 0].map { CGFloat((hex >> $0) & 0xff) / 255 } + [1])!
}

/// 明るい表示・ダーク表示・色付き（iOS がホーム画面の色合いに合わせて色を付けるため、灰色の濃淡で描く）
let icons: [(file: String, background: UInt32, line: UInt32, request: UInt32, response: UInt32)] = [
    ("AppIcon.png", 0x1B3A6B, 0x8FB2E8, 0xFFFFFF, 0x7FE0B0),
    ("AppIcon-Dark.png", 0x101826, 0x5F7FB0, 0xE8EEF8, 0x6CCB9C),
    ("AppIcon-Tinted.png", 0x000000, 0x7A7A7A, 0xFFFFFF, 0xC0C0C0),
]

/// シーケンス図の、2本の縦線の間を往復する矢印
for icon in icons {
    let context = CGContext(
        data: nil, width: Int(size), height: Int(size), bitsPerComponent: 8, bytesPerRow: 0, space: space,
        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
    )!
    context.setFillColor(color(icon.background))
    context.fill(CGRect(x: 0, y: 0, width: size, height: size))
    context.setLineCap(.round)
    context.setLineJoin(.round)

    let left: CGFloat = 256, right: CGFloat = 768
    context.setStrokeColor(color(icon.line))
    context.setLineWidth(44)
    for x in [left, right] {
        context.move(to: CGPoint(x: x, y: 230))
        context.addLine(to: CGPoint(x: x, y: 794))
    }
    context.strokePath()

    func arrow(from: CGFloat, to: CGFloat, y: CGFloat, _ hex: UInt32) {
        let direction: CGFloat = to > from ? 1 : -1
        let tip = to - 64 * direction
        context.setStrokeColor(color(hex))
        context.setLineWidth(60)
        context.move(to: CGPoint(x: from + 64 * direction, y: y))
        context.addLine(to: CGPoint(x: tip, y: y))
        context.move(to: CGPoint(x: tip - 96 * direction, y: y + 88))
        context.addLine(to: CGPoint(x: tip, y: y))
        context.addLine(to: CGPoint(x: tip - 96 * direction, y: y - 88))
        context.strokePath()
    }
    arrow(from: left, to: right, y: 640, icon.request)
    arrow(from: right, to: left, y: 384, icon.response)

    let url = URL(fileURLWithPath: CommandLine.arguments[1]).appendingPathComponent(icon.file)
    let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(destination, context.makeImage()!, nil)
    guard CGImageDestinationFinalize(destination) else { fatalError("書き出せませんでした: \(url.path)") }
}
