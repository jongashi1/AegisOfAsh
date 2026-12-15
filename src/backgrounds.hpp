// Aegis of Ash — layered parallax backdrops for every zone and the title screen.
#pragma once
#include "core.hpp"
#include "world.hpp"
#include "draw.hpp"

struct ColorStop { double t; Pixel color; };

inline void fillVerticalStops(Framebuffer &fb, std::initializer_list<ColorStop> stops) {
    std::vector<ColorStop> st(stops);
    if (st.size() < 2) return;
    for (int y = 0; y < fb.H; ++y) {
        double t = double(y) / double(fb.H - 1);
        size_t idx = 0;
        while (idx + 1 < st.size() - 1 && t > st[idx + 1].t) ++idx;
        ColorStop a = st[idx], b = st[idx + 1];
        double local = std::max(0.0, std::min(1.0, (t - a.t) / std::max(0.0001, b.t - a.t)));
        fb.hLine(0, y, fb.W, mixColor(a.color, b.color, local));
    }
}

inline void drawStars(Framebuffer &fb, int camX, double time, int count, int seed, int top, int span, Pixel tint) {
    for (int i = 0; i < count; ++i) {
        uint32_t h = hash2(i, seed);
        int bx = int(h % 640);
        int by = top + int((h >> 9) % uint32_t(span));
        int x = ((bx - int(double(camX) * 0.045)) % 520 + 520) % 520 - 20;
        double tw = std::sin(time * (1.2 + double(i % 5) * 0.3) + double(i) * 1.7);
        if (tw < -0.55) continue;
        Pixel c = i % 7 == 0 ? rgb(0xFFE7C4) : tint;
        fb.setPixel(x, by, c);
        if (i % 13 == 0) {
            fb.setPixel(x + 1, by, withAlpha(c, 180));
            fb.setPixel(x - 1, by, withAlpha(c, 150));
            fb.setPixel(x, by + 1, withAlpha(c, 150));
        }
    }
}

inline void drawMoon(Framebuffer &fb, int cx, int cy, int r, Pixel core, Pixel light, Pixel shade, Pixel glow, uint8_t strength = 34) {
    struct Pair { int rr; uint8_t a; };
    Pair halo[3] = {{r * 3 + 26, uint8_t(double(strength) * 0.30)}, {r * 2 + 14, uint8_t(double(strength) * 0.5)}, {r + 8, strength}};
    for (auto &hh : halo) fb.blendCircle(cx, cy, hh.rr, glow, hh.a);
    fb.circle(cx, cy, r + 2, withAlpha(shade, 255));
    fb.circle(cx, cy, r, core);
    for (int deg = 185; deg <= 300; ++deg) {
        double rad = double(deg) * PI / 180.0;
        fb.setPixel(cx + int(std::round(std::cos(rad) * double(r - 1))), cy + int(std::round(std::sin(rad) * double(r - 1))), light);
        if (deg % 3 == 0) fb.setPixel(cx + int(std::round(std::cos(rad) * double(r - 2))), cy + int(std::round(std::sin(rad) * double(r - 2))), light);
    }
    fb.blendCircle(cx + r / 4, cy + r / 5, std::max(2, r / 4), shade, 110);
    fb.blendCircle(cx - r / 3, cy - r / 5, std::max(1, r / 6), shade, 90);
    fb.blendCircle(cx + r / 7, cy - r / 2, std::max(1, r / 8), shade, 70);
    fb.blendCircle(cx - r / 5, cy + r / 3, std::max(1, r / 7), shade, 80);
    fb.setPixel(cx - r - 4, cy - r / 2, rgb(0xFFF4D8));
    fb.setPixel(cx + r + 3, cy + r / 3, rgb(0xFFE8C0));
    fb.setPixel(cx + r / 2, cy - r - 5, rgb(0xFFF4D8));
}

inline void drawCloudBands(Framebuffer &fb, int camX, double time, int yStart, Pixel colorA, Pixel colorB, int seed) {
    for (int band = 0; band < 7; ++band) {
        uint32_t h = hash2(band, seed);
        int baseY = yStart + int(h % 80);
        int len = 70 + int((h >> 8) % 110);
        int drift = int(time * (3.0 + double(band % 3) * 1.5) + double(camX) * 0.06 + double((h >> 16) % 400)) % 700;
        int x = drift - 110;
        Pixel c = band % 2 == 0 ? colorA : colorB;
        fb.blendRect(x, baseY, len, 3, c, 46);
        fb.blendRect(x + 12, baseY - 3, len - 26, 2, c, 34);
        fb.blendRect(x + 24, baseY + 3, len - 40, 2, c, 28);
        fb.blendRect(x - 90 + 700, baseY, len, 3, c, 46);
    }
}

inline void drawHills(Framebuffer &fb, int camX, int camY, int horizon, double parallax, double baseHeight, double amp, Pixel color, double seed) {
    (void)camY;
    double shift = double(camX) * parallax;
    for (int sx = 0; sx < fb.W; ++sx) {
        double wx = double(sx) + shift;
        double h = baseHeight + amp * std::sin(wx * 0.017 + seed) + amp * 0.42 * std::sin(wx * 0.043 + seed * 1.9) + amp * 0.18 * std::sin(wx * 0.09 + seed * 0.7);
        int y = horizon - int(std::round(h));
        if (y < fb.H) fb.vLine(sx, y, fb.H - y, color);
    }
}

inline void drawJaggedPeaks(Framebuffer &fb, int camX, int horizon, double parallax, int baseY, double height, Pixel color, double seed) {
    (void)horizon;
    double shift = double(camX) * parallax;
    for (int sx = 0; sx < fb.W; ++sx) {
        double wx = double(sx) + shift;
        double a = std::fabs(std::sin(wx * 0.012 + seed));
        double b = std::fabs(std::sin(wx * 0.029 + seed * 1.7));
        double c = std::fabs(std::sin(wx * 0.061 + seed * 0.4));
        double h = height * (0.55 * a + 0.3 * b + 0.15 * c);
        int y = baseY - int(std::round(h));
        if (y < fb.H) fb.vLine(sx, y, fb.H - y, color);
    }
}

inline void drawEmbers(Framebuffer &fb, int camX, double time, int count, int seed, Pixel hot, Pixel cool, int minY = 20, int maxY = 262) {
    int span = maxY - minY;
    for (int i = 0; i < count; ++i) {
        uint32_t h = hash2(i, seed);
        int baseX = int(h % 520);
        int offsetY = int((h >> 9) % uint32_t(std::max(1, span)));
        double speed = 10.0 + double((h >> 17) % 17);
        int rise = int(std::fmod(time * speed + double(offsetY), double(span)));
        int y = maxY - rise;
        int sway = int(std::round(std::sin(time * 1.4 + double(i) * 1.3) * 7.0));
        int x = ((baseX + int(double(camX) * 0.28) + sway) % 520 + 520) % 520 - 20;
        double flick = std::sin(time * 6 + double(i) * 2.1);
        Pixel c = flick > 0.2 ? hot : cool;
        fb.blendPixel(x, y, c, uint8_t(90 + int((h >> 24) % 110)));
        if (i % 9 == 0 && flick > 0.4) fb.blendPixel(x, y - 1, hot, 180);
    }
}

