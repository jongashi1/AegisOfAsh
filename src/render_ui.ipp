// Aegis of Ash — HUD, banners, pause, ending and title screen.
#pragma once
// Included at the bottom of render.hpp.

inline std::string Game::computeRank() const {
    int score = stats.motes * 2;
    if (stats.deaths == 0) score += 3;
    else if (stats.deaths <= 2) score += 1;
    if (stats.time < 480) score += 1;
    if (score >= 9) return "S";
    if (score >= 7) return "A";
    if (score >= 5) return "B";
    return "C";
}

inline std::string Game::formatTime(double t) {
    int total = std::max(0, int(t));
    char buf[32];
    std::snprintf(buf, sizeof(buf), "%02d:%02d", total / 60, total % 60);
    return std::string(buf);
}

inline void Game::renderHUD() {
    fb.blendRect(5, 5, 86, 38, rgb(0x08060F), 110);
    fb.blendHLine(5, 5, 86, rgb(0xE4B45A), 70);
    for (int i = 0; i < player.maxHp; ++i) {
        bool filled = i < player.hp;
        bool pulse = filled && player.hp == 1 && int(uiTime * 6) % 2 == 0;
        drawHeart(fb, 9 + i * 11, 8, filled, pulse);
    }
    int gx = 9, gy = 20, gw = 64, gh = 5;
    fb.rect(gx - 1, gy - 1, gw + 2, gh + 2, rgb(0x08060F));
    fb.rect(gx, gy, gw, gh, rgb(0x261D33));
    double gf = std::max(0.0, std::min(1.0, player.guardMeter / 100.0));
    int gW = int(std::round(double(gw) * gf));
    if (gW > 0) {
        bool blink = player.guardBroken > 0 && int(uiTime * 20) % 2 == 0;
        Pixel c1, c2;
        if (player.guardBroken > 0) { c1 = rgb(0xFF5A4A); c2 = rgb(0xFFB06A); }
        else if (player.shieldUpgraded) { c1 = rgb(0x3FB6C4); c2 = rgb(0xB8FFFA); }
        else { c1 = rgb(0x5E7FB0); c2 = rgb(0xC6DDF5); }
        if (blink) fb.rect(gx, gy, gW, gh, rgb(0x8A3A3A));
        else if (gW <= 2) fb.rect(gx, gy, gW, gh, c1);
        else {
            fb.gradientRect(gx, gy, gW, gh, c1, c2);
            fb.hLine(gx, gy, gW, withAlpha(rgb(0xFFFFFF), player.guardFlash > 0 ? 230 : 80));
        }
        if (player.guardFlash > 0 && gW > 2) fb.blendRect(gx, gy, gW, gh, rgb(0xFFFFFF), uint8_t(std::min(220.0, player.guardFlash * 800)));
    }
    if (player.guardBroken > 0) PixelFont::draw(fb, "BROKEN", gx + gw + 5, gy - 1, rgb(0xFF8A72), 1, TextAlign::Left, rgb(0x08060F));
    drawSwordIcon(fb, 8, 28, player.swordUpgraded);
    drawShieldIcon(fb, 21, 28, player.shieldUpgraded);
    if (player.swordUpgraded) {
        int t = int(uiTime * 4) % 2;
        fb.pxSet(8 + t, 27, rgb(0xFFE9A8)); fb.pxSet(17, 30 + t, rgb(0xFFE9A8));
    }
    if (player.shieldUpgraded) {
        int t = int(uiTime * 4 + 1) % 2;
        fb.pxSet(31, 28 + t, rgb(0x8DF4FF)); fb.pxSet(21 + t, 38, rgb(0xFFE08A));
    }
    std::string motesText = std::to_string(stats.motes) + " / 3";
    int tw = PixelFont::width(motesText), rx = fb.W - 8;
    fb.blendRect(rx - tw - 26, 7, tw + 30, 17, rgb(0x08060F), 110);
    drawMoteIcon(fb, rx - tw - 18, 12, rgb(0xFFB04A));
    PixelFont::draw(fb, motesText, rx, 12, rgb(0xFFE6B0), 1, TextAlign::Right, rgb(0x08060F));

    if (boss.active && (boss.alive || boss.state == BossState::dying) && screen != ScreenState::ending) {
        int bx = 146, by = 16, bw = 188, bh = 7;
        Pixel titleColor = boss.phase == 2 ? rgb(0xFF9B72) : rgb(0xFFE0A8);
        PixelFont::draw(fb, "THE HOLLOW KING", bx + bw / 2, 6, titleColor, 1, TextAlign::Center, rgb(0x07050D));
        fb.rect(bx - 2, by - 2, bw + 4, bh + 4, rgb(0x07050D));
        fb.rect(bx - 1, by - 1, bw + 2, bh + 2, rgb(0x8A6A4A));
        fb.rect(bx, by, bw, bh, rgb(0x211628));
        int chipW = int(std::round(double(bw) * std::max(0.0, std::min(1.0, boss.hpChip / double(boss.maxHp)))));
        if (chipW > 0) fb.rect(bx, by, chipW, bh, rgb(0xFFE0A8));
        double hpFrac = std::max(0.0, std::min(1.0, double(boss.hp) / double(boss.maxHp)));
        int hpW = int(std::round(double(bw) * hpFrac));
        if (hpW > 0) {
            if (boss.phase == 2) {
                double pulse = 0.5 + 0.5 * std::sin(uiTime * 8);
                fb.gradientRect(bx, by, hpW, bh, rgb(0xFF9B3D), mixColor(rgb(0xC41E3A), rgb(0xFF5A2E), pulse));
                fb.hLine(bx, by, hpW, rgb(0xFFE08A));
            } else {
                fb.gradientRect(bx, by, hpW, bh, rgb(0xD84A5A), rgb(0x8A2448));
                fb.hLine(bx, by, hpW, rgb(0xFFB09A));
            }
        }
        int mid = bx + bw / 2;
        fb.vLine(mid, by - 2, bh + 4, rgb(0x07050D));
        fb.vLine(mid + 1, by - 1, bh + 2, rgb(0xC9A66A));
        if (boss.phase == 2) {
            int t = int(uiTime * 6) % 2;
            fb.pxSet(mid - 3, by - 5 - t, rgb(0xFF7A35));
            fb.pxSet(mid + 3, by - 5 - t, rgb(0xFF7A35));
            fb.pxSet(mid, by - 6 - t, rgb(0xFFE08A));
        }
    }
    if (checkpointPrompt && screen == ScreenState::playing && !player.dead) {
        const std::string &prompt = *checkpointPrompt;
        int w = PixelFont::width(prompt) + 18, x = (fb.W - w) / 2, y = 236;
        fb.blendRect(x, y, w, 15, rgb(0x07050E), 195);
        fb.blendHLine(x, y, w, rgb(0xFFD36A), 140);
        fb.blendHLine(x, y + 14, w, rgb(0xFFD36A), 100);
        PixelFont::draw(fb, prompt, fb.W / 2, y + 4, rgb(0xFFE9BA), 1, TextAlign::Center);
    }
    if (toastTimer > 0 && !toastText.empty() && screen == ScreenState::playing) {
        int w = std::min(fb.W - 16, PixelFont::width(toastText) + 16), x = (fb.W - w) / 2;
        int y = checkpointPrompt ? 252 : 248;
        fb.blendRect(x, y, w, 14, rgb(0x07050E), 190);
        fb.blendHLine(x, y, w, rgb(0xF0C87A), 90);
        PixelFont::draw(fb, toastText, fb.W / 2, y + 4, rgb(0xF6EAD6), 1, TextAlign::Center, rgb(0x09060F));
    }
    if (bigBannerTimer > 0 && !bigBannerTitle.empty()) drawBigBanner();
    else if (zoneBannerTimer > 0 && !zoneBannerTitle.empty() && screen == ScreenState::playing && !boss.active) drawZoneBanner();
}

