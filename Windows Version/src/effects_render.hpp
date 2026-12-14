// Aegis of Ash — particles and projectiles.
#pragma once
#include "game.hpp"

inline void drawParticles(Framebuffer &fb, const std::vector<Particle> &particles, Point cam) {
    double camX = cam.x, camY = cam.y;
    for (const Particle &p : particles) {
        int sx = int(std::round(p.x - camX)), sy = int(std::round(p.y - camY));
        if (sx < -16 || sx > fb.W + 16 || sy < -16 || sy > fb.H + 16) continue;
        double ratio = std::max(0.0, std::min(1.0, p.life / std::max(0.001, p.maxLife)));
        int sz = std::max(1, int(std::round(p.size)));
        switch (p.kind) {
            case ParticleKind::square: case ParticleKind::debris: {
                uint8_t a = uint8_t(std::max(0.0, std::min(255.0, ratio * 255)));
                if (ratio < 0.999) fb.blendRect(sx - sz / 2, sy - sz / 2, sz, sz, p.color, a);
                else fb.rect(sx - sz / 2, sy - sz / 2, sz, sz, p.color);
                break;
            }
            case ParticleKind::spark: {
                uint8_t a = uint8_t(std::max(0.0, std::min(255.0, (0.35 + ratio * 0.65) * 255)));
                if (sz >= 2) fb.blendRect(sx - sz / 2, sy - sz / 2, sz, sz, p.color, a);
                else fb.blendPixel(sx, sy, p.color, a);
                if (sz >= 2) fb.blendPixel(sx, sy, rgb(0xFFFFFF), a);
                break;
            }
            case ParticleKind::ember: {
                uint8_t a = uint8_t(std::max(0.0, std::min(255.0, ratio * 210)));
                fb.blendCircle(sx, sy, sz + 2, p.color, uint8_t(double(a) * 0.35));
                fb.blendRect(sx - sz / 2, sy - sz / 2, sz, sz, p.color, uint8_t(std::max(0.0, std::min(255.0, ratio * 255))));
                if (ratio > 0.45) fb.blendPixel(sx, sy - 1, rgb(0xFFFFFF), uint8_t(double(a) * 0.9));
                break;
            }
            case ParticleKind::dust: {
                uint8_t a = uint8_t(std::max(0.0, std::min(255.0, ratio * 150)));
                fb.blendRect(sx - sz, sy - 1, sz * 2, 2, p.color, a);
                break;
            }
            case ParticleKind::wisp:
                fb.blendPixel(sx, sy, p.color, uint8_t(std::max(0.0, std::min(255.0, ratio * 190))));
                break;
        }
    }
}