inline void drawDustMotes(Framebuffer &fb, int camX, double time, int count, int seed, const std::vector<Pixel> &colors, double speed = 5.0) {
    for (int i = 0; i < count; ++i) {
        uint32_t h = hash2(i, seed);
        int bx = int(h % 500);
        int by = int((h >> 10) % 250);
        int drift = int(std::round(std::sin(time * 0.7 + double(i) * 1.4) * 14 + time * speed));
        int rise = int(std::round(std::fmod(time * 4.0 + double(by), 270.0)));
        int x = ((bx + int(double(camX) * 0.25) + drift) % 520 + 520) % 520 - 20;
        int y = 270 - ((by + rise) % 280) + 5;
        Pixel c = colors[size_t(i) % colors.size()];
        fb.blendPixel(x, y, c, uint8_t(60 + int((h >> 20) % 120)));
    }
}

// MARK: - Silhouette structures

inline void drawTower(Framebuffer &fb, int x, int baseY, int w, int h, Pixel color, std::optional<Pixel> highlight,
                      std::optional<Pixel> lit, bool spire = true, int seed = 0) {
    if (h <= 0 || w <= 0) return;
    fb.rect(x, baseY - h, w, h, color);
    if (highlight) fb.vLine(x, baseY - h, h, *highlight);
    if (spire) {
        int roofH = std::max(8, w * 2);
        for (int row = 0; row < roofH; ++row) {
            double frac = double(roofH - row) / double(roofH);
            int ww = std::max(1, int(std::round(double(w) * frac)));
            fb.rect(x + (w - ww) / 2, baseY - h - row, ww, 1, color);
        }
        fb.rect(x + w / 2, baseY - h - roofH - 5, 1, 5, color);
        if (highlight) fb.pxSet(x + w / 2 + 1, baseY - h - roofH - 3, *highlight);
    } else {
        for (int cx = 0; cx < w; cx += 5) fb.rect(x + cx, baseY - h - 3, 3, 3, color);
    }
    if (lit) {
        uint32_t hh = hash2(x, baseY + seed);
        int wx = x + 3 + int(hh % uint32_t(std::max(1, w - 6)));
        int wy = baseY - h + 8 + int((hh >> 5) % uint32_t(std::max(1, h / 3)));
        if (wx > x + 1 && wx < x + w - 2) {
            fb.rect(wx, wy, 2, 3, *lit);
            fb.blendRect(wx - 2, wy - 2, 6, 7, *lit, 22);
        }
    }
}

inline void drawRuinArch(Framebuffer &fb, int x, int baseY, int w, int h, int thickness, Pixel color, std::optional<Pixel> highlight) {
    int pillarH = h - w / 2;
    fb.rect(x, baseY - pillarH, thickness, pillarH, color);
    fb.rect(x + w - thickness, baseY - pillarH, thickness, pillarH, color);
    if (highlight) {
        fb.vLine(x, baseY - pillarH, pillarH, *highlight);
        fb.vLine(x + w - thickness, baseY - pillarH, pillarH, *highlight);
    }
    int cx = x + w / 2, cy = baseY - pillarH;
    int rx = w / 2, ry = std::max(6, w / 3);
    for (int deg = 0; deg <= 180; ++deg) {
        double rad = double(deg) * PI / 180.0;
        for (int t = 0; t < thickness; ++t) {
            double rr = double(rx - t) / double(rx);
            int px2 = cx + int(std::round(std::cos(rad) * double(rx - t)));
            int py2 = cy - int(std::round(std::sin(rad) * double(ry) * rr));
            fb.setPixel(px2, py2, color);
        }
        if (highlight) {
            int px3 = cx + int(std::round(std::cos(rad) * double(rx - thickness)));
            int py3 = cy - int(std::round(std::sin(rad) * double(ry - thickness)));
            fb.setPixel(px3, py3, *highlight);
        }
    }
    fb.rect(cx - 2, cy - ry - 2, 4, 5, color);
}

inline void drawPillarAndArch(Framebuffer &fb, int x, int topY, int bottomY, int pillarW, Pixel color, Pixel highlight, int archSpan, bool broken = false) {
    if (broken) {
        int capY = topY + 62;
        fb.rect(x, capY, pillarW, bottomY - capY, color);
        fb.rect(x, capY, pillarW / 2, 6, color);
        fb.rect(x + pillarW / 2, capY + 4, pillarW / 2, 5, color);
        fb.vLine(x, capY + 6, bottomY - capY - 6, highlight);
        return;
    }
    fb.rect(x, topY, pillarW, bottomY - topY, color);
    fb.vLine(x, topY, bottomY - topY, highlight);
    fb.vLine(x + pillarW - 1, topY, bottomY - topY, highlight);
    fb.rect(x - 3, topY - 4, pillarW + 6, 5, color);
    fb.rect(x - 3, bottomY - 6, pillarW + 6, 6, color);
    fb.hLine(x - 2, topY - 4, pillarW + 4, highlight);
    fb.hLine(x - 2, bottomY - 6, pillarW + 4, highlight);
    int cx = x + pillarW + archSpan / 2, cy = topY + 2;
    double rx = double(archSpan) / 2.0, ry = std::min(double(archSpan) * 0.42, 44.0);
    int steps = std::max(12, archSpan);
    for (int s = 0; s <= steps; ++s) {
        double t = double(s) / double(steps);
        double rad = PI * t;
        int ax = int(std::round(double(cx) - std::cos(rad) * rx));
        int ay = int(std::round(double(cy) - std::sin(rad) * ry));
        fb.rect(ax, ay - 5, 3, 8, color);
        if (s % 4 == 0) fb.setPixel(ax, ay - 5, highlight);
    }
}

// MARK: - Zone backgrounds

