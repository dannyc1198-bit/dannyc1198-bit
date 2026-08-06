import Foundation
import CoreGraphics

/// The virtual LCD: a 160x144 indexed-color framebuffer, the same logical
/// resolution as classic handhelds. Games draw into this each frame and the
/// console renders it to a CGImage.
final class Screen {
    static let width = 160
    static let height = 144

    /// Pixel data in 0xAARRGGBB.
    private(set) var pixels: [UInt32]

    init() {
        pixels = [UInt32](repeating: 0xFF000000, count: Screen.width * Screen.height)
    }

    func clear(_ color: UInt32) {
        let c = color | 0xFF000000
        for i in 0..<pixels.count { pixels[i] = c }
    }

    @inline(__always)
    func setPixel(_ x: Int, _ y: Int, _ color: UInt32) {
        guard x >= 0, x < Screen.width, y >= 0, y < Screen.height else { return }
        pixels[y * Screen.width + x] = color | 0xFF000000
    }

    func fillRect(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ color: UInt32) {
        let x0 = max(0, x), y0 = max(0, y)
        let x1 = min(Screen.width, x + w), y1 = min(Screen.height, y + h)
        guard x0 < x1, y0 < y1 else { return }
        let c = color | 0xFF000000
        for yy in y0..<y1 {
            let row = yy * Screen.width
            for xx in x0..<x1 { pixels[row + xx] = c }
        }
    }

    func drawRectOutline(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ color: UInt32) {
        fillRect(x, y, w, 1, color)
        fillRect(x, y + h - 1, w, 1, color)
        fillRect(x, y, 1, h, color)
        fillRect(x + w - 1, y, 1, h, color)
    }

    /// Draws a sprite. Pixels with nil color are transparent.
    func drawSprite(_ sprite: Sprite, _ x: Int, _ y: Int, flipX: Bool = false) {
        for sy in 0..<sprite.height {
            for sx in 0..<sprite.width {
                let srcX = flipX ? (sprite.width - 1 - sx) : sx
                if let color = sprite.pixel(srcX, sy) {
                    setPixel(x + sx, y + sy, color)
                }
            }
        }
    }

    /// Draws text using the built-in 4x6 pixel font (uppercased).
    func drawText(_ text: String, _ x: Int, _ y: Int, _ color: UInt32) {
        var cx = x
        for ch in text.uppercased() {
            if let glyph = PixelFont.glyphs[ch] {
                for (row, line) in glyph.enumerated() {
                    for (col, bit) in line.enumerated() where bit == "X" {
                        setPixel(cx + col, y + row, color)
                    }
                }
            }
            cx += 4
        }
    }

    /// Renders the framebuffer into a CGImage (nearest-neighbor scaling is
    /// applied by the view layer). The pixel buffer is copied into the data
    /// provider, so the image stays valid after this returns.
    func makeImage() -> CGImage? {
        let bytesPerRow = Screen.width * 4
        let data = pixels.withUnsafeBufferPointer { Data(buffer: $0) }
        guard let provider = CGDataProvider(data: data as CFData) else { return nil }
        return CGImage(
            width: Screen.width,
            height: Screen.height,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: bytesPerRow,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGBitmapInfo(
                rawValue: CGImageAlphaInfo.premultipliedFirst.rawValue
                    | CGBitmapInfo.byteOrder32Little.rawValue
            ),
            provider: provider,
            decode: nil,
            shouldInterpolate: false,
            intent: .defaultIntent
        )
    }
}

/// A small pixel-art sprite defined from ASCII rows plus a character palette.
struct Sprite {
    let width: Int
    let height: Int
    private let data: [UInt32?]

    init(_ rows: [String], palette: [Character: UInt32]) {
        height = rows.count
        width = rows.map { $0.count }.max() ?? 0
        var d = [UInt32?](repeating: nil, count: width * height)
        for (y, row) in rows.enumerated() {
            for (x, ch) in row.enumerated() {
                if ch == "." || ch == " " { continue }
                if let c = palette[ch] {
                    d[y * width + x] = c | 0xFF000000
                }
            }
        }
        data = d
    }

    @inline(__always)
    func pixel(_ x: Int, _ y: Int) -> UInt32? {
        guard x >= 0, x < width, y >= 0, y < height else { return nil }
        return data[y * width + x]
    }
}
