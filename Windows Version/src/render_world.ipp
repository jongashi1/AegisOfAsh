// Aegis of Ash — frame entry point, world rendering, cutaway covers, torches and tiles.
#pragma once
// Included at the bottom of render.hpp.

inline void Game::render() {
    if (screen == ScreenState::title) { renderTitleScreen(); return; }
    renderWorld();
    renderHUD();
    if (screen == ScreenState::paused) renderPauseOverlay();
    if (screen == ScreenState::ending) renderEndingOverlay();
    if (screen == ScreenState::playing) {
        if (player.dead) {
            uint8_t a = uint8_t(std::max(0, std::min(190, int(player.deathTimer / 1.2 * 190))));
            fb.blendRect(0, 0, fb.W, fb.H, rgb(0x05030A), a);
        } else if (fadeIn > 0) {
            uint8_t a = uint8_t(std::max(0, std::min(255, int(fadeIn / 0.85 * 255))));
            fb.blendRect(0, 0, fb.W, fb.H, rgb(0x05030A), a);
        }
    }
}

inline void Game::renderWorld() {
    Point cam{double(cameraShakeX()), double(cameraShakeY())};
    int bgCamX = int(std::round(camera.x)), bgCamY = int(std::round(camera.y));
    Zone viewZone = bgZone;
    drawZoneBackground(fb, viewZone, bgCamX, bgCamY, uiTime, boss.active, boss.phase);
    drawWorldDecor(cam, viewZone);
    if (zoneIsUnderground(viewZone)) drawUndergroundTopCover(cam);
    else drawSurfaceEarthCover(cam, viewZone);

    for (size_t i = 0; i < checkpoints.size(); ++i) {
        const Checkpoint &cp = checkpoints[i];
        if ((cp.floorY > 490) != zoneIsUnderground(viewZone)) continue;
        int sx = int(std::round(cp.shrineX - cam.x)), sy = int(std::round(cp.floorY - cam.y));
        if (sx < -40 || sx > fb.W + 40 || sy < -60 || sy > fb.H + 60) continue;
        ZoneTheme th = zoneTheme(zoneForPlayer(cp.shrineX, cp.floorY - 1));
        drawShrine(fb, sx, sy, uiTime, int(i) == respawnIndex, th);
    }
    for (const WorldItem &item : items) {
        if (item.collected) continue;
        if (!zoneIsUnderground(viewZone)) continue;
        int sx = int(std::round(item.x - cam.x)), sy = int(std::round(item.y - cam.y));
        if (sx > -50 && sx < fb.W + 50 && sy > -60 && sy < fb.H + 60) drawWorldItem(fb, item.kind, sx, sy, uiTime);
    }
    for (size_t i = 0; i < motes.size(); ++i) {
        const EmberMote &m = motes[i];
        if (m.collected) continue;
        if ((m.y > 484) != zoneIsUnderground(viewZone)) continue;
        int sx = int(std::round(m.x - cam.x)), sy = int(std::round(m.y - cam.y));
        if (sx > -30 && sx < fb.W + 30 && sy > -40 && sy < fb.H + 40) drawMote(fb, sx, sy, uiTime, double(i) * 2.3 + 0.7);
    }

    drawVisibleTiles(cam);

    int playerScreenX = int(std::round(player.pos.x - cam.x));
    int playerScreenY = int(std::round(player.pos.y - cam.y));
    for (const Enemy &e : enemies) {
        if (e.isGone || e.state == EnemyState::dead) continue;
        if ((e.home.y > 490) != zoneIsUnderground(viewZone)) continue;
        int sx = int(std::round(e.pos.x - cam.x)), sy = int(std::round(e.pos.y - cam.y));
        if (sx < -44 || sx > fb.W + 44 || sy < -60 || sy > fb.H + 60) continue;
        drawEnemySprite(fb, e, sx, sy, uiTime, playerScreenX, playerScreenY);
    }
    if (boss.state != BossState::dead && !zoneIsUnderground(viewZone)) {
        int bsx = int(std::round(boss.pos.x - cam.x)), bsy = int(std::round(boss.pos.y - cam.y));
        if (bsx > -90 && bsx < fb.W + 90 && bsy > -110 && bsy < fb.H + 110)
            drawBossSprite(fb, boss, bsx, bsy, uiTime, cam, playerScreenX, playerScreenY);
    }
    if (!player.dead) {
        if (playerScreenX > -60 && playerScreenX < fb.W + 60) {
            PlayerPose pose = currentPlayerPose();
            double dodgeProgress = 1.0 - std::max(0.0, std::min(1.0, player.dodgeTimer / player.dodgeDuration));
            drawPlayerSprite(fb, playerScreenX, playerScreenY, player.facing, pose, player.animTime, player.attackElapsed(),
                             player.swordUpgraded, player.shieldUpgraded, player.vel.dy, player.iFrames, dodgeProgress,
                             player.onGround && pose != PlayerPose::dodge);
        }
    }
    for (const Projectile &pr : projectiles) drawProjectile(fb, pr, cam, uiTime);
    drawParticles(fb, particles, cam);
}

