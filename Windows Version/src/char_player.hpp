// Aegis of Ash — the knight's pixel art: cape, armour, shield ward, dodge roll and sword arc.
#pragma once
#include "game.hpp"

namespace KnightPalette {
const Pixel outline = rgb(0x0D0A16), steelDark = rgb(0x4E5A73), steel = rgb(0x93A4BC), steelLight = rgb(0xE4EEF3);
const Pixel steelWhite = rgb(0xFFFFFF), gold = rgb(0xE5A93C), goldDark = rgb(0x9C6324), goldLight = rgb(0xFFE08A);
const Pixel crimson = rgb(0xB53A3C), crimsonDark = rgb(0x6B2337), crimsonLight = rgb(0xE0604A);
const Pixel leather = rgb(0x3B2B36), leatherLight = rgb(0x6B4A46), visor = rgb(0xFFD26A), visorHot = rgb(0xFFF3C4);
}

inline void drawShieldSprite(PixelCanvas &cv, int x, int y, bool upgraded, bool bright) {
    Pixel O = rgb(0x120D1B);
    Pixel rim = upgraded ? rgb(0xFFD36A) : rgb(0x6E87A8);
    Pixel rimHi = upgraded ? rgb(0xFFF3C4) : rgb(0xC5D9EA);
    Pixel rimDark = upgraded ? rgb(0xB5772C) : rgb(0x435A78);
    Pixel face = upgraded ? rgb(0xFFE8A8) : rgb(0x4F6C8F);
    Pixel faceHi = upgraded ? rgb(0xFFF9E2) : rgb(0x8EAAC8);
    Pixel faceDark = upgraded ? rgb(0xDBA748) : rgb(0x3A5274);
    Pixel gem = upgraded ? rgb(0x7CFFF0) : rgb(0x9DC0E0);
    Pixel gemHi = rgb(0xFFFFFF);
    cv.rect(x, y, 7, 8, O);
    cv.rect(x + 1, y + 8, 5, 1, O);
    cv.rect(x + 2, y + 9, 3, 1, O);
    cv.rect(x + 3, y + 10, 1, 1, O);
    cv.rect(x, y, 7, 2, rim);
    cv.rect(x, y, 7, 1, rimHi);
    cv.px(x, y + 1, rimHi);
    cv.px(x + 6, y + 1, rimDark);
    cv.rect(x, y + 2, 7, 6, face);
    cv.rect(x + 1, y + 2, 1, 5, faceHi);
    cv.rect(x + 5, y + 2, 2, 5, faceDark);
    cv.hLine(x, y + 7, 7, rimDark);
    cv.rect(x + 1, y + 8, 5, 1, rimDark);
    cv.rect(x + 2, y + 9, 3, 1, rimDark);
    cv.rect(x + 3, y + 10, 1, 1, rim);
    cv.rect(x + 2, y + 4, 3, 3, O);
    cv.rect(x + 2, y + 5, 3, 1, gem);
    cv.px(x + 3, y + 4, gem);
    cv.px(x + 3, y + 5, gemHi);
    if (upgraded) {
        cv.px(x + 1, y + 1, rgb(0xFFFFFF));
        cv.px(x + 4, y + 6, rgb(0x8DF4FF));
        cv.px(x + 1, y + 6, rgb(0xFFE08A));
    }
    if (bright) cv.px(x + 3, y + 8, rgb(0xFFFFFF));
}