inline void Game::drawZoneBanner() {
    int cy = 58;
    fb.blendRect(0, cy - 8, fb.W, 48, rgb(0x07050E), 110);
    fb.blendHLine(70, cy - 8, 100, rgb(0xE8C180), 110);
    fb.blendHLine(fb.W - 170, cy - 8, 100, rgb(0xE8C180), 110);
    fb.blendHLine(70, cy + 40, 100, rgb(0xE8C180), 80);
    fb.blendHLine(fb.W - 170, cy + 40, 100, rgb(0xE8C180), 80);
    PixelFont::drawOutlined(fb, zoneBannerTitle, fb.W / 2, cy, rgb(0xFFE6B8), rgb(0x1A1024), rgb(0x09060F), 2, TextAlign::Center, rgb(0xFFF6DC));
    PixelFont::draw(fb, zoneBannerSubtitle, fb.W / 2, cy + 23, rgb(0xD9C7E2), 1, TextAlign::Center, rgb(0x09060F));
    fb.rect(64, cy + 4, 3, 3, rgb(0xE8C180));
    fb.rect(fb.W - 67, cy + 4, 3, 3, rgb(0xE8C180));
}

inline int Game::titleWidth(const std::string &text) { return std::max(PixelFont::width(text, 3), 1); }

inline void Game::drawBigBanner() {
    int titleScale = titleWidth(bigBannerTitle) > 390 ? 2 : 3;
    int blockH = 14 + 7 * titleScale + 8 + int(bigBannerLines.size()) * 11 + 8;
    int top = 62;
    fb.blendRect(34, top, fb.W - 68, blockH, rgb(0x07050E), 176);
    fb.blendRect(34, top, fb.W - 68, 2, bigBannerColor, 200);
    fb.blendRect(34, top + blockH - 2, fb.W - 68, 2, bigBannerColor, 160);
    for (int px : {38, fb.W - 42}) {
        fb.rect(px, top + 5, 3, 3, bigBannerColor);
        fb.rect(px, top + blockH - 8, 3, 3, bigBannerColor);
    }
    int ty = top + 12;
    PixelFont::drawOutlined(fb, bigBannerTitle, fb.W / 2, ty, bigBannerColor, rgb(0x140C1D), rgb(0x08050D), titleScale, TextAlign::Center, rgb(0xFFF8E0));
    int ly = ty + 7 * titleScale + 9;
    for (const std::string &line : bigBannerLines) {
        PixelFont::draw(fb, line, fb.W / 2, ly, rgb(0xEDE2D4), 1, TextAlign::Center, rgb(0x09060F));
        ly += 11;
    }
}

