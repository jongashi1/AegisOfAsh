// Aegis of Ash — The Hollow King rendering.
#pragma once
#include "game.hpp"

namespace BP {
const Pixel outline = rgb(0x09060F), armorDark = rgb(0x1B1528), armor = rgb(0x2E2742), armorLight = rgb(0x50446A);
const Pixel armorHi = rgb(0x76658F), trim = rgb(0xB8863E), trimLight = rgb(0xFFD06A);
const Pixel capeDark = rgb(0x3C0F24), cape = rgb(0x6E1830), capeLight = rgb(0xA8263C);
const Pixel ember = rgb(0xFF7A2E), emberHot = rgb(0xFFE08A), white = rgb(0xFFFFFF);
const Pixel bone = rgb(0xD9CDB8), boneShade = rgb(0x9C8F81);
const Pixel blade = rgb(0x777C99), bladeHot = rgb(0x8A5B78), bladeLight = rgb(0xD9DCEA);
const Pixel spectral = rgb(0xA35BE8), spectralLight = rgb(0xE2B5FF);
}

inline void drawBossCape(PixelCanvas &cv, BossState st, int dy, double time, bool flared, int phase) {
    using namespace BP;
    int w1 = int(std::round(std::sin(time * 3.1) * 1.5));
    int w2 = int(std::round(std::sin(time * 4.3 + 1.0) * 1.2));
    int top = -38 + dy;
    bool hot = phase == 2;
    if (st == BossState::dashActive) {
        cv.rect(-12, top + 3, 10, 22, capeDark);
        cv.rect(-22 - w1, top + 7, 14, 14, cape);
        cv.rect(-32 - w1 * 2, top + 9, 12, 8, capeDark);
        cv.rect(-26, top + 11, 8, 2, capeLight);
        cv.rect(-38 - w1 * 2, top + 10, 6, 2, cape);
        cv.rect(-28, top + 16, 8, 2, capeDark);
        cv.rect(-40 - w1 * 2, top + 22, 6, 2, capeDark);
        if (hot) { cv.px(-32, top + 9, ember); cv.px(-38, top + 11, emberHot); cv.px(-27, top + 20, ember); }
        return;
    }
    cv.rect(-11, top + 2, 7, 27, capeDark);
    cv.rect(-14 - w1, top + 8, 5, 19, cape);
    cv.rect(-18 - w1 - w2, top + 14, 4, 13, capeDark);
    cv.rect(-15 - w1, top + 25, 3, 6, cape);
    cv.rect(-20 - w1 - w2, top + 24, 3, 6, capeDark);
    cv.rect(-11, top + 27, 3, 5, capeDark);
    cv.rect(-12, top, 7, 7, cape);
    cv.rect(-11, top, 4, 2, capeLight);
    cv.rect(-14 - w1, top + 10, 1, 11, capeLight);
    cv.rect(-17 - w1 - w2, top + 18, 1, 6, cape);
    if (hot) {
        cv.px(-18 - w1 - w2, top + 24, ember); cv.px(-20 - w1 - w2, top + 26, emberHot);
        cv.px(-15 - w1, top + 28, ember); cv.px(-14 - w1, top + 14, ember);
    }
    if (flared) {
        cv.rect(-20 - w1 * 2, top + 2, 4, 13, capeDark);
        cv.rect(-22 - w1 * 2, top + 7, 4, 12, cape);
        cv.rect(-24, top + 12, 3, 9, capeDark);
        cv.rect(-17, top + 0, 5, 6, capeDark);
        cv.rect(-19 - w1, top + 5, 2, 9, capeLight);
        cv.rect(-23 - w1 * 2, top + 16, 3, 7, cape);
        if (hot) { cv.px(-24, top + 14, emberHot); cv.px(-21, top + 9, ember); cv.px(-23, top + 22, ember); }
    }
}