inline PlayerPose Game::currentPlayerPose() const {
    if (player.dodgeTimer > 0) return PlayerPose::dodge;
    if (player.hurtTimer > 0) return PlayerPose::hurt;
    if (player.blocking) return PlayerPose::block;
    if (player.attackTimer > 0) return PlayerPose::attack;
    if (!player.onGround) return player.vel.dy < 0 ? PlayerPose::jump : PlayerPose::fall;
    if (std::fabs(player.vel.dx) > 18) return PlayerPose::run;
    return PlayerPose::idle;
}

inline void Game::drawSurfaceEarthCover(Point cam, Zone viewZone) {
    (void)viewZone;
    int groundScreenY = int(std::round(30 * 16 - cam.y));
    int coverTop = groundScreenY + 16;
    if (coverTop < fb.H) {
        fb.gradientRect(0, coverTop, fb.W, fb.H - coverTop, rgb(0x141021), rgb(0x0D0A19));
        int y = coverTop + 9;
        while (y < fb.H) {
            fb.blendHLine(0, y, fb.W, rgb(0x2E284B), 120);
            int off = (y / 13) % 2 == 0 ? 0 : 23;
            for (int x = -off; x < fb.W; x += 46) {
                fb.blendRect(x + 12, y, 1, 2, rgb(0x4A4169), 110);
                fb.blendRect(x + 31, y + 4, 2, 1, rgb(0x070611), 170);
            }
            y += 13;
        }
        for (int i = 0; i < 52; ++i) {
            uint32_t h = hash2(i, 311);
            int px = int(h % uint32_t(fb.W));
            int py = coverTop + 4 + int((h >> 9) % uint32_t(std::max(1, fb.H - coverTop - 6)));
            Pixel c = (h >> 20) % 3 == 0 ? rgb(0x3C3459) : rgb(0x080712);
            fb.blendRect(px, py, i % 4 == 0 ? 2 : 1, 1, c, 170);
        }
        fb.blendHLine(0, coverTop, fb.W, rgb(0x04030A), 150);
    }
    const int shafts[2][2] = {{22, 25}, {56, 57}};
    for (auto &sh : shafts) {
        int c0 = sh[0], c1 = sh[1];
        int x0 = c0 * 16 - int(std::round(cam.x));
        int w = (c1 - c0 + 1) * 16;
        if (x0 + w < 0 || x0 > fb.W) continue;
        Tile t = map.rawTile(c0, 30);
        if (t == Tile::solid || t == Tile::gate) continue;
        fb.gradientRect(x0, groundScreenY, w, fb.H - groundScreenY, rgb(0x030208), rgb(0x090712));
        fb.rect(x0, groundScreenY, 2, 5, rgb(0x2A2440));
        fb.rect(x0 + w - 2, groundScreenY, 2, 4, rgb(0x2A2440));
        fb.blendRect(x0 + 2, groundScreenY + 2, 2, fb.H - groundScreenY - 2, rgb(0x000000), 110);
        fb.blendRect(x0 + w - 4, groundScreenY + 2, 2, fb.H - groundScreenY - 2, rgb(0x000000), 90);
        for (int k = 0; k < 5; ++k) {
            uint32_t h = hash2(c0 + k, 71);
            int gx = x0 + 4 + int(h % uint32_t(std::max(1, w - 8)));
            int gy = groundScreenY + 14 + int((h >> 8) % uint32_t(std::max(1, fb.H - groundScreenY - 18)));
            fb.blendPixel(gx, gy, k % 2 == 0 ? rgb(0xFF8A3C) : rgb(0x5FE3DA), uint8_t(70 + (k % 3) * 25));
        }
    }
}

