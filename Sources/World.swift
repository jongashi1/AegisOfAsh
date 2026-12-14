import Foundation
import CoreGraphics

// MARK: - Zones

enum Zone: Int, CaseIterable {
    case gatehouse, catacombs, ramparts, reliquary, approach, throne

    var title: String {
        switch self {
        case .gatehouse: return "THE ASHEN GATE"
        case .catacombs: return "THE CATACOMBS"
        case .ramparts: return "THE BROKEN RAMPARTS"
        case .reliquary: return "THE RELIQUARY"
        case .approach: return "THE KING'S APPROACH"
        case .throne: return "THE THRONE OF ASH"
        }
    }

    var subtitle: String {
        switch self {
        case .gatehouse: return "WHERE THE LAST EMBER WAKES"
        case .catacombs: return "OLD FIRES STIR BENEATH THE KEEP"
        case .ramparts: return "A WHETTED BLADE MAY CLEAVE THE WAY"
        case .reliquary: return "A WARD SLEEPS AROUND THE AEGIS CORE"
        case .approach: return "ONLY THE HOLLOW KING REMAINS"
        case .throne: return "THE EMBER CROWN REMEMBERS ITS LORD"
        }
    }

    var isUnderground: Bool { self == .catacombs || self == .reliquary }

    /// Zone used for choosing the background based on where the hero is standing.
    static func forPlayer(x: CGFloat, y: CGFloat) -> Zone {
        if y > 486 {
            return x < 54 * 16 ? .catacombs : .reliquary
        }
        if x < 36 * 16 { return .gatehouse }
        if x < 65 * 16 { return .ramparts }
        if x < 80 * 16 { return .approach }
        return .throne
    }

    /// Zone used for tile colours, based on the tile's own location.
    static func forTile(col: Int, row: Int) -> Zone {
        if row >= 31 {
            if col <= 51 { return .catacombs }
            if col <= 78 { return .reliquary }
            return .throne
        }
        if col < 36 { return .gatehouse }
        if col < 65 { return .ramparts }
        if col < 78 { return .approach }
        return .throne
    }
}

// MARK: - Tiles

enum Tile: UInt8 {
    case empty
    case solid
    case platform
    case spike
    case cracked
    case ward
    case gate
}

struct LevelMap {
    static let width = MapData.width
    static let height = MapData.height
    static let tile = CGFloat(MapData.tileSize)

    var tiles: [Tile]

    init() {
        var parsed = [Tile](repeating: .empty, count: LevelMap.width * LevelMap.height)
        for (r, row) in MapData.rows.enumerated() where r < LevelMap.height {
            let chars = Array(row)
            for c in 0..<min(LevelMap.width, chars.count) {
                let t: Tile
                switch chars[c] {
                case "#": t = .solid
                case "=": t = .platform
                case "^": t = .spike
                case "W": t = .cracked
                case "H": t = .ward
                default: t = .empty
                }
                parsed[r * LevelMap.width + c] = t
            }
        }
        tiles = parsed
    }

    @inline(__always) func rawTile(col: Int, row: Int) -> Tile {
        guard col >= 0, col < LevelMap.width, row >= 0, row < LevelMap.height else { return .empty }
        return tiles[row * LevelMap.width + col]
    }

    /// Out-of-bounds behaves like solid rock on the sides/bottom and open sky above.
    func tileAt(col: Int, row: Int) -> Tile {
        if col < 0 || col >= LevelMap.width || row >= LevelMap.height { return .solid }
        if row < 0 { return .empty }
        return tiles[row * LevelMap.width + col]
    }

    func isSolid(col: Int, row: Int) -> Bool {
        switch tileAt(col: col, row: row) {
        case .solid, .cracked, .ward, .gate: return true
        default: return false
        }
    }

    func isSolidAtWorld(_ x: CGFloat, _ y: CGFloat) -> Bool {
        isSolid(col: Int(floor(x / LevelMap.tile)), row: Int(floor(y / LevelMap.tile)))
    }

    func isPlatform(col: Int, row: Int) -> Bool { tileAt(col: col, row: row) == .platform }

    mutating func setTile(col: Int, row: Int, _ t: Tile) {
        guard col >= 0, col < LevelMap.width, row >= 0, row < LevelMap.height else { return }
        tiles[row * LevelMap.width + col] = t
    }

    /// Removes a connected cluster of cracked tiles. Returns the removed coordinates.
    @discardableResult
    mutating func shatterCracked(atCol col: Int, row: Int) -> [(Int, Int)] {
        guard rawTile(col: col, row: row) == .cracked else { return [] }
        return floodRemove(startCol: col, row: row, kind: .cracked)
    }

    @discardableResult
    mutating func shatterWard(atCol col: Int, row: Int) -> [(Int, Int)] {
        guard rawTile(col: col, row: row) == .ward else { return [] }
        return floodRemove(startCol: col, row: row, kind: .ward)
    }

