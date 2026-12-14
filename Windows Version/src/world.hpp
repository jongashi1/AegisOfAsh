// Aegis of Ash — level map, tile collision, physics and zone palettes.
#pragma once
#include "core.hpp"

enum class Zone { gatehouse = 0, catacombs, ramparts, reliquary, approach, throne };

inline const char *zoneTitle(Zone z) {
    switch (z) {
        case Zone::gatehouse: return "THE ASHEN GATE";
        case Zone::catacombs: return "THE CATACOMBS";
        case Zone::ramparts: return "THE BROKEN RAMPARTS";
        case Zone::reliquary: return "THE RELIQUARY";
        case Zone::approach: return "THE KING'S APPROACH";
        case Zone::throne: return "THE THRONE OF ASH";
    }
    return "";
}
inline const char *zoneSubtitle(Zone z) {
    switch (z) {
        case Zone::gatehouse: return "WHERE THE LAST EMBER WAKES";
        case Zone::catacombs: return "OLD FIRES STIR BENEATH THE KEEP";
        case Zone::ramparts: return "A WHETTED BLADE MAY CLEAVE THE WAY";
        case Zone::reliquary: return "A WARD SLEEPS AROUND THE AEGIS CORE";
        case Zone::approach: return "ONLY THE HOLLOW KING REMAINS";
        case Zone::throne: return "THE EMBER CROWN REMEMBERS ITS LORD";
    }
    return "";
}
inline bool zoneIsUnderground(Zone z) { return z == Zone::catacombs || z == Zone::reliquary; }
inline Zone zoneForPlayer(double x, double y) {
    if (y > 486) return x < 54 * 16 ? Zone::catacombs : Zone::reliquary;
    if (x < 36 * 16) return Zone::gatehouse;
    if (x < 65 * 16) return Zone::ramparts;
    if (x < 80 * 16) return Zone::approach;
    return Zone::throne;
}
inline Zone zoneForTile(int col, int row) {
    if (row >= 31) {
        if (col <= 51) return Zone::catacombs;
        if (col <= 78) return Zone::reliquary;
        return Zone::throne;
    }
    if (col < 36) return Zone::gatehouse;
    if (col < 65) return Zone::ramparts;
    if (col < 78) return Zone::approach;
    return Zone::throne;
}

struct MapData {
    static const int width = 106;
    static const int height = 42;
    static const int tileSize = 16;
    static constexpr const char *rows[42] = {
    "..............................................................................############################",
    "..............................................................................############################",
    "..............................................................................############################",
    "..............................................................................############################",
    "..............................................................................############################",
    "..............................................................................############################",
    "..............................................................................############################",
    "..............................................................................############################",
    "..............................................................................############################",
    "..............................................................................############################",
    "..............................................................................############################",
    "..............................................................................############################",
    "..............................................................................############################",
    "..............................................................................############################",
    "..............................................................................############################",
    "..............................................................................############################",
    "..............................................................................############################",
    "..............................................................................##.......................###",
    "..............................................................................##.......................###",
    "..............................................................................##.......................###",
    "....................................##........................................##.......................###",
    "....................................##........................................##.......................###",
    "....................................##........................................##.......................###",
    "....................................##................#############...........##.......................###",
    "........===.........................##..====..........#############...........##......====...====......###",
    "....................................##................#############...........##.......................###",
    "....................................##................#############...........##.......................###",
    "........===.........................WW..===.............WW.....HH...................====......====.....###",
    "....................................WW......##..........WW.....HH......................................###",
    "....................................WW......##..........WW.....HH......................................###",
    "######################....##############################..################################################",
    "#################......==...........................####......................############################",
    "#################...................................####==....................############################",
    "#################...................................####......................############################",
    "#################......==.................===.......####==....................############################",
    "#################...................................####......................############################",
    "#################...................................####.............======...############################",
    "#################......==.................===.......####==....................############################",
    "#################.............................##########..........###.........############################",
    "#################...................^^^.......##########..........###..^^..###############################",
    "##########################################################################################################",
    "##########################################################################################################"
    };
};

enum class Tile : uint8_t { empty = 0, solid, platform, spike, cracked, ward, gate };

struct LevelMap {
    static const int width = MapData::width;
    static const int height = MapData::height;
    static constexpr double tile = double(MapData::tileSize);
    std::vector<Tile> tiles;

    LevelMap() : tiles(width * height, Tile::empty) {
        for (int r = 0; r < height; ++r) {
            const char *row = MapData::rows[r];
            for (int c = 0; c < width && row[c]; ++c) {
                Tile t = Tile::empty;
                switch (row[c]) {
                    case '#': t = Tile::solid; break;
                    case '=': t = Tile::platform; break;
                    case '^': t = Tile::spike; break;
                    case 'W': t = Tile::cracked; break;
                    case 'H': t = Tile::ward; break;
                    default: t = Tile::empty; break;
                }
                tiles[r * width + c] = t;
            }
        }
    }