inline void Game::drawUndergroundTopCover(Point cam) {
    int ceilingTop = int(std::round(30 * 16 - cam.y));
    if (ceilingTop <= 0) return;
    int h = std::min(fb.H, ceilingTop);
    fb.gradientRect(0, 0, fb.W, h, rgb(0x080712), rgb(0x141021));
    int y = 10;
    while (y < h) {
        fb.blendHLine(0, y, fb.W, rgb(0x2B2547), 100);
        int off = (y / 14) % 2 == 0 ? 0 : 19;
        for (int x = -off; x < fb.W; x += 42) {
            fb.blendRect(x + 10, y, 1, 2, rgb(0x453D63), 100);
            fb.blendRect(x + 27, y + 4, 2, 1, rgb(0x04030A), 160);
        }
        y += 14;
    }
    for (int i = 0; i < 40; ++i) {
        uint32_t hh = hash2(i, 613);
        int px = int(hh % uint32_t(fb.W));
        int py = 4 + int((hh >> 9) % uint32_t(std::max(1, h - 6)));
        fb.blendRect(px, py, i % 4 == 0 ? 2 : 1, 1, (hh >> 20) % 3 == 0 ? rgb(0x393152) : rgb(0x070611), 150);
    }
    if (h > 3) {
        fb.blendRect(0, h - 3, fb.W, 3, rgb(0x030208), 170);
        fb.blendHLine(0, h - 1, fb.W, rgb(0x1A1630), 95);
    }
}

inline void Game::drawWorldDecor(Point cam, Zone viewZone) {
    (void)viewZone;
    struct TorchDef { double x, y; Zone zone; };
    const TorchDef surfaceTorches[8] = {
        {6.5 * 16, 480, Zone::gatehouse}, {34.6 * 16, 480, Zone::gatehouse},
        {38.4 * 16, 480, Zone::ramparts}, {51.0 * 16, 480, Zone::ramparts},
        {66.0 * 16, 480, Zone::approach}, {72.8 * 16, 480, Zone::approach},
        {82.6 * 16, 480, Zone::throne}, {99.2 * 16, 480, Zone::throne},
    };
    for (int i = 0; i < 8; ++i) {
        const TorchDef &t = surfaceTorches[i];
        int sx = int(std::round(t.x - cam.x)), baseY = int(std::round(t.y - cam.y));
        if (sx < -30 || sx > fb.W + 30) continue;
        ZoneTheme theme = zoneTheme(t.zone);
        fb.rect(sx - 1, baseY - 25, 3, 25, rgb(0x120D1B));
        fb.rect(sx, baseY - 25, 1, 25, rgb(0x4B3A44));
        fb.rect(sx - 4, baseY - 2, 9, 2, rgb(0x120D1B));
        fb.rect(sx - 3, baseY - 2, 7, 1, rgb(0x3B2D3A));
        fb.rect(sx - 4, baseY - 29, 9, 4, rgb(0x17121F));
        fb.rect(sx - 5, baseY - 30, 11, 2, rgb(0x4A3D58));
        fb.hLine(sx - 4, baseY - 30, 9, rgb(0x7C6A8C));
        fb.rect(sx - 3, baseY - 29, 7, 1, theme.flameOuter);
        drawFlame(fb, sx, baseY - 30, uiTime, double(i) * 1.37 + 0.4, theme.flameOuter, theme.flameCore, true, theme.glow, 1);
    }
    const TorchDef wallTorches[6] = {
        {18.5 * 16, 520, Zone::catacombs}, {30.6 * 16, 526, Zone::catacombs}, {47.4 * 16, 520, Zone::catacombs},
        {58.3 * 16, 518, Zone::reliquary}, {68.6 * 16, 524, Zone::reliquary}, {74.0 * 16, 520, Zone::reliquary},
    };
    for (int i = 0; i < 6; ++i) {
        const TorchDef &t = wallTorches[i];
        int sx = int(std::round(t.x - cam.x)), sy = int(std::round(t.y - cam.y));
        if (sx < -30 || sx > fb.W + 30 || sy < -40 || sy > fb.H + 40) continue;
        ZoneTheme theme = zoneTheme(t.zone);
        drawTorch(fb, t.x, t.y, cam, theme, uiTime, double(i) * 2.1 + 0.5);
    }
}