inline void drawBossLegs(PixelCanvas &cv, bool tucked, int dy, BossState st) {
    using namespace BP;
    (void)dy; (void)st;
    if (tucked) {
        cv.rect(-9, -18, 9, 9, outline); cv.rect(-8, -17, 7, 6, armorDark); cv.rect(-8, -17, 4, 2, armor);
        cv.rect(-11, -10, 9, 5, outline); cv.rect(-10, -10, 7, 3, armor); cv.rect(-10, -8, 7, 1, trim);
        cv.rect(1, -20, 9, 9, outline); cv.rect(2, -19, 7, 6, armor); cv.rect(2, -19, 4, 2, armorLight);
        cv.rect(2, -12, 10, 5, outline); cv.rect(3, -12, 8, 3, armor); cv.rect(3, -10, 8, 1, trim);
        return;
    }
    cv.rect(-9, -21, 8, 18, outline); cv.rect(-8, -20, 6, 15, armorDark);
    cv.rect(-8, -15, 6, 3, armor); cv.rect(-8, -15, 4, 1, armorLight);
    cv.rect(-10, -5, 9, 5, outline); cv.rect(-9, -5, 8, 3, armorDark); cv.rect(-9, -3, 8, 1, trim);
    cv.px(-9, -17, armor);
    cv.rect(1, -21, 9, 18, outline); cv.rect(2, -20, 7, 15, armor);
    cv.rect(2, -16, 7, 3, armorLight); cv.rect(2, -16, 4, 1, armorHi);
    cv.rect(1, -5, 11, 5, outline); cv.rect(2, -5, 9, 3, armor); cv.rect(2, -3, 9, 1, trim);
    cv.rect(9, -5, 2, 2, trimLight); cv.px(3, -18, armorHi);
    cv.px(9, -15, trim); cv.px(10, -16, trimLight);
}

inline void drawBossHead(PixelCanvas &cv, int dy, bool phase2, BossState state) {
    using namespace BP;
    int headBow = (state == BossState::dormant || state == BossState::dying) ? 1 : 0;
    int y = dy + headBow;
    cv.rect(-6, -40 + y, 12, 4, outline); cv.rect(-5, -40 + y, 10, 3, armorDark); cv.rect(-5, -40 + y, 8, 1, trim);
    cv.rect(-7, -48 + y, 15, 11, outline); cv.rect(-5, -47 + y, 11, 9, armorDark);
    cv.rect(-5, -47 + y, 7, 2, armor); cv.rect(-7, -45 + y, 2, 7, armor); cv.rect(6, -45 + y, 2, 7, armor);
    cv.rect(-4, -44 + y, 9, 5, bone); cv.rect(-4, -44 + y, 5, 1, rgb(0xF0E8D6)); cv.rect(-4, -40 + y, 9, 1, boneShade);
    cv.rect(-4, -43 + y, 4, 3, outline); cv.rect(2, -43 + y, 4, 3, outline);
    if (phase2) {
        cv.rect(-3, -43 + y, 2, 2, ember); cv.rect(3, -43 + y, 2, 2, ember);
        cv.px(-3, -43 + y, emberHot); cv.px(3, -43 + y, white); cv.px(-2, -42 + y, emberHot); cv.px(4, -42 + y, emberHot);
    } else {
        cv.rect(-2, -43 + y, 1, 2, ember); cv.rect(3, -43 + y, 1, 2, ember);
        cv.px(-2, -43 + y, emberHot); cv.px(3, -43 + y, emberHot);
    }
    cv.rect(0, -41 + y, 1, 1, outline); cv.px(-2, -39 + y, outline); cv.px(0, -39 + y, outline); cv.px(2, -39 + y, outline);
    cv.rect(-8, -51 + y, 17, 4, outline); cv.rect(-7, -50 + y, 15, 2, trim); cv.rect(-6, -50 + y, 8, 1, trimLight);
    const int spikes[5][2] = {{-7, 4}, {-4, 6}, {0, 8}, {3, 6}, {6, 4}};
    for (auto &sp : spikes) {
        int sx = sp[0], h = sp[1], w = 2;
        cv.rect(sx, -51 - h + y, w, h + 1, outline);
        cv.rect(sx, -50 - h + y, 1, h, trim);
        cv.px(sx, -51 - h + y, phase2 ? emberHot : trimLight);
        if (phase2) { cv.px(sx + 1, -51 - h + y, ember); cv.px(sx, -52 - h + y, ember); }
    }
    cv.rect(-1, -50 + y, 3, 2, outline);
    cv.px(0, -50 + y, phase2 ? emberHot : spectral);
    cv.px(0, -49 + y, phase2 ? white : spectralLight);
}

