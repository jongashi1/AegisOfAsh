// Aegis of Ash — hand-built 5x7 bitmap font, ported from the macOS version.
#pragma once
#include "core.hpp"
#include <array>

enum class TextAlign { Left, Center, Right };

struct PixelFont {
    struct FontTable { std::array<std::array<uint8_t, 7>, 128> bits{}; std::array<bool, 128> present{}; };
    static const FontTable &table() {
        static FontTable ft = {};
        static bool init = false;
        if (!init) {
            init = true;
            ft.bits[32] = { 0,  0,  0,  0,  0,  0,  0};
            ft.present[32] = true;
            ft.bits[65] = {14, 17, 17, 31, 17, 17, 17};
            ft.present[65] = true;
            ft.bits[66] = {30, 17, 17, 30, 17, 17, 30};
            ft.present[66] = true;
            ft.bits[67] = {14, 17, 16, 16, 16, 17, 14};
            ft.present[67] = true;
            ft.bits[68] = {30, 17, 17, 17, 17, 17, 30};
            ft.present[68] = true;
            ft.bits[69] = {31, 16, 16, 30, 16, 16, 31};
            ft.present[69] = true;
            ft.bits[70] = {31, 16, 16, 30, 16, 16, 16};
            ft.present[70] = true;
            ft.bits[71] = {14, 17, 16, 23, 17, 17, 15};
            ft.present[71] = true;
            ft.bits[72] = {17, 17, 17, 31, 17, 17, 17};
            ft.present[72] = true;
            ft.bits[73] = {31,  4,  4,  4,  4,  4, 31};
            ft.present[73] = true;
            ft.bits[74] = { 7,  2,  2,  2,  2, 18, 12};
            ft.present[74] = true;
            ft.bits[75] = {17, 18, 20, 24, 20, 18, 17};
            ft.present[75] = true;
            ft.bits[76] = {16, 16, 16, 16, 16, 16, 31};
            ft.present[76] = true;
            ft.bits[77] = {17, 27, 21, 21, 17, 17, 17};
            ft.present[77] = true;
            ft.bits[78] = {17, 25, 21, 19, 17, 17, 17};
            ft.present[78] = true;
            ft.bits[79] = {14, 17, 17, 17, 17, 17, 14};
            ft.present[79] = true;
            ft.bits[80] = {30, 17, 17, 30, 16, 16, 16};
            ft.present[80] = true;
            ft.bits[81] = {14, 17, 17, 17, 21, 18, 13};
            ft.present[81] = true;
            ft.bits[82] = {30, 17, 17, 30, 20, 18, 17};
            ft.present[82] = true;
            ft.bits[83] = {15, 16, 16, 14,  1,  1, 30};
            ft.present[83] = true;
            ft.bits[84] = {31,  4,  4,  4,  4,  4,  4};
            ft.present[84] = true;
            ft.bits[85] = {17, 17, 17, 17, 17, 17, 14};
            ft.present[85] = true;
            ft.bits[86] = {17, 17, 17, 17, 17, 10,  4};
            ft.present[86] = true;
            ft.bits[87] = {17, 17, 17, 21, 21, 27, 17};
            ft.present[87] = true;
            ft.bits[88] = {17, 17, 10,  4, 10, 17, 17};
            ft.present[88] = true;
            ft.bits[89] = {17, 17, 10,  4,  4,  4,  4};
            ft.present[89] = true;
            ft.bits[90] = {31,  1,  2,  4,  8, 16, 31};
            ft.present[90] = true;
            ft.bits[48] = {14, 17, 19, 21, 25, 17, 14};
            ft.present[48] = true;
            ft.bits[49] = { 4, 12,  4,  4,  4,  4, 14};
            ft.present[49] = true;
            ft.bits[50] = {14, 17,  1,  2,  4,  8, 31};
            ft.present[50] = true;
            ft.bits[51] = {30,  1,  1, 14,  1,  1, 30};
            ft.present[51] = true;
            ft.bits[52] = { 2,  6, 10, 18, 31,  2,  2};
            ft.present[52] = true;
            ft.bits[53] = {31, 16, 30,  1,  1, 17, 14};
            ft.present[53] = true;
            ft.bits[54] = { 6,  8, 16, 30, 17, 17, 14};
            ft.present[54] = true;
            ft.bits[55] = {31,  1,  2,  4,  8,  8,  8};
            ft.present[55] = true;
            ft.bits[56] = {14, 17, 17, 14, 17, 17, 14};
            ft.present[56] = true;
            ft.bits[57] = {14, 17, 17, 15,  1,  2, 12};
            ft.present[57] = true;
            ft.bits[46] = { 0,  0,  0,  0,  0, 12, 12};
            ft.present[46] = true;
            ft.bits[44] = { 0,  0,  0,  0,  6,  4,  8};
            ft.present[44] = true;
            ft.bits[33] = { 4,  4,  4,  4,  4,  0,  4};
            ft.present[33] = true;
            ft.bits[63] = {14, 17,  1,  2,  4,  0,  4};
            ft.present[63] = true;
            ft.bits[58] = { 0,  4,  4,  0,  4,  4,  0};
            ft.present[58] = true;
            ft.bits[59] = { 0,  4,  4,  0,  4,  4,  8};
            ft.present[59] = true;
            ft.bits[45] = { 0,  0,  0, 31,  0,  0,  0};
            ft.present[45] = true;
            ft.bits[43] = { 0,  4,  4, 31,  4,  4,  0};
            ft.present[43] = true;
            ft.bits[47] = { 1,  2,  2,  4,  8,  8, 16};
            ft.present[47] = true;
            ft.bits[40] = { 2,  4,  8,  8,  8,  4,  2};
            ft.present[40] = true;
            ft.bits[41] = { 8,  4,  2,  2,  2,  4,  8};
            ft.present[41] = true;
            ft.bits[91] = {14,  8,  8,  8,  8,  8, 14};
            ft.present[91] = true;
            ft.bits[93] = {14,  2,  2,  2,  2,  2, 14};
            ft.present[93] = true;
            ft.bits[60] = { 2,  4,  8, 16,  8,  4,  2};
            ft.present[60] = true;
            ft.bits[62] = { 8,  4,  2,  1,  2,  4,  8};
            ft.present[62] = true;
            ft.bits[61] = { 0,  0, 31,  0, 31,  0,  0};
            ft.present[61] = true;
            ft.bits[39] = { 4,  4,  0,  0,  0,  0,  0};
            ft.present[39] = true;
            ft.bits[34] = {10, 10,  0,  0,  0,  0,  0};
            ft.present[34] = true;
            ft.bits[37] = {25, 26,  2,  4,  8, 11, 19};
            ft.present[37] = true;
            ft.bits[38] = {12, 18, 20,  8, 21, 18, 13};
            ft.present[38] = true;
            ft.bits[42] = { 0, 21, 14, 31, 14, 21,  0};
            ft.present[42] = true;
            ft.bits[35] = {10, 10, 31, 10, 31, 10, 10};
            ft.present[35] = true;
            ft.bits[95] = { 0,  0,  0,  0,  0,  0, 31};
            ft.present[95] = true;
            ft.bits[94] = { 4, 10, 17,  0,  0,  0,  0};
            ft.present[94] = true;
            ft.bits[126] = { 0,  0,  8, 21,  2,  0,  0};
            ft.present[126] = true;
            ft.bits[124] = { 4,  4,  4,  4,  4,  4,  4};
            ft.present[124] = true;
        }
        return ft;
    }
    static int width(const std::string &text, int scale = 1) {
        int n = int(text.size());
        if (n == 0) return 0;
        return n * 6 * scale - scale;
    }
    static int height(int scale = 1) { return 7 * scale; }