inline void drawKnightCape(PixelCanvas &cv, PlayerPose pose, double animTime, int dy) {
    using namespace KnightPalette;
    double w = std::sin(animTime * 7.0);
    int w1 = int(std::round(w));
    int w2 = int(std::round(std::sin(animTime * 9.0 + 1.2)));
    if (pose == PlayerPose::run) {
        cv.rect(-6, -18 + dy, 4, 9, crimsonDark);
        cv.rect(-8, -17 + dy, 3, 8, crimson);
        cv.rect(-11 - w1, -15 + dy, 4, 5, crimsonDark);
        cv.rect(-10 - w1, -10 + dy, 4, 3, crimson);
        cv.rect(-9 - w1, -7 + dy, 3, 2, crimsonDark);
        cv.rect(-7, -18 + dy, 1, 6, crimsonLight);
        cv.px(-12 - w1, -14 + dy, crimsonLight);
    } else if (pose == PlayerPose::jump || pose == PlayerPose::fall) {
        cv.rect(-6, -19 + dy, 4, 9, crimsonDark);
        cv.rect(-9, -21 + dy, 4, 7, crimson);
        cv.rect(-12 + w1, -20 + dy, 3, 5, crimsonDark);
        cv.rect(-10, -15 + dy, 4, 4, crimson);
        cv.rect(-8, -22 + dy, 2, 2, crimsonLight);
        cv.px(-11 + w1, -18 + dy, crimsonLight);
    } else if (pose == PlayerPose::attack) {
        cv.rect(-6, -18 + dy, 4, 9, crimsonDark);
        cv.rect(-9, -17 + dy, 3, 7, crimson);
        cv.rect(-11 - w1, -15 + dy, 3, 4, crimsonDark);
        cv.rect(-7, -19 + dy, 2, 5, crimsonLight);
        cv.px(-10 - w1, -11 + dy, crimson);
    } else {
        cv.rect(-6, -18 + dy, 4, 10, crimsonDark);
        cv.rect(-8, -16 + dy, 3, 8, crimson);
        cv.rect(-9 - (w2 > 0 ? 0 : 1), -10 + dy, 3, 3, crimsonDark);
        cv.rect(-8, -7 + dy, 2, 2, crimson);
        cv.rect(-6, -19 + dy, 2, 5, crimsonLight);
        cv.px(-8 + w1, -8 + dy, crimsonLight);
    }
}

inline void drawKnightTorsoHead(PixelCanvas &cv, int dx, int dy, PlayerPose pose, double animTime) {
    using namespace KnightPalette;
    cv.rect(-5 + dx, -16 + dy, 10, 10, outline);
    cv.rect(-4 + dx, -15 + dy, 8, 8, steelDark);
    cv.rect(-4 + dx, -15 + dy, 8, 4, steel);
    cv.rect(-3 + dx, -15 + dy, 4, 2, steelLight);
    cv.rect(2 + dx, -13 + dy, 2, 2, steelDark);
    cv.rect(-1 + dx, -11 + dy, 4, 5, crimsonDark);
    cv.rect(0 + dx, -11 + dy, 2, 4, crimson);
    cv.px(1 + dx, -8 + dy, gold);
    cv.rect(-5 + dx, -8 + dy, 10, 2, leather);
    cv.rect(0 + dx, -8 + dy, 2, 2, gold);
    cv.px(0 + dx, -8 + dy, goldLight);
    cv.rect(-4 + dx, -6 + dy, 3, 2, steelDark);
    cv.rect(1 + dx, -6 + dy, 3, 2, steelDark);
    cv.rect(3 + dx, -17 + dy, 5, 5, outline);
    cv.rect(3 + dx, -16 + dy, 4, 3, steel);
    cv.rect(3 + dx, -16 + dy, 3, 1, steelLight);
    cv.px(6 + dx, -13 + dy, gold);
    cv.rect(-4 + dx, -24 + dy, 9, 8, outline);
    cv.rect(-3 + dx, -23 + dy, 7, 6, steel);
    cv.rect(-2 + dx, -23 + dy, 4, 1, steelLight);
    cv.rect(-3 + dx, -22 + dy, 1, 3, steelLight);
    cv.rect(-3 + dx, -19 + dy, 3, 2, steelDark);
    cv.rect(4 + dx, -20 + dy, 1, 3, steel);
    cv.rect(0 + dx, -21 + dy, 5, 2, outline);
    cv.rect(1 + dx, -21 + dy, 3, 1, visor);
    if (pose == PlayerPose::attack || pose == PlayerPose::block) cv.px(1 + dx, -21 + dy, visorHot);
    int wave = int(std::round(std::sin(animTime * 7.0) * 1.0));
    cv.rect(-1 + dx, -26 + dy, 5, 2, crimson);
    cv.rect(0 + dx, -26 + dy, 3, 1, crimsonLight);
    cv.rect(-3 + dx, -25 + dy, 3, 2, crimsonDark);
    cv.px(-3 + dx - (wave > 0 ? 1 : 0), -24 + dy, crimson);
}