inline void drawGatehouseBackground(Framebuffer &fb, int camX, int camY, double time) {
    fillVerticalStops(fb, {{0.00, rgb(0x0C0A1F)}, {0.26, rgb(0x181333)}, {0.48, rgb(0x2D1C49)}, {0.64, rgb(0x5A2E56)}, {0.76, rgb(0x9A4755)}, {0.86, rgb(0x4A2747)}, {1.0, rgb(0x241731)}});
    drawStars(fb, camX, time, 70, 11, 6, 150, rgb(0xC7C1E8));
    drawMoon(fb, 372 - int(double(camX) * 0.035), 64, 21, rgb(0xFFE2A8), rgb(0xFFF8E0), rgb(0xD99468), rgb(0xFF9B5A), 34);
    drawCloudBands(fb, camX, time, 92, rgb(0xEA8E6A), rgb(0x8A547E), 5);
    int horizon = 192 - int(double(camY - 322) * 0.18);
    drawHills(fb, camX, camY, horizon, 0.10, 38, 14, rgb(0x2C1E46), 0.7);
    int farShift = int(double(camX) * 0.17) % 280;
    for (int k = -1; k <= 2; ++k) {
        int baseX = k * 280 - farShift, baseY = horizon - 26;
        fb.rect(baseX + 30, baseY - 26, 162, 30, rgb(0x1D1331));
        for (int mx = 30; mx < 192; mx += 8) fb.rect(baseX + mx, baseY - 31, 5, 5, rgb(0x1D1331));
        drawTower(fb, baseX + 22, baseY + 4, 22, 64, rgb(0x1B112E), rgb(0x2A1B43), rgb(0xFFB25C), true, k);
        drawTower(fb, baseX + 92, baseY + 4, 28, 86, rgb(0x190F2B), rgb(0x2A1B43), rgb(0xFFB25C), true, k + 4);
        drawTower(fb, baseX + 156, baseY + 4, 22, 58, rgb(0x1B112E), rgb(0x2A1B43), rgb(0xFFB25C), true, k + 9);
    }
    drawHills(fb, camX, camY, horizon + 30, 0.22, 26, 11, rgb(0x211536), 2.4);
    int midShift = int(double(camX) * 0.42) % 290;
    for (int k = -1; k <= 2; ++k) {
        int bx = k * 290 - midShift;
        fb.rect(bx + 20, horizon + 30, 118, 60, rgb(0x180F28));
        for (int mx = 20; mx < 136; mx += 9) fb.rect(bx + mx, horizon + 25, 5, 6, rgb(0x180F28));
        drawRuinArch(fb, bx + 150, horizon + 62, 84, 106, 11, rgb(0x160E26), rgb(0x261A3B));
        fb.rect(bx + 244, horizon + 52, 34, 38, rgb(0x160E26));
        fb.rect(bx + 258, horizon + 44, 18, 10, rgb(0x160E26));
    }
    for (int i = 0; i < 5; ++i) {
        int y = horizon + 32 + i * 10;
        int drift = int(std::round(std::sin(time * 0.4 + double(i) * 1.3) * 16));
        fb.blendRect(-20 + drift, y, 280, 3, rgb(0xE59B8A), 14);
        fb.blendRect(190 - drift, y + 4, 300, 3, rgb(0xBF87B0), 12);
    }
    drawEmbers(fb, camX, time, 26, 31, rgb(0xFFD08A), rgb(0xFF8A4A), 80, 260);
}

inline void drawCatacombsBackground(Framebuffer &fb, int camX, int camY, double time) {
    (void)camY;
    fillVerticalStops(fb, {{0.00, rgb(0x06050F)}, {0.25, rgb(0x0B0A19)}, {0.55, rgb(0x131026)}, {0.82, rgb(0x19152F)}, {1.0, rgb(0x0C0A18)}});
    for (int y = 12; y < 270; y += 16) {
        fb.blendHLine(0, y, fb.W, rgb(0x2A2548), 38);
        int off = ((y / 16) % 2) * 14;
        for (int x = -off; x < fb.W; x += 28) {
            int hx = ((x + int(double(camX) * 0.12)) % 40 + 40) % 40;
            if (hx < 20) fb.blendRect(x, y, 1, 16, rgb(0x2A2548), 30);
        }
    }
    int farShift = int(double(camX) * 0.25) % 150;
    for (int k = -1; k <= 4; ++k) {
        int bx = k * 150 - farShift;
        drawRuinArch(fb, bx + 28, 280, 94, 190, 12, rgb(0x110E23), rgb(0x1B1733));
    }
    int midShift = int(double(camX) * 0.52) % 210;
    for (int k = -1; k <= 3; ++k) {
        int bx = k * 210 - midShift;
        bool broken = (k % 2 == 0);
        drawPillarAndArch(fb, bx + 28, 18, 280, 26, rgb(0x1D1834), rgb(0x30294F), 156, broken);
    }
    int chainShift = int(double(camX) * 0.58) % 170;
    for (int k = -1; k <= 4; ++k) {
        int bx = k * 170 - chainShift + 90;
        int len = 60 + int(hash2(k + 7, 44) % 60);
        fb.vLine(bx, 0, len, rgb(0x2B2645));
        for (int cy = 4; cy < len; cy += 7) {
            fb.rect(bx - 1, cy, 3, 3, rgb(0x3A3458));
            fb.setPixel(bx, cy + 1, rgb(0x141126));
        }
        fb.rect(bx - 2, len, 5, 2, rgb(0x3A3458));
        fb.setPixel(bx - 2, len + 2, rgb(0x3A3458));
    }
    int nearShift = int(double(camX) * 0.72) % 230;
    for (int k = -1; k <= 3; ++k) {
        int bx = k * 230 - nearShift, gy = 246;
        fb.circle(bx + 70, gy - 8, 5, rgb(0x2E2B47));
        fb.rect(bx + 66, gy - 5, 8, 4, rgb(0x2E2B47));
        fb.setPixel(bx + 68, gy - 9, rgb(0x0F0D1E));
        fb.setPixel(bx + 72, gy - 9, rgb(0x0F0D1E));
        fb.rect(bx + 58, gy - 3, 13, 2, rgb(0x2A2742));
        fb.rect(bx + 78, gy - 4, 10, 2, rgb(0x2A2742));
        int gx = bx + 150;
        drawGlow(fb, gx, gy - 2, 28, rgb(0x3A9C98), 26);
        for (int j = 0; j < 7; ++j) {
            int mx = gx - 16 + j * 5 + int(hash2(j, k + 3) % 3);
            int mh = 2 + int(hash2(j, k + 9) % 5);
            fb.rect(mx, gy - mh, 2, mh, rgb(0x3E8A86));
            fb.setPixel(mx, gy - mh, rgb(0x7ED8C8));
        }
    }
    for (int i = 0; i < 4; ++i) {
        int drift = int(std::round(std::sin(time * 0.3 + double(i)) * 20));
        fb.blendRect(-30 + drift + i * 16, 214 + i * 11, 320, 4, rgb(0x44608A), 10);
        fb.blendRect(200 - drift, 222 + i * 9, 300, 3, rgb(0x6A7AA8), 8);
    }
    drawDustMotes(fb, camX, time, 34, 71, {rgb(0x8FD8CC), rgb(0xB9B3E0), rgb(0xE6B06A), rgb(0x6A9BA0)}, 3.0);
}