    static void drawRaw(Framebuffer &fb, const std::string &upper, int x, int y, Pixel color, int scale) {
        const FontTable &ft = table();
        int cursor = x;
        for (unsigned char raw : upper) {
            int ch = (raw >= 'a' && raw <= 'z') ? raw - 32 : raw;
            if (ch < 0 || ch >= 128 || !ft.present[ch]) ch = ' ';
            for (int ri = 0; ri < 7; ++ri) {
                uint8_t bits = ft.bits[ch][ri];
                if (bits == 0) continue;
                for (int ci = 0; ci < 5; ++ci) {
                    if ((bits & (1 << (4 - ci))) != 0) {
                        if (scale == 1) fb.setPixel(cursor + ci, y + ri, color);
                        else fb.rect(cursor + ci * scale, y + ri * scale, scale, scale, color);
                    }
                }
            }
            cursor += 6 * scale;
        }
    }

    static std::string upperOf(const std::string &text) {
        std::string up = text;
        for (char &c : up) if (c >= 'a' && c <= 'z') c = char(c - 32);
        return up;
    }

    static void draw(Framebuffer &fb, const std::string &text, int x, int y, Pixel color, int scale = 1,
                     TextAlign align = TextAlign::Left, std::optional<Pixel> shadow = std::nullopt,
                     std::optional<int> shadowOffset = std::nullopt) {
        std::string up = upperOf(text);
        int w = width(up, scale);
        int startX = x;
        if (align == TextAlign::Center) startX = x - w / 2;
        else if (align == TextAlign::Right) startX = x - w;
        if (shadow) {
            int off = shadowOffset.value_or(scale);
            drawRaw(fb, up, startX + off, y + off, *shadow, scale);
        }
        drawRaw(fb, up, startX, y, color, scale);
    }

