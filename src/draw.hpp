// Aegis of Ash — mirrored pixel canvas, flames, glows, HUD icons, shrines and relics.
#pragma once
#include "core.hpp"
#include "pixel_font.hpp"
#include "world.hpp"

enum class ItemKind { sword, shield };

struct PixelCanvas {
    Framebuffer &fb;
    int ox, oy, facing;
    bool flash = false;
    Pixel flashColor = 0xFFFFFFFFu;
    int scale = 1;

    PixelCanvas(Framebuffer &f, int x, int y, int fac, bool fl = false, int sc = 1)
        : fb(f), ox(x), oy(y), facing(fac), flash(fl), flashColor(0xFFFFFFFFu), scale(sc) {}

    int sx(int lx, int w = 1) const { return facing > 0 ? ox + lx * scale : ox - (lx + w) * scale; }
    void px(int lx, int ly, Pixel c) {
        Pixel col = flash ? flashColor : c;
        if (scale == 1) fb.setPixel(sx(lx), oy + ly, col);
        else fb.rect(sx(lx, 1), oy + ly * scale, scale, scale, col);
    }
    void rect(int lx, int ly, int w, int h, Pixel c) {
        fb.rect(sx(lx, w), oy + ly * scale, w * scale, h * scale, flash ? flashColor : c);
    }
    void blendRect(int lx, int ly, int w, int h, Pixel c, uint8_t a) {
        fb.blendRect(sx(lx, w), oy + ly * scale, w * scale, h * scale, c, a);
    }
    void hLine(int lx, int ly, int w, Pixel c) { rect(lx, ly, w, 1, c); }
    void thickLine(int x0, int y0, int x1, int y1, int thickness, Pixel c) {
        int steps = std::max({std::abs(x1 - x0), std::abs(y1 - y0), 1});
        for (int s = 0; s <= steps; ++s) {
            double t = double(s) / double(steps);
            int x = int(std::round(double(x0) + double(x1 - x0) * t));
            int y = int(std::round(double(y0) + double(y1 - y0) * t));
            int half = thickness / 2;
            rect(x - half, y - half, thickness, thickness, c);
        }
    }
};

inline void drawWorldShadow(Framebuffer &fb, int cx, int y, int width, uint8_t alpha = 86) {
    fb.blendRect(cx - width / 2, y - 1, width, 2, rgb(0x05030A), alpha);
    fb.blendRect(cx - width / 2 + 2, y - 2, width - 4, 1, rgb(0x05030A), uint8_t(double(alpha) * 0.6));
}

inline void drawGlow(Framebuffer &fb, int cx, int cy, int radius, Pixel color, uint8_t strength) {
    fb.blendCircle(cx, cy, radius, color, uint8_t(double(strength) * 0.35));
    fb.blendCircle(cx, cy, int(double(radius) * 0.66), color, uint8_t(double(strength) * 0.55));
    fb.blendCircle(cx, cy, int(double(radius) * 0.38), color, strength);
}

inline bool flameFlickerShouldDraw(double seed, int dy, double time) {
    if (dy < 6) return true;
    double n = std::sin(time * 23 + seed * 3.1 + double(dy)) + std::sin(time * 13.7 + seed);
    return n > -0.9;
}

inline void drawFlame(Framebuffer &fb, int cx, int baseY, double time, double seed, Pixel outer, Pixel core,
                      bool withGlow = true, std::optional<Pixel> glowColor = std::nullopt, int scale = 1) {
    if (withGlow) drawGlow(fb, cx, baseY - 5 * scale, 16 * scale, glowColor.value_or(outer), 30);
    double t = time * 11.0 + seed;
    int sway = int(std::round(std::sin(t) * 1.4));
    int flick = int(std::round(std::sin(t * 1.9 + 0.7) * 1.0));
    struct Row { int dy, w, off; };
    const Row outerRows[9] = {{0, 6, sway / 2}, {1, 8, 0}, {2, 8, 0}, {3, 6, sway / 2}, {4, 6, sway / 2},
                              {5, 4, sway}, {6, 4, sway}, {7, 2, sway + flick}, {8, 2, sway + flick}};
    for (const Row &r : outerRows) {
        if (r.w <= 0) continue;
        int px = cx + (r.off - r.w / 2) * scale;
        int py = baseY - (r.dy + 1) * scale;
        if (flameFlickerShouldDraw(seed, r.dy, time)) fb.rect(px, py, r.w * scale, scale, outer);
    }
    const Row coreRows[6] = {{0, 4, 0}, {1, 4, 0}, {2, 4, 0}, {3, 2, sway / 2}, {4, 2, sway / 2}, {5, 2, sway + flick / 2}};
    for (const Row &r : coreRows) {
        int px = cx + (r.off - r.w / 2) * scale;
        int py = baseY - (r.dy + 1) * scale;
        fb.rect(px, py, r.w * scale, scale, core);
    }
    fb.rect(cx + (sway - 1) * scale, baseY - 3 * scale, std::max(1, scale / 2), std::max(1, scale / 2), rgb(0xFFFFFF));
    int rise = int(std::fmod(time * 18 + seed * 7, 22.0));
    if (rise < 8) fb.blendPixel(cx + int(std::sin(t * 2.2) * 3) * scale, baseY - (10 + rise) * scale, outer, uint8_t(180 - rise * 20));
}

