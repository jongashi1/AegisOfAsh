// Aegis of Ash — Windows port. Core types, colour helpers, RNG and pixel framebuffer.
#pragma once
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <fstream>
#include <functional>
#include <optional>
#include <string>
#include <vector>

using Pixel = uint32_t;
constexpr double PI = 3.14159265358979323846;

inline Pixel rgb(uint32_t hex, uint8_t alpha = 255) { return (uint32_t(alpha) << 24) | (hex & 0x00FFFFFFu); }
inline uint32_t alphaOf(Pixel c) { return (c >> 24) & 0xFFu; }
inline uint32_t redOf(Pixel c) { return (c >> 16) & 0xFFu; }
inline uint32_t greenOf(Pixel c) { return (c >> 8) & 0xFFu; }
inline uint32_t blueOf(Pixel c) { return c & 0xFFu; }

inline Pixel mixColor(Pixel a, Pixel b, double t) {
    double tt = std::max(0.0, std::min(1.0, t));
    uint32_t r = uint32_t(double(redOf(a)) * (1 - tt) + double(redOf(b)) * tt);
    uint32_t g = uint32_t(double(greenOf(a)) * (1 - tt) + double(greenOf(b)) * tt);
    uint32_t bl = uint32_t(double(blueOf(a)) * (1 - tt) + double(blueOf(b)) * tt);
    return 0xFF000000u | (r << 16) | (g << 8) | bl;
}
inline Pixel withAlpha(Pixel c, uint8_t a) { return (c & 0x00FFFFFFu) | (uint32_t(a) << 24); }

inline uint32_t hash2(int a, int b) {
    uint32_t n = uint32_t(a) * 374761393u + uint32_t(b) * 668265263u;
    n = (n ^ (n >> 13)) * 1274126177u;
    n ^= n >> 16;
    return n;
}

inline double clampd(double v, double lo, double hi) { return v < lo ? lo : (v > hi ? hi : v); }
inline int clampi(int v, int lo, int hi) { return v < lo ? lo : (v > hi ? hi : v); }
inline double easeOutCubic(double t) { double x = 1 - t; return 1 - x * x * x; }
inline double easeInCubic(double t) { return t * t * t; }
inline int signumInt(double v) { return v > 0.0001 ? 1 : (v < -0.0001 ? -1 : 0); }

struct RNG {
    uint64_t state;
    explicit RNG(uint64_t seed = 0xC0FFEE1234ULL) : state(seed) {}
    uint32_t next() {
        state = state * 6364136223846793005ULL + 1442695040888963407ULL;
        return uint32_t(state >> 32);
    }
    double dbl() { return double(next()) / double(0xFFFFFFFFu); }
    double range(double a, double b) { return a + (b - a) * dbl(); }
    int intRange(int a, int b) {
        if (b <= a) return a;
        return a + int(next() % uint32_t(b - a + 1));
    }
    bool chance(double p) { return dbl() < p; }
};

// MARK: - Geometry helpers (doubles mirror Swift's CGFloat on 64-bit)

struct Point { double x = 0, y = 0; };
struct Vec { double dx = 0, dy = 0; };
struct Size { double w = 0, h = 0; };

struct Rect {
    double x = 0, y = 0, w = 0, h = 0;
    double minX() const { return x; }
    double maxX() const { return x + w; }
    double minY() const { return y; }
    double maxY() const { return y + h; }
    double midX() const { return x + w * 0.5; }
    double midY() const { return y + h * 0.5; }
    bool intersects(const Rect &o) const {
        return !(o.x >= x + w || o.x + o.w <= x || o.y >= y + h || o.y + o.h <= y);
    }
    Rect inset(double dx, double dy) const { return Rect{x + dx, y + dy, w - dx * 2, h - dy * 2}; }
    Rect offset(double dx, double dy) const { return Rect{x + dx, y + dy, w, h}; }
};

// MARK: - Framebuffer

struct Framebuffer {
    static const int W = 480, H = 270;
    std::vector<Pixel> pixels;
    Framebuffer() : pixels(W * H, 0xFF000000u) { pixels.shrink_to_fit(); }