inline void drawRampartsBackground(Framebuffer &fb, int camX, int camY, double time) {
    fillVerticalStops(fb, {{0.00, rgb(0x160C28)}, {0.25, rgb(0x321741)}, {0.48, rgb(0x65284A)}, {0.64, rgb(0xA24045)}, {0.78, rgb(0xDB7549)}, {0.90, rgb(0x70324A)}, {1.0, rgb(0x2A1830)}});
    drawStars(fb, camX, time, 26, 23, 4, 100, rgb(0xE0C6E0));
    int sunX = 96 - int(double(camX) * 0.03);
    drawMoon(fb, sunX, 118, 25, rgb(0xFFE6A8), rgb(0xFFF7DA), rgb(0xE9975C), rgb(0xFF8A4A), 38);
    drawCloudBands(fb, camX, time, 70, rgb(0xFFB36A), rgb(0xA8506E), 14);
    int horizon = 198 - int(double(camY - 322) * 0.18);
    drawJaggedPeaks(fb, camX, horizon, 0.08, horizon + 22, 98, rgb(0x3D1E44), 0.8);
    drawJaggedPeaks(fb, camX, horizon, 0.13, horizon + 36, 68, rgb(0x2E1638), 2.1);
    int keepShift = int(double(camX) * 0.19) % 420;
    for (int k = -1; k <= 1; ++k) {
        int bx = k * 420 - keepShift + 250, baseY = horizon - 14;
        fb.rect(bx - 24, baseY - 22, 92, 26, rgb(0x251232));
        for (int mx = -24; mx < 68; mx += 8) fb.rect(bx + mx, baseY - 27, 5, 5, rgb(0x251232));
        drawTower(fb, bx - 28, baseY + 2, 20, 54, rgb(0x21102E), rgb(0x3A1C42), rgb(0xFFC06A), true, k + 2);
        drawTower(fb, bx + 6, baseY + 2, 24, 78, rgb(0x1E0E2B), rgb(0x3A1C42), rgb(0xFFC06A), true, k + 6);
        drawTower(fb, bx + 44, baseY + 2, 18, 48, rgb(0x21102E), rgb(0x3A1C42), rgb(0xFFC06A), true, k + 11);
    }
    drawHills(fb, camX, camY, horizon + 28, 0.22, 24, 12, rgb(0x241330), 3.6);
    int wallShift = int(double(camX) * 0.4) % 300;
    for (int k = -1; k <= 2; ++k) {
        int bx = k * 300 - wallShift, baseY = horizon + 56;
        fb.rect(bx + 10, baseY - 30, 96, 70, rgb(0x1B0E27));
        for (int mx = 10; mx < 106; mx += 9) fb.rect(bx + mx, baseY - 36, 5, 6, rgb(0x1B0E27));
        fb.hLine(bx + 10, baseY - 30, 96, rgb(0x321B3C));
        fb.rect(bx + 70, baseY - 26, 14, 14, rgb(0x12091C));
        int poleX = bx + 134;
        fb.rect(poleX, baseY - 90, 2, 88, rgb(0x160C22));
        int wave = int(std::round(std::sin(time * 2.6 + double(k)) * 3));
        fb.rect(poleX + 2, baseY - 88, 30, 21, rgb(0x7B2439));
        fb.rect(poleX + 2, baseY - 88, 30, 3, rgb(0xB13A46));
        for (int i = 0; i < 4; ++i) fb.rect(poleX + 30 + wave / 2, baseY - 85 + i * 5, 4 - (i % 2), 4, rgb(0x5A1A31));
        fb.rect(poleX + 13, baseY - 82, 5, 9, rgb(0xD8A552));
        fb.rect(poleX + 11, baseY - 79, 9, 2, rgb(0xD8A552));
        fb.rect(poleX + 14, baseY - 76, 3, 4, rgb(0xB9873E));
        drawRuinArch(fb, bx + 186, baseY + 22, 72, 92, 10, rgb(0x180C24), rgb(0x2D1838));
    }
    for (int i = 0; i < 5; ++i) {
        int y = horizon + 30 + i * 10;
        int drift = int(std::round(std::sin(time * 0.45 + double(i) * 1.1) * 18));
        fb.blendRect(-20 + drift, y, 300, 3, rgb(0xF2A47A), 15);
        fb.blendRect(200 - drift, y + 4, 300, 3, rgb(0xD28A9E), 11);
    }
    drawEmbers(fb, camX, time, 32, 53, rgb(0xFFE0A0), rgb(0xFF8A4A), 70, 262);
}