inline void drawTorch(Framebuffer &fb, double worldX, double worldY, Point cam, const ZoneTheme &theme, double time, double seed) {
    int x = int(std::round(worldX - cam.x));
    int y = int(std::round(worldY - cam.y));
    // Stubby pillar plate.
    fb.rect(x - 7, y - 13, 15, 26, rgb(0x0D0B17));
    fb.rect(x - 6, y - 12, 13, 24, rgb(0x1B1830));
    fb.vLine(x - 6, y - 12, 24, rgb(0x2D2848));
    fb.vLine(x + 6, y - 12, 24, rgb(0x0C0A16));
    fb.hLine(x - 6, y - 12, 13, rgb(0x383056));
    fb.hLine(x - 6, y + 11, 13, rgb(0x0A0813));
    fb.blendHLine(x - 6, y - 3, 13, rgb(0x3B3458), 140);
    fb.blendHLine(x - 6, y + 5, 13, rgb(0x0B0916), 140);
    fb.pxSet(x - 4, y - 8, rgb(0x4A4068));
    fb.pxSet(x + 3, y + 2, rgb(0x4A4068));
    // Iron bracket and bowl.
    fb.rect(x - 1, y - 1, 2, 7, rgb(0x17121F));
    fb.rect(x - 4, y - 5, 8, 4, rgb(0x2A2233));
    fb.rect(x - 5, y - 6, 10, 2, rgb(0x4B3E55));
    fb.hLine(x - 4, y - 6, 8, rgb(0x77647D));
    drawFlame(fb, x, y - 6, time, seed, theme.flameOuter, theme.flameCore, true, theme.glow, 1);
}

// MARK: - Sprites & icons

inline const char *heartRows[8] = {".XX...XX.", "XXXX.XXXX", "XXXXXXXXX", "XXXXXXXXX", ".XXXXXXX.", "..XXXXX..", "...XXX...", "....X...."};

inline void drawHeart(Framebuffer &fb, int x, int y, bool filled, bool pulse = false) {
    Pixel main = filled ? (pulse ? rgb(0xFF8A72) : rgb(0xEA4E55)) : rgb(0x2A1C32);
    Pixel hi = filled ? rgb(0xFFC2A6) : rgb(0x3A2844);
    Pixel shade = filled ? rgb(0xA82C42) : rgb(0x1E1326);
    Pixel outline = rgb(0x120B19);
    for (int ry = 0; ry < 8; ++ry) {
        for (int rx = 0; rx < 9; ++rx) {
            if (heartRows[ry][rx] != 'X') continue;
            Pixel c = main;
            if (ry == 0) c = filled ? hi : outline;
            if (rx <= 1 && ry <= 2) c = filled ? hi : outline;
            if (ry >= 5 || rx >= 7) c = shade;
            fb.setPixel(x + rx, y + ry, c);
        }
    }
    fb.setPixel(x + 3, y + 7, outline);
    fb.setPixel(x + 5, y + 7, outline);
    if (filled) {
        fb.setPixel(x + 2, y + 1, rgb(0xFFF0DC));
        fb.setPixel(x + 1, y + 2, rgb(0xFFF0DC));
    }
}

inline const char *iconSword[10] = {"....XXX..", "...XXXXX.", "..XXXXXX.", ".XXXXXX..", ".XXXXX...", "..XXX....", ".GXXX....", "GGXGG....", ".GGG.....", "..G.G...."};
inline const char *iconShield[10] = {".XXXXXXX.", "XXXXXXXXX", "XX.XXX.XX", "XX.XXX.XX", "XXXXXXXXX", ".XXXXXXX.", ".XXXXXXX.", "..XXXXX..", "...XXX...", "....X...."};
inline const char *iconMote[6] = {"...X...", "..XXX..", ".XXXXX.", ".XXOXX.", "..XXX..", "...X..."};