inline void Game::drawVisibleTiles(Point cam) {
    const int T = 16;
    int c0 = std::max(0, int(std::floor(cam.x / double(T))) - 1);
    int c1 = std::min(LevelMap::width - 1, int(std::floor((cam.x + double(fb.W)) / double(T))) + 1);
    int r0 = std::max(0, int(std::floor(cam.y / double(T))) - 1);
    int r1 = std::min(LevelMap::height - 1, int(std::floor((cam.y + double(fb.H)) / double(T))) + 1);
    if (c1 < c0 || r1 < r0) return;
    for (int r = r0; r <= r1; ++r) {
        if (zoneIsUnderground(bgZone) && r < 30) continue;
        for (int c = c0; c <= c1; ++c) {
            Tile tile = map.rawTile(c, r);
            if (tile == Tile::empty) continue;
            int sx = c * T - int(std::round(cam.x));
            int sy = r * T - int(std::round(cam.y));
            drawTile(tile, c, r, sx, sy);
        }
    }
}

inline void Game::drawSolidBlock(int col, int row, int sx, int sy, const TilePalette &pal, uint32_t h, bool cracked) {
    Pixel base = (h & 1) == 0 ? pal.base : pal.base2;
    fb.rect(sx, sy, 16, 16, base);
    if (((h >> 1) & 1) == 0) fb.rect(sx + 1, sy + 1, 6, 5, mixColor(base, pal.base2, 0.55));
    if (((h >> 2) & 1) == 0) fb.rect(sx + 9, sy + 9, 6, 6, mixColor(base, pal.base, 0.35));
    int lineY = 7 + int(h % 2);
    fb.hLine(sx, sy + lineY, 16, pal.mortar);
    int topJoint = 2 + int((h >> 4) % 11);
    int botJoint = 2 + int((h >> 9) % 11);
    fb.vLine(sx + topJoint, sy, lineY, pal.mortar);
    fb.vLine(sx + botJoint, sy + lineY + 1, 15 - lineY, pal.mortar);
    int px1 = int((h >> 13) % 14) + 1, py1 = int((h >> 17) % 5) + 1;
    fb.pxSet(sx + px1, sy + py1, pal.light);
    fb.pxSet(sx + 14 - px1 + 1, sy + 11 + int((h >> 21) % 3), pal.dark);
    fb.pxSet(sx + 4 + int((h >> 23) % 7), sy + 12, mixColor(pal.base, pal.dark, 0.5));
    bool topOpen = !map.isSolid(col, row - 1);
    bool leftOpen = !map.isSolid(col - 1, row);
    bool rightOpen = !map.isSolid(col + 1, row);
    bool bottomOpen = !map.isSolid(col, row + 1);
    if (topOpen) {
        fb.rect(sx, sy, 16, 2, pal.light);
        fb.hLine(sx, sy, 16, pal.lightest);
        fb.pxSet(sx + int((h >> 5) % 5) + 1, sy + 2, pal.lightest);
        fb.pxSet(sx + 10 + int((h >> 8) % 4), sy + 2, pal.light);
        fb.hLine(sx, sy + 2, 16, mixColor(base, pal.light, 0.45));
    }
    if (leftOpen) fb.rect(sx, sy + (topOpen ? 3 : 0), 1, topOpen ? 13 : 16, pal.light);
    if (rightOpen) fb.rect(sx + 15, sy + (topOpen ? 3 : 0), 1, topOpen ? 13 : 16, pal.dark);
    if (bottomOpen) {
        fb.rect(sx, sy + 13, 16, 3, pal.dark);
        fb.hLine(sx, sy + 15, 16, rgb(0x0B0814));
        fb.hLine(sx, sy + 13, 16, mixColor(base, pal.dark, 0.65));
    }
    if (cracked) {
        double pulse = 0.55 + 0.45 * std::sin(uiTime * 4.5 + double(col) * 0.7 + double(row) * 0.5);
        Pixel glowColor = mixColor(rgb(0x8A4A2E), rgb(0xFFB24A), pulse);
        Pixel dark = rgb(0x2A1A2A);
        const int cracks[4][5][2] = {
            {{3, 1}, {6, 5}, {4, 8}, {8, 11}, {6, 15}},
            {{6, 5}, {11, 3}, {13, 6}, {0, 0}, {0, 0}},
            {{4, 8}, {1, 11}, {0, 0}, {0, 0}, {0, 0}},
            {{8, 11}, {13, 9}, {0, 0}, {0, 0}, {0, 0}},
        };
        const int lens[4] = {5, 3, 2, 2};
        for (int pi = 0; pi < 4; ++pi) {
            for (int k = 0; k < lens[pi] - 1; ++k) {
                int ax = cracks[pi][k][0], ay = cracks[pi][k][1], bx = cracks[pi][k + 1][0], by = cracks[pi][k + 1][1];
                fb.line(sx + ax, sy + ay, sx + bx, sy + by, dark);
                fb.line(sx + ax + 1, sy + ay, sx + bx + 1, sy + by, dark);
            }
        }
        for (int pi = 0; pi < 4; ++pi) {
            for (int k = 0; k < lens[pi]; ++k) {
                if ((k + col + row) % 2 != 0) continue;
                int px = cracks[pi][k][0], py = cracks[pi][k][1];
                fb.pxSet(sx + px, sy + py, glowColor);
                if (py > 3) fb.pxSet(sx + px, sy + py + 1, mixColor(rgb(0x7A3A2A), glowColor, 0.5));
            }
        }
        fb.rect(sx, sy, 16, 1, mixColor(pal.lightest, rgb(0xFFB24A), pulse * 0.6));
        fb.rect(sx, sy + 15, 16, 1, rgb(0x2A1A2A));
    }
}