    void clear(Pixel c) { std::fill(pixels.begin(), pixels.end(), c); }
    bool inBounds(int x, int y) const { return x >= 0 && y >= 0 && x < W && y < H; }
    void setPixel(int x, int y, Pixel c) {
        if (x < 0 || y < 0 || x >= W || y >= H) return;
        pixels[y * W + x] = c;
    }
    void pxSet(int x, int y, Pixel c) { setPixel(x, y, c); }
    void px(int x, int y, Pixel c) { setPixel(x, y, c); }
    void blendPixel(int x, int y, Pixel c, uint8_t alpha) {
        if (x < 0 || y < 0 || x >= W || y >= H || alpha == 0) return;
        uint32_t a = alpha, ia = 255 - a;
        size_t i = size_t(y) * W + x;
        Pixel d = pixels[i];
        uint32_t r = (redOf(c) * a + redOf(d) * ia) / 255;
        uint32_t g = (greenOf(c) * a + greenOf(d) * ia) / 255;
        uint32_t b = (blueOf(c) * a + blueOf(d) * ia) / 255;
        pixels[i] = 0xFF000000u | (r << 16) | (g << 8) | b;
    }
    void rect(int x, int y, int w, int h, Pixel c) {
        if (w <= 0 || h <= 0) return;
        int x0 = std::max(0, x), y0 = std::max(0, y);
        int x1 = std::min(W, x + w), y1 = std::min(H, y + h);
        if (x0 >= x1 || y0 >= y1) return;
        for (int yy = y0; yy < y1; ++yy) {
            Pixel *row = &pixels[size_t(yy) * W];
            for (int xx = x0; xx < x1; ++xx) row[xx] = c;
        }
    }
    void blendRect(int x, int y, int w, int h, Pixel c, uint8_t alpha) {
        if (alpha == 0 || w <= 0 || h <= 0) return;
        int x0 = std::max(0, x), y0 = std::max(0, y);
        int x1 = std::min(W, x + w), y1 = std::min(H, y + h);
        if (x0 >= x1 || y0 >= y1) return;
        for (int yy = y0; yy < y1; ++yy)
            for (int xx = x0; xx < x1; ++xx) blendPixel(xx, yy, c, alpha);
    }
    void gradientRect(int x, int y, int w, int h, Pixel top, Pixel bottom) {
        if (h <= 0) return;
        for (int row = 0; row < h; ++row) {
            double t = h == 1 ? 0.0 : double(row) / double(h - 1);
            rect(x, y + row, w, 1, mixColor(top, bottom, t));
        }
    }
    void hLine(int x, int y, int w, Pixel c) { rect(x, y, w, 1, c); }
    void vLine(int x, int y, int h, Pixel c) { rect(x, y, 1, h, c); }
    void blendHLine(int x, int y, int w, Pixel c, uint8_t a) { blendRect(x, y, w, 1, c, a); }
    void line(int x0, int y0, int x1, int y1, Pixel c) {
        int x = x0, y = y0;
        int dx = std::abs(x1 - x0), sx = x0 < x1 ? 1 : -1;
        int dy = -std::abs(y1 - y0), sy = y0 < y1 ? 1 : -1;
        int err = dx + dy;
        while (true) {
            setPixel(x, y, c);
            if (x == x1 && y == y1) break;
            int e2 = 2 * err;
            if (e2 >= dy) { err += dy; x += sx; }
            if (e2 <= dx) { err += dx; y += sy; }
        }
    }
    void circle(int cx, int cy, int r, Pixel c) {
        if (r <= 0) { setPixel(cx, cy, c); return; }
        int rr = r * r + r;
        for (int dy = -r; dy <= r; ++dy) {
            int span = int(std::sqrt(double(std::max(0, rr - dy * dy))));
            rect(cx - span, cy + dy, span * 2 + 1, 1, c);
        }
    }
    void blendCircle(int cx, int cy, int r, Pixel c, uint8_t alpha) {
        if (r <= 0 || alpha == 0) return;
        int rr = r * r + r;
        for (int dy = -r; dy <= r; ++dy) {
            int span = int(std::sqrt(double(std::max(0, rr - dy * dy))));
            blendRect(cx - span, cy + dy, span * 2 + 1, 1, c, alpha);
        }
    }
    void ring(int cx, int cy, int r, Pixel c) {
        if (r <= 0) return;
        int x = r, y = 0, err = 1 - r;
        while (x >= y) {
            setPixel(cx + x, cy + y, c); setPixel(cx + y, cy + x, c);
            setPixel(cx - y, cy + x, c); setPixel(cx - x, cy + y, c);
            setPixel(cx - x, cy - y, c); setPixel(cx - y, cy - x, c);
            setPixel(cx + y, cy - x, c); setPixel(cx + x, cy - y, c);
            ++y;
            if (err < 0) err += 2 * y + 1; else { --x; err += 2 * (y - x) + 1; }
        }
    }
    void blendRing(int cx, int cy, int r, Pixel c, uint8_t alpha) {
        if (r <= 0) return;
        int x = r, y = 0, err = 1 - r;
        while (x >= y) {
            blendPixel(cx + x, cy + y, c, alpha); blendPixel(cx + y, cy + x, c, alpha);
            blendPixel(cx - y, cy + x, c, alpha); blendPixel(cx - x, cy + y, c, alpha);
            blendPixel(cx - x, cy - y, c, alpha); blendPixel(cx - y, cy - x, c, alpha);
            blendPixel(cx + y, cy - x, c, alpha); blendPixel(cx + x, cy - y, c, alpha);
            ++y;
            if (err < 0) err += 2 * y + 1; else { --x; err += 2 * (y - x) + 1; }
        }
    }
    void thumbnail(int x, int y, int w, int h, Pixel c, uint8_t alpha = 255) {
        if (w <= 0 || h <= 0) return;
        int x0 = std::max(0, x), y0 = std::max(0, y);
        int x1 = std::min(W, x + w), y1 = std::min(H, y + h);
        if (x0 >= x1 || y0 >= y1) return;
        for (int yy = y0; yy < y1; ++yy)
            for (int xx = x0; xx < x1; ++xx)
                if (((xx + yy) & 1) == 0) {
                    if (alpha >= 255) pixels[size_t(yy) * W + xx] = c; else blendPixel(xx, yy, c, alpha);
                }
    }

