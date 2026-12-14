import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

// MARK: - Pixels & colours

typealias Pixel = UInt32

@inline(__always) func rgb(_ hex: UInt32, alpha: UInt8 = 255) -> Pixel {
    (UInt32(alpha) << 24) | (hex & 0x00FF_FFFF)
}

@inline(__always) func alphaOf(_ c: Pixel) -> UInt32 { (c >> 24) & 0xFF }
@inline(__always) func redOf(_ c: Pixel) -> UInt32 { (c >> 16) & 0xFF }
@inline(__always) func greenOf(_ c: Pixel) -> UInt32 { (c >> 8) & 0xFF }
@inline(__always) func blueOf(_ c: Pixel) -> UInt32 { c & 0xFF }

@inline(__always) func mixColor(_ a: Pixel, _ b: Pixel, _ t: Double) -> Pixel {
    let tt = max(0, min(1, t))
    let r = UInt32(Double(redOf(a)) * (1 - tt) + Double(redOf(b)) * tt)
    let g = UInt32(Double(greenOf(a)) * (1 - tt) + Double(greenOf(b)) * tt)
    let bl = UInt32(Double(blueOf(a)) * (1 - tt) + Double(blueOf(b)) * tt)
    return 0xFF00_0000 | (r << 16) | (g << 8) | bl
}

@inline(__always) func withAlpha(_ c: Pixel, _ a: UInt8) -> Pixel {
    (c & 0x00FF_FFFF) | (UInt32(a) << 24)
}

@inline(__always) func hash2(_ a: Int, _ b: Int) -> UInt32 {
    var n = UInt32(truncatingIfNeeded: a &* 374_761_393 &+ b &* 668_265_263)
    n = (n ^ (n >> 13)) &* 1_274_126_177
    n ^= n >> 16
    return n
}

/// Tiny deterministic RNG so the game plays identically every run.
struct RNG {
    private var state: UInt64
    init(seed: UInt64 = 0xC0FFEE_1234) { state = seed }
    mutating func next() -> UInt32 {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return UInt32(truncatingIfNeeded: state >> 32)
    }
    mutating func double() -> Double { Double(next()) / Double(UInt32.max) }
    mutating func range(_ a: Double, _ b: Double) -> Double { a + (b - a) * double() }
    mutating func int(_ a: Int, _ b: Int) -> Int {
        guard b > a else { return a }
        return a + Int(next() % UInt32(b - a + 1))
    }
    mutating func chance(_ p: Double) -> Bool { double() < p }
}

// MARK: - Framebuffer

final class PixelBuffer {
    let width = 480
    let height = 270
    let pixels: UnsafeMutablePointer<Pixel>

    init() {
        pixels = UnsafeMutablePointer<Pixel>.allocate(capacity: width * height)
        pixels.initialize(repeating: 0xFF00_0000, count: width * height)
    }

    deinit {
        pixels.deallocate()
    }

    func clear(_ c: Pixel) {
        pixels.update(repeating: c, count: width * height)
    }

    @inline(__always) func inBounds(_ x: Int, _ y: Int) -> Bool {
        x >= 0 && y >= 0 && x < width && y < height
    }

    @inline(__always) func setPixel(_ x: Int, _ y: Int, _ c: Pixel) {
        guard x >= 0, y >= 0, x < width, y < height else { return }
        pixels[y * width + x] = c
    }

    @inline(__always) func pxSet(_ x: Int, _ y: Int, _ c: Pixel) { setPixel(x, y, c) }
    @inline(__always) func px(_ x: Int, _ y: Int, _ c: Pixel) { setPixel(x, y, c) }

    @inline(__always) func blendPixel(_ x: Int, _ y: Int, _ c: Pixel, _ alpha: UInt8) {
        guard x >= 0, y >= 0, x < width, y < height, alpha > 0 else { return }
        let a = UInt32(alpha)
        let ia = 255 - a
        let i = y * width + x
        let d = pixels[i]
        let r = (redOf(c) * a + redOf(d) * ia) / 255
        let g = (greenOf(c) * a + greenOf(d) * ia) / 255
        let b = (blueOf(c) * a + blueOf(d) * ia) / 255
        pixels[i] = 0xFF00_0000 | (r << 16) | (g << 8) | b
    }