inline void drawReliquaryBackground(Framebuffer &fb, int camX, int camY, double time) {
    fillVerticalStops(fb, {{0.00, rgb(0x040C15)}, {0.24, rgb(0x081724)}, {0.52, rgb(0x0C2231)}, {0.80, rgb(0x113041)}, {1.0, rgb(0x081520)}});
    for (int y = 10; y < 270; y += 20) {
        fb.blendHLine(0, y, fb.W, rgb(0x1E4C5C), 28);
        int off = ((y / 20) % 2) * 16;
        for (int x = -off; x < fb.W; x += 34) {
            int hx = ((x + int(double(camX) * 0.1)) % 46 + 46) % 46;
            if (hx < 23) fb.blendRect(x, y, 1, 20, rgb(0x1E4C5C), 24);
        }
    }
    int winShift = int(double(camX) * 0.2) % 180;
    for (int k = -1; k <= 3; ++k) {
        int bx = k * 180 - winShift, cx = bx + 88;
        drawGlow(fb, cx, 96, 65, rgb(0x2A9AA8), 22);
        int wTop = 34, wBot = 164, half = 22;
        for (int y = wTop; y <= wBot; ++y) {
            int hw;
            if (y < wTop + 36) { double t = double(y - wTop) / 36.0; hw = std::max(2, int(std::round(double(half) * t))); }
            else hw = half;
            fb.rect(cx - hw - 3, y, hw * 2 + 6, 1, rgb(0x0D2531));
            for (int x = -hw; x <= hw; ++x) {
                int u = (x + y) / 6, v = (x - y) / 6;
                bool border = ((x + y) % 6 == 0) || ((x - y) % 6 == 0);
                Pixel c;
                if (border) c = rgb(0x0A1D29);
                else if (u % 5 == 0) c = rgb(0xD8B25E);
                else if (v % 4 == 0) c = rgb(0x2C8996);
                else if (u % 2 == 0) c = rgb(0x1B586A);
                else c = rgb(0x247987);
                fb.setPixel(cx + x, y, c);
            }
        }
        fb.rect(cx - 1, wTop + 12, 2, wBot - wTop - 12, rgb(0x0A1B26));
        fb.rect(cx - half, 104, half * 2, 2, rgb(0x0A1B26));
        fb.rect(cx - half, 136, half * 2, 2, rgb(0x0A1B26));
        fb.rect(cx - half - 6, wBot, half * 2 + 12, 4, rgb(0x183C4A));
        fb.hLine(cx - half - 6, wBot, half * 2 + 12, rgb(0x2E6675));
    }
    int midShift = int(double(camX) * 0.5) % 200;
    for (int k = -1; k <= 3; ++k) {
        int bx = k * 200 - midShift;
        drawPillarAndArch(fb, bx + 24, 10, 280, 28, rgb(0x102D3A), rgb(0x1F4B5B), 148);
        int lx = bx + 112;
        int sway = int(std::round(std::sin(time * 1.1 + double(k)) * 2));
        fb.vLine(lx + sway, 0, 44, rgb(0x214A58));
        fb.rect(lx + sway - 3, 44, 7, 7, rgb(0x0B1F2A));
        fb.rect(lx + sway - 2, 45, 5, 5, rgb(0x2E8996));
        fb.rect(lx + sway - 1, 46, 3, 3, rgb(0xB8FFF5));
        drawGlow(fb, lx + sway, 48, 24, rgb(0x5FE3DA), 30);
    }
    const double sigX[3] = {62.0 * 16, 69.5 * 16, 76.0 * 16};
    const int sigY[3] = {122, 100, 116};
    const int sigR[3] = {30, 22, 26};
    for (int i = 0; i < 3; ++i) {
        int sx = int(sigX[i] * 0.72 - double(camX) * 0.62);
        int sy = sigY[i] - int(double(camY - 402) * 0.35);
        if (sx < -50 || sx > fb.W + 50) continue;
        uint8_t pulse = uint8_t(70 + int((std::sin(time * 2.2 + double(i) * 1.4) + 1) * 30));
        int R = sigR[i];
        fb.blendCircle(sx, sy, R + 8, rgb(0x4FD8D0), 10);
        fb.blendRing(sx, sy, R, rgb(0x7DECE2), pulse);
        fb.blendRing(sx, sy, R - 6, rgb(0xD6B866), uint8_t(double(pulse) * 0.65));
        for (int k = 0; k < 6; ++k) {
            double a = time * 0.5 * (i % 2 == 0 ? 1 : -1) + double(k) * PI / 3 + double(i);
            fb.setPixel(sx + int(std::round(std::cos(a) * double(R))), sy + int(std::round(std::sin(a) * double(R))), rgb(0xE6FFFA));
            fb.setPixel(sx + int(std::round(std::cos(a + 0.35) * double(R - 3))), sy + int(std::round(std::sin(a + 0.35) * double(R - 3))), rgb(0x7DECE2));
        }
        fb.rect(sx - 2, sy - 4, 4, 8, withAlpha(rgb(0x8DF4E8), pulse));
        fb.rect(sx - 4, sy - 2, 8, 4, withAlpha(rgb(0xD6B866), pulse));
        fb.rect(sx - 1, sy - 1, 2, 2, rgb(0xFFFFFF));
    }
    for (int i = 0; i < 5; ++i) {
        int drift = int(std::round(std::sin(time * 0.35 + double(i) * 1.7) * 22));
        fb.blendRect(-20 + drift, 214 + i * 10, 310, 3, rgb(0x49B8C2), 12);
        fb.blendRect(190 - drift, 222 + i * 9, 320, 3, rgb(0x86E8E2), 9);
    }
    drawDustMotes(fb, camX, time, 38, 97, {rgb(0x8DF4E8), rgb(0xF2D78A), rgb(0xB7FFF7), rgb(0x4FBAC4)}, 4.0);
}

inline void drawApproachBackground(Framebuffer &fb, int camX, int camY, double time) {
    fillVerticalStops(fb, {{0.00, rgb(0x0A0718)}, {0.24, rgb(0x181029)}, {0.48, rgb(0x321435)}, {0.66, rgb(0x5C1D3D)}, {0.80, rgb(0x93303F)}, {0.90, rgb(0x5A2239)}, {1.0, rgb(0x23142B)}});
    drawStars(fb, camX, time, 40, 37, 4, 120, rgb(0xD9B6D8));
    int moonX = 386 - int(double(camX) * 0.035);
    drawMoon(fb, moonX, 64, 23, rgb(0xFFB06A), rgb(0xFFE4B8), rgb(0xB6464A), rgb(0xFF5A4A), 36);
    fb.blendCircle(moonX + 9, 59, 18, rgb(0x160D26), 150);
    drawCloudBands(fb, camX, time, 86, rgb(0xD0636A), rgb(0x74386A), 27);
    int horizon = 194 - int(double(camY - 322) * 0.18);
    drawHills(fb, camX, camY, horizon, 0.10, 32, 12, rgb(0x281538), 1.9);
    int farShift = int(double(camX) * 0.17) % 330;
    for (int k = -1; k <= 2; ++k) {
        int bx = k * 330 - farShift + 120, baseY = horizon - 8;
        fb.rect(bx, baseY - 34, 150, 42, rgb(0x1B0F2A));
        for (int mx = 0; mx < 150; mx += 8) fb.rect(bx + mx, baseY - 39, 5, 6, rgb(0x1B0F2A));
        drawTower(fb, bx - 10, baseY + 6, 24, 62, rgb(0x190D28), rgb(0x2F1A40), rgb(0xFF7A5C), true, k + 1);
        drawTower(fb, bx + 52, baseY + 6, 32, 100, rgb(0x170C26), rgb(0x2F1A40), rgb(0xFF7A5C), true, k + 5);
        drawTower(fb, bx + 124, baseY + 6, 22, 54, rgb(0x190D28), rgb(0x2F1A40), rgb(0xFF7A5C), true, k + 8);
        fb.rect(bx + 64, baseY - 150, 8, 56, rgb(0x170C26));
        for (int row = 0; row < 28; ++row) {
            int ww = std::max(1, int(std::round(double(8) * double(28 - row) / 28.0)));
            fb.rect(bx + 68 - ww / 2, baseY - 150 - row, ww, 1, rgb(0x170C26));
        }
        fb.pxSet(bx + 67, baseY - 180, rgb(0xFF8A5A));
    }
    drawHills(fb, camX, camY, horizon + 30, 0.21, 22, 12, rgb(0x21122F), 3.1);
    int midShift = int(double(camX) * 0.4) % 250;
    for (int k = -1; k <= 2; ++k) {
        int bx = k * 250 - midShift, baseY = horizon + 62;
        for (int pi = 0; pi < 2; ++pi) {
            int px = bx + 20 + pi * 150;
            fb.rect(px, 20, 26, baseY + 20, rgb(0x140B21));
            fb.rect(px - 4, 76, 34, 7, rgb(0x140B21));
            fb.rect(px - 4, baseY + 6, 34, 10, rgb(0x140B21));
            fb.vLine(px, 82, baseY - 76, rgb(0x261733));
            fb.vLine(px - 4, 76, 7, rgb(0x2A1938));
            int wave = int(std::round(std::sin(time * 2.2 + double(k + pi)) * 3));
            fb.rect(px + 6, 100, 14, 34, rgb(0x5C1730));
            fb.rect(px + 6, 100, 14, 3, rgb(0xB4384A));
            fb.rect(px + 12 + wave / 2, 134, 7, 8, rgb(0x451027));
            fb.rect(px + 10, 112, 6, 10, rgb(0xC79A4B));
            fb.rect(px + 8, 115, 10, 3, rgb(0xC79A4B));
            fb.rect(px + 11, 118, 4, 5, rgb(0x8E6A36));
        }
        int ax = bx + 50, aw = 120;
        for (int row = 0; row < 34; ++row) {
            double t = double(row) / 34.0;
            int hw = int(std::round(double(aw / 2) * (1.0 - t)));
            fb.rect(ax + aw / 2 - hw, 96 + row, hw * 2, 3, rgb(0x140B21));
        }
    }
    for (int i = 0; i < 5; ++i) {
        int y = horizon + 32 + i * 10;
        int drift = int(std::round(std::sin(time * 0.4 + double(i) * 1.5) * 18));
        fb.blendRect(-20 + drift, y, 300, 3, rgb(0xD26A78), 14);
        fb.blendRect(200 - drift, y + 4, 300, 3, rgb(0x8A4A8A), 11);
    }
    drawEmbers(fb, camX, time, 36, 63, rgb(0xFFD08A), rgb(0xFF6B4A), 70, 262);
}

