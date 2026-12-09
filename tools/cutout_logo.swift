import AppKit
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let inputPath = "assets/images/logo_1212.jpeg"
let outputPath = "assets/images/logo_1212_cutout.png"

guard let image = NSImage(contentsOfFile: inputPath),
      let tiff = image.tiffRepresentation,
      let bitmap = NSBitmapImageRep(data: tiff),
      let cgImage = bitmap.cgImage else {
    fatalError("Unable to load logo image")
}

let width = cgImage.width
let height = cgImage.height
let bytesPerPixel = 4
let bytesPerRow = width * bytesPerPixel
var pixels = [UInt8](repeating: 0, count: height * bytesPerRow)

guard let context = CGContext(
    data: &pixels,
    width: width,
    height: height,
    bitsPerComponent: 8,
    bytesPerRow: bytesPerRow,
    space: CGColorSpaceCreateDeviceRGB(),
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
) else {
    fatalError("Unable to create bitmap context")
}

context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))

var minX = width
var minY = height
var maxX = 0
var maxY = 0

func alphaForBackground(r: Int, g: Int, b: Int) -> UInt8 {
    let brightness = (r + g + b) / 3
    let spread = max(r, max(g, b)) - min(r, min(g, b))
    if brightness > 238 && spread < 18 { return 0 }
    if brightness > 224 && spread < 14 { return 35 }
    return 255
}

for y in 0..<height {
    for x in 0..<width {
        let offset = y * bytesPerRow + x * bytesPerPixel
        let r = Int(pixels[offset])
        let g = Int(pixels[offset + 1])
        let b = Int(pixels[offset + 2])
        let alpha = alphaForBackground(r: r, g: g, b: b)
        pixels[offset + 3] = alpha
        if alpha > 80 {
            minX = min(minX, x)
            minY = min(minY, y)
            maxX = max(maxX, x)
            maxY = max(maxY, y)
        }
    }
}

let padding = 18
minX = max(0, minX - padding)
minY = max(0, minY - padding)
maxX = min(width - 1, maxX + padding)
maxY = min(height - 1, maxY + padding)

let cropWidth = maxX - minX + 1
let cropHeight = maxY - minY + 1
var cropped = [UInt8](repeating: 0, count: cropHeight * cropWidth * bytesPerPixel)

for y in 0..<cropHeight {
    let source = (minY + y) * bytesPerRow + minX * bytesPerPixel
    let dest = y * cropWidth * bytesPerPixel
    cropped[dest..<(dest + cropWidth * bytesPerPixel)] = pixels[source..<(source + cropWidth * bytesPerPixel)]
}

guard let outputContext = CGContext(
    data: &cropped,
    width: cropWidth,
    height: cropHeight,
    bitsPerComponent: 8,
    bytesPerRow: cropWidth * bytesPerPixel,
    space: CGColorSpaceCreateDeviceRGB(),
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
), let outputImage = outputContext.makeImage(),
   let destination = CGImageDestinationCreateWithURL(URL(fileURLWithPath: outputPath) as CFURL, UTType.png.identifier as CFString, 1, nil) else {
    fatalError("Unable to create output PNG")
}

CGImageDestinationAddImage(destination, outputImage, nil)
guard CGImageDestinationFinalize(destination) else {
    fatalError("Unable to write output PNG")
}

print("Wrote \(outputPath) \(cropWidth)x\(cropHeight)")