    func rect(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ c: Pixel) {
        guard w > 0, h > 0 else { return }
        let x0 = max(0, x), y0 = max(0, y)
        let x1 = min(width, x + w), y1 = min(height, y + h)
        if x0 >= x1 || y0 >= y1 { return }
        let rowCount = x1 - x0
        for yy in y0..<y1 {
            let base = yy * width
            for xx in x0..<x1 { pixels[base + xx] = c }
        }
        _ = rowCount
    }

    func blendRect(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ c: Pixel, _ alpha: UInt8) {
        guard alpha > 0, w > 0, h > 0 else { return }
        let x0 = max(0, x), y0 = max(0, y)
        let x1 = min(width, x + w), y1 = min(height, y + h)
        if x0 >= x1 || y0 >= y1 { return }
        for yy in y0..<y1 {
            for xx in x0..<x1 { blendPixel(xx, yy, c, alpha) }
        }
    }

    func gradientRect(_ x: Int, _ y: Int, _ w: Int, _ h: Int, top: Pixel, bottom: Pixel) {
        guard h > 0 else { return }
        for row in 0..<h {
            let t = h == 1 ? 0.0 : Double(row) / Double(h - 1)
            rect(x, y + row, w, 1, mixColor(top, bottom, t))
        }
    }

    func hLine(_ x: Int, _ y: Int, _ w: Int, _ c: Pixel) { rect(x, y, w, 1, c) }
    func vLine(_ x: Int, _ y: Int, _ h: Int, _ c: Pixel) { rect(x, y, 1, h, c) }
    func blendHLine(_ x: Int, _ y: Int, _ w: Int, _ c: Pixel, _ a: UInt8) { blendRect(x, y, w, 1, c, a) }

    func line(_ x0: Int, _ y0: Int, _ x1: Int, _ y1: Int, _ c: Pixel) {
        var x = x0, y = y0
        let dx = abs(x1 - x0), sx = x0 < x1 ? 1 : -1
        let dy = -abs(y1 - y0), sy = y0 < y1 ? 1 : -1
        var err = dx + dy
        while true {
            setPixel(x, y, c)
            if x == x1 && y == y1 { break }
            let e2 = 2 * err
            if e2 >= dy { err += dy; x += sx }
            if e2 <= dx { err += dx; y += sy }
        }
    }

    func circle(_ cx: Int, _ cy: Int, _ r: Int, _ c: Pixel) {
        guard r > 0 else { setPixel(cx, cy, c); return }
        let rr = r * r + r
        for dy in -r...r {
            let span = Int(sqrt(Double(max(0, rr - dy * dy))))
            rect(cx - span, cy + dy, span * 2 + 1, 1, c)
        }
    }

    func blendCircle(_ cx: Int, _ cy: Int, _ r: Int, _ c: Pixel, _ alpha: UInt8) {
        guard r > 0, alpha > 0 else { return }
        let rr = r * r + r
        for dy in -r...r {
            let span = Int(sqrt(Double(max(0, rr - dy * dy))))
            blendRect(cx - span, cy + dy, span * 2 + 1, 1, c, alpha)
        }
    }

    func ring(_ cx: Int, _ cy: Int, _ r: Int, _ c: Pixel) {
        guard r > 0 else { return }
        var x = r, y = 0, err = 1 - r
        while x >= y {
            setPixel(cx + x, cy + y, c); setPixel(cx + y, cy + x, c)
            setPixel(cx - y, cy + x, c); setPixel(cx - x, cy + y, c)
            setPixel(cx - x, cy - y, c); setPixel(cx - y, cy - x, c)
            setPixel(cx + y, cy - x, c); setPixel(cx + x, cy - y, c)
            y += 1
            if err < 0 { err += 2 * y + 1 } else { x -= 1; err += 2 * (y - x) + 1 }
        }
    }

    func blendRing(_ cx: Int, _ cy: Int, _ r: Int, _ c: Pixel, _ alpha: UInt8) {
        guard r > 0 else { return }
        var x = r, y = 0, err = 1 - r
        while x >= y {
            blendPixel(cx + x, cy + y, c, alpha); blendPixel(cx + y, cy + x, c, alpha)
            blendPixel(cx - y, cy + x, c, alpha); blendPixel(cx - x, cy + y, c, alpha)
            blendPixel(cx - x, cy - y, c, alpha); blendPixel(cx - y, cy - x, c, alpha)
            blendPixel(cx + y, cy - x, c, alpha); blendPixel(cx + x, cy - y, c, alpha)
            y += 1
            if err < 0 { err += 2 * y + 1 } else { x -= 1; err += 2 * (y - x) + 1 }
        }
    }

