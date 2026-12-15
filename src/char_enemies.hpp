// Aegis of Ash — Ash Husk, Cinder Bat and Rune Sentinel pixel art.
#pragma once
#include "game.hpp"

namespace HuskPalette {
const Pixel outline = rgb(0x120D1A), cloakDark = rgb(0x2A2338), cloak = rgb(0x463A57), cloakLight = rgb(0x655374);
const Pixel bone = rgb(0xD9CCB3), boneLight = rgb(0xF1E7D0), boneShade = rgb(0x9B8C79);
const Pixel eye = rgb(0xFF8A3C), eyeHot = rgb(0xFFE08A), claw = rgb(0xCFC0A7), clawLight = rgb(0xF2E8D2), brass = rgb(0x9C7A45);
}
namespace SentinelPalette {
const Pixel outline = rgb(0x0D0B1A), robeDark = rgb(0x22243F), robe = rgb(0x353B64), robeLight = rgb(0x58629A);
const Pixel trim = rgb(0xB88A4A), trimLight = rgb(0xE8B868), helm = rgb(0x7B8AA6), helmLight = rgb(0xCBD6E4);
const Pixel eye = rgb(0xFF6B4A), eyeHot = rgb(0xFFF0C8), wood = rgb(0x8A6244), woodDark = rgb(0x4A3327);
const Pixel stringC = rgb(0xD9C8B8), glow = rgb(0xFFB347);
}