    // Writes a 24-bit BMP (used by the headless test harness and developer tools).
    bool writeBMP(const std::string &path) const {
        const int rowBytes = (W * 3 + 3) & ~3;
        const int dataSize = rowBytes * H;
        std::vector<uint8_t> hdr(54, 0);
        hdr[0] = 'B'; hdr[1] = 'M';
        uint32_t fileSize = uint32_t(54 + dataSize);
        std::memcpy(&hdr[2], &fileSize, 4);
        uint32_t off = 54; std::memcpy(&hdr[10], &off, 4);
        uint32_t ih = 40; std::memcpy(&hdr[14], &ih, 4);
        int32_t w = W, h = H; std::memcpy(&hdr[18], &w, 4); std::memcpy(&hdr[22], &h, 4);
        uint16_t planes = 1, bpp = 24; std::memcpy(&hdr[26], &planes, 2); std::memcpy(&hdr[28], &bpp, 2);
        std::memcpy(&hdr[34], &dataSize, 4);
        std::ofstream f(path, std::ios::binary);
        if (!f) return false;
        f.write(reinterpret_cast<const char *>(hdr.data()), 54);
        std::vector<uint8_t> row(rowBytes, 0);
        for (int y = H - 1; y >= 0; --y) {
            for (int x = 0; x < W; ++x) {
                Pixel c = pixels[size_t(y) * W + x];
                row[x * 3 + 0] = uint8_t(blueOf(c));
                row[x * 3 + 1] = uint8_t(greenOf(c));
                row[x * 3 + 2] = uint8_t(redOf(c));
            }
            f.write(reinterpret_cast<const char *>(row.data()), rowBytes);
        }
        return true;
    }
};

// MARK: - Input

struct InputState {
    bool left = false, right = false, down = false, up = false;
    bool jumpPressed = false, jumpHeld = false;
    bool attackPressed = false, attackHeld = false;
    bool blockPressed = false, blockHeld = false;
    bool dodgePressed = false, dodgeHeld = false;
    bool interactPressed = false;
    bool pausePressed = false;
    bool confirmPressed = false;
    bool restartPressed = false;
    bool mutePressed = false;

    void clearEdges() {
        jumpPressed = attackPressed = blockPressed = dodgePressed = false;
        interactPressed = pausePressed = confirmPressed = restartPressed = mutePressed = false;
    }
};

// MARK: - Sound identifiers

enum class SoundEffect {
    jump, attack, hit, hurt, block, guardBreak, dodge, pickup, shatter, reflect,
    bossRoar, bossSlam, bossCast, bossHit, bossDeath, death, rest, ward, deny, denySoft, select, step, mote,
    COUNT
};