    Tile rawTile(int col, int row) const {
        if (col < 0 || col >= width || row < 0 || row >= height) return Tile::empty;
        return tiles[row * width + col];
    }
    Tile tileAt(int col, int row) const {
        if (col < 0 || col >= width || row >= height) return Tile::solid;
        if (row < 0) return Tile::empty;
        return tiles[row * width + col];
    }
    bool isSolid(int col, int row) const {
        Tile t = tileAt(col, row);
        return t == Tile::solid || t == Tile::cracked || t == Tile::ward || t == Tile::gate;
    }
    bool isSolidAtWorld(double x, double y) const {
        return isSolid(int(std::floor(x / tile)), int(std::floor(y / tile)));
    }
    bool isPlatform(int col, int row) const { return tileAt(col, row) == Tile::platform; }
    void setTile(int col, int row, Tile t) {
        if (col < 0 || col >= width || row < 0 || row >= height) return;
        tiles[row * width + col] = t;
    }
    std::vector<std::pair<int,int>> shatterCracked(int col, int row) {
        if (rawTile(col, row) != Tile::cracked) return {};
        return floodRemove(col, row, Tile::cracked);
    }
    std::vector<std::pair<int,int>> shatterWard(int col, int row) {
        if (rawTile(col, row) != Tile::ward) return {};
        return floodRemove(col, row, Tile::ward);
    }
    std::vector<std::pair<int,int>> floodRemove(int startCol, int startRow, Tile kind) {
        std::vector<std::pair<int,int>> out;
        std::vector<std::pair<int,int>> stack{{startCol, startRow}};
        while (!stack.empty()) {
            auto [c, r] = stack.back(); stack.pop_back();
            if (rawTile(c, r) != kind) continue;
            setTile(c, r, Tile::empty);
            out.push_back({c, r});
            stack.push_back({c + 1, r}); stack.push_back({c - 1, r});
            stack.push_back({c, r + 1}); stack.push_back({c, r - 1});
        }
        return out;
    }
    void setArenaGate(bool closed) {
        for (int r = 27; r <= 29; ++r)
            for (int c = 78; c <= 79; ++c)
                setTile(c, r, closed ? Tile::gate : Tile::empty);
    }
    struct TileHit { int col; int row; Tile tile; };
    std::vector<TileHit> tilesOverlapping(const Rect &rc) const {
        std::vector<TileHit> out;
        const double t = tile;
        int c0 = int(std::floor(rc.minX() / t)), c1 = int(std::floor((rc.maxX() - 0.001) / t));
        int r0 = int(std::floor(rc.minY() / t)), r1 = int(std::floor((rc.maxY() - 0.001) / t));
        if (c1 < c0 || r1 < r0) return out;
        for (int r = r0; r <= r1; ++r)
            for (int c = c0; c <= c1; ++c) {
                Tile tt = tileAt(c, r);
                if (tt != Tile::empty) out.push_back({c, r, tt});
            }
        return out;
    }
};

struct BodyMoveResult {
    bool hitWall = false, hitCeiling = false, landed = false, onGround = false;
};