inline void drawGreatsword(PixelCanvas &cv, int bx, int by, int tx, int ty, bool enraged) {
    using namespace BP;
    double dx = double(tx - bx), dy = double(ty - by);
    double len = std::max(1.0, std::sqrt(dx * dx + dy * dy));
    double ux = dx / len, uy = dy / len;
    double px = -uy, py = ux;
    cv.thickLine(bx, by, tx, ty, 6, outline);
    cv.thickLine(bx + int(std::round(ux)), by + int(std::round(uy)), tx, ty, 4, enraged ? bladeHot : blade);
    int hx0 = int(std::round(double(bx) - px * 1.2 + ux * 2)), hy0 = int(std::round(double(by) - py * 1.2 + uy * 2));
    int hx1 = int(std::round(double(tx) - px * 1.2 - ux * 2)), hy1 = int(std::round(double(ty) - py * 1.2 - uy * 2));
    cv.thickLine(hx0, hy0, hx1, hy1, 1, enraged ? emberHot : bladeLight);
    if (enraged) {
        int ex0 = int(std::round(double(bx) + px * 1.4 + ux * 2)), ey0 = int(std::round(double(by) + py * 1.4 + uy * 2));
        int ex1 = int(std::round(double(tx) + px * 1.4 - ux * 2)), ey1 = int(std::round(double(ty) + py * 1.4 - uy * 2));
        cv.thickLine(ex0, ey0, ex1, ey1, 1, ember);
    }
    cv.px(tx, ty, white);
    double gx = double(bx) + ux * 2.5, gy = double(by) + uy * 2.5;
    int gx0 = int(std::round(gx - px * 6.0)), gy0 = int(std::round(gy - py * 6.0));
    int gx1 = int(std::round(gx + px * 6.0)), gy1 = int(std::round(gy + py * 6.0));
    cv.thickLine(gx0, gy0, gx1, gy1, 5, outline);
    cv.thickLine(gx0, gy0, gx1, gy1, 3, trim);
    cv.thickLine(int(std::round(gx - px * 4.0)), int(std::round(gy - py * 4.0)), int(std::round(gx + px * 4.0)), int(std::round(gy + py * 4.0)), 1, trimLight);
    int mx = int(std::round(double(bx) - ux * 4.0)), my = int(std::round(double(by) - uy * 4.0));
    cv.rect(mx - 2, my - 2, 4, 4, outline);
    cv.rect(mx - 1, my - 1, 2, 2, enraged ? emberHot : trim);
}