    private mutating func floodRemove(startCol: Int, row startRow: Int, kind: Tile) -> [(Int, Int)] {
        var out: [(Int, Int)] = []
        var stack = [(startCol, startRow)]
        while let (c, r) = stack.popLast() {
            guard rawTile(col: c, row: r) == kind else { continue }
            setTile(col: c, row: r, .empty)
            out.append((c, r))
            stack.append((c + 1, r)); stack.append((c - 1, r))
            stack.append((c, r + 1)); stack.append((c, r - 1))
        }
        return out
    }

    mutating func setArenaGate(closed: Bool) {
        for r in 27...29 {
            for c in 78...79 {
                setTile(col: c, row: r, closed ? .gate : .empty)
            }
        }
    }

    /// Returns any solid tile overlapping an axis-aligned rectangle (in world pixels).
    func solidTileOverlapping(_ rect: CGRect) -> (col: Int, row: Int)? {
        let t = LevelMap.tile
        let c0 = Int(floor(rect.minX / t)), c1 = Int(floor((rect.maxX - 0.001) / t))
        let r0 = Int(floor(rect.minY / t)), r1 = Int(floor((rect.maxY - 0.001) / t))
        if c1 < c0 || r1 < r0 { return nil }
        for r in r0...r1 {
            for c in c0...c1 where isSolid(col: c, row: r) { return (c, r) }
        }
        return nil
    }

    func tilesOverlapping(_ rect: CGRect) -> [(col: Int, row: Int, tile: Tile)] {
        let t = LevelMap.tile
        var out: [(Int, Int, Tile)] = []
        let c0 = Int(floor(rect.minX / t)), c1 = Int(floor((rect.maxX - 0.001) / t))
        let r0 = Int(floor(rect.minY / t)), r1 = Int(floor((rect.maxY - 0.001) / t))
        if c1 < c0 || r1 < r0 { return out }
        for r in r0...r1 {
            for c in c0...c1 {
                let tile = tileAt(col: c, row: r)
                if tile != .empty { out.append((c, r, tile)) }
            }
        }
        return out
    }
}

// MARK: - Physics bodies

struct BodyMoveResult {
    var hitWall = false
    var hitCeiling = false
    var landed = false
    var onGround = false
}

/// Moves a feet-centred AABB through the tile map, resolving X then Y.
/// `pos` is the bottom-centre of the body.
@discardableResult
func moveBody(pos: inout CGPoint, vel: inout CGVector, width: CGFloat, height: CGFloat,
              dt: CGFloat, map: LevelMap, usePlatforms: Bool = true, dropThrough: Bool = false) -> BodyMoveResult {
    let T = LevelMap.tile
    var result = BodyMoveResult()

    // --- X axis ---
    let dx = vel.dx * dt
    if abs(dx) > 0.00001 {
        pos.x += dx
        let y0 = Int(floor((pos.y - height + 0.001) / T))
        let y1 = Int(floor((pos.y - 0.001) / T))
        if dx > 0 {
            let col = Int(floor((pos.x + width * 0.5 - 0.001) / T))
            for r in y0...y1 where map.isSolid(col: col, row: r) {
                pos.x = CGFloat(col) * T - width * 0.5 - 0.001
                vel.dx = 0
                result.hitWall = true
                break
            }
        } else {
            let col = Int(floor((pos.x - width * 0.5) / T))
            for r in y0...y1 where map.isSolid(col: col, row: r) {
                pos.x = CGFloat(col + 1) * T + width * 0.5 + 0.001
                vel.dx = 0
                result.hitWall = true
                break
            }
        }
    }

    // --- Y axis ---
    let oldY = pos.y
    let dy = vel.dy * dt
    if abs(dy) > 0.00001 {
        pos.y += dy
        let c0 = Int(floor((pos.x - width * 0.5 + 0.001) / T))
        let c1 = Int(floor((pos.x + width * 0.5 - 0.001) / T))

        if dy > 0 {
            var landingY: CGFloat? = nil

            // Solid tiles: the feet have entered row `r`.
            let row = Int(floor(pos.y / T))
            for c in c0...c1 where map.isSolid(col: c, row: row) {
                landingY = CGFloat(row) * T
                break
            }

            // One-way platforms crossed this frame.
            if usePlatforms && !dropThrough {
                let rStart = max(0, Int(floor((oldY - 0.001) / T)))
                let rEnd = max(rStart, Int(floor(pos.y / T)))
                for r in rStart...rEnd {
                    let top = CGFloat(r) * T
                    guard oldY <= top + 0.01, pos.y >= top else { continue }
                    var found = false
                    for c in c0...c1 where map.isPlatform(col: c, row: r) { found = true; break }
                    if found {
                        if let current = landingY {
                            if top < current { landingY = top }
                        } else {
                            landingY = top
                        }
                    }
                }
            }

            if let ly = landingY {
                pos.y = ly
                vel.dy = 0
                result.landed = true
                result.onGround = true
            }
        } else if dy < 0 {
            let headY = pos.y - height
            let row = Int(floor(headY / T))
            for c in c0...c1 where map.isSolid(col: c, row: row) {
                pos.y = CGFloat(row + 1) * T + height + 0.001
                vel.dy = 0
                result.hitCeiling = true
                break
            }
        }
    }

    return result
}