inline void drawKnightShieldArm(PixelCanvas &cv, int x, int y, int dx, int dy, bool upgraded) {
    using namespace KnightPalette;
    cv.rect(3 + dx, -14 + dy, 3, 3, steel);
    cv.px(5 + dx, -12 + dy, steelDark);
    drawShieldSprite(cv, x + dx, y + dy, upgraded, false);
}

inline void drawKnightAttackPose(PixelCanvas &cv, int dx, int dy, double elapsed, bool upgraded) {
    using namespace KnightPalette;
    drawShieldSprite(cv, -1 + dx, -9 + dy, upgraded, false);
    double reachPhase = std::max(0.0, std::min(1.0, elapsed / 0.20));
    int armY = -14 + dy + int(std::round((1 - reachPhase) * 2));
    cv.thickLine(4 + dx, armY, 8 + dx, armY - 1, 3, outline);
    cv.thickLine(4 + dx, armY, 8 + dx, armY - 1, 1, steelLight);
    cv.rect(7 + dx, armY - 3, 2, 2, steel);
    Pixel blade = upgraded ? rgb(0xFFC56A) : steelLight;
    Pixel bladeEdge = upgraded ? rgb(0xFFF8DC) : steelWhite;
    if (reachPhase < 0.55) {
        cv.thickLine(8 + dx, armY - 1, 15 + dx, armY - 8, 3, outline);
        cv.thickLine(8 + dx, armY - 1, 15 + dx, armY - 8, 1, blade);
        cv.rect(7 + dx, armY - 2, 3, 2, gold);
        cv.px(15 + dx, armY - 8, bladeEdge);
    } else {
        cv.thickLine(8 + dx, armY, 16 + dx, armY + 3, 3, outline);
        cv.thickLine(8 + dx, armY, 16 + dx, armY + 3, 1, blade);
        cv.rect(7 + dx, armY - 1, 2, 3, gold);
        cv.px(16 + dx, armY + 3, bladeEdge);
    }
}

inline void drawPlayerRoll(Framebuffer &fb, int sx, int sy, int facing, double progress) {
    Pixel O = rgb(0x0D0A16);
    using namespace KnightPalette;
    double back = -double(facing);
    fb.blendCircle(sx + int(back * 9), sy - 8, 7, crimsonDark, 55);
    fb.blendCircle(sx + int(back * 16), sy - 8, 5, steelDark, 40);
    int cx = sx + facing * 1;
    int cy = sy - 8 - int(std::round(std::sin(progress * PI) * 1.2));
    fb.circle(cx, cy, 8, O);
    double spin = progress * double(PI) * 2 * 1.6 * (facing > 0 ? 1 : -1);
    for (int dy = -7; dy <= 7; ++dy) {
        for (int dx = -7; dx <= 7; ++dx) {
            int rr = dx * dx + dy * dy;
            if (rr > 48) continue;
            double ang = std::atan2(double(dy), double(dx)) - spin;
            double sector = std::fmod(ang / (2 * double(PI)), 1.0);
            if (sector < 0) sector += 1;
            Pixel c;
            if (rr > 36) c = steelDark;
            else if (sector < 0.28) c = steel;
            else if (sector < 0.38) c = gold;
            else if (sector < 0.68) c = crimson;
            else if (sector < 0.82) c = crimsonDark;
            else c = steelLight;
            if (sector > 0.84 || sector < 0.06) { if (std::abs(dy) <= 1 && rr < 40) c = visor; }
            if (dx <= -3 && dy <= -3 && rr > 20 && rr < 46) c = steel;
            if (dx == -4 && dy == -4) c = steelWhite;
            fb.setPixel(cx + dx, cy + dy, c);
        }
    }
    double t = progress * 6.0;
    for (int k = 0; k < 3; ++k) {
        int gx = sx - facing * (12 + int(t * 2.0) % 20) - k * 4;
        int gy = cy - 5 + k * 5 + int(std::round(std::sin(t + double(k)) * 2));
        fb.blendPixel(gx, gy, k % 2 == 0 ? rgb(0x8E86B5) : rgb(0xE0604A), 150);
    }
}