inline void drawBossCleaveArc(Framebuffer &fb, int pivotX, int pivotY, int facing, double progress, int phase, double radius) {
    double a0 = -122.0, total = 172.0;
    double aNow = a0 + total * std::max(0.0, std::min(1.0, progress));
    double f = double(facing);
    Pixel edge = phase == 2 ? rgb(0xFF5A2A) : rgb(0x7D2F77);
    Pixel mainC = phase == 2 ? rgb(0xFF9B3D) : rgb(0xC44A79);
    Pixel core = phase == 2 ? rgb(0xFFF3C4) : rgb(0xFFD392);
    double deg = a0;
    while (deg <= aNow + 0.01) {
        double rad = deg * PI / 180.0;
        double u = (deg - a0) / total;
        double envelope = std::sin(std::max(0.02, std::min(0.98, u)) * PI);
        double thickness = 3.0 + 8.0 * envelope;
        double tail = std::min(1.0, 0.4 + u * 2.0);
        double rr = radius - thickness;
        while (rr <= radius + 1.0) {
            int px = int(std::round(double(pivotX) + std::cos(rad) * rr * f));
            int py = int(std::round(double(pivotY) + std::sin(rad) * rr * 0.95));
            Pixel c; double alpha;
            if (rr >= radius - 1.5) { c = edge; alpha = 0.72 * tail; }
            else if (rr >= radius - thickness + 2.0) { c = mainC; alpha = 0.95 * tail; }
            else { c = core; alpha = 1.0 * tail; }
            fb.blendPixel(px, py, c, uint8_t(std::max(0.0, std::min(255.0, alpha * 255))));
            rr += 0.9;
        }
        deg += 2.0;
    }
    if (progress > 0.05) {
        double rad = aNow * PI / 180.0;
        for (double rr : {radius - 1.0, radius - 4.0, radius - 7.0}) {
            int px = int(std::round(double(pivotX) + std::cos(rad) * rr * f));
            int py = int(std::round(double(pivotY) + std::sin(rad) * rr * 0.95));
            fb.blendPixel(px, py, rgb(0xFFFFFF), 230);
        }
    }
}