inline void drawThroneBackground(Framebuffer &fb, int camX, int camY, double time, bool bossActive, int bossPhase) {
    (void)bossActive;
    bool hot = bossPhase == 2;
    if (hot) fillVerticalStops(fb, {{0.00, rgb(0x150812)}, {0.3, rgb(0x27101F)}, {0.6, rgb(0x3A1428)}, {0.85, rgb(0x4C182B)}, {1.0, rgb(0x220D1A)}});
    else fillVerticalStops(fb, {{0.00, rgb(0x0D0817)}, {0.3, rgb(0x1A0D25)}, {0.6, rgb(0x28112E)}, {0.85, rgb(0x351534)}, {1.0, rgb(0x190B20)}});
    int cx = camX, cy = camY, floorY = 480 - cy;
    int winCX = int(std::round(1464 - double(cx)));
    int winTop = 42 - int(double(cy - 284) * 0.45);
    int winBot = floorY - 22;
    if (winCX > -120 && winCX < fb.W + 120 && winBot > winTop + 30) {
        int archH = 58, halfW = 60;
        drawGlow(fb, winCX, (winTop + winBot) / 2 + 10, 120, hot ? rgb(0xFF5A35) : rgb(0x8A3FA0), 26);
        for (int y = winTop; y <= winBot; ++y) {
            int hw;
            if (y < winTop + archH) { double t = double(y - winTop) / double(archH); hw = std::max(2, int(std::round(double(halfW) * std::pow(t, 0.72)))); }
            else hw = halfW;
            int frame = 7;
            fb.rect(winCX - hw - frame, y, hw * 2 + frame * 2, 1, y % 3 == 0 ? rgb(0x22132D) : rgb(0x1B0F25));
            if (y == winTop + archH || y == winTop + archH + 1) fb.rect(winCX - hw - frame, y, hw * 2 + frame * 2, 1, rgb(0x3A2345));
            for (int x = -hw; x <= hw; ++x) {
                int u = x + (y - winTop), v = x - (y - winTop);
                bool border = (std::abs((u % 12 + 12) % 12 - 6) >= 5) || (std::abs((v % 12 + 12) % 12 - 6) >= 5);
                double depth = double(y - winTop) / double(std::max(1, winBot - winTop));
                Pixel c;
                if (border) c = rgb(0x160C20);
                else {
                    uint32_t hsh = hash2(((x + 200) / 16), ((y - winTop) / 18));
                    int pick = int(hsh % 6);
                    const Pixel hotPal[6] = {rgb(0xA8203C), rgb(0xD2344A), rgb(0xFF6A35), rgb(0xFF9B45), rgb(0x6A1E52), rgb(0xFFC46A)};
                    const Pixel coolPal[6] = {rgb(0x7A2548), rgb(0xA62B4E), rgb(0xC84558), rgb(0xE07A4A), rgb(0x452A6E), rgb(0xD6A15A)};
                    c = hot ? hotPal[pick] : coolPal[pick];
                    double brightness = std::max(0.0, 1.0 - std::fabs(double(x)) / double(halfW)) * (0.55 + 0.45 * (1 - depth));
                    if (brightness > 0.55) c = mixColor(c, rgb(0xFFE6B0), 0.35);
                }
                fb.setPixel(winCX + x, y, c);
            }
        }
        for (int mx : {-36, -12, 12, 36}) {
            fb.rect(winCX + mx, winTop + 36, 3, winBot - winTop - 36, rgb(0x160C20));
            fb.vLine(winCX + mx, winTop + 38, winBot - winTop - 38, rgb(0x33203F));
        }
        for (int my = winTop + archH + 18; my < winBot; my += 34) {
            fb.rect(winCX - halfW, my, halfW * 2, 3, rgb(0x160C20));
            fb.hLine(winCX - halfW, my, halfW * 2, rgb(0x33203F));
        }
        fb.rect(winCX - 5, winTop + 76, 11, 11, rgb(0x160C20));
        fb.rect(winCX - 3, winTop + 78, 7, 7, hot ? rgb(0xFFD36A) : rgb(0xD6A15A));
        fb.rect(winCX - 1, winTop + 80, 3, 3, hot ? rgb(0xFFFFFF) : rgb(0xFFE8C0));
        fb.rect(winCX - halfW - 12, winBot, halfW * 2 + 24, 4, rgb(0x2B1837));
        fb.hLine(winCX - halfW - 12, winBot, halfW * 2 + 24, rgb(0x492E59));
        fb.blendRect(winCX - 46, winBot, 92, 12, hot ? rgb(0xFF7A4A) : rgb(0xB25A8A), 20);
    }
    for (int pillarWorldX : {1306, 1622}) {
        int px = int(std::round(double(pillarWorldX) - double(cx)));
        int top = 58 - int(double(cy - 284) * 0.45);
        if (px < -40 || px > fb.W + 40) continue;
        fb.rect(px, top, 26, floorY - top + 10, rgb(0x1A0F25));
        fb.rect(px - 4, top + 40, 34, 6, rgb(0x281736));
        fb.rect(px - 5, floorY - 64, 36, 8, rgb(0x281736));
        fb.vLine(px, top, floorY - top, rgb(0x3A2448));
        fb.vLine(px + 25, top, floorY - top, rgb(0x0F0817));
        fb.vLine(px - 4, top + 40, 6, rgb(0x4A2F5A));
        for (int row = 0; row < 24; ++row) {
            int hw = int(std::round(double(10) * double(24 - row) / 24.0));
            fb.rect(px + 13 - hw, top - row, hw * 2, 1, rgb(0x1A0F25));
        }
    }
    const int banners[2] = {1362, 1572};
    for (int i = 0; i < 2; ++i) {
        int bx = int(std::round(double(banners[i]) - double(cx)));
        if (bx < -40 || bx > fb.W + 40) continue;
        int top = 74 - int(double(cy - 284) * 0.45);
        int wave = int(std::round(std::sin(time * 2.0 + double(i) * 1.7) * 3));
        fb.rect(bx - 16, top - 4, 34, 4, rgb(0x2C1A39));
        fb.rect(bx - 12, top, 26, 62, rgb(0x5E1830));
        fb.rect(bx - 12, top, 26, 5, rgb(0xA82D46));
        fb.rect(bx - 12, top, 3, 62, rgb(0x7A203C));
        fb.rect(bx + 10, top, 4, 62, rgb(0x3E1025));
        fb.rect(bx - 10 + wave, top + 62, 8, 8, rgb(0x4A1228));
        fb.rect(bx + 2 + wave, top + 62, 8, 12, rgb(0x3E1025));
        fb.rect(bx - 2 + wave, top + 64, 5, 5, rgb(0x5E1830));
        fb.rect(bx - 7, top + 22, 16, 3, rgb(0xD6A755));
        fb.rect(bx - 7, top + 22, 3, 10, rgb(0xD6A755));
        fb.rect(bx + 6, top + 22, 3, 10, rgb(0xD6A755));
        fb.rect(bx - 2, top + 22, 3, 10, rgb(0xD6A755));
        fb.rect(bx - 8, top + 30, 18, 2, rgb(0xB8863E));
        fb.px(bx + 1, top + 35, hot ? rgb(0xFFE08A) : rgb(0xFFC46A));
    }
    int tx = int(std::round(1608 - double(cx)));
    if (tx > -100 && tx < fb.W + 100) {
        int base = floorY;
        drawGlow(fb, tx, base - 46, 58, hot ? rgb(0xFF5A2E) : rgb(0x8A3FA0), hot ? 36 : 24);
        fb.rect(tx - 34, base - 6, 68, 6, rgb(0x130B1C));
        fb.rect(tx - 28, base - 10, 56, 5, rgb(0x21132F));
        fb.rect(tx - 28, base - 10, 56, 1, rgb(0x3D2850));
        fb.rect(tx - 20, base - 86, 40, 78, rgb(0x0D0816));
        fb.rect(tx - 17, base - 84, 34, 74, rgb(0x241531));
        fb.rect(tx - 12, base - 78, 24, 52, rgb(0x3B1B36));
        fb.rect(tx - 8, base - 74, 16, 44, rgb(0x551F36));
        const int sp[5][2] = {{-17, 14}, {-8, 24}, {0, 32}, {8, 24}, {17, 14}};
        for (auto &spike : sp) {
            int dx = spike[0], h = spike[1];
            fb.rect(tx + dx - 2, base - 86 - h, 4, h + 2, rgb(0x0D0816));
            fb.rect(tx + dx - 1, base - 86 - h + 1, 2, h, rgb(0x3D2850));
            fb.px(tx + dx, base - 88 - h, hot ? rgb(0xFF9B3D) : rgb(0xC44A79));
            fb.px(tx + dx, base - 89 - h, hot ? rgb(0xFFE08A) : rgb(0x8A3FA0));
        }
        fb.rect(tx - 27, base - 44, 11, 8, rgb(0x0D0816));
        fb.rect(tx - 26, base - 43, 8, 5, rgb(0x3D2850));
        fb.rect(tx + 16, base - 44, 11, 8, rgb(0x0D0816));
        fb.rect(tx + 18, base - 43, 8, 5, rgb(0x3D2850));
        fb.rect(tx - 25, base - 38, 6, 32, rgb(0x1A0F25));
        fb.rect(tx + 19, base - 38, 6, 32, rgb(0x1A0F25));
        fb.rect(tx - 5, base - 64, 10, 10, rgb(0x0D0816));
        fb.rect(tx - 4, base - 63, 8, 8, hot ? rgb(0xFF7A35) : rgb(0xC44A79));
        fb.rect(tx - 2, base - 61, 4, 4, hot ? rgb(0xFFE9B0) : rgb(0xF2C36A));
        int fl1 = int(std::round(std::sin(time * 14) * 1.2));
        fb.rect(tx - 24, base - 50, 5, 6, rgb(0x1A0F25));
        fb.rect(tx - 23, base - 54, 3, 4, rgb(0xC4453C));
        fb.rect(tx - 23 + (fl1 > 0 ? 0 : 1), base - 58, 2, 4, hot ? rgb(0xFFB347) : rgb(0xE0604A));
        fb.setPixel(tx - 22, base - 59, rgb(0xFFE9B0));
        fb.rect(tx + 20, base - 50, 5, 6, rgb(0x1A0F25));
        fb.rect(tx + 21, base - 54, 3, 4, rgb(0xC4453C));
        fb.rect(tx + 21 + (fl1 > 0 ? 1 : 0), base - 58, 2, 4, hot ? rgb(0xFFB347) : rgb(0xE0604A));
        fb.setPixel(tx + 23, base - 59, rgb(0xFFE9B0));
        drawGlow(fb, tx - 22, base - 55, 14, hot ? rgb(0xFF7A3C) : rgb(0xE0604A), 34);
        drawGlow(fb, tx + 22, base - 55, 14, hot ? rgb(0xFF7A3C) : rgb(0xE0604A), 34);
    }
    if (floorY > 0 && floorY < fb.H) fb.blendRect(0, floorY - 18, fb.W, 18, hot ? rgb(0xFF5A2E) : rgb(0x8A3FA0), hot ? 16 : 10);
    drawEmbers(fb, camX, time, hot ? 46 : 30, 83, hot ? rgb(0xFFE0A0) : rgb(0xFFC46A), hot ? rgb(0xFF6B35) : rgb(0xC44A79), 40, std::max(120, floorY));
    if (hot) fb.blendRect(0, 0, fb.W, fb.H, rgb(0xFF3A22), uint8_t(10 + int((std::sin(time * 5) + 1) * 5)));
}