inline void drawShieldWard(Framebuffer &fb, int sx, int sy, int facing, double time, bool upgraded) {
    int cx = sx + facing * 3, cy = sy - 11;
    double f = double(facing);
    int pulse = int(std::round(std::sin(time * 9.0) * 0.9));
    std::vector<int> radii = upgraded ? std::vector<int>{17 + pulse, 20 + pulse, 23} : std::vector<int>{16 + pulse, 19};
    if (upgraded) drawGlow(fb, cx + facing * 8, cy, 22, rgb(0x7CFFF0), 22);
    for (size_t ri = 0; ri < radii.size(); ++ri) {
        int r = radii[ri];
        bool isOuter = ri == radii.size() - 1;
        Pixel color;
        if (upgraded) color = isOuter ? rgb(0xFFD36A) : (ri == 1 ? rgb(0x8DF4FF) : rgb(0xE9FFFC));
        else color = isOuter ? rgb(0x7F9DC4) : rgb(0xDDEAFA);
        double baseAlpha = upgraded ? (isOuter ? 0.72 : 0.92) : (isOuter ? 0.6 : 0.85);
        double deg = -80.0;
        while (deg <= 80.0) {
            double rad = deg * PI / 180.0;
            int px = cx + int(std::round(std::cos(rad) * double(r) * f));
            int py = cy + int(std::round(std::sin(rad) * double(r) * 0.92));
            bool skip = isOuter && (int(std::fabs(deg) + 10) % 26 < 3);
            if (!skip) fb.blendPixel(px, py, color, uint8_t(std::max(0.0, std::min(255.0, baseAlpha * 255))));
            deg += 2.2;
        }
    }
    const double seeds[3][2] = {{-38, 0.0}, {8, 2.1}, {46, 4.2}};
    for (auto &sd : seeds) {
        double deg = sd[0] + std::sin(time * 2.6 + sd[1]) * 7;
        double rad = deg * PI / 180.0;
        double r = double(upgraded ? 20 : 17) + std::sin(time * 5 + sd[1]) * 1.5;
        int px = cx + int(std::round(std::cos(rad) * r * f));
        int py = cy + int(std::round(std::sin(rad) * r * 0.92));
        fb.setPixel(px, py, upgraded ? rgb(0xFFFFFF) : rgb(0xEAF6FF));
        if (upgraded) {
            fb.blendPixel(px + 1, py, rgb(0xFFE08A), 200);
            fb.blendPixel(px - 1, py, rgb(0x8DF4FF), 180);
        }
    }
}