inline void drawSwordIcon(Framebuffer &fb, int x, int y, bool upgraded) {
    Pixel blade = upgraded ? rgb(0xFFC56A) : rgb(0xA7B6CB);
    Pixel bladeHi = upgraded ? rgb(0xFFF2C4) : rgb(0xE9F2F5);
    Pixel bladeDark = upgraded ? rgb(0xC46A2E) : rgb(0x66768F);
    Pixel guardColor = upgraded ? rgb(0xFFE08A) : rgb(0x9A7A55);
    Pixel grip = rgb(0x4A3442);
    for (int ry = 0; ry < 10; ++ry) {
        for (int rx = 0; rx < 9; ++rx) {
            char ch = iconSword[ry][rx];
            if (ch == '.') continue;
            int px = x + rx, py = y + ry;
            if (ch == 'X') {
                Pixel c = blade;
                if (rx >= 3 && rx <= 5 && ry <= 2) c = bladeHi;
                if (rx <= 2 || ry >= 4) c = bladeDark;
                fb.setPixel(px, py, c);
            } else if (ch == 'G') {
                fb.setPixel(px, py, ry >= 6 ? guardColor : grip);
            }
        }
    }
    if (upgraded) {
        fb.setPixel(x + 8, y, rgb(0xFFFFFF));
        fb.setPixel(x + 9, y, rgb(0xFFE9A8));
        fb.setPixel(x + 2, y - 1, rgb(0xFFE9A8));
    }
}

inline void drawShieldIcon(Framebuffer &fb, int x, int y, bool upgraded) {
    Pixel rim = upgraded ? rgb(0xFFE08A) : rgb(0x7F97B8);
    Pixel rimDark = upgraded ? rgb(0xB8772E) : rgb(0x4E6482);
    Pixel face = upgraded ? rgb(0xFFF1C6) : rgb(0x4E6482);
    Pixel faceDark = upgraded ? rgb(0xE5B252) : rgb(0x3A4D68);
    Pixel gem = upgraded ? rgb(0x7CFFF0) : rgb(0x9DAFC8);
    for (int ry = 0; ry < 10; ++ry) {
        for (int rx = 0; rx < 9; ++rx) {
            if (iconShield[ry][rx] != 'X') continue;
            int px = x + rx, py = y + ry;
            bool edge = rx == 0 || rx == 8 || ry == 0 || ry >= 7;
            Pixel c;
            if (ry == 0 && rx >= 2 && rx <= 6) c = rimDark;
            else if (edge) c = rim;
            else c = face;
            if (ry >= 5) c = rimDark;
            if (!edge && ry >= 3 && ry <= 5 && rx >= 3 && rx <= 5) c = faceDark;
            fb.setPixel(px, py, c);
        }
    }
    fb.rect(x + 4, y + 3, 2, 3, gem);
    fb.setPixel(x + 4, y + 3, rgb(0xFFFFFF));
    if (upgraded) {
        fb.setPixel(x + 1, y + 2, rgb(0xFFFFFF));
        fb.setPixel(x + 2, y + 1, rgb(0xFFF8DA));
        fb.setPixel(x + 8, y + 1, rgb(0x8DF4FF));
    }
}

inline void drawMoteIcon(Framebuffer &fb, int x, int y, Pixel color) {
    for (int ry = 0; ry < 6; ++ry)
        for (int rx = 0; rx < 7; ++rx) {
            char ch = iconMote[ry][rx];
            if (ch == '.') continue;
            fb.setPixel(x + rx, y + ry, ch == 'O' ? rgb(0xFFFFFF) : color);
        }
}

// MARK: - Shrines, motes and relics

inline void drawShrine(Framebuffer &fb, int screenX, int floorScreenY, double time, bool active, const ZoneTheme &theme) {
    int base = floorScreenY;
    fb.rect(screenX - 8, base - 5, 16, 5, rgb(0x1C1728));
    fb.rect(screenX - 7, base - 5, 14, 3, rgb(0x3B344F));
    fb.rect(screenX - 6, base - 5, 12, 1, rgb(0x6A6084));
    fb.rect(screenX - 5, base - 8, 10, 3, rgb(0x2A2339));
    fb.rect(screenX - 4, base - 8, 8, 1, rgb(0x574C6C));
    fb.rect(screenX - 5, base - 10, 10, 2, rgb(0x463B5A));
    fb.rect(screenX - 4, base - 11, 8, 1, rgb(0x776789));
    fb.rect(screenX - 3, base - 10, 6, 1, active ? rgb(0x9FF6F0) : rgb(0xE0A65A));
    Pixel outer = active ? rgb(0x5FE6DF) : theme.flameOuter;
    Pixel core = active ? rgb(0xEAFFFC) : theme.flameCore;
    drawFlame(fb, screenX, base - 10, time, active ? 1.7 : 4.2, outer, core, true, active ? rgb(0x6FF5EC) : theme.glow, 1);
    if (active) {
        int pulse = int(time * 3) % 2;
        fb.setPixel(screenX - 8, base - 12 + pulse, rgb(0x9FF6F0));
        fb.setPixel(screenX + 8, base - 12 + pulse, rgb(0x9FF6F0));
        fb.setPixel(screenX - 9, base - 8 - pulse, rgb(0x5FE6DF));
        fb.setPixel(screenX + 9, base - 8 - pulse, rgb(0x5FE6DF));
    }
}