inline void drawZoneBackground(Framebuffer &fb, Zone zone, int camX, int camY, double time, bool bossActive, int bossPhase) {
    switch (zone) {
        case Zone::gatehouse: drawGatehouseBackground(fb, camX, camY, time); break;
        case Zone::catacombs: drawCatacombsBackground(fb, camX, camY, time); break;
        case Zone::ramparts: drawRampartsBackground(fb, camX, camY, time); break;
        case Zone::reliquary: drawReliquaryBackground(fb, camX, camY, time); break;
        case Zone::approach: drawApproachBackground(fb, camX, camY, time); break;
        case Zone::throne: drawThroneBackground(fb, camX, camY, time, bossActive, bossPhase); break;
    }
}

// MARK: - Title backdrop

inline void drawTitleBackdrop(Framebuffer &fb, double time) {
    fillVerticalStops(fb, {{0.00, rgb(0x080713)}, {0.24, rgb(0x15112C)}, {0.46, rgb(0x2E1B43)}, {0.64, rgb(0x5C284D)}, {0.77, rgb(0xA2424C)}, {0.87, rgb(0x4A2140)}, {1.0, rgb(0x160D22)}});
    drawStars(fb, 0, time, 95, 3, 4, 165, rgb(0xCFC8EA));
    int mx = 356, my = 74, mr = 32;
    drawGlow(fb, mx, my, mr * 3 + 24, rgb(0xFF8A4A), 34);
    fb.ring(mx, my, mr + 10, withAlpha(rgb(0xFFC67A), 100));
    for (int deg = 200; deg <= 330; deg += 5) {
        double rad = double(deg) * PI / 180.0;
        fb.setPixel(mx + int(std::round(std::cos(rad) * double(mr + 12))), my + int(std::round(std::sin(rad) * double(mr + 12))), rgb(0xFFE0A8));
    }
    drawMoon(fb, mx, my, mr, rgb(0xFFD48A), rgb(0xFFF4D2), rgb(0xD98358), rgb(0xFF8A4A), 30);
    fb.blendCircle(mx + 13, my - 6, 24, rgb(0x1D1238), 140);
    drawCloudBands(fb, 120, time, 88, rgb(0xE58B6A), rgb(0x7B4B7E), 8);
    for (int sx = 0; sx < fb.W; ++sx) {
        double wx = double(sx);
        double h = 34.0 + 16.0 * std::sin(wx * 0.022 + 0.6) + 8.0 * std::sin(wx * 0.057 + 1.9) + 4.0 * std::sin(wx * 0.11);
        int y = 214 - int(std::round(h));
        fb.vLine(sx, y, 270 - y, rgb(0x221437));
    }
    const int crag[4][3] = {{220, 198, 46}, {268, 190, 60}, {320, 200, 120}, {430, 196, 50}};
    for (auto &cr : crag) fb.rect(cr[0], cr[1], cr[2], 270 - cr[1], rgb(0x1A0F2B));
    fb.rect(250, 196, 220, 30, rgb(0x1A0F2B));
    for (int x = 250; x < 470; x += 8) fb.rect(x, 191, 5, 6, rgb(0x1A0F2B));
    drawTower(fb, 252, 200, 24, 58, rgb(0x180E29), rgb(0x2B1A43), rgb(0xFFB45C), true, 1);
    drawTower(fb, 300, 200, 30, 96, rgb(0x160D27), rgb(0x2B1A43), rgb(0xFFB45C), true, 2);
    drawTower(fb, 348, 200, 22, 68, rgb(0x180E29), rgb(0x2B1A43), rgb(0xFFB45C), true, 3);
    drawTower(fb, 386, 200, 34, 118, rgb(0x140C24), rgb(0x2B1A43), rgb(0xFFB45C), true, 4);
    drawTower(fb, 432, 200, 22, 56, rgb(0x180E29), rgb(0x2B1A43), rgb(0xFFB45C), true, 5);
    fb.rect(402, 70, 8, 76, rgb(0x140C24));
    for (int row = 0; row < 36; ++row) {
        int ww = std::max(1, int(std::round(double(10) * double(36 - row) / 36.0)));
        fb.rect(406 - ww / 2, 70 - row, ww, 1, rgb(0x140C24));
    }
    fb.rect(405, 28, 2, 8, rgb(0xC98A4A));
    fb.px(406, 28, rgb(0xFFE0A8));
    fb.rect(276, 190, 110, 5, rgb(0x160C26));
    for (int wx : {262, 270, 312, 326, 360, 398, 416, 444}) {
        fb.rect(wx, 162 + (wx % 13), 2, 3, rgb(0xFFB45C));
        fb.blendRect(wx - 2, 160 + (wx % 13), 6, 7, rgb(0xFFB45C), 20);
    }
    drawRuinArch(fb, 418, 252, 66, 86, 9, rgb(0x120A1E), rgb(0x231633));
    for (int sx = 0; sx < fb.W; ++sx) {
        double wx = double(sx);
        int y;
        if (wx < 180) y = 226 - int(std::round(7.0 * std::sin(wx * 0.035 + 0.5) + wx * 0.03));
        else { double t = (wx - 180) / 300.0; y = 232 + int(std::round(t * 48.0 + 4.0 * std::sin(wx * 0.05))); }
        fb.vLine(sx, y, 270 - y, rgb(0x0C0816));
        fb.setPixel(sx, y, rgb(0x2B1B3E));
        if (sx % 7 == 0) {
            int gh = 2 + int(hash2(sx, 7) % 4);
            fb.vLine(sx, y - gh, gh, rgb(0x1B112B));
            fb.setPixel(sx + 1, y - gh, rgb(0x3A2850));
        }
    }
    int swx = 273, swy = 253;
    fb.rect(swx - 1, swy - 26, 3, 24, rgb(0x0C0816));
    fb.rect(swx, swy - 24, 1, 20, rgb(0x4A4360));
    fb.rect(swx - 5, swy - 20, 11, 2, rgb(0x0C0816));
    fb.rect(swx - 4, swy - 20, 8, 1, rgb(0x6A5A54));
    fb.px(swx, swy - 26, rgb(0xFFB86A));
    for (int i = 0; i < 5; ++i) {
        int drift = int(std::round(std::sin(time * 0.45 + double(i) * 1.2) * 20));
        fb.blendRect(-20 + drift, 216 + i * 9, 300, 3, rgb(0xE08A7A), 12);
        fb.blendRect(210 - drift, 222 + i * 8, 300, 3, rgb(0xA26A9A), 10);
    }
    drawEmbers(fb, 0, time, 40, 101, rgb(0xFFE0A0), rgb(0xFF8A4A), 50, 260);
}