inline void drawHusk(Framebuffer &fb, const Enemy &e, int sx, int sy, double time) {
    (void)time;
    if (e.state == EnemyState::dead) return;
    using namespace HuskPalette;
    double t = e.animTime;
    bool winding = e.state == EnemyState::windup, lunging = e.state == EnemyState::lunge;
    bool recoiling = e.state == EnemyState::recover, hurting = e.state == EnemyState::hurt;
    bool walking = e.state == EnemyState::patrol || e.state == EnemyState::chase || e.state == EnemyState::recover;
    drawWorldShadow(fb, sx, sy, 16, 92);
    PixelCanvas cv(fb, sx, sy, e.facing, e.flash > 0);
    int jitter = winding ? int(std::round(std::sin(t * 58))) : 0;
    int bob = walking ? -int(std::round(std::fabs(std::sin(t * 8.5)) * 1.0)) : 0;
    int bodyDX = lunging ? 2 : (hurting ? -2 : (winding ? -2 : (recoiling ? -1 : 0)));
    int bodyDY = (winding ? 2 : 0) + (recoiling ? 1 : 0) + bob;
    cv.rect(-7 + bodyDX, -13 + bodyDY, 4, 8, cloakDark);
    cv.rect(-9 + bodyDX - (lunging ? 2 : 0), -10 + bodyDY, 3, 4, cloakDark);
    cv.px(-8 + bodyDX - (lunging ? 2 : 0), -11 + bodyDY, cloak);
    if (winding) {
        cv.thickLine(-4 + bodyDX, -15 + bodyDY, -8 + bodyDX, -21 + bodyDY, 3, outline);
        cv.thickLine(-4 + bodyDX, -15 + bodyDY, -8 + bodyDX, -21 + bodyDY, 1, cloak);
        cv.px(-9 + bodyDX, -23 + bodyDY, claw); cv.px(-8 + bodyDX, -24 + bodyDY, clawLight); cv.px(-10 + bodyDX, -21 + bodyDY, claw);
    } else if (lunging) {
        cv.thickLine(-4 + bodyDX, -14 + bodyDY, -10 + bodyDX, -12 + bodyDY, 3, outline);
        cv.thickLine(-4 + bodyDX, -14 + bodyDY, -10 + bodyDX, -12 + bodyDY, 1, cloak);
        cv.px(-11 + bodyDX, -13 + bodyDY, claw); cv.px(-11 + bodyDX, -11 + bodyDY, claw);
    } else {
        cv.thickLine(-4 + bodyDX, -15 + bodyDY, -8 + bodyDX, -9 + bodyDY, 3, outline);
        cv.thickLine(-4 + bodyDX, -15 + bodyDY, -8 + bodyDX, -9 + bodyDY, 1, cloakDark);
        cv.px(-9 + bodyDX, -8 + bodyDY, claw); cv.px(-9 + bodyDX, -6 + bodyDY, claw); cv.px(-7 + bodyDX, -7 + bodyDY, clawLight);
    }
    int stride = (walking && !recoiling) ? int(std::round(std::sin(t * 8.5) * 1.4)) : 0;
    cv.rect(-6 - stride + bodyDX, -7, 4, 4, cloakDark);
    cv.rect(-7 - stride + bodyDX, -4, 5, 3, outline); cv.rect(-7 - stride + bodyDX, -4, 4, 1, cloak);
    cv.rect(1 + stride + bodyDX, -7, 4, 4, cloak);
    cv.rect(1 + stride + bodyDX, -4, 6, 3, outline); cv.rect(2 + stride + bodyDX, -4, 4, 1, cloakLight);
    cv.rect(-7 + bodyDX, -18 + bodyDY, 13, 12, outline);
    cv.rect(-6 + bodyDX, -17 + bodyDY, 11, 9, cloak);
    cv.rect(-5 + bodyDX, -17 + bodyDY, 6, 2, cloakLight);
    cv.rect(-6 + bodyDX, -12 + bodyDY, 3, 5, cloakDark);
    cv.rect(-2 + bodyDX, -12 + bodyDY, 3, 6, cloakDark);
    cv.rect(2 + bodyDX, -12 + bodyDY, 3, 4, cloakDark);
    cv.rect(-7 + bodyDX, -7 + bodyDY, 2, 3, cloakDark);
    cv.rect(-1 + bodyDX, -6 + bodyDY, 2, 3, cloak);
    cv.rect(3 + bodyDX, -7 + bodyDY, 2, 2, cloakDark);
    cv.px(-4 + bodyDX, -13 + bodyDY, brass); cv.px(-2 + bodyDX, -11 + bodyDY, brass);
    cv.px(1 + bodyDX, -14 + bodyDY, cloakLight); cv.px(3 + bodyDX, -10 + bodyDY, cloakLight);
    cv.rect(-4 + bodyDX + jitter, -24 + bodyDY, 9, 8, outline);
    cv.rect(-5 + bodyDX + jitter, -23 + bodyDY, 2, 5, cloakDark);
    cv.rect(-3 + bodyDX + jitter, -23 + bodyDY, 7, 6, bone);
    cv.rect(-2 + bodyDX + jitter, -23 + bodyDY, 4, 1, boneLight);
    cv.rect(-3 + bodyDX + jitter, -19 + bodyDY, 3, 2, boneShade);
    cv.rect(-2 + bodyDX + jitter, -21 + bodyDY, 3, 2, outline);
    cv.rect(1 + bodyDX + jitter, -21 + bodyDY, 3, 2, outline);
    if (winding) {
        cv.rect(-1 + bodyDX + jitter, -21 + bodyDY, 2, 2, eye);
        cv.rect(2 + bodyDX + jitter, -21 + bodyDY, 2, 2, eye);
        cv.px(-1 + bodyDX + jitter, -21 + bodyDY, eyeHot); cv.px(2 + bodyDX + jitter, -21 + bodyDY, eyeHot);
        cv.rect(-1 + bodyDX + jitter, -18 + bodyDY, 4, 1, outline);
    } else {
        cv.rect(-1 + bodyDX + jitter, -20 + bodyDY, 1, 1, eye);
        cv.rect(2 + bodyDX + jitter, -20 + bodyDY, 1, 1, eye);
        if (lunging || hurting) { cv.px(-1 + bodyDX + jitter, -21 + bodyDY, eyeHot); cv.px(2 + bodyDX + jitter, -21 + bodyDY, eyeHot); }
        cv.hLine(-2 + bodyDX + jitter, -18 + bodyDY, 5, boneShade);
    }
    cv.px(-2 + bodyDX + jitter, -17 + bodyDY, boneLight);
    cv.px(0 + bodyDX + jitter, -17 + bodyDY, boneLight);
    cv.px(2 + bodyDX + jitter, -17 + bodyDY, boneLight);
    cv.rect(-3 + bodyDX, -25 + bodyDY, 2, 1, cloak);
    cv.rect(0 + bodyDX, -26 + bodyDY, 2, 2, cloakDark);
    cv.rect(2 + bodyDX, -25 + bodyDY, 2, 1, cloak);
    if (winding) {
        int hx = 6 + bodyDX, hy = -21 + bodyDY;
        cv.thickLine(3 + bodyDX, -15 + bodyDY, hx, hy, 3, outline);
        cv.thickLine(3 + bodyDX, -15 + bodyDY, hx, hy, 1, cloakLight);
        cv.rect(hx, hy - 3, 1, 3, clawLight);
        cv.px(hx + 2, hy - 2, claw); cv.px(hx + 3, hy - 1, claw); cv.px(hx + 1, hy, claw); cv.px(hx + 2, hy + 1, clawLight);
    } else if (lunging) {
        cv.thickLine(3 + bodyDX, -14 + bodyDY, 11 + bodyDX, -13 + bodyDY, 3, outline);
        cv.thickLine(3 + bodyDX, -14 + bodyDY, 11 + bodyDX, -13 + bodyDY, 1, cloakLight);
        cv.rect(12 + bodyDX, -14 + bodyDY, 3, 1, clawLight);
        cv.px(14 + bodyDX, -12 + bodyDY, claw); cv.px(13 + bodyDX, -10 + bodyDY, claw); cv.px(12 + bodyDX, -11 + bodyDY, clawLight);
    } else if (recoiling || hurting) {
        cv.thickLine(3 + bodyDX, -14 + bodyDY, 6 + bodyDX, -9 + bodyDY, 3, outline);
        cv.thickLine(3 + bodyDX, -14 + bodyDY, 6 + bodyDX, -9 + bodyDY, 1, cloak);
        cv.px(7 + bodyDX, -7 + bodyDY, claw); cv.px(6 + bodyDX, -6 + bodyDY, claw);
    } else {
        int swing = int(std::round(std::sin(t * 8.5) * 1.2));
        int hx = 7 + bodyDX, hy = -10 + bodyDY + (swing > 0 ? -1 : 0);
        cv.thickLine(3 + bodyDX, -15 + bodyDY, hx, hy, 3, outline);
        cv.thickLine(3 + bodyDX, -15 + bodyDY, hx, hy, 1, cloakLight);
        cv.px(hx + 1, hy, claw); cv.px(hx + 1, hy + 2, clawLight); cv.px(hx, hy + 3, claw); cv.px(hx + 2, hy + 1, claw);
    }
    if (winding) {
        int pulse = int(std::round((std::sin(t * 24) + 1) * 0.5 * 10)) + 8;
        fb.blendCircle(sx + e.facing * 2, sy - 16, 15, rgb(0xFF5A3C), uint8_t(12 + pulse));
    }
}