inline void drawBossSprite(Framebuffer &fb, const Boss &b, int sx, int sy, double time, Point cam, int playerScreenX, int playerScreenY) {
    (void)playerScreenX; (void)playerScreenY;
    if (b.state == BossState::dead) return;
    using namespace BP;
    BossState st = b.state;
    bool phase2 = b.phase == 2;
    int floorScreenY = int(std::round(480 - cam.y));
    if (st == BossState::leapAir) {
        int height = std::max(0, floorScreenY - sy);
        int w = std::max(14, 32 - height / 5);
        fb.blendRect(sx - w / 2, floorScreenY - 2, w, 3, rgb(0x05030A), 70);
    } else {
        drawWorldShadow(fb, sx, sy, st == BossState::dormant ? 26 : 32, 105);
    }
    bool flash = b.flash > 0;
    if (st == BossState::phaseShift && int(b.stateTime * 18) % 2 == 0 && b.stateTime < 0.75) flash = true;
    if (st == BossState::intro && int(b.stateTime * 14) % 2 == 0 && b.stateTime < 0.45) flash = true;

    int upperDY = 0, headDY = 0, lean = 0;
    bool flared = false, tucked = false, drawSlash = false;
    int sbx = 10, sby = -24, stx = 14, sty = -1;
    double slashProgress = 0.0;
    std::optional<int> orbX, orbY, orbR;
    int fhx = -14, fhy = -20;

    switch (st) {
        case BossState::dormant: upperDY = 2; headDY = 2; fhx = -13; fhy = -21; break;
        case BossState::intro: {
            double k = std::max(0.0, std::min(1.0, b.stateTime / 1.05));
            upperDY = int(std::round((1 - k) * 8)); headDY = int(std::round((1 - k) * 2)); flared = true;
            fhx = -18; fhy = -38 + upperDY; break;
        }
        case BossState::idle: {
            bool walk = st == BossState::idle && b.idleCooldown > 0;
            upperDY = walk ? -int(std::round(std::fabs(std::sin(b.animTime * 6.0)))) : 0;
            fhx = -14; fhy = -21 + upperDY; break;
        }
        case BossState::phaseShift: upperDY = 2 + int(std::round(std::sin(b.stateTime * 45))); headDY = -1; flared = true; fhx = -18; fhy = -39 + upperDY; break;
        case BossState::cleaveWindup: {
            double p = 1 - std::max(0.0, std::min(1.0, b.timer / (phase2 ? 0.40 : 0.52)));
            upperDY = -1; lean = -1; flared = p > 0.5;
            sbx = 8; sby = -29;
            stx = int(std::round(14.0 + (-8.0 - 14.0) * p));
            sty = int(std::round(-1.0 + (-53.0 + 1.0) * p));
            fhx = -17; fhy = -34 + upperDY; break;
        }
        case BossState::cleaveActive: {
            double activeDur = phase2 ? 0.17 : 0.19;
            double p = std::max(0.0, std::min(1.0, b.stateTime / activeDur));
            slashProgress = p; drawSlash = true; upperDY = 1; lean = 2;
            double ang = (-112.0 + 158.0 * p) * PI / 180.0;
            sbx = 9; sby = -29;
            stx = sbx + int(std::round(std::cos(ang) * 34));
            sty = sby + int(std::round(std::sin(ang) * 34));
            fhx = -15; fhy = -23 + upperDY; break;
        }
        case BossState::cleaveRecover: upperDY = 3; lean = 1; headDY = 1; sbx = 10; sby = -21; stx = 31; sty = -2; fhx = -14; fhy = -18 + upperDY; break;
        case BossState::dashWindup: upperDY = 4; lean = -2; flared = true; sbx = 5; sby = -22; stx = 25; sty = -5; fhx = -15; fhy = -24 + upperDY; break;
        case BossState::dashActive: upperDY = 1; lean = 3; flared = true; sbx = 9; sby = -27; stx = 41; sty = -21; fhx = -17; fhy = -28 + upperDY; break;
        case BossState::dashRecover: upperDY = 4; lean = -1; headDY = 1; sbx = 10; sby = -21; stx = 29; sty = -2; fhx = -14; fhy = -19 + upperDY; break;
        case BossState::leapCrouch: upperDY = 5; lean = -1; headDY = 1; sbx = 5; sby = -23; stx = -3; sty = -43; fhx = -14; fhy = -20 + upperDY; break;
        case BossState::leapAir: upperDY = -2; lean = 1; tucked = true; flared = true; headDY = -1; sbx = 8; sby = -31; stx = 23; sty = -53; fhx = -17; fhy = -34 + upperDY; break;
        case BossState::leapRecover: upperDY = 5; lean = 1; headDY = 1; sbx = 12; sby = -21; stx = 23; sty = -1; fhx = -14; fhy = -18 + upperDY; break;
        case BossState::volleyWindup: {
            double raw = phase2 ? 0.42 : 0.52;
            double p = std::max(0.0, std::min(1.0, 1 - b.timer / raw));
            upperDY = -1; lean = -1; flared = p > 0.5; sbx = 8; sby = -31; stx = 14; sty = -57;
            orbX = 14; orbY = -58; orbR = 2 + int(p * 5.0);
            fhx = -18; fhy = -35 + upperDY; break;
        }
        case BossState::volleyRecover: upperDY = 0; sbx = 9; sby = -26; stx = 16; sty = -48; fhx = -16; fhy = -28 + upperDY; break;
        case BossState::dying: {
            double k = std::max(0.0, std::min(1.0, b.stateTime / 1.6));
            upperDY = 6 + int(std::round(k * 7)); headDY = 2 + int(std::round(k * 2)); lean = -1;
            sbx = 10; sby = -22; stx = 18; sty = -1; fhx = -12; fhy = -16 + upperDY; break;
        }
        default: break;
    }
    bool enraged = phase2 || (st == BossState::phaseShift);
    int ux = sx + b.facing * lean, uy = sy, facing = b.facing;
    auto toScreen = [&](int lx, int ly) -> std::pair<int,int> {
        int sxLocal = facing > 0 ? ux + lx : ux - 1 - lx;
        return {sxLocal, uy + ly};
    };
    PixelCanvas lower(fb, sx, sy, facing, flash);
    PixelCanvas upper(fb, ux, uy, facing, flash);

    if (st == BossState::dashActive) {
        double back = -double(facing);
        for (int k = 0; k < 7; ++k) {
            int ly = -44 + k * 6 + int(std::round(std::sin(time * 30 + double(k)) * 2));
            int len = 22 + (k % 3) * 12;
            int startX = sx + int(back * double(12 + len / 2));
            fb.blendRect(startX - len / 2, sy + ly, len, 2, k % 2 == 0 ? spectral : cape, 120);
        }
    }
    drawBossCape(upper, st, upperDY, b.animTime, flared, b.phase);

    upper.thickLine(-10, -32 + upperDY, fhx, fhy, 5, outline);
    upper.thickLine(-10, -32 + upperDY, fhx, fhy, 3, armorDark);
    upper.rect(fhx - 2, fhy - 2, 4, 4, outline);
    upper.rect(fhx - 1, fhy - 1, 2, 2, armor);
    if (enraged) upper.px(fhx, fhy, emberHot);

    drawBossLegs(lower, tucked, upperDY, st);

    if (!tucked) {
        upper.rect(-10, -21 + upperDY, 7, 10, outline); upper.rect(-9, -20 + upperDY, 5, 7, armorDark);
        upper.rect(-9, -14 + upperDY, 5, 1, trim); upper.rect(2, -21 + upperDY, 8, 12, outline);
        upper.rect(3, -20 + upperDY, 6, 9, armor); upper.rect(3, -14 + upperDY, 6, 1, trim);
        upper.px(8, -18 + upperDY, trimLight); upper.px(8, -16 + upperDY, trimLight);
    }
    upper.rect(-11, -38 + upperDY, 22, 19, outline); upper.rect(-9, -37 + upperDY, 18, 15, armorDark);
    upper.rect(-7, -36 + upperDY, 14, 8, armor); upper.rect(-6, -36 + upperDY, 7, 2, armorLight);
    upper.rect(-6, -35 + upperDY, 3, 1, armorHi); upper.rect(-8, -29 + upperDY, 16, 1, outline);
    upper.rect(3, -32 + upperDY, 4, 4, armorDark); upper.rect(-8, -27 + upperDY, 16, 1, outline);
    if (phase2) {
        upper.px(1, -35 + upperDY, emberHot); upper.px(2, -34 + upperDY, ember);
        upper.px(1, -33 + upperDY, emberHot); upper.px(3, -32 + upperDY, ember);
        upper.px(2, -31 + upperDY, emberHot); upper.px(4, -30 + upperDY, ember);
        upper.px(-4, -33 + upperDY, ember); upper.px(-5, -32 + upperDY, emberHot);
    } else {
        upper.px(1, -34 + upperDY, armorDark); upper.px(2, -33 + upperDY, armorDark); upper.px(3, -31 + upperDY, armorDark);
    }
    upper.rect(-10, -24 + upperDY, 20, 4, outline); upper.rect(-10, -23 + upperDY, 20, 2, trim);
    upper.rect(-10, -23 + upperDY, 20, 1, armorDark); upper.rect(-3, -25 + upperDY, 6, 5, outline);
    upper.rect(-2, -24 + upperDY, 4, 3, trim); upper.rect(-1, -24 + upperDY, 2, 2, trimLight);
    if (phase2) { upper.px(0, -23 + upperDY, white); upper.px(-1, -23 + upperDY, emberHot); }
    upper.rect(-15, -39 + upperDY, 8, 9, outline); upper.rect(-14, -38 + upperDY, 6, 6, armorDark);
    upper.rect(-14, -38 + upperDY, 4, 2, armor); upper.rect(-15, -31 + upperDY, 6, 1, trim);
    upper.rect(6, -41 + upperDY, 10, 10, outline); upper.rect(7, -40 + upperDY, 8, 7, armor);
    upper.rect(7, -40 + upperDY, 5, 2, armorLight); upper.rect(7, -34 + upperDY, 8, 2, trim);
    upper.rect(12, -38 + upperDY, 2, 3, armorDark); upper.px(14, -36 + upperDY, trimLight); upper.px(8, -39 + upperDY, armorHi);

    drawBossHead(upper, upperDY + headDY, phase2, st);

    upper.thickLine(8, -32 + upperDY, sbx, sby, 6, outline);
    upper.thickLine(8, -32 + upperDY, sbx, sby, 4, armor);
    upper.thickLine(8, -33 + upperDY, sbx, sby, 1, armorLight);
    upper.rect(sbx - 2, sby - 2, 5, 5, outline); upper.rect(sbx - 1, sby - 1, 3, 3, trim);
    if (phase2) upper.px(sbx, sby, emberHot);
    drawGreatsword(upper, sbx, sby, stx, sty, enraged);

    if (orbR) {
        auto os = toScreen(*orbX, *orbY);
        int oxs = os.first, oys = os.second, oR = *orbR;
        int pulse = int(std::round(std::sin(time * 16) * 1.0));
        drawGlow(fb, oxs, oys, oR * 2 + 8, phase2 ? ember : spectral, 62);
        fb.circle(oxs, oys, oR + pulse, phase2 ? ember : spectral);
        fb.circle(oxs, oys, std::max(1, oR - 2), emberHot);
        if (oR >= 3) fb.circle(oxs, oys, std::max(1, oR - 4), white);
        for (int k = 0; k < 4; ++k) {
            double a = time * 5 + double(k) * 1.57;
            fb.setPixel(oxs + int(std::round(std::cos(a) * double(oR + 5))), oys + int(std::round(std::sin(a) * double(oR + 5))), phase2 ? emberHot : spectralLight);
        }
    }
    upper.rect(sbx - 1, sby - 1, 3, 3, trim);
    upper.px(sbx, sby, armorDark);

    if (drawSlash) {
        auto pv = toScreen(5, -28 + upperDY);
        drawBossCleaveArc(fb, pv.first, pv.second, facing, slashProgress, b.phase, phase2 ? 72 : 68);
    }
    if (st == BossState::intro || st == BossState::phaseShift) {
        double dur = st == BossState::intro ? 1.3 : 1.0;
        double p = std::max(0.0, std::min(1.0, b.stateTime / dur));
        int cx = sx, cy = sy - 26;
        for (int k = 0; k < 2; ++k) {
            double pp = std::max(0.0, std::min(1.0, p * 1.4 - double(k) * 0.3));
            int r = 20 + int(pp * (phase2 ? 46 : 38));
            uint8_t a = uint8_t(std::max(0.0, (1 - pp) * 150));
            fb.blendRing(cx, cy, r, st == BossState::intro ? capeLight : ember, a);
            fb.blendRing(cx, cy, r - 2, st == BossState::intro ? spectral : emberHot, uint8_t(double(a) * 0.5));
        }
    }
    if (st == BossState::dashWindup || st == BossState::leapCrouch) {
        double p = st == BossState::dashWindup
            ? 1 - std::max(0.0, std::min(1.0, b.timer / (phase2 ? 0.34 : 0.46)))
            : 1 - std::max(0.0, std::min(1.0, b.timer / (phase2 ? 0.28 : 0.36)));
        int baseY = sy + int(std::round(480 - b.pos.y));
        if (st == BossState::dashWindup) {
            int len = int(30 + p * 76);
            int x0 = sx + facing * 14;
            int rx = facing > 0 ? x0 : x0 - len;
            for (int xx = 0; xx < len; xx += 8) fb.blendRect(rx + xx, baseY - 5, 4, 2, ember, uint8_t(80 + 100 * p));
        } else {
            int targetScreenX = int(std::round(b.leapTargetX - cam.x));
            fb.blendRect(targetScreenX - 16, baseY - 4, 32, 2, ember, uint8_t(90 + 110 * p));
            fb.blendRect(targetScreenX - 2, baseY - 6, 4, 2, emberHot, uint8_t(140 + 90 * p));
        }
    }
}