inline BodyMoveResult moveBody(Point &pos, Vec &vel, double width, double height, double dt, const LevelMap &map,
                               bool usePlatforms = true, bool dropThrough = false) {
    const double T = LevelMap::tile;
    BodyMoveResult result;
    // X axis
    double dx = vel.dx * dt;
    if (std::fabs(dx) > 0.00001) {
        pos.x += dx;
        int y0 = int(std::floor((pos.y - height + 0.001) / T));
        int y1 = int(std::floor((pos.y - 0.001) / T));
        if (dx > 0) {
            int col = int(std::floor((pos.x + width * 0.5 - 0.001) / T));
            for (int r = y0; r <= y1; ++r) {
                if (map.isSolid(col, r)) {
                    pos.x = double(col) * T - width * 0.5 - 0.001;
                    vel.dx = 0; result.hitWall = true; break;
                }
            }
        } else {
            int col = int(std::floor((pos.x - width * 0.5) / T));
            for (int r = y0; r <= y1; ++r) {
                if (map.isSolid(col, r)) {
                    pos.x = double(col + 1) * T + width * 0.5 + 0.001;
                    vel.dx = 0; result.hitWall = true; break;
                }
            }
        }
    }
    // Y axis
    double oldY = pos.y;
    double dy = vel.dy * dt;
    if (std::fabs(dy) > 0.00001) {
        pos.y += dy;
        int c0 = int(std::floor((pos.x - width * 0.5 + 0.001) / T));
        int c1 = int(std::floor((pos.x + width * 0.5 - 0.001) / T));
        if (dy > 0) {
            std::optional<double> landingY;
            int row = int(std::floor(pos.y / T));
            for (int c = c0; c <= c1; ++c) {
                if (map.isSolid(c, row)) { landingY = double(row) * T; break; }
            }
            if (usePlatforms && !dropThrough) {
                int rStart = std::max(0, int(std::floor((oldY - 0.001) / T)));
                int rEnd = std::max(rStart, int(std::floor(pos.y / T)));
                for (int r = rStart; r <= rEnd; ++r) {
                    double top = double(r) * T;
                    if (!(oldY <= top + 0.01 && pos.y >= top)) continue;
                    bool found = false;
                    for (int c = c0; c <= c1; ++c) {
                        if (map.isPlatform(c, r)) { found = true; break; }
                    }
                    if (found) {
                        if (landingY) { if (top < *landingY) landingY = top; }
                        else landingY = top;
                    }
                }
            }
            if (landingY) {
                pos.y = *landingY; vel.dy = 0; result.landed = true; result.onGround = true;
            }
        } else if (dy < 0) {
            double headY = pos.y - height;
            int row = int(std::floor(headY / T));
            for (int c = c0; c <= c1; ++c) {
                if (map.isSolid(c, row)) {
                    pos.y = double(row + 1) * T + height + 0.001;
                    vel.dy = 0; result.hitCeiling = true; break;
                }
            }
        }
    }
    return result;
}

struct TilePalette { Pixel base, base2, light, lightest, dark, mortar; };
struct PlatformPalette { Pixel main, light, dark, accent; };
struct ZoneTheme { TilePalette tile; PlatformPalette platform; Pixel flameOuter, flameCore, glow; };

inline ZoneTheme zoneTheme(Zone zone) {
    switch (zone) {
        case Zone::gatehouse:
            return ZoneTheme{
                {rgb(0x3B3552), rgb(0x342F4A), rgb(0x625B80), rgb(0x8B82A6), rgb(0x262238), rgb(0x2C2840)},
                {rgb(0x9A6A45), rgb(0xD3A16A), rgb(0x5A3A2B), rgb(0xE8BC72)},
                rgb(0xFF8A3C), rgb(0xFFE39A), rgb(0xFF9B4A)};
        case Zone::catacombs:
            return ZoneTheme{
                {rgb(0x2B2B46), rgb(0x252540), rgb(0x4B4B6C), rgb(0x6E6E91), rgb(0x18182A), rgb(0x202036)},
                {rgb(0x7D6350), rgb(0xBC9C76), rgb(0x46352D), rgb(0x6EC6B8)},
                rgb(0xFF9B3D), rgb(0xFFE7A6), rgb(0xF2A24A)};
        case Zone::ramparts:
            return ZoneTheme{
                {rgb(0x4B3A49), rgb(0x433342), rgb(0x765F6D), rgb(0x9D8188), rgb(0x2C202D), rgb(0x382A37)},
                {rgb(0x8E6346), rgb(0xC99A64), rgb(0x523528), rgb(0xE8AE5E)},
                rgb(0xFF8438), rgb(0xFFE08A), rgb(0xFF9A4D)};
        case Zone::reliquary:
            return ZoneTheme{
                {rgb(0x27414C), rgb(0x213842), rgb(0x456976), rgb(0x6B96A0), rgb(0x14252F), rgb(0x1B303A)},
                {rgb(0x4A7B83), rgb(0x8BC8C5), rgb(0x27444D), rgb(0xA7F4E6)},
                rgb(0x63E3DA), rgb(0xE4FFFA), rgb(0x6DEBE0)};
        case Zone::approach:
            return ZoneTheme{
                {rgb(0x3E2D44), rgb(0x37283D), rgb(0x6A4E6E), rgb(0x927098), rgb(0x241729), rgb(0x2F2135)},
                {rgb(0x7D5450), rgb(0xC18D7A), rgb(0x472E32), rgb(0xF0A05A)},
                rgb(0xFF7E3A), rgb(0xFFE08A), rgb(0xFF8E4D)};
        case Zone::throne:
            return ZoneTheme{
                {rgb(0x30233A), rgb(0x291E33), rgb(0x553D61), rgb(0x7D5B85), rgb(0x190F21), rgb(0x22172B)},
                {rgb(0x4E3E65), rgb(0x8B72A6), rgb(0x2A2038), rgb(0xF08A4B)},
                rgb(0xFF6B35), rgb(0xFFE08A), rgb(0xF0763A)};
    }
    return zoneTheme(Zone::gatehouse);
}