inline std::string Game::currentObjective() const {
    if (!player.swordUpgraded) return "FIND THE EMBERBRAND IN THE CATACOMBS";
    if (!player.shieldUpgraded) return "CLAIM THE AEGIS CORE FROM THE RELIQUARY";
    if (!wardBroken) return "RAISE THE AEGIS [K] TO SHATTER THE HEX WARD";
    if (!bossDefeated) return "ENTER THE THRONE OF ASH AND DEFEAT THE HOLLOW KING";
    return "THE KEEP IS QUIET";
}

inline void Game::renderPauseOverlay() {
    fb.blendRect(0, 0, fb.W, fb.H, rgb(0x05030A), 172);
    int px = 74, py = 28, pw = 332, ph = 214;
    fb.rect(px - 2, py - 2, pw + 4, ph + 4, rgb(0x0D0917));
    fb.rect(px, py, pw, ph, rgb(0x181126));
    fb.rect(px, py, pw, ph, rgb(0x221832));
    fb.rect(px + 2, py + 2, pw - 4, ph - 4, rgb(0x171024));
    fb.hLine(px, py, pw, rgb(0xE5B45A)); fb.hLine(px, py + ph - 1, pw, rgb(0xE5B45A));
    fb.vLine(px, py, ph, rgb(0xE5B45A)); fb.vLine(px + pw - 1, py, ph, rgb(0xE5B45A));
    fb.hLine(px + 6, py + 5, pw - 12, rgb(0x6E4E35)); fb.hLine(px + 6, py + ph - 6, pw - 12, rgb(0x6E4E35));
    for (int dx : {px + 8, px + pw - 11}) {
        fb.rect(dx, py + 8, 3, 3, rgb(0xFFE08A)); fb.rect(dx, py + ph - 11, 3, 3, rgb(0xFFE08A));
    }
    PixelFont::drawOutlined(fb, "PAUSED", fb.W / 2, py + 14, rgb(0xFFE2A8), rgb(0x1A0F26), rgb(0x08050D), 3, TextAlign::Center, rgb(0xFFF8E4));
    PixelFont::draw(fb, "THE EMBER WAITS", fb.W / 2, py + 43, rgb(0xA99BC2), 1, TextAlign::Center);
    const std::pair<const char *, const char *> rows[6] = {
        {"MOVE", "A / D  OR  ARROWS"}, {"JUMP", "SPACE / W   (DOWN + JUMP DROPS)"}, {"ATTACK", "J / Z"},
        {"BLOCK", "HOLD K / X   (TURN WITH A / D)"}, {"DODGE ROLL", "L / C / SHIFT"}, {"REST AT SHRINE", "E / ENTER"},
    };
    int ry = py + 60;
    fb.hLine(px + 18, ry - 5, pw - 36, rgb(0x3D2E57));
    for (auto &rw : rows) {
        PixelFont::draw(fb, rw.first, px + 24, ry, rgb(0xFFD98A));
        PixelFont::draw(fb, rw.second, px + 122, ry, rgb(0xE8E0F2));
        ry += 12;
    }
    fb.hLine(px + 18, ry - 2, pw - 36, rgb(0x3D2E57));
    int gearY = ry + 5;
    drawSwordIcon(fb, px + 26, gearY, player.swordUpgraded);
    PixelFont::draw(fb, player.swordUpgraded ? "EMBERBRAND" : "WORN BLADE", px + 39, gearY + 2, player.swordUpgraded ? rgb(0xFFC56A) : rgb(0xA79FB8));
    drawShieldIcon(fb, px + 132, gearY, player.shieldUpgraded);
    PixelFont::draw(fb, player.shieldUpgraded ? "AEGIS CORE" : "PLAIN SHIELD", px + 145, gearY + 2, player.shieldUpgraded ? rgb(0x8DF4FF) : rgb(0xA79FB8));
    PixelFont::draw(fb, "MOTES " + std::to_string(stats.motes) + "/3", px + pw - 24, gearY + 2, rgb(0xFFE0A0), 1, TextAlign::Right);
    PixelFont::draw(fb, "OBJECTIVE", fb.W / 2, py + ph - 48, rgb(0x8C82A6), 1, TextAlign::Center);
    PixelFont::draw(fb, currentObjective(), fb.W / 2, py + ph - 37, rgb(0x9BE8E0), 1, TextAlign::Center, rgb(0x08050F));
    const char *prompt = "ESC / ENTER - RESUME     R - RESTART AT SHRINE";
    if (int(uiTime * 2) % 2 == 0) PixelFont::draw(fb, prompt, fb.W / 2, py + ph - 20, rgb(0xFFE4B0), 1, TextAlign::Center);
    else PixelFont::draw(fb, prompt, fb.W / 2, py + ph - 20, rgb(0xC5B48A), 1, TextAlign::Center);
}