inline void drawBat(Framebuffer &fb, const Enemy &e, int sx, int sy, double time) {
    if (e.state == EnemyState::dead) return;
    bool white = e.flash > 0;
    auto col = [white](Pixel c) { return white ? 0xFFFFFFFFu : c; };
    Pixel outline = col(rgb(0x150812)), wingDark = col(rgb(0x4D1B35)), wing = col(rgb(0x7C304B)), wingHot = col(rgb(0xB64A49));
    Pixel bodyDark = col(rgb(0x5C2339)), body = col(rgb(0xA64044)), bodyLight = col(rgb(0xE06A4D));
    Pixel eye = col(rgb(0xFFE08A)), eyeHot = col(rgb(0xFFFFFF));
    bool swooping = e.state == EnemyState::swoop;
    double flutterSpeed = swooping ? 25.0 : 15.0;
    double flap = std::sin((e.animTime + e.phase) * flutterSpeed + time * 0.0);
    int flapShift = int(std::round(flap * 3.0));
    int cx = sx, cy = sy;
    if (swooping || e.state == EnemyState::hover) fb.blendCircle(cx, cy, 10, rgb(0xFF7A3C), 22);
    for (int side : {-1, 1}) {
        int elbowX = side * 7, elbowY = -2 - flapShift;
        int tipX = side * 13, tipY = -2 - flapShift * 2 - (flap > 0.3 ? 1 : 0);
        for (int ax = 2; ax <= 12; ++ax) {
            double t = double(ax - 2) / 10.0;
            double upY;
            if (ax <= 7) upY = -1.0 + double(elbowY + 1) * double(ax - 2) / 5.0;
            else upY = double(elbowY) + double(tipY - elbowY) * double(ax - 7) / 5.0;
            double sag = std::sin(t * PI) * 3.4 + (ax > 9 ? double(ax - 9) * 0.8 : 0);
            double lowY = 1.2 + sag;
            int x = cx + side * ax, intLow = int(std::round(lowY)), intUp = int(std::round(upY));
            if (intLow >= intUp) {
                for (int yy = intUp; yy <= intLow; ++yy) {
                    Pixel c;
                    if (yy == intUp) c = wingDark;
                    else if (yy == intLow) c = outline;
                    else if (ax % 3 == 0) c = wingDark;
                    else c = yy < intUp + 2 ? wingHot : wing;
                    fb.setPixel(x, cy + yy, c);
                }
            }
        }
        fb.line(cx + side * 2, cy - 1, cx + elbowX, cy + elbowY, wingDark);
        fb.line(cx + elbowX, cy + elbowY, cx + tipX, cy + tipY, wingDark);
        fb.setPixel(cx + tipX, cy + tipY, outline);
        fb.setPixel(cx + tipX, cy + tipY + 1, outline);
    }
    fb.rect(cx - 3, cy - 3, 7, 6, outline);
    fb.rect(cx - 2, cy - 3, 5, 5, bodyDark);
    fb.rect(cx - 2, cy - 2, 4, 3, body);
    fb.rect(cx - 1, cy - 3, 2, 1, bodyLight);
    fb.setPixel(cx - 3, cy - 5, outline); fb.setPixel(cx - 2, cy - 5, bodyDark);
    fb.setPixel(cx + 3, cy - 5, outline); fb.setPixel(cx + 2, cy - 5, bodyDark);
    fb.setPixel(cx - 2, cy - 4, outline); fb.setPixel(cx + 2, cy - 4, outline);
    fb.rect(cx - 2, cy - 3, 2, 2, eye); fb.rect(cx + 1, cy - 3, 2, 2, eye);
    fb.setPixel(cx - 2, cy - 3, eyeHot); fb.setPixel(cx + 1, cy - 3, eyeHot);
    fb.setPixel(cx - 1, cy + 2, outline); fb.setPixel(cx + 1, cy + 2, outline);
    fb.setPixel(cx - 1, cy + 3, eyeHot); fb.setPixel(cx + 1, cy + 3, eyeHot);
    int w = int(std::round(std::sin((e.animTime + e.phase) * 9) * 1.5));
    fb.setPixel(cx - 1, cy + 4, bodyDark);
    fb.setPixel(cx + w, cy + 5, body);
    fb.setPixel(cx + w, cy + 6, wingHot);
}