inline void drawMote(Framebuffer &fb, int screenX, int screenY, double time, double seed) {
    int bob = int(std::round(std::sin(time * 3.0 + seed) * 2.0));
    int y = screenY + bob;
    drawGlow(fb, screenX, y, 10, rgb(0xFFB04A), 42);
    int sway = int(std::round(std::sin(time * 5 + seed) * 1.0));
    fb.rect(screenX - 2, y - 1, 4, 4, rgb(0xFF9A3C));
    fb.rect(screenX - 1, y - 4, 2, 3, rgb(0xFFB84D));
    fb.setPixel(screenX + sway, y - 5, rgb(0xFFD36A));
    fb.setPixel(screenX, y - 1, rgb(0xFFF3C4));
    fb.setPixel(screenX, y, rgb(0xFFFFFF));
    fb.setPixel(screenX, y + 1, rgb(0xFFD36A));
    double a = time * 4.4 + seed;
    int ox = int(std::round(std::cos(a) * 7)), oy = int(std::round(std::sin(a * 1.3) * 4));
    fb.setPixel(screenX + ox, y + oy, rgb(0xFFF6D0));
}

inline void drawWorldItem(Framebuffer &fb, ItemKind kind, int screenX, int screenY, double time) {
    int pedY = screenY + 14;
    fb.rect(screenX - 9, pedY, 18, 4, rgb(0x17121F));
    fb.rect(screenX - 8, pedY, 16, 3, rgb(0x393049));
    fb.rect(screenX - 7, pedY, 14, 1, rgb(0x6D5C84));
    fb.rect(screenX - 5, pedY + 4, 10, 2, rgb(0x241D30));
    fb.rect(screenX - 4, pedY + 4, 8, 1, rgb(0x473B5A));
    int bob = int(std::round(std::sin(time * 2.6) * 2.0));
    int cy = screenY + bob;
    if (kind == ItemKind::sword) {
        drawGlow(fb, screenX, cy, 26, rgb(0xFF8A2E), 44);
        fb.rect(screenX - 5, cy - 3, 10, 6, rgb(0x8A3A20));
        fb.rect(screenX - 4, cy - 5, 8, 10, rgb(0xD9652B));
        fb.rect(screenX - 3, cy - 4, 6, 8, rgb(0xFF9B3D));
        fb.rect(screenX - 2, cy - 3, 3, 4, rgb(0xFFD36A));
        fb.rect(screenX - 1, cy - 2, 2, 3, rgb(0xFFF8DC));
        fb.rect(screenX - 6, cy - 1, 1, 3, rgb(0xFFB347));
        fb.rect(screenX + 5, cy - 2, 1, 4, rgb(0xB54A22));
        fb.setPixel(screenX + 1, cy + 2, rgb(0xFFE9A8));
        for (int k = 0; k < 3; ++k) {
            double a = time * 2.4 + double(k) * 2.1;
            int sx = screenX + int(std::round(std::cos(a) * 14));
            int sy = cy + int(std::round(std::sin(a * 1.4) * 6)) - 2;
            fb.blendPixel(sx, sy, rgb(0xFFE9A8), 220);
        }
    } else {
        drawGlow(fb, screenX, cy, 28, rgb(0x62E8F0), 44);
        const int rowWidths[13] = {12, 14, 14, 14, 14, 12, 12, 10, 8, 8, 6, 4, 2};
        for (int i = 0; i < 13; ++i) {
            int w = rowWidths[i];
            int ry = cy - 7 + i;
            int start = screenX - w / 2;
            Pixel c;
            if (i == 0 || i >= 10) c = rgb(0xFFE08A);
            else if (i == 1 || i == 3) c = rgb(0xFFF3C4);
            else if (i == 2 || i == 4) c = rgb(0xE7B04E);
            else if (i >= 7) c = rgb(0xC58A3D);
            else c = rgb(0xFFF3C4);
            fb.rect(start, ry, w, 1, c);
        }
        fb.rect(screenX - 2, cy - 4, 5, 6, rgb(0x2FA8B5));
        fb.rect(screenX - 1, cy - 3, 3, 4, rgb(0x7CFFF0));
        fb.setPixel(screenX, cy - 2, rgb(0xFFFFFF));
        fb.setPixel(screenX + 1, cy - 1, rgb(0xD6FFFB));
        for (int k = 0; k < 4; ++k) {
            double a = time * 1.7 + double(k) * 1.57;
            int sx = screenX + int(std::round(std::cos(a) * 16));
            int sy = cy + int(std::round(std::sin(a * 1.6) * 8)) - 1;
            fb.setPixel(sx, sy, k % 2 == 0 ? rgb(0xFFFFFF) : rgb(0x8DF4FF));
        }
    }
}