inline void Game::renderEndingOverlay() {
    fb.blendRect(0, 0, fb.W, fb.H, rgb(0x05030A), 190);
    int px = 52, py = 18, pw = 376, ph = 236;
    fb.rect(px - 2, py - 2, pw + 4, ph + 4, rgb(0x0B0712));
    fb.rect(px, py, pw, ph, rgb(0x1A1226));
    fb.rect(px + 2, py + 2, pw - 4, ph - 4, rgb(0x140E1F));
    fb.hLine(px, py, pw, rgb(0xE5B45A)); fb.hLine(px, py + ph - 1, pw, rgb(0xE5B45A));
    fb.vLine(px, py, ph, rgb(0xE5B45A)); fb.vLine(px + pw - 1, py, ph, rgb(0xE5B45A));
    fb.hLine(px + 7, py + 6, pw - 14, rgb(0x6E4E35)); fb.hLine(px + 7, py + ph - 7, pw - 14, rgb(0x6E4E35));
    for (int dx : {px + 10, px + pw - 13}) {
        fb.rect(dx, py + 9, 3, 3, rgb(0xFFE08A)); fb.rect(dx, py + ph - 12, 3, 3, rgb(0xFFE08A));
    }
    fb.blendCircle(fb.W / 2, py + 34, 90, rgb(0xFF8A4A), 12);
    PixelFont::drawOutlined(fb, "THE KEEP IS QUIET", fb.W / 2, py + 17, rgb(0xFFE2A8), rgb(0x1A0F26), rgb(0x08050D), 2, TextAlign::Center, rgb(0xFFF8E4));
    std::string sub = bossDefeated ? "THE HOLLOW KING FALLS. THE EMBER CROWN IS BROKEN." : "THE EMBER FADES...";
    PixelFont::draw(fb, sub, fb.W / 2, py + 38, rgb(0xD5C7E4), 1, TextAlign::Center, rgb(0x09060F));
    int divY = py + 54;
    fb.hLine(px + 28, divY, pw - 96, rgb(0x4A3A64));
    fb.hLine(px + 68 + 32, divY, pw - 96, rgb(0x4A3A64));
    fb.rect(fb.W / 2 - 2, divY - 2, 4, 4, rgb(0xE5B45A));
    fb.rect(fb.W / 2 - 1, divY - 1, 2, 2, rgb(0xFFF0C8));
    std::string rank = computeRank();
    std::vector<std::pair<std::string, std::string>> rows = {
        {"TIME", formatTime(stats.time)}, {"FOES FELLED", std::to_string(stats.kills)}, {"FALLEN", std::to_string(stats.deaths)},
        {"EMBER MOTES", std::to_string(stats.motes) + " / 3"}, {"RANK", rank},
    };
    int sy = py + 66, leftLabel = px + 38, leftValue = fb.W / 2 - 18, rightLabel = fb.W / 2 + 20, rightValue = px + pw - 38;
    for (int i = 0; i < 5; ++i) {
        int col = i % 2, row = i / 2;
        int labelX = col == 0 ? leftLabel : rightLabel, valueX = col == 0 ? leftValue : rightValue, y = sy + row * 15;
        PixelFont::draw(fb, rows[i].first, labelX, y, rgb(0xA99BC2));
        Pixel valColor = rows[i].first == "RANK" ? rgb(0xFFE08A) : rgb(0xF6EAD6);
        PixelFont::draw(fb, rows[i].second, valueX, y, valColor, 1, TextAlign::Right, rgb(0x08050F));
        fb.hLine(labelX, y + 10, valueX - labelX, rgb(0x2E2444));
    }
    int medalY = py + 124;
    Pixel rankColor;
    if (rank == "S") rankColor = rgb(0xFFE08A);
    else if (rank == "A") rankColor = rgb(0xFFB45A);
    else if (rank == "B") rankColor = rgb(0x8DF4FF);
    else rankColor = rgb(0xB8B0D0);
    drawGlow(fb, fb.W / 2, medalY + 7, 28, rankColor, 30);
    fb.ring(fb.W / 2, medalY + 7, 17, withAlpha(rankColor, 180));
    fb.ring(fb.W / 2, medalY + 7, 15, withAlpha(rankColor, 110));
    PixelFont::drawOutlined(fb, rank, fb.W / 2, medalY - 6, rankColor, rgb(0x170E22), rgb(0x09060F), 3, TextAlign::Center, rgb(0xFFF8E4));
    PixelFont::draw(fb, "RANK", fb.W / 2, medalY + 28, rgb(0xA99BC2), 1, TextAlign::Center);
    std::string l1 = "THE LAST EMBER WAKES TO A QUIETER DAWN.";
    std::string l2;
    if (stats.motes == 3) l2 = "EVERY EMBER MOTE ANSWERED YOUR CALL.";
    else if (stats.deaths == 0) l2 = "NOT ONCE DID THE EMBER FALTER.";
    else l2 = "THE KEEP REMEMBERS THOSE WHO ROSE AGAIN.";
    PixelFont::draw(fb, l1, fb.W / 2, py + 162, rgb(0xE5D7C6), 1, TextAlign::Center);
    PixelFont::draw(fb, l2, fb.W / 2, py + 174, rgb(0xC4B6D8), 1, TextAlign::Center);
    const char *prompt = "ENTER - RISE AGAIN      ESC - QUIT";
    if (int(uiTime * 2.2) % 2 == 0) PixelFont::draw(fb, prompt, fb.W / 2, py + ph - 25, rgb(0xFFF0CC), 1, TextAlign::Center, rgb(0x07050D));
    else PixelFont::draw(fb, prompt, fb.W / 2, py + ph - 25, rgb(0xC7B389), 1, TextAlign::Center, rgb(0x07050D));
}