inline void drawPlayerSlash(Framebuffer &fb, int sx, int sy, int facing, double elapsed, double duration, bool upgraded) {
    double activeEnd = 0.19, sweepStart = 0.02, sweepSpan = 0.17;
    if (!(elapsed >= sweepStart && elapsed <= duration)) return;
    double p = std::max(0.0, std::min(1.0, (elapsed - sweepStart) / sweepSpan));
    double fade = elapsed <= activeEnd ? 1.0 : std::max(0.0, 1.0 - (elapsed - activeEnd) / (duration - activeEnd));
    if (fade <= 0.02) return;
    double pivotX = double(sx + facing * 2), pivotY = double(sy - 12);
    double f = double(facing), a0 = -112.0, total = 172.0;
    double aNow = a0 + total * p;
    double rOuter = upgraded ? 29 : 25;
    Pixel edge = upgraded ? rgb(0xFF7A2A) : rgb(0x63B4EA);
    Pixel mainC = upgraded ? rgb(0xFFC24D) : rgb(0xDFF5FF);
    Pixel core = upgraded ? rgb(0xFFF8DC) : rgb(0xFFFFFF);
    if (upgraded) {
        double deg = a0;
        while (deg <= aNow) {
            double rad = deg * PI / 180.0;
            for (double rr = rOuter + 1; rr <= rOuter + 4; rr += 1) {
                int px = int(std::round(pivotX + std::cos(rad) * rr * f));
                int py = int(std::round(pivotY + std::sin(rad) * rr));
                fb.blendPixel(px, py, rgb(0xFF7A2A), uint8_t(60 * fade));
            }
            deg += 4;
        }
    }
    double deg = a0;
    while (deg <= aNow + 0.01) {
        double rad = deg * PI / 180.0;
        double u = (deg - a0) / total;
        double envelope = std::sin(std::max(0.02, std::min(0.98, u)) * PI);
        double thickness = 1.5 + 3.2 * envelope;
        double tailFade = std::min(1.0, 0.45 + u * 2.2);
        double alpha = fade * tailFade;
        double r0 = rOuter - thickness - 1, r1 = rOuter + 1;
        double rr = r0;
        while (rr <= r1) {
            int px = int(std::round(pivotX + std::cos(rad) * rr * f));
            int py = int(std::round(pivotY + std::sin(rad) * rr));
            Pixel c;
            if (rr >= rOuter - 1) c = edge;
            else if (rr >= rOuter - thickness + 1.3) c = mainC;
            else c = core;
            double a = rr >= rOuter - 1 ? alpha * 0.75 : alpha;
            fb.blendPixel(px, py, c, uint8_t(std::max(0.0, std::min(255.0, a * 255))));
            rr += 0.8;
        }
        deg += 2.2;
    }
    if (elapsed <= activeEnd) {
        double rad = aNow * PI / 180.0;
        int px = int(std::round(pivotX + std::cos(rad) * rOuter * f));
        int py = int(std::round(pivotY + std::sin(rad) * rOuter));
        fb.setPixel(px, py, rgb(0xFFFFFF));
    }
}