    static void drawOutlined(Framebuffer &fb, const std::string &text, int x, int y, Pixel color, Pixel outline,
                             std::optional<Pixel> shadow, int scale = 5, TextAlign align = TextAlign::Left,
                             std::optional<Pixel> ditherHighlight = std::nullopt) {
        std::string up = upperOf(text);
        const FontTable &ft = table();
        int w = width(up, scale);
        int startX = x;
        if (align == TextAlign::Center) startX = x - w / 2;
        else if (align == TextAlign::Right) startX = x - w;
        int o = std::max(1, scale / 2);
        if (shadow) drawRaw(fb, up, startX + o * 2, y + o * 2, *shadow, scale);
        const int offs[8][2] = {{-o, 0}, {o, 0}, {0, -o}, {0, o}, {-o, -o}, {o, -o}, {-o, o}, {o, o}};
        for (auto &d : offs) drawRaw(fb, up, startX + d[0], y + d[1], outline, scale);
        drawRaw(fb, up, startX, y, color, scale);
        if (ditherHighlight) {
            Pixel hi = *ditherHighlight;
            int cursor = startX;
            for (unsigned char raw : up) {
                int ch = (raw >= 'a' && raw <= 'z') ? raw - 32 : raw;
                if (ch < 0 || ch >= 128 || !ft.present[ch]) ch = ' ';
                for (int ri = 0; ri < 7; ++ri) {
                    uint8_t bits = ft.bits[ch][ri];
                    for (int ci = 0; ci < 5; ++ci) {
                        if ((bits & (1 << (4 - ci))) == 0) continue;
                        bool aboveOn = ri > 0 && (ft.bits[ch][ri - 1] & (1 << (4 - ci))) != 0;
                        bool leftOn = ci > 0 && (bits & (1 << (4 - (ci - 1)))) != 0;
                        if (!aboveOn || !leftOn) {
                            if (scale >= 2) fb.rect(cursor + ci * scale, y + ri * scale, scale, std::max(1, scale / 3), hi);
                        }
                    }
                }
                cursor += 6 * scale;
            }
        }
    }

    static void drawWrapped(Framebuffer &fb, const std::vector<std::string> &lines, int x, int y, int lineHeight,
                            Pixel color, int scale = 1, TextAlign align = TextAlign::Left, std::optional<Pixel> shadow = std::nullopt) {
        for (size_t i = 0; i < lines.size(); ++i) draw(fb, lines[i], x, y + int(i) * lineHeight, color, scale, align, shadow);
    }
};