inline void Game::renderTitleScreen() {
    drawTitleBackdrop(fb, uiTime);
    for (int x = 38; x <= 146; ++x) {
        double edge = std::max(0.0, std::fabs(double(x - 92)) - 24.0) / 26.0;
        int y = 201 + int(std::round(std::pow(edge, 1.75) * 34.0 + 1.5 * std::sin(double(x) * 0.33)));
        fb.vLine(x, y, 270 - y, rgb(0x0B0714));
        fb.setPixel(x, y, rgb(0x2C1C40));
        if (x % 6 == 0) { fb.setPixel(x, y - 1, rgb(0x3E2A57)); fb.vLine(x, y - 2, 2, rgb(0x1A1129)); }
    }
    drawGlow(fb, 58, 196, 24, rgb(0xFF9B4A), 34);
    drawFlame(fb, 58, 204, uiTime, 2.3, rgb(0xFF9B3D), rgb(0xFFE9A8), false, std::nullopt, 1);
    fb.rect(54, 203, 9, 2, rgb(0x140D1E));
    fb.rect(55, 204, 7, 2, rgb(0x5A4050));
    int sx = 92, sy = 203;
    drawWorldShadow(fb, sx, sy + 1, 30, 110);
    drawPlayerSprite(fb, sx, sy, 1, PlayerPose::idle, uiTime, 0, false, false, 0, 0, 0, false, 2);
    fb.blendCircle(sx + 18, sy - 24, 24, rgb(0xFF9B4A), 12);

    int titleX = fb.W / 2;
    PixelFont::drawOutlined(fb, "AEGIS", titleX, 18, rgb(0xF2C15A), rgb(0x170D22), rgb(0x511A2C), 7, TextAlign::Center, rgb(0xFFF4CC));
    PixelFont::drawOutlined(fb, "OF ASH", titleX, 72, rgb(0xF7E1B2), rgb(0x170D22), rgb(0x511A2C), 5, TextAlign::Center, rgb(0xFFFBF0));
    std::string sub = "A TINY METROIDVANIA";
    PixelFont::draw(fb, sub, titleX, 112, rgb(0xF2CFA2), 2, TextAlign::Center, rgb(0x0A0714));
    int subW = PixelFont::width(sub, 2);
    for (int dir : {-1, 1}) {
        int lineX = titleX + dir * (subW / 2 + 12), w = 44;
        int x0 = dir > 0 ? lineX : lineX - w;
        fb.hLine(x0, 120, w, rgb(0xD9A45C));
        fb.rect(dir > 0 ? x0 - 5 : x0 + w + 2, 118, 4, 4, rgb(0xFFE08A));
    }
    if (int(uiTime * 2.2) % 2 == 0)
        PixelFont::drawOutlined(fb, "PRESS ENTER TO BEGIN", titleX, 140, rgb(0xFFF6DA), rgb(0x1A1026), rgb(0x08050D), 2, TextAlign::Center, rgb(0xFFFFFF));
    else
        PixelFont::drawOutlined(fb, "PRESS ENTER TO BEGIN", titleX, 140, rgb(0xFFCB73), rgb(0x1A1026), rgb(0x08050D), 2, TextAlign::Center, rgb(0xFFF0C8));
    PixelFont::draw(fb, "ONE KEEP. TWO RELICS. ONE HOLLOW KING.", titleX, 164, rgb(0xC8B6DA), 1, TextAlign::Center, rgb(0x0A0714));
    fb.blendRect(0, 226, fb.W, 44, rgb(0x07050E), 200);
    fb.blendHLine(0, 226, fb.W, rgb(0xD9A45C), 150);
    fb.blendHLine(0, 228, fb.W, rgb(0x5A3C30), 110);
    const std::pair<const char *, const char *> row1[5] = {{"A D", "MOVE"}, {"SPACE", "JUMP"}, {"J", "ATTACK"}, {"K", "BLOCK"}, {"L", "DODGE"}};
    int x = 28, y1 = 235;
    for (auto &p : row1) {
        int kw = PixelFont::width(p.first);
        PixelFont::draw(fb, p.first, x, y1, rgb(0xFFD98A), 1, TextAlign::Left, rgb(0x08050D));
        x += kw + 5;
        PixelFont::draw(fb, p.second, x, y1, rgb(0xE5DDF0), 1, TextAlign::Left, rgb(0x08050D));
        x += PixelFont::width(p.second) + 15;
        fb.rect(x - 8, y1 + 3, 2, 2, rgb(0x8A6A4A));
    }
    const std::pair<const char *, const char *> row2[5] = {{"E", "REST"}, {"ESC", "PAUSE"}, {"F", "FULLSCREEN"}, {"M", "MUTE"}, {"DOWN + JUMP", "DROP THROUGH"}};
    x = 28;
    int y2 = 248;
    for (auto &p : row2) {
        int kw = PixelFont::width(p.first);
        PixelFont::draw(fb, p.first, x, y2, rgb(0xFFD98A), 1, TextAlign::Left, rgb(0x08050D));
        x += kw + 5;
        PixelFont::draw(fb, p.second, x, y2, rgb(0xCFC4DF), 1, TextAlign::Left, rgb(0x08050D));
        x += PixelFont::width(p.second) + 15;
        fb.rect(x - 8, y2 + 3, 2, 2, rgb(0x8A6A4A));
    }
    PixelFont::draw(fb, "A NATIVE WINDOWS GAME", fb.W - 18, 258, rgb(0x7D7196), 1, TextAlign::Right);
}
