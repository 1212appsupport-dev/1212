import AppKit

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let logoURL = root.appendingPathComponent("assets/brand/app_icon_1212.png")
let iconDir = root.appendingPathComponent("ios/Runner/Assets.xcassets/AppIcon.appiconset")

guard let logo = NSImage(contentsOf: logoURL) else {
  fatalError("Cannot read logo at \(logoURL.path)")
}

let outputs: [(String, CGFloat)] = [
  ("Icon-App-20x20@1x.png", 20),
  ("Icon-App-20x20@2x.png", 40),
  ("Icon-App-20x20@3x.png", 60),
  ("Icon-App-29x29@1x.png", 29),
  ("Icon-App-29x29@2x.png", 58),
  ("Icon-App-29x29@3x.png", 87),
  ("Icon-App-40x40@1x.png", 40),
  ("Icon-App-40x40@2x.png", 80),
  ("Icon-App-40x40@3x.png", 120),
  ("Icon-App-60x60@2x.png", 120),
  ("Icon-App-60x60@3x.png", 180),
  ("Icon-App-76x76@1x.png", 76),
  ("Icon-App-76x76@2x.png", 152),
  ("Icon-App-83.5x83.5@2x.png", 167),
  ("Icon-App-1024x1024@1x.png", 1024),
]

func drawIcon(size: Int) -> Data {
  let context = CGContext(
    data: nil,
    width: size,
    height: size,
    bitsPerComponent: 8,
    bytesPerRow: 0,
    space: CGColorSpaceCreateDeviceRGB(),
    bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
  )!
  context.interpolationQuality = .high
  let image = logo.cgImage(forProposedRect: nil, context: nil, hints: nil)!
  context.draw(image, in: CGRect(x: 0, y: 0, width: size, height: size))
  return NSBitmapImageRep(cgImage: context.makeImage()!).representation(using: .png, properties: [:])!
}

for (filename, size) in outputs {
  let png = drawIcon(size: Int(size))
  try png.write(to: iconDir.appendingPathComponent(filename))
}

let androidDir = root.appendingPathComponent("android/app/src/main/res")
for (density, size) in [("mdpi", 48), ("hdpi", 72), ("xhdpi", 96), ("xxhdpi", 144), ("xxxhdpi", 192)] {
  try drawIcon(size: size).write(to: androidDir.appendingPathComponent("mipmap-\(density)/ic_launcher.png"))
}

let macDir = root.appendingPathComponent("macos/Runner/Assets.xcassets/AppIcon.appiconset")
for size in [16, 32, 64, 128, 256, 512, 1024] {
  try drawIcon(size: size).write(to: macDir.appendingPathComponent("app_icon_\(size).png"))
}

print("Generated iOS, Android, and macOS icons from \(logoURL.path)")
