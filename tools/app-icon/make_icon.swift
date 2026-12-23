// アプリのアイコン（1024 × 1024 の3枚）を描く。リポジトリの直下で次のように実行する
// swift tools/app-icon/make_icon.swift Apps/Software/Assets.xcassets/AppIcon.appiconset
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let size: CGFloat = 1024
let space = CGColorSpace(name: CGColorSpace.sRGB)!

func color(_ hex: UInt32, alpha: CGFloat = 1) -> CGColor {
    CGColor(colorSpace: space, components: [16, 8, 0].map { CGFloat((hex >> $0) & 0xff) / 255 } + [alpha])!
}

/// 明るい表示・ダーク表示・色付き（iOS がホーム画面の色合いに合わせて色を付けるため、灰色の濃淡で描く）
let icons: [(file: String, top: UInt32, bottom: UInt32, diagram: UInt32, active: UInt32)] = [
    ("AppIcon.png", 0x2F6BE0, 0x173A8C, 0xFFFFFF, 0x6FF0B8),
    ("AppIcon-Dark.png", 0x1C2740, 0x0B111E, 0xEAF0FB, 0x5FDCA6),
    ("AppIcon-Tinted.png", 0x000000, 0x000000, 0xFFFFFF, 0xB8B8B8),
]

/// 3つの点を線で結んだ図で、再生ボタンの三角形を表す。右端の点は、処理が進んでいる場所として色を変える
let points = [CGPoint(x: 330, y: 756), CGPoint(x: 330, y: 268), CGPoint(x: 746, y: 512)]

for icon in icons {
    let context = CGContext(
        data: nil, width: Int(size), height: Int(size), bitsPerComponent: 8, bytesPerRow: 0, space: space,
        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
    )!
    let gradient = CGGradient(colorsSpace: space, colors: [color(icon.top), color(icon.bottom)] as CFArray, locations: [0, 1])!
    context.drawLinearGradient(gradient, start: CGPoint(x: 0, y: size), end: .zero, options: [])

    context.setFillColor(color(icon.diagram, alpha: 0.18))
    context.setStrokeColor(color(icon.diagram))
    context.setLineWidth(56)
    context.addLines(between: points)
    context.closePath()
    context.drawPath(using: .fillStroke)

    for (index, point) in points.enumerated() {
        context.setFillColor(color(index == points.count - 1 ? icon.active : icon.diagram))
        context.fillEllipse(in: CGRect(origin: point, size: .zero).insetBy(dx: -100, dy: -100))
    }

    let url = URL(fileURLWithPath: CommandLine.arguments[1]).appendingPathComponent(icon.file)
    let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(destination, context.makeImage()!, nil)
    guard CGImageDestinationFinalize(destination) else { fatalError("書き出せませんでした: \(url.path)") }
}