inline void drawPlayerSprite(Framebuffer &fb, int sx, int sy, int facing, PlayerPose pose, double animTime,
                             double attackElapsed, bool swordUpgraded, bool shieldUpgraded, double vy,
                             double iFrames, double dodgeProgress = 0, bool drawShadow = true, int scale = 1) {
    (void)vy;
    using namespace KnightPalette;
    if (iFrames > 0.12 && pose != PlayerPose::block && pose != PlayerPose::dodge && int(iFrames * 18) % 2 == 0) return;
    if (drawShadow && pose != PlayerPose::jump && pose != PlayerPose::fall) drawWorldShadow(fb, sx, sy, 16, 92);
    PixelCanvas cv(fb, sx, sy, facing, false, scale);
    if (pose == PlayerPose::dodge) { drawPlayerRoll(fb, sx, sy, facing, dodgeProgress); return; }
    double phase = animTime * 13.0;
    int bodyDY = 0, bodyDX = 0;
    if (pose == PlayerPose::run) bodyDY = -int(std::round(std::fabs(std::sin(phase)) * 1.1));
    else if (pose == PlayerPose::attack) bodyDX = 1;
    else if (pose == PlayerPose::block) bodyDY = 1;
    else if (pose == PlayerPose::hurt) { bodyDX = -1; bodyDY = 1; }

    drawKnightCape(cv, pose, animTime, bodyDY);

    if (pose != PlayerPose::attack) {
        Pixel blade = swordUpgraded ? rgb(0xFFC56A) : steelLight;
        Pixel bladeEdge = swordUpgraded ? rgb(0xFFF3C4) : steelWhite;
        cv.thickLine(-4, -13 + bodyDY, -9, -25 + bodyDY, 3, outline);
        cv.thickLine(-4, -13 + bodyDY, -9, -25 + bodyDY, 1, blade);
        cv.px(-7, -20 + bodyDY, bladeEdge);
        cv.px(-5, -14 + bodyDY, gold);
        cv.px(-4, -13 + bodyDY, gold);
        cv.px(-3, -12 + bodyDY, leatherLight);
        cv.px(-2, -10 + bodyDY, leather);
        if (swordUpgraded) {
            int t = int(animTime * 8) % 3;
            cv.px(-9 - (t == 0 ? 1 : 0), -25 + bodyDY - (t == 1 ? 1 : 0), rgb(0xFFE9A8));
        }
    }

    if (pose == PlayerPose::run) {
        int shift = int(std::round(std::sin(phase) * 3.0));
        int backX = -4 - shift, frontX = 1 + shift;
        int backLift = std::max(0, -shift), frontLift = std::max(0, shift);
        cv.rect(backX, -8, 4, 4, steelDark);
        cv.rect(backX - 1, -4 - backLift, 5, 3, leather);
        cv.rect(backX - 1, -4 - backLift, 5, 1, leatherLight);
        cv.rect(frontX, -8, 4, 4, steel);
        cv.rect(frontX, -7, 1, 2, steelLight);
        cv.rect(frontX, -4 - frontLift, 5, 3, leatherLight);
        cv.rect(frontX, -4 - frontLift, 5, 1, rgb(0x9A7164));
    } else if (pose == PlayerPose::jump) {
        cv.rect(-5, -9, 4, 4, steelDark); cv.rect(-6, -6, 5, 3, leather);
        cv.rect(1, -10, 4, 4, steel); cv.rect(1, -7, 5, 3, leatherLight); cv.rect(1, -7, 5, 1, rgb(0x9A7164));
    } else if (pose == PlayerPose::fall) {
        cv.rect(-4, -8, 4, 5, steelDark); cv.rect(-5, -4, 5, 3, leather);
        cv.rect(2, -8, 4, 5, steel); cv.rect(2, -4, 5, 3, leatherLight);
    } else if (pose == PlayerPose::attack) {
        cv.rect(-6, -8, 4, 4, steelDark); cv.rect(-7, -4, 5, 3, leather); cv.rect(-7, -4, 5, 1, leatherLight);
        cv.rect(2, -8, 4, 4, steel); cv.rect(2, -7, 1, 2, steelLight);
        cv.rect(2, -4, 6, 3, leatherLight); cv.rect(2, -4, 6, 1, rgb(0x9A7164));
    } else if (pose == PlayerPose::block) {
        cv.rect(-6, -8, 4, 4, steelDark); cv.rect(-7, -4, 5, 3, leather);
        cv.rect(2, -8, 4, 4, steel); cv.rect(2, -4, 6, 3, leatherLight); cv.rect(2, -4, 6, 1, rgb(0x9A7164));
    } else if (pose == PlayerPose::hurt) {
        cv.rect(-5, -8, 4, 4, steelDark); cv.rect(-6, -4, 5, 3, leather);
        cv.rect(0, -8, 4, 4, steel); cv.rect(0, -4, 5, 3, leatherLight);
    } else {
        cv.rect(-4, -8, 4, 4, steelDark); cv.rect(-5, -4, 5, 3, leather); cv.rect(-5, -4, 5, 1, leatherLight);
        cv.rect(1, -8, 4, 4, steel); cv.rect(1, -7, 1, 2, steelLight);
        cv.rect(1, -4, 5, 3, leatherLight); cv.rect(1, -4, 5, 1, rgb(0x9A7164));
    }

    drawKnightTorsoHead(cv, bodyDX, bodyDY, pose, animTime);

    if (pose == PlayerPose::attack) {
        drawKnightAttackPose(cv, bodyDX, bodyDY, attackElapsed, swordUpgraded);
        drawPlayerSlash(fb, sx, sy, facing, attackElapsed, 0.26, swordUpgraded);
    } else if (pose == PlayerPose::block) {
        drawShieldSprite(cv, 7, -16, shieldUpgraded, true);
        cv.rect(3, -14, 4, 3, steel);
        cv.px(5, -12, steelLight);
        cv.rect(6, -10, 2, 2, leather);
        drawShieldWard(fb, sx, sy, facing, double(sx) * 0.01 + animTime, shieldUpgraded);
    } else if (pose == PlayerPose::hurt) {
        drawShieldSprite(cv, 1, -11, shieldUpgraded, false);
    } else {
        int shieldY = -15;
        if (pose == PlayerPose::jump) shieldY = -17;
        else if (pose == PlayerPose::fall) shieldY = -15;
        drawKnightShieldArm(cv, 5, shieldY + bodyDY, bodyDX, bodyDY, shieldUpgraded);
    }
}