// MARK: - Palettes

struct TilePalette {
    let base: Pixel
    let base2: Pixel
    let light: Pixel
    let lightest: Pixel
    let dark: Pixel
    let mortar: Pixel
}

struct PlatformPalette {
    let main: Pixel
    let light: Pixel
    let dark: Pixel
    let accent: Pixel
}

struct ZoneTheme {
    let tile: TilePalette
    let platform: PlatformPalette
    let flameOuter: Pixel
    let flameCore: Pixel
    let glow: Pixel

    static func theme(for zone: Zone) -> ZoneTheme {
        switch zone {
        case .gatehouse:
            return ZoneTheme(
                tile: TilePalette(base: rgb(0x3B3552), base2: rgb(0x342F4A), light: rgb(0x625B80), lightest: rgb(0x8B82A6), dark: rgb(0x262238), mortar: rgb(0x2C2840)),
                platform: PlatformPalette(main: rgb(0x9A6A45), light: rgb(0xD3A16A), dark: rgb(0x5A3A2B), accent: rgb(0xE8BC72)),
                flameOuter: rgb(0xFF8A3C), flameCore: rgb(0xFFE39A), glow: rgb(0xFF9B4A))
        case .catacombs:
            return ZoneTheme(
                tile: TilePalette(base: rgb(0x2B2B46), base2: rgb(0x252540), light: rgb(0x4B4B6C), lightest: rgb(0x6E6E91), dark: rgb(0x18182A), mortar: rgb(0x202036)),
                platform: PlatformPalette(main: rgb(0x7D6350), light: rgb(0xBC9C76), dark: rgb(0x46352D), accent: rgb(0x6EC6B8)),
                flameOuter: rgb(0xFF9B3D), flameCore: rgb(0xFFE7A6), glow: rgb(0xF2A24A))
        case .ramparts:
            return ZoneTheme(
                tile: TilePalette(base: rgb(0x4B3A49), base2: rgb(0x433342), light: rgb(0x765F6D), lightest: rgb(0x9D8188), dark: rgb(0x2C202D), mortar: rgb(0x382A37)),
                platform: PlatformPalette(main: rgb(0x8E6346), light: rgb(0xC99A64), dark: rgb(0x523528), accent: rgb(0xE8AE5E)),
                flameOuter: rgb(0xFF8438), flameCore: rgb(0xFFE08A), glow: rgb(0xFF9A4D))
        case .reliquary:
            return ZoneTheme(
                tile: TilePalette(base: rgb(0x27414C), base2: rgb(0x213842), light: rgb(0x456976), lightest: rgb(0x6B96A0), dark: rgb(0x14252F), mortar: rgb(0x1B303A)),
                platform: PlatformPalette(main: rgb(0x4A7B83), light: rgb(0x8BC8C5), dark: rgb(0x27444D), accent: rgb(0xA7F4E6)),
                flameOuter: rgb(0x63E3DA), flameCore: rgb(0xE4FFFA), glow: rgb(0x6DEBE0))
        case .approach:
            return ZoneTheme(
                tile: TilePalette(base: rgb(0x3E2D44), base2: rgb(0x37283D), light: rgb(0x6A4E6E), lightest: rgb(0x927098), dark: rgb(0x241729), mortar: rgb(0x2F2135)),
                platform: PlatformPalette(main: rgb(0x7D5450), light: rgb(0xC18D7A), dark: rgb(0x472E32), accent: rgb(0xF0A05A)),
                flameOuter: rgb(0xFF7E3A), flameCore: rgb(0xFFE08A), glow: rgb(0xFF8E4D))
        case .throne:
            return ZoneTheme(
                tile: TilePalette(base: rgb(0x30233A), base2: rgb(0x291E33), light: rgb(0x553D61), lightest: rgb(0x7D5B85), dark: rgb(0x190F21), mortar: rgb(0x22172B)),
                platform: PlatformPalette(main: rgb(0x4E3E65), light: rgb(0x8B72A6), dark: rgb(0x2A2038), accent: rgb(0xF08A4B)),
                flameOuter: rgb(0xFF6B35), flameCore: rgb(0xFFE08A), glow: rgb(0xF0763A))
        }
    }
}