inline void drawSentinel(Framebuffer &fb, const Enemy &e, int sx, int sy, double time, int screenPlayerX, int screenPlayerY) {
    if (e.state == EnemyState::dead) return;
    using namespace SentinelPalette;
    bool aiming = e.state == EnemyState::aim, firing = e.state == EnemyState::fireRecover;
    double p = aiming ? std::max(0.0, std::min(1.0, 1 - e.timer / 0.62)) : 0;
    int muzzleScreenX = sx + e.facing * 16, muzzleScreenY = sy - 14;
    if (aiming) {
        double x0 = double(sx + e.facing * 8), y0 = double(sy - 14);
        double x1 = double(screenPlayerX), y1 = double(screenPlayerY);
        double dx = x1 - x0, dy = y1 - y0;
        double dist = std::hypot(dx, dy);
        double maxDist = std::min(dist, 270.0);
        double d = 18;
        while (d < maxDist) {
            double t = d / std::max(1.0, dist);
            int px = int(std::round(x0 + dx * t)), py = int(std::round(y0 + dy * t));
            uint8_t a = uint8_t(50 + 120 * std::min(1.0, d / 120.0));
            fb.blendPixel(px, py, eye, a);
            if (d < 60) fb.blendPixel(px, py + 1, eye, uint8_t(double(a) * 0.6));
            d += 11;
        }
        int rr = 2 + int(p * 4);
        drawGlow(fb, muzzleScreenX, muzzleScreenY, 7 + rr * 2, glow, uint8_t(40 + p * 40));
        fb.circle(muzzleScreenX, muzzleScreenY, rr, glow);
        fb.circle(muzzleScreenX, muzzleScreenY, std::max(1, rr - 2), rgb(0xFFF3C4));
        if (rr >= 3) fb.setPixel(muzzleScreenX, muzzleScreenY, rgb(0xFFFFFF));
    }
    drawWorldShadow(fb, sx, sy, 15, 88);
    int jitter = (aiming && p > 0.75) ? int(std::round(std::sin(time * 70))) : 0;
    PixelCanvas cv(fb, sx + jitter, sy, e.facing, e.flash > 0);
    drawGlow(fb, sx + e.facing * 3, sy - 21, 5, eye, aiming ? 46 : 30);
    cv.rect(-7, -7, 14, 7, outline);
    cv.rect(-6, -7, 12, 6, robeDark);
    cv.rect(-6, -3, 12, 1, trim);
    cv.rect(-6, -2, 12, 1, outline);
    cv.rect(-5, -7, 2, 5, robe); cv.rect(2, -7, 3, 5, robe); cv.rect(-1, -7, 2, 5, robeLight);
    cv.rect(5, -2, 3, 2, outline); cv.px(6, -2, robeDark);
    cv.rect(-5, -18, 10, 12, outline);
    cv.rect(-4, -17, 8, 10, robe);
    cv.rect(-4, -17, 3, 7, robeLight);
    cv.rect(2, -16, 2, 6, robeDark);
    cv.rect(-1, -17, 2, 9, robeDark);
    cv.px(0, -15, trim); cv.px(0, -13, trimLight); cv.px(0, -11, trim);
    cv.rect(-5, -9, 10, 2, outline); cv.rect(-4, -9, 8, 1, trim); cv.px(0, -9, trimLight);
    cv.rect(-7, -19, 5, 4, outline); cv.rect(-6, -18, 4, 2, robeLight);
    cv.rect(2, -19, 5, 4, outline); cv.rect(2, -18, 4, 2, robe);
    cv.rect(-4, -26, 9, 9, outline);
    cv.rect(-3, -25, 7, 7, robe);
    cv.rect(-3, -25, 2, 5, robeLight);
    cv.rect(-2, -27, 3, 2, robe);
    cv.px(2, -28, robeDark); cv.px(3, -28, robe);
    cv.rect(1, -25, 3, 1, helm);
    cv.rect(-3, -18, 7, 1, trim);
    cv.rect(0, -24, 4, 5, outline);
    cv.rect(2, -22, 2, 1, eye);
    if (aiming) { cv.rect(2, -23, 2, 2, eye); cv.px(2, -23, eyeHot); }
    else if (firing) cv.px(3, -22, eyeHot);
    if (aiming) {
        cv.thickLine(2, -15, 8, -14, 3, outline); cv.thickLine(2, -15, 8, -14, 1, robeLight);
        cv.rect(8, -17, 2, 2, trim);
        cv.rect(4, -16, 12, 4, outline);
        cv.rect(5, -15, 10, 2, wood);
        cv.rect(5, -15, 8, 1, rgb(0xA87A56));
        cv.rect(14, -15, 2, 2, trimLight);
        cv.rect(13, -22, 2, 3, outline); cv.rect(13, -20, 1, 2, woodDark);
        cv.rect(13, -18, 2, 4, woodDark); cv.rect(13, -14, 2, 3, woodDark);
        cv.rect(13, -12, 1, 2, outline); cv.rect(13, -23, 1, 2, outline);
        fb.line(sx + e.facing * 13, sy - 21, sx + e.facing * 7, sy - 14, stringC);
        fb.line(sx + e.facing * 13, sy - 11, sx + e.facing * 7, sy - 14, stringC);
    } else if (firing) {
        int recoil = -2;
        cv.thickLine(2, -15, 8, -14, 3, outline); cv.thickLine(2, -15, 8, -14, 1, robeLight);
        cv.rect(8, -17, 2, 2, trim);
        cv.rect(4 + recoil, -16, 12, 4, outline);
        cv.rect(5 + recoil, -15, 10, 2, wood);
        cv.rect(13 + recoil, -22, 2, 11, outline);
        cv.rect(13 + recoil, -20, 1, 7, woodDark);
        cv.px(16, -15, rgb(0xFFD36A)); cv.px(17, -16, rgb(0xFF9B4A)); cv.px(18, -14, rgb(0x9A8AA0));
    } else {
        cv.thickLine(2, -15, 6, -12, 3, outline); cv.thickLine(2, -15, 6, -12, 1, robeLight);
        cv.rect(5, -13, 3, 2, trim);
        cv.thickLine(6, -11, 12, -7, 4, outline);
        cv.thickLine(6, -11, 12, -7, 2, wood);
        cv.thickLine(10, -13, 13, -5, 2, woodDark);
        cv.px(11, -10, trimLight); cv.px(12, -8, trimLight);
    }
}

inline void drawEnemySprite(Framebuffer &fb, const Enemy &e, int sx, int sy, double time, int screenPlayerX, int screenPlayerY) {
    switch (e.kind) {
        case EnemyKind::husk: drawHusk(fb, e, sx, sy, time); break;
        case EnemyKind::bat: drawBat(fb, e, sx, sy, time); break;
        case EnemyKind::sentinel: drawSentinel(fb, e, sx, sy, time, screenPlayerX, screenPlayerY); break;
    }
}

inline void drawUpgradeBadge(Framebuffer &fb, int x, int y, const std::string &text, Pixel color, double time) {
    (void)time;
    int w = PixelFont::width(text) + 12;
    fb.blendRect(x, y, w, 13, rgb(0x0B0812), 170);
    fb.hLine(x, y, w, withAlpha(color, 150));
    fb.hLine(x, y + 12, w, withAlpha(color, 110));
    PixelFont::draw(fb, text, x + 6, y + 3, withAlpha(color, 235), 1, TextAlign::Left, rgb(0x09060F));
}