inline void Game::drawTile(Tile tile, int col, int row, int sx, int sy) {
    uint32_t h = hash2(col, row);
    switch (tile) {
        case Tile::empty: break;
        case Tile::solid: {
            Zone z = zoneForTile(col, row);
            TilePalette pal = zoneTheme(z).tile;
            drawSolidBlock(col, row, sx, sy, pal, h, false);
            break;
        }
        case Tile::cracked: {
            TilePalette pal{rgb(0x5B4652), rgb(0x523E4B), rgb(0x8E6E78), rgb(0xC29A96), rgb(0x2A1B2B), rgb(0x3C2B3A)};
            drawSolidBlock(col, row, sx, sy, pal, h, true);
            break;
        }
        case Tile::platform: {
            Zone z = zoneForTile(col, row);
            PlatformPalette pp = zoneTheme(z).platform;
            fb.rect(sx, sy, 16, 4, rgb(0x0C0814));
            fb.rect(sx, sy, 16, 3, pp.main);
            fb.hLine(sx, sy, 16, pp.light);
            fb.hLine(sx, sy + 3, 16, pp.dark);
            fb.hLine(sx, sy + 2, 16, mixColor(pp.main, pp.dark, 0.5));
            fb.rect(sx + 2, sy + 4, 2, 2, pp.dark);
            fb.rect(sx + 12, sy + 4, 2, 2, pp.dark);
            fb.pxSet(sx + 7, sy + 1, pp.accent);
            fb.pxSet(sx + 8, sy + 1, pp.accent);
            if (col % 2 == 0) fb.pxSet(sx, sy, rgb(0x140E1C)); else fb.pxSet(sx + 15, sy, rgb(0x140E1C));
            break;
        }
        case Tile::spike: {
            Pixel outline = rgb(0x120E1C), steel = rgb(0xB6C3D8), dark = rgb(0x68748F), tip = rgb(0xF2F7FA);
            fb.rect(sx, sy + 15, 16, 1, outline);
            fb.rect(sx, sy + 13, 16, 2, rgb(0x2B253C));
            for (int i = 0; i < 4; ++i) {
                int baseX = i * 4;
                int hh = 8 + int(hash2(col * 4 + i, row) % 5);
                for (int r = 0; r < hh; ++r) {
                    int yy = sy + 14 - r;
                    double frac = double(r) / double(std::max(1, hh - 1));
                    int w = std::max(1, int(std::round(1.0 + frac * 2.6)));
                    int xoff = (4 - w) / 2;
                    int px = sx + baseX + xoff;
                    Pixel c;
                    if (r == hh - 1) c = tip;
                    else if (r == hh - 2) c = steel;
                    else if (w >= 3) { c = steel; fb.rect(px, yy, 1, 1, dark); }
                    else c = dark;
                    fb.rect(px, yy, w, 1, c);
                    if (w >= 2) fb.pxSet(px, yy, r >= hh - 3 ? tip : steel);
                }
            }
            break;
        }
        case Tile::ward: {
            double pulse = 0.5 + 0.5 * std::sin(uiTime * 5.0 + double(row) * 0.8 + double(col) * 0.35);
            Pixel border = mixColor(rgb(0x9B3DE0), rgb(0xFF6BDB), pulse);
            Pixel core = mixColor(rgb(0x6A2BD0), rgb(0xFFB6F2), pulse * 0.85);
            Pixel cyan = rgb(0x7CF4FF);
            fb.rect(sx, sy, 16, 16, rgb(0x170D2C));
            fb.rect(sx, sy, 16, 1, border);
            fb.hLine(sx, sy + 1, 16, rgb(0x4A2A7A));
            for (int x : {2, 3, 11, 12}) {
                Pixel c = (x == 2 || x == 11) ? border : mixColor(rgb(0x5A2A9A), core, 0.5);
                fb.vLine(sx + x, sy + 2, 12, c);
            }
            fb.rect(sx + 5, sy + 5, 6, 6, rgb(0x1A0D30));
            fb.rect(sx + 6, sy + 4, 4, 8, core);
            fb.rect(sx + 4, sy + 6, 8, 4, core);
            fb.rect(sx + 6, sy + 6, 4, 4, rgb(0x1A0D30));
            fb.pxSet(sx + 7, sy + 7, cyan); fb.pxSet(sx + 8, sy + 7, rgb(0xFFFFFF));
            fb.pxSet(sx + 7, sy + 8, rgb(0xFFFFFF)); fb.pxSet(sx + 8, sy + 8, cyan);
            int flow = int(uiTime * 20 + double(row * 3 + col)) % 16;
            fb.pxSet(sx + 2, sy + 14 - flow % 12, cyan);
            fb.pxSet(sx + 13, sy + 2 + (flow + 5) % 12, core);
            fb.pxSet(sx + 8, sy + 14 - (flow + 8) % 12, border);
            uint32_t sp = hash2(col * 3 + int(uiTime * 8), row * 5);
            if (sp % 4 == 0) fb.pxSet(sx + int(sp % 14) + 1, sy + int((sp >> 5) % 14) + 1, rgb(0xFFFFFF));
            fb.rect(sx, sy + 15, 16, 1, rgb(0x3D1B6E));
            fb.vLine(sx, sy, 16, rgb(0x261240));
            fb.vLine(sx + 15, sy, 16, rgb(0x3A1B68));
            break;
        }
        case Tile::gate: {
            fb.rect(sx, sy, 16, 16, rgb(0x0A0711));
            for (int bx : {1, 6, 11}) {
                fb.rect(sx + bx + 2, sy, 3, 16, rgb(0x2C2538));
                fb.hLine(sx + bx + 2, sy, 3, rgb(0x0A0711));
                fb.vLine(sx + bx + 2, sy + 1, 15, rgb(0x65597C));
                fb.vLine(sx + bx + 4, sy + 1, 15, rgb(0x16111F));
                fb.rect(sx + bx + 2, sy + 7, 3, 2, rgb(0x8A7CA0));
            }
            fb.rect(sx, sy + 2, 16, 3, rgb(0x3B334E));
            fb.hLine(sx, sy + 2, 16, rgb(0x7C6E95));
            fb.hLine(sx, sy + 4, 16, rgb(0x17121F));
            fb.rect(sx, sy + 10, 16, 3, rgb(0x3B334E));
            fb.hLine(sx, sy + 10, 16, rgb(0x7C6E95));
            fb.hLine(sx, sy + 12, 16, rgb(0x17121F));
            for (int rx : {2, 6, 10, 14}) {
                fb.pxSet(sx + rx, sy + 3, rgb(0xC4B5D0));
                fb.pxSet(sx + rx, sy + 11, rgb(0xC4B5D0));
            }
            break;
        }
    }
}