    func thumbnail(_ x: Int, _ y: Int, _ w: Int, _ h: Int, _ c: Pixel, _ alpha: UInt8 = 255) {
        // Scattered checker pixels, useful for fog and light shafts.
        guard w > 0, h > 0 else { return }
        let x0 = max(0, x), y0 = max(0, y)
        let x1 = min(width, x + w), y1 = min(height, y + h)
        if x0 >= x1 || y0 >= y1 { return }
        for yy in y0..<y1 {
            for xx in x0..<x1 where ((xx + yy) & 1) == 0 {
                if alpha >= 255 { pixels[yy * width + xx] = c } else { blendPixel(xx, yy, c, alpha) }
            }
        }
    }

    func makeImage() -> CGImage? {
        let data = Data(bytes: pixels, count: width * height * 4)
        guard let provider = CGDataProvider(data: data as CFData) else { return nil }
        let info = CGBitmapInfo.byteOrder32Little.union(CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedFirst.rawValue))
        return CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32,
                       bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
                       bitmapInfo: info, provider: provider, decode: nil,
                       shouldInterpolate: false, intent: .defaultIntent)
    }

    @discardableResult
    func writePNG(to path: String) -> Bool {
        guard let image = makeImage() else { return false }
        let url = URL(fileURLWithPath: path)
        guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else { return false }
        CGImageDestinationAddImage(dest, image, nil)
        return CGImageDestinationFinalize(dest)
    }
}

// MARK: - Input

struct InputState {
    var left = false
    var right = false
    var down = false
    var up = false
    var jumpPressed = false
    var jumpHeld = false
    var attackPressed = false
    var attackHeld = false
    var blockPressed = false
    var blockHeld = false
    var dodgePressed = false
    var dodgeHeld = false
    var interactPressed = false
    var pausePressed = false
    var confirmPressed = false
    var restartPressed = false
    var mutePressed = false

    init() {}

    init(held: Set<UInt16>, pressed: Set<UInt16>) {
        left = held.contains(0) || held.contains(123)
        right = held.contains(2) || held.contains(124)
        down = held.contains(1) || held.contains(125)
        up = held.contains(13) || held.contains(126)
        jumpHeld = held.contains(49) || held.contains(13) || held.contains(126)
        attackHeld = held.contains(38) || held.contains(6)
        blockHeld = held.contains(40) || held.contains(7)
        dodgeHeld = held.contains(37) || held.contains(8) || held.contains(60)

        jumpPressed = pressed.contains(49) || pressed.contains(13) || pressed.contains(126)
        attackPressed = pressed.contains(38) || pressed.contains(6)
        blockPressed = pressed.contains(40) || pressed.contains(7)
        dodgePressed = pressed.contains(37) || pressed.contains(8) || pressed.contains(60)
        interactPressed = pressed.contains(14) || pressed.contains(36) || pressed.contains(76)
        pausePressed = pressed.contains(53) || pressed.contains(35)
        confirmPressed = pressed.contains(36) || pressed.contains(76) || pressed.contains(49)
        restartPressed = pressed.contains(15)
        mutePressed = pressed.contains(46)
    }

    mutating func clearEdges() {
        jumpPressed = false
        attackPressed = false
        blockPressed = false
        dodgePressed = false
        interactPressed = false
        pausePressed = false
        confirmPressed = false
        restartPressed = false
        mutePressed = false
    }
}

// MARK: - Small helpers

extension Comparable {
    func clamped(_ lo: Self, _ hi: Self) -> Self { min(max(self, lo), hi) }
}

func signumInt(_ v: Double) -> Int { v > 0.0001 ? 1 : (v < -0.0001 ? -1 : 0) }

func easeOutCubic(_ t: Double) -> Double { let x = 1 - t; return 1 - x * x * x }
func easeInCubic(_ t: Double) -> Double { t * t * t }