inline void drawProjectile(Framebuffer &fb, const Projectile &pr, Point cam, double time) {
    int cx = int(std::round(pr.pos.x - cam.x)), cy = int(std::round(pr.pos.y - cam.y));
    bool friendly = pr.friendly;
    if (pr.kind == ProjectileKind::bolt) {
        double speed = std::max(0.001, std::hypot(pr.vel.dx, pr.vel.dy));
        double ux = pr.vel.dx / speed, uy = pr.vel.dy / speed;
        double tailLen = friendly ? 18 : 14;
        double d = 2;
        while (d < tailLen) {
            double t = d / tailLen;
            int px = int(std::round(double(cx) - ux * d)), py = int(std::round(double(cy) - uy * d));
            Pixel c = friendly ? (d < 8 ? rgb(0xE9FFFC) : rgb(0x6FE8F0)) : (d < 8 ? rgb(0xFFE08A) : rgb(0xFF7A3A));
            fb.blendPixel(px, py, c, uint8_t((1 - t) * 200));
            d += 1.5;
        }
        int fx = int(std::round(double(cx) - ux * 8)), fy = int(std::round(double(cy) - uy * 8));
        fb.pxSet(fx, fy, friendly ? rgb(0xFFE08A) : rgb(0xE8E0C8));
        fb.pxSet(fx + int(std::round(uy * 2)), fy - int(std::round(ux * 2)), friendly ? rgb(0xFFE08A) : rgb(0xC8BFA8));
        fb.pxSet(fx - int(std::round(uy * 2)), fy + int(std::round(ux * 2)), friendly ? rgb(0xFFE08A) : rgb(0xC8BFA8));
        int steps = 9;
        for (int s = 0; s <= steps; ++s) {
            double t = double(s) / double(steps);
            int px = int(std::round(double(cx) - ux * (7 - t * 10)));
            int py = int(std::round(double(cy) - uy * (7 - t * 10)));
            fb.pxSet(px, py, friendly ? (t > 0.4 ? rgb(0xE9FFFC) : rgb(0x8DF4FF)) : (t > 0.4 ? rgb(0xFFE08A) : rgb(0xFF9B4A)));
            fb.pxSet(px, py + 1, friendly ? rgb(0x3FA8C4) : rgb(0x6B2A2A));
        }
        fb.pxSet(cx, cy, rgb(0xFFFFFF));
        fb.pxSet(cx - int(std::round(ux)), cy - int(std::round(uy)), rgb(0xFFFFFF));
        drawGlow(fb, cx, cy, friendly ? 11 : 8, friendly ? rgb(0x6FE8F0) : rgb(0xFF8A3C), 34);
    } else if (pr.kind == ProjectileKind::ember) {
        double speed = std::max(0.001, std::hypot(pr.vel.dx, pr.vel.dy));
        double ux = pr.vel.dx / speed, uy = pr.vel.dy / speed;
        for (int k = 0; k < 4; ++k) {
            double d = double(5 + k * 4);
            double wob = std::sin(time * 15 + double(k) * 1.7 + pr.age * 3);
            int px = int(std::round(double(cx) - ux * d + wob * 2));
            int py = int(std::round(double(cy) - uy * d + std::cos(time * 12 + double(k)) * 1.5));
            fb.blendPixel(px, py, friendly ? (k % 2 == 0 ? rgb(0x8DF4FF) : rgb(0xFFE08A)) : (k % 2 == 0 ? rgb(0xFF9B3D) : rgb(0xFF5A3A)), uint8_t(180 - k * 35));
        }
        int r = friendly ? 5 : 4;
        int pulse = int(std::round(std::sin(time * 18 + double(cx) * 0.3)));
        drawGlow(fb, cx, cy, (friendly ? 14 : 11) + pulse, friendly ? rgb(0x6FE8F0) : rgb(0xFF6B35), friendly ? 50 : 42);
        fb.circle(cx, cy, r + 1 + (pulse > 0 ? 1 : 0), friendly ? rgb(0x2D8BA8) : rgb(0x7A1F38));
        fb.circle(cx, cy, r, friendly ? rgb(0x63E3EC) : rgb(0xFF6B35));
        fb.circle(cx, cy, std::max(1, r - 2), friendly ? rgb(0xB8FFFA) : rgb(0xFFC24D));
        fb.rect(cx - 1, cy - 1, 2, 2, friendly ? rgb(0xFFFFFF) : rgb(0xFFF6D8));
        for (int k = 0; k < 2; ++k) {
            double a = time * 7 + double(k) * 2.4 + pr.age;
            int px = cx + int(std::round(std::cos(a) * double(r + 4)));
            int py = cy + int(std::round(std::sin(a) * double(r + 4)));
            fb.pxSet(px, py, rgb(0xFFE08A));
        }
    } else {
        int groundY = int(std::round(480 - cam.y));
        int dir = pr.vel.dx >= 0 ? 1 : -1;
        drawGlow(fb, cx, groundY - 8, 24, rgb(0xFF6B35), 38);
        const int heights[6] = {8, 14, 19, 15, 9, 6};
        const int widths[6] = {5, 7, 9, 8, 6, 4};
        for (int k = 0; k < 6; ++k) {
            int baseOff = (k * 4) - 10;
            int h = heights[k] + int(std::round(std::sin(time * 24 + double(k) * 1.3) * 2));
            int w = widths[k];
            for (int row = 0; row < h; ++row) {
                double t = double(row) / double(std::max(1, h));
                int ww = std::max(1, int(std::round(double(w) * (1.0 - t) + 0.4)));
                int lean = int(std::round(std::sin(time * 16 + double(k) * 0.9 + t * 2.4) * 2.2 * (1 - t)));
                int x = cx + baseOff - dir * int(std::round(t * 4.0)) + lean;
                Pixel c;
                if (row >= h - 3) c = rgb(0xFFF6D8);
                else if (row >= h / 2) c = rgb(0xFFB347);
                else if (row >= h / 4) c = rgb(0xFF7A2E);
                else c = rgb(0xC23A3E);
                fb.rect(x - ww / 2, groundY - 2 - row, ww, 1, c);
            }
        }
        fb.rect(cx - 13, groundY - 3, 26, 2, rgb(0xFF9B3D));
        fb.rect(cx - 9, groundY - 4, 18, 1, rgb(0xFFE08A));
        fb.rect(cx - 14, groundY - 1, 28, 1, rgb(0x6B2036));
    }
}
