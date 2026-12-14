import Foundation
import CoreGraphics

// MARK: - Frame entry point

extension Game {
    func render() {
        switch screen {
        case .title:
            renderTitleScreen()
        case .playing, .paused, .ending:
            renderWorld()
            renderHUD()
            if screen == .paused { renderPauseOverlay() }
            if screen == .ending { renderEndingOverlay() }
            if screen == .playing {
                if player.dead {
                    let a = UInt8(max(0, min(190, Int(player.deathTimer / 1.2 * 190))))
                    fb.blendRect(0, 0, fb.width, fb.height, rgb(0x05030A), a)
                } else if fadeIn > 0 {
                    let a = UInt8(max(0, min(255, Int(fadeIn / 0.85 * 255))))
                    fb.blendRect(0, 0, fb.width, fb.height, rgb(0x05030A), a)
                }
            }
        }
    }

    // MARK: - World rendering

    func renderWorld() {
        let cam = CGPoint(x: cameraShakeX, y: cameraShakeY)
        let bgCamX = Int(round(camera.x)), bgCamY = Int(round(camera.y))
        let viewZone = bgZone

        drawZoneBackground(fb: fb, zone: viewZone, camX: bgCamX, camY: bgCamY, time: uiTime,
                           bossActive: boss.active, bossPhase: boss.phase)

        // World-anchored light fittings and decorative props.
        drawWorldDecor(cam: cam, viewZone: viewZone)

        // In a continuous world the camera can glimpse the floor above or below.
        // Cover the half of the cutaway the hero isn't in so each area feels like its own room.
        if viewZone.isUnderground {
            drawUndergroundTopCover(cam: cam)
        } else {
            drawSurfaceEarthCover(cam: cam, viewZone: viewZone)
        }

        // Shrines behind characters.
        for (i, cp) in checkpoints.enumerated() {
            if (cp.floorY > 490) != viewZone.isUnderground { continue }
            let sx = Int(round(cp.shrineX - cam.x))
            let sy = Int(round(cp.floorY - cam.y))
            if sx < -40 || sx > fb.width + 40 || sy < -60 || sy > fb.height + 60 { continue }
            let th = ZoneTheme.theme(for: .forPlayer(x: cp.shrineX, y: cp.floorY - 1))
            drawShrine(fb: fb, screenX: sx, floorScreenY: sy, time: uiTime, active: i == respawnIndex, theme: th)
        }

        // Floating relics and motes.
        for item in items where !item.collected {
            if !viewZone.isUnderground { continue }
            let sx = Int(round(item.x - cam.x))
            let sy = Int(round(item.y - cam.y))
            if sx > -50 && sx < fb.width + 50 && sy > -60 && sy < fb.height + 60 {
                drawWorldItem(fb: fb, kind: item.kind, screenX: sx, screenY: sy, time: uiTime)
            }
        }
        for (i, m) in motes.enumerated() where !m.collected {
            if (m.y > 484) != viewZone.isUnderground { continue }
            let sx = Int(round(m.x - cam.x))
            let sy = Int(round(m.y - cam.y))
            if sx > -30 && sx < fb.width + 30 && sy > -40 && sy < fb.height + 40 {
                drawMote(fb: fb, screenX: sx, screenY: sy, time: uiTime, seed: Double(i) * 2.3 + 0.7)
            }
        }

        // Tile map.
        drawVisibleTiles(cam: cam)

        // Enemies.
        let playerScreenX = Int(round(player.pos.x - cam.x))
        let playerScreenY = Int(round(player.pos.y - cam.y))
        for e in enemies where !e.isGone && e.state != .dead {
            if (e.home.y > 490) != viewZone.isUnderground { continue }
            let sx = Int(round(e.pos.x - cam.x))
            let sy = Int(round(e.pos.y - cam.y))
            if sx < -44 || sx > fb.width + 44 || sy < -60 || sy > fb.height + 60 { continue }
            drawEnemySprite(fb: fb, enemy: e, sx: sx, sy: sy, time: uiTime,
                            screenPlayerX: playerScreenX, screenPlayerY: playerScreenY)
        }

        // Boss.
        if boss.state != .dead && !viewZone.isUnderground {
            let bsx = Int(round(boss.pos.x - cam.x))
            let bsy = Int(round(boss.pos.y - cam.y))
            if bsx > -90 && bsx < fb.width + 90 && bsy > -110 && bsy < fb.height + 110 {
                drawBossSprite(fb: fb, boss: boss, sx: bsx, sy: bsy, time: uiTime, cam: cam,
                               playerScreenX: playerScreenX, playerScreenY: playerScreenY)
            }
        }

        // Player.
        if !player.dead {
            if playerScreenX > -60 && playerScreenX < fb.width + 60 {
                let pose = currentPlayerPose()
                let dodgeProgress = 1.0 - max(0.0, min(1.0, player.dodgeTimer / player.dodgeDuration))
                drawPlayerSprite(fb: fb, sx: playerScreenX, sy: playerScreenY, facing: player.facing, pose: pose,
                                 animTime: player.animTime, attackElapsed: player.attackElapsed,
                                 swordUpgraded: player.swordUpgraded, shieldUpgraded: player.shieldUpgraded,
                                 vy: player.vel.dy, iFrames: player.iFrames, dodgeProgress: dodgeProgress,
                                 drawShadow: player.onGround && pose != .dodge)
            }
        }

        // Projectiles and particles.
        for pr in projectiles {
            drawProjectile(fb: fb, pr: pr, cam: cam, time: uiTime)
        }
        drawParticles(fb: fb, particles: particles, cam: cam)
    }

    func currentPlayerPose() -> PlayerPose {
        if player.dodgeTimer > 0 { return .dodge }
        if player.hurtTimer > 0 { return .hurt }
        if player.blocking { return .block }
        if player.attackTimer > 0 { return .attack }
        if !player.onGround { return player.vel.dy < 0 ? .jump : .fall }
        if abs(player.vel.dx) > 18 { return .run }
        return .idle
    }

    /// While the hero is on the surface, fill the earth beneath the ground floor so the
    /// lower catacombs / reliquary aren't visible in cutaway. Shaft openings remain as dark pits.
    private func drawSurfaceEarthCover(cam: CGPoint, viewZone: Zone) {
        let groundScreenY = Int(round(30 * 16 - cam.y))
        let coverTop = groundScreenY + 16
        if coverTop < fb.height {
            fb.gradientRect(0, coverTop, fb.width, fb.height - coverTop, top: rgb(0x141021), bottom: rgb(0x0D0A19))
            // Strata and embedded stones make the earth read as rock rather than a black box.
            var y = coverTop + 9
            while y < fb.height {
                fb.blendHLine(0, y, fb.width, rgb(0x2E284B), 120)
                let off = (y / 13) % 2 == 0 ? 0 : 23
                for x in stride(from: -off, to: fb.width, by: 46) {
                    fb.blendRect(x + 12, y, 1, 2, rgb(0x4A4169), 110)
                    fb.blendRect(x + 31, y + 4, 2, 1, rgb(0x070611), 170)
                }
                y += 13
            }
            for i in 0..<52 {
                let h = hash2(i, 311)
                let px = Int(h % UInt32(fb.width))
                let py = coverTop + 4 + Int((h >> 9) % UInt32(max(1, fb.height - coverTop - 6)))
                let c: Pixel = (h >> 20) % 3 == 0 ? rgb(0x3C3459) : rgb(0x080712)
                fb.blendRect(px, py, i % 4 == 0 ? 2 : 1, 1, c, 170)
            }
            // Subtle shadow just under the floor tiles.
            fb.blendHLine(0, coverTop, fb.width, rgb(0x04030A), 150)
        }

        // Shaft openings in the surface floor stay visible as deep dark pits.
        let shaftColumns: [(Int, Int)] = [(22, 25), (56, 57)]
        for (c0, c1) in shaftColumns {
            let x0 = c0 * 16 - Int(round(cam.x))
            let w = (c1 - c0 + 1) * 16
            if x0 + w < 0 || x0 > fb.width { continue }
            // Only carve if the surface floor actually has a hole here.
            if map.rawTile(col: c0, row: 30) == .solid || map.rawTile(col: c0, row: 30) == .gate { continue }
            fb.gradientRect(x0, groundScreenY, w, fb.height - groundScreenY, top: rgb(0x030208), bottom: rgb(0x090712))
            // Broken floor lips at the top corners of the pit.
            fb.rect(x0, groundScreenY, 2, 5, rgb(0x2A2440))
            fb.rect(x0 + w - 2, groundScreenY, 2, 4, rgb(0x2A2440))
            fb.blendRect(x0 + 2, groundScreenY + 2, 2, fb.height - groundScreenY - 2, rgb(0x000000), 110)
            fb.blendRect(x0 + w - 4, groundScreenY + 2, 2, fb.height - groundScreenY - 2, rgb(0x000000), 90)
            // Faint glimmers far below.
            for k in 0..<5 {
                let h = hash2(c0 + k, 71)
                let gx = x0 + 4 + Int(h % UInt32(max(1, w - 8)))
                let gy = groundScreenY + 14 + Int((h >> 8) % UInt32(max(1, fb.height - groundScreenY - 18)))
                fb.blendPixel(gx, gy, k % 2 == 0 ? rgb(0xFF8A3C) : rgb(0x5FE3DA), UInt8(70 + (k % 3) * 25))
            }
        }
        _ = viewZone
    }

    /// While the hero is below ground, hide the surface world above the ceiling line
    /// so the upper floor isn't seen floating on top of the catacombs.
    private func drawUndergroundTopCover(cam: CGPoint) {
        let ceilingTop = Int(round(30 * 16 - cam.y))
        if ceilingTop <= 0 { return }
        let h = min(fb.height, ceilingTop)
        fb.gradientRect(0, 0, fb.width, h, top: rgb(0x080712), bottom: rgb(0x141021))
        var y = 10
        while y < h {
            fb.blendHLine(0, y, fb.width, rgb(0x2B2547), 100)
            let off = (y / 14) % 2 == 0 ? 0 : 19
            for x in stride(from: -off, to: fb.width, by: 42) {
                fb.blendRect(x + 10, y, 1, 2, rgb(0x453D63), 100)
                fb.blendRect(x + 27, y + 4, 2, 1, rgb(0x04030A), 160)
            }
            y += 14
        }
        for i in 0..<40 {
            let hh = hash2(i, 613)
            let px = Int(hh % UInt32(fb.width))
            let py = 4 + Int((hh >> 9) % UInt32(max(1, h - 6)))
            fb.blendRect(px, py, i % 4 == 0 ? 2 : 1, 1, (hh >> 20) % 3 == 0 ? rgb(0x393152) : rgb(0x070611), 150)
        }
        // Rocky lip just above the ceiling tiles.
        if h > 3 {
            fb.blendRect(0, h - 3, fb.width, 3, rgb(0x030208), 170)
            fb.blendHLine(0, h - 1, fb.width, rgb(0x1A1630), 95)
        }
    }

    private func drawWorldDecor(cam: CGPoint, viewZone: Zone) {
        // --- Standing torches on the surface ---
        let surfaceTorches: [(CGFloat, CGFloat, Zone)] = [
            (6.5 * 16, 480, .gatehouse), (34.6 * 16, 480, .gatehouse),
            (38.4 * 16, 480, .ramparts), (51.0 * 16, 480, .ramparts),
            (66.0 * 16, 480, .approach), (72.8 * 16, 480, .approach),
            (82.6 * 16, 480, .throne), (99.2 * 16, 480, .throne),
        ]
        for (i, t) in surfaceTorches.enumerated() {
            let sx = Int(round(t.0 - cam.x))
            let baseY = Int(round(t.1 - cam.y))
            if sx < -30 || sx > fb.width + 30 { continue }
            let theme = ZoneTheme.theme(for: t.2)
            // Wooden post.
            fb.rect(sx - 1, baseY - 25, 3, 25, rgb(0x120D1B))
            fb.rect(sx, baseY - 25, 1, 25, rgb(0x4B3A44))
            fb.rect(sx - 4, baseY - 2, 9, 2, rgb(0x120D1B))
            fb.rect(sx - 3, baseY - 2, 7, 1, rgb(0x3B2D3A))
            // Bowl.
            fb.rect(sx - 4, baseY - 29, 9, 4, rgb(0x17121F))
            fb.rect(sx - 5, baseY - 30, 11, 2, rgb(0x4A3D58))
            fb.hLine(sx - 4, baseY - 30, 9, rgb(0x7C6A8C))
            fb.rect(sx - 3, baseY - 29, 7, 1, theme.flameOuter)
            drawFlame(fb, cx: sx, baseY: baseY - 30, time: uiTime, seed: Double(i) * 1.37 + 0.4,
                      outer: theme.flameOuter, core: theme.flameCore, withGlow: true, glowColor: theme.glow, scale: 1)
        }

        // --- Wall torches underground ---
        let wallTorches: [(CGFloat, CGFloat, Zone)] = [
            (18.5 * 16, 520, .catacombs), (30.6 * 16, 526, .catacombs), (47.4 * 16, 520, .catacombs),
            (58.3 * 16, 518, .reliquary), (68.6 * 16, 524, .reliquary), (74.0 * 16, 520, .reliquary),
        ]
        for (i, t) in wallTorches.enumerated() {
            let sx = Int(round(t.0 - cam.x)), sy = Int(round(t.1 - cam.y))
            if sx < -30 || sx > fb.width + 30 || sy < -40 || sy > fb.height + 40 { continue }
            let theme = ZoneTheme.theme(for: t.2)
            drawTorch(fb: fb, worldX: t.0, worldY: t.1, cam: cam, theme: theme, time: uiTime, seed: Double(i) * 2.1 + 0.5)
        }
    }

    // MARK: - Tiles

    private func drawVisibleTiles(cam: CGPoint) {
        let T = 16
        let c0 = max(0, Int(floor(cam.x / CGFloat(T))) - 1)
        let c1 = min(LevelMap.width - 1, Int(floor((cam.x + CGFloat(fb.width)) / CGFloat(T))) + 1)
        let r0 = max(0, Int(floor(cam.y / CGFloat(T))) - 1)
        let r1 = min(LevelMap.height - 1, Int(floor((cam.y + CGFloat(fb.height)) / CGFloat(T))) + 1)
        if c1 < c0 || r1 < r0 { return }
        for r in r0...r1 {
            // Below ground, don't draw structures that rise above the ceiling line.
            if bgZone.isUnderground && r < 30 { continue }
            for c in c0...c1 {
                let tile = map.rawTile(col: c, row: r)
                if tile == .empty { continue }
                let sx = c * T - Int(round(cam.x))
                let sy = r * T - Int(round(cam.y))
                drawTile(tile, col: c, row: r, sx: sx, sy: sy)
            }
        }
    }

    private func drawSolidBlock(col: Int, row: Int, sx: Int, sy: Int, pal: TilePalette, hash h: UInt32, cracked: Bool = false) {
        let base = (h & 1) == 0 ? pal.base : pal.base2
        fb.rect(sx, sy, 16, 16, base)
        // Subtle brick variation.
        if (h >> 1) & 1 == 0 { fb.rect(sx + 1, sy + 1, 6, 5, mixColor(base, pal.base2, 0.55)) }
        if (h >> 2) & 1 == 0 { fb.rect(sx + 9, sy + 9, 6, 6, mixColor(base, pal.base, 0.35)) }
        // Brick mortar lines.
        let lineY = 7 + Int(h % 2)
        fb.hLine(sx, sy + lineY, 16, pal.mortar)
        let topJoint = 2 + Int((h >> 4) % 11)
        let botJoint = 2 + Int((h >> 9) % 11)
        fb.vLine(sx + topJoint, sy, lineY, pal.mortar)
        fb.vLine(sx + botJoint, sy + lineY + 1, 15 - lineY, pal.mortar)
        // Speckles.
        let px1 = Int((h >> 13) % 14) + 1, py1 = Int((h >> 17) % 5) + 1
        fb.pxSet(sx + px1, sy + py1, pal.light)
        fb.pxSet(sx + 14 - px1 + 1, sy + 11 + Int((h >> 21) % 3), pal.dark)
        fb.pxSet(sx + 4 + Int((h >> 23) % 7), sy + 12, mixColor(pal.base, pal.dark, 0.5))

        let topOpen = !map.isSolid(col: col, row: row - 1)
        let leftOpen = !map.isSolid(col: col - 1, row: row)
        let rightOpen = !map.isSolid(col: col + 1, row: row)
        let bottomOpen = !map.isSolid(col: col, row: row + 1)

        if topOpen {
            fb.rect(sx, sy, 16, 2, pal.light)
            fb.hLine(sx, sy, 16, pal.lightest)
            // Chipped highlight pattern.
            fb.pxSet(sx + Int((h >> 5) % 5) + 1, sy + 2, pal.lightest)
            fb.pxSet(sx + 10 + Int((h >> 8) % 4), sy + 2, pal.light)
            fb.hLine(sx, sy + 2, 16, mixColor(base, pal.light, 0.45))
        }
        if leftOpen {
            fb.rect(sx, sy + (topOpen ? 3 : 0), 1, topOpen ? 13 : 16, pal.light)
        }
        if rightOpen {
            fb.rect(sx + 15, sy + (topOpen ? 3 : 0), 1, topOpen ? 13 : 16, pal.dark)
        }
        if bottomOpen {
            fb.rect(sx, sy + 13, 16, 3, pal.dark)
            fb.hLine(sx, sy + 15, 16, rgb(0x0B0814))
            fb.hLine(sx, sy + 13, 16, mixColor(base, pal.dark, 0.65))
        }

        if cracked {
            // Glowing fissures running through the cracked blocks.
            let pulse = 0.55 + 0.45 * sin(uiTime * 4.5 + Double(col) * 0.7 + Double(row) * 0.5)
            let glowColor = mixColor(rgb(0x8A4A2E), rgb(0xFFB24A), pulse)
            let dark = rgb(0x2A1A2A)
            let cracks: [[(Int, Int)]] = [
                [(3, 1), (6, 5), (4, 8), (8, 11), (6, 15)],
                [(6, 5), (11, 3), (13, 6)],
                [(4, 8), (1, 11)],
                [(8, 11), (13, 9)],
            ]
            for path in cracks {
                for k in 0..<(path.count - 1) {
                    let a = path[k], b = path[k + 1]
                    fb.line(sx + a.0, sy + a.1, sx + b.0, sy + b.1, dark)
                    fb.line(sx + a.0 + 1, sy + a.1, sx + b.0 + 1, sy + b.1, dark)
                }
            }
            // Ember glints in the fissures.
            for path in cracks {
                for (k, pt) in path.enumerated() where (k + col + row) % 2 == 0 {
                    fb.pxSet(sx + pt.0, sy + pt.1, glowColor)
                    if pt.1 > 3 { fb.pxSet(sx + pt.0, sy + pt.1 + 1, mixColor(rgb(0x7A3A2A), glowColor, 0.5)) }
                }
            }
            // A warm chipped border hints "hit me".
            fb.rect(sx, sy, 16, 1, mixColor(pal.lightest, rgb(0xFFB24A), pulse * 0.6))
            fb.rect(sx, sy + 15, 16, 1, rgb(0x2A1A2A))
        }
    }

    private func drawTile(_ tile: Tile, col: Int, row: Int, sx: Int, sy: Int) {
        let h = hash2(col, row)
        switch tile {
        case .empty:
            break

        case .solid:
            let zone = Zone.forTile(col: col, row: row)
            let pal = ZoneTheme.theme(for: zone).tile
            drawSolidBlock(col: col, row: row, sx: sx, sy: sy, pal: pal, hash: h)

        case .cracked:
            let pal = TilePalette(base: rgb(0x5B4652), base2: rgb(0x523E4B), light: rgb(0x8E6E78),
                                  lightest: rgb(0xC29A96), dark: rgb(0x2A1B2B), mortar: rgb(0x3C2B3A))
            drawSolidBlock(col: col, row: row, sx: sx, sy: sy, pal: pal, hash: h, cracked: true)

        case .platform:
            let zone = Zone.forTile(col: col, row: row)
            let pp = ZoneTheme.theme(for: zone).platform
            // A slim one-way ledge; the space below stays empty.
            fb.rect(sx, sy, 16, 4, rgb(0x0C0814))
            fb.rect(sx, sy, 16, 3, pp.main)
            fb.hLine(sx, sy, 16, pp.light)
            fb.hLine(sx, sy + 3, 16, pp.dark)
            fb.hLine(sx, sy + 2, 16, mixColor(pp.main, pp.dark, 0.5))
            // Tiny supports.
            fb.rect(sx + 2, sy + 4, 2, 2, pp.dark)
            fb.rect(sx + 12, sy + 4, 2, 2, pp.dark)
            fb.pxSet(sx + 7, sy + 1, pp.accent)
            fb.pxSet(sx + 8, sy + 1, pp.accent)
            // Edge chips at the ends.
            if col % 2 == 0 { fb.pxSet(sx, sy, rgb(0x140E1C)) } else { fb.pxSet(sx + 15, sy, rgb(0x140E1C)) }

        case .spike:
            let outline = rgb(0x120E1C)
            let steel = rgb(0xB6C3D8)
            let dark = rgb(0x68748F)
            let tip = rgb(0xF2F7FA)
            fb.rect(sx, sy + 15, 16, 1, outline)
            fb.rect(sx, sy + 13, 16, 2, rgb(0x2B253C))
            for i in 0..<4 {
                let baseX = i * 4
                let hh = 8 + Int(hash2(col * 4 + i, row) % 5)
                for r in 0..<hh {
                    let yy = sy + 14 - r
                    let frac = Double(r) / Double(max(1, hh - 1))
                    let w = max(1, Int(round(1.0 + frac * 2.6)))
                    let xoff = (4 - w) / 2
                    let px = sx + baseX + xoff
                    let c: Pixel
                    if r == hh - 1 { c = tip }
                    else if r == hh - 2 { c = steel }
                    else if w >= 3 { c = steel; fb.rect(px, yy, 1, 1, dark) }
                    else { c = dark }
                    fb.rect(px, yy, w, 1, c)
                    if w >= 2 { fb.pxSet(px, yy, r >= hh - 3 ? tip : steel) }
                }
            }

        case .ward:
            let pulse = 0.5 + 0.5 * sin(uiTime * 5.0 + Double(row) * 0.8 + Double(col) * 0.35)
            let border: Pixel = mixColor(rgb(0x9B3DE0), rgb(0xFF6BDB), pulse)
            let core: Pixel = mixColor(rgb(0x6A2BD0), rgb(0xFFB6F2), pulse * 0.85)
            let cyan: Pixel = rgb(0x7CF4FF)
            fb.rect(sx, sy, 16, 16, rgb(0x170D2C))
            // Stone frame + glowing rune lattice.
            fb.rect(sx, sy, 16, 1, border)
            fb.hLine(sx, sy + 1, 16, rgb(0x4A2A7A))
            for x in [2, 3, 11, 12] {
                let c = x == 2 || x == 11 ? border : mixColor(rgb(0x5A2A9A), core, 0.5)
                fb.vLine(sx + x, sy + 2, 12, c)
            }
            // Rune diamond in the middle.
            fb.rect(sx + 5, sy + 5, 6, 6, rgb(0x1A0D30))
            fb.rect(sx + 6, sy + 4, 4, 8, core)
            fb.rect(sx + 4, sy + 6, 8, 4, core)
            fb.rect(sx + 6, sy + 6, 4, 4, rgb(0x1A0D30))
            fb.pxSet(sx + 7, sy + 7, cyan)
            fb.pxSet(sx + 8, sy + 7, rgb(0xFFFFFF))
            fb.pxSet(sx + 7, sy + 8, rgb(0xFFFFFF))
            fb.pxSet(sx + 8, sy + 8, cyan)
            // Flowing particles up the columns.
            let flow = Int(uiTime * 20 + Double(row * 3 + col)) % 16
            fb.pxSet(sx + 2, sy + 14 - flow % 12, cyan)
            fb.pxSet(sx + 13, sy + 2 + (flow + 5) % 12, core)
            fb.pxSet(sx + 8, sy + 14 - (flow + 8) % 12, border)
            // Sparkles.
            let sp = hash2(col * 3 + Int(uiTime * 8), row * 5)
            if sp % 4 == 0 { fb.pxSet(sx + Int(sp % 14) + 1, sy + Int((sp >> 5) % 14) + 1, rgb(0xFFFFFF)) }
            fb.rect(sx, sy + 15, 16, 1, rgb(0x3D1B6E))
            // Dark outer edges for a solid, blocked feel.
            fb.vLine(sx, sy, 16, rgb(0x261240))
            fb.vLine(sx + 15, sy, 16, rgb(0x3A1B68))

        case .gate:
            // Iron portcullis, only lowered once the boss awakens.
            fb.rect(sx, sy, 16, 16, rgb(0x0A0711))
            for bx in [1, 6, 11] {
                fb.rect(sx + bx + 2, sy, 3, 16, rgb(0x2C2538))
                fb.hLine(sx + bx + 2, sy, 3, rgb(0x0A0711))
                fb.vLine(sx + bx + 2, sy + 1, 15, rgb(0x65597C))
                fb.vLine(sx + bx + 4, sy + 1, 15, rgb(0x16111F))
                fb.rect(sx + bx + 2, sy + 7, 3, 2, rgb(0x8A7CA0))
            }
            // Two cross bands with rivets.
            fb.rect(sx, sy + 2, 16, 3, rgb(0x3B334E))
            fb.hLine(sx, sy + 2, 16, rgb(0x7C6E95))
            fb.hLine(sx, sy + 4, 16, rgb(0x17121F))
            fb.rect(sx, sy + 10, 16, 3, rgb(0x3B334E))
            fb.hLine(sx, sy + 10, 16, rgb(0x7C6E95))
            fb.hLine(sx, sy + 12, 16, rgb(0x17121F))
            for rx in [2, 6, 10, 14] {
                fb.pxSet(sx + rx, sy + 3, rgb(0xC4B5D0))
                fb.pxSet(sx + rx, sy + 11, rgb(0xC4B5D0))
            }
        }
    }

    // MARK: - HUD

    func computeRank() -> String {
        var score = stats.motes * 2
        if stats.deaths == 0 { score += 3 } else if stats.deaths <= 2 { score += 1 }
        if stats.time < 480 { score += 1 }
        if score >= 9 { return "S" }
        if score >= 7 { return "A" }
        if score >= 5 { return "B" }
        return "C"
    }

    func formatTime(_ t: Double) -> String {
        let total = max(0, Int(t))
        return String(format: "%02d:%02d", total / 60, total % 60)
    }

    func renderHUD() {
        // --- Top-left: health, guard, gear ---
        fb.blendRect(5, 5, 86, 38, rgb(0x08060F), 110)
        fb.blendHLine(5, 5, 86, rgb(0xE4B45A), 70)
        for i in 0..<player.maxHp {
            let filled = i < player.hp
            let pulse = filled && player.hp == 1 && Int(uiTime * 6) % 2 == 0
            drawHeart(fb: fb, x: 9 + i * 11, y: 8, filled: filled, pulse: pulse)
        }
        // Guard meter.
        let gx = 9, gy = 20, gw = 64, gh = 5
        fb.rect(gx - 1, gy - 1, gw + 2, gh + 2, rgb(0x08060F))
        fb.rect(gx, gy, gw, gh, rgb(0x261D33))
        let gf = max(0, min(1, player.guardMeter / 100))
        let gW = Int(round(Double(gw) * Double(gf)))
        if gW > 0 {
            let low = player.guardMeter < 30
            let blink = player.guardBroken > 0 && Int(uiTime * 20) % 2 == 0
            let c1: Pixel
            let c2: Pixel
            if player.guardBroken > 0 {
                c1 = rgb(0xFF5A4A); c2 = rgb(0xFFB06A)
            } else if player.shieldUpgraded {
                c1 = rgb(0x3FB6C4); c2 = rgb(0xB8FFFA)
            } else {
                c1 = rgb(0x5E7FB0); c2 = rgb(0xC6DDF5)
            }
            if blink {
                fb.rect(gx, gy, gW, gh, rgb(0x8A3A3A))
            } else if gW <= 2 {
                fb.rect(gx, gy, gW, gh, c1)
            } else {
                fb.gradientRect(gx, gy, gW, gh, top: c1, bottom: c2)
                fb.hLine(gx, gy, gW, withAlpha(rgb(0xFFFFFF), player.guardFlash > 0 ? 230 : 80))
            }
            if player.guardFlash > 0 && gW > 2 {
                fb.blendRect(gx, gy, gW, gh, rgb(0xFFFFFF), UInt8(min(220, player.guardFlash * 800)))
            }
            _ = low
        }
        // Guard break warning.
        if player.guardBroken > 0 {
            PixelFont.draw(fb, "BROKEN", x: gx + gw + 5, y: gy - 1, color: rgb(0xFF8A72), scale: 1, shadow: rgb(0x08060F))
        }
        // Gear icons.
        drawSwordIcon(fb: fb, x: 8, y: 28, upgraded: player.swordUpgraded)
        drawShieldIcon(fb: fb, x: 21, y: 28, upgraded: player.shieldUpgraded)
        if player.swordUpgraded {
            let t = Int(uiTime * 4) % 2
            fb.pxSet(8 + t, 27, rgb(0xFFE9A8))
            fb.pxSet(17, 30 + t, rgb(0xFFE9A8))
        }
        if player.shieldUpgraded {
            let t = Int(uiTime * 4 + 1) % 2
            fb.pxSet(31, 28 + t, rgb(0x8DF4FF))
            fb.pxSet(21 + t, 38, rgb(0xFFE08A))
        }

        // --- Top-right: ember mote counter ---
        let motesText = "\(stats.motes) / 3"
        let tw = PixelFont.width(motesText)
        let rx = fb.width - 8
        fb.blendRect(rx - tw - 26, 7, tw + 30, 17, rgb(0x08060F), 110)
        drawMoteIcon(fb: fb, x: rx - tw - 18, y: 12, color: rgb(0xFFB04A))
        PixelFont.draw(fb, motesText, x: rx, y: 12, color: rgb(0xFFE6B0), scale: 1, align: .right, shadow: rgb(0x08060F))

        // --- Boss health bar ---
        if boss.active && (boss.alive || boss.state == .dying) && screen != .ending {
            let bx = 146, by = 16, bw = 188, bh = 7
            let titleColor: Pixel = boss.phase == 2 ? rgb(0xFF9B72) : rgb(0xFFE0A8)
            PixelFont.draw(fb, "THE HOLLOW KING", x: bx + bw / 2, y: 6, color: titleColor, scale: 1, align: .center, shadow: rgb(0x07050D))
            fb.rect(bx - 2, by - 2, bw + 4, bh + 4, rgb(0x07050D))
            fb.rect(bx - 1, by - 1, bw + 2, bh + 2, rgb(0x8A6A4A))
            fb.rect(bx, by, bw, bh, rgb(0x211628))
            let chipW = Int(round(Double(bw) * Double(max(0, min(1, boss.hpChip / CGFloat(boss.maxHp))))))
            if chipW > 0 { fb.rect(bx, by, chipW, bh, rgb(0xFFE0A8)) }
            let hpFrac = max(0, min(1, CGFloat(boss.hp) / CGFloat(boss.maxHp)))
            let hpW = Int(round(Double(bw) * Double(hpFrac)))
            if hpW > 0 {
                if boss.phase == 2 {
                    let pulse = 0.5 + 0.5 * sin(uiTime * 8)
                    fb.gradientRect(bx, by, hpW, bh, top: rgb(0xFF9B3D), bottom: mixColor(rgb(0xC41E3A), rgb(0xFF5A2E), pulse))
                    fb.hLine(bx, by, hpW, rgb(0xFFE08A))
                } else {
                    fb.gradientRect(bx, by, hpW, bh, top: rgb(0xD84A5A), bottom: rgb(0x8A2448))
                    fb.hLine(bx, by, hpW, rgb(0xFFB09A))
                }
            }
            // Halfway notch marks the phase change.
            let mid = bx + bw / 2
            fb.vLine(mid, by - 2, bh + 4, rgb(0x07050D))
            fb.vLine(mid + 1, by - 1, bh + 2, rgb(0xC9A66A))
            // Phase 2 marker / crown pip.
            if boss.phase == 2 {
                let t = Int(uiTime * 6) % 2
                fb.pxSet(mid - 3, by - 5 - t, rgb(0xFF7A35))
                fb.pxSet(mid + 3, by - 5 - t, rgb(0xFF7A35))
                fb.pxSet(mid, by - 6 - t, rgb(0xFFE08A))
            }
        }

        // --- Checkpoint prompt ---
        if let prompt = checkpointPrompt, screen == .playing, !player.dead {
            let w = PixelFont.width(prompt) + 18
            let x = (fb.width - w) / 2
            let y = 236
            fb.blendRect(x, y, w, 15, rgb(0x07050E), 195)
            fb.blendHLine(x, y, w, rgb(0xFFD36A), 140)
            fb.blendHLine(x, y + 14, w, rgb(0xFFD36A), 100)
            PixelFont.draw(fb, prompt, x: fb.width / 2, y: y + 4, color: rgb(0xFFE9BA), scale: 1, align: .center)
        }

        // --- Toast / hint line ---
        if toastTimer > 0 && !toastText.isEmpty && screen == .playing {
            let w = min(fb.width - 16, PixelFont.width(toastText) + 16)
            let x = (fb.width - w) / 2
            let y = checkpointPrompt != nil ? 252 : 248
            fb.blendRect(x, y, w, 14, rgb(0x07050E), 190)
            fb.blendHLine(x, y, w, rgb(0xF0C87A), 90)
            PixelFont.draw(fb, toastText, x: fb.width / 2, y: y + 4, color: rgb(0xF6EAD6), scale: 1, align: .center, shadow: rgb(0x09060F))
        }

        // --- Big banners (relics / boss) take priority over zone banners ---
        if bigBannerTimer > 0 && !bigBannerTitle.isEmpty {
            drawBigBanner()
        } else if zoneBannerTimer > 0 && !zoneBannerTitle.isEmpty && screen == .playing && !boss.active {
            drawZoneBanner()
        }
    }

    private func drawZoneBanner() {
        let title = zoneBannerTitle
        let sub = zoneBannerSubtitle
        let cy = 58
        fb.blendRect(0, cy - 8, fb.width, 48, rgb(0x07050E), 110)
        fb.blendHLine(70, cy - 8, 100, rgb(0xE8C180), 110)
        fb.blendHLine(fb.width - 170, cy - 8, 100, rgb(0xE8C180), 110)
        fb.blendHLine(70, cy + 40, 100, rgb(0xE8C180), 80)
        fb.blendHLine(fb.width - 170, cy + 40, 100, rgb(0xE8C180), 80)
        PixelFont.drawOutlined(fb, title, x: fb.width / 2, y: cy, color: rgb(0xFFE6B8), outline: rgb(0x1A1024), shadow: rgb(0x09060F), scale: 2, align: .center, ditherHighlight: rgb(0xFFF6DC))
        PixelFont.draw(fb, sub, x: fb.width / 2, y: cy + 23, color: rgb(0xD9C7E2), scale: 1, align: .center, shadow: rgb(0x09060F))
        // Ornamental diamonds.
        fb.rect(64, cy + 4, 3, 3, rgb(0xE8C180))
        fb.rect(fb.width - 67, cy + 4, 3, 3, rgb(0xE8C180))
    }

    private func drawBigBanner() {
        let lines = bigBannerLines
        let titleScale = titleWidth(bigBannerTitle) > 390 ? 2 : 3
        let blockH = 14 + 7 * titleScale + 8 + lines.count * 11 + 8
        let top = 62
        fb.blendRect(34, top, fb.width - 68, blockH, rgb(0x07050E), 176)
        fb.blendRect(34, top, fb.width - 68, 2, bigBannerColor, 200)
        fb.blendRect(34, top + blockH - 2, fb.width - 68, 2, bigBannerColor, 160)
        // Corner studs.
        for px in [38, fb.width - 42] {
            fb.rect(px, top + 5, 3, 3, bigBannerColor)
            fb.rect(px, top + blockH - 8, 3, 3, bigBannerColor)
        }
        let ty = top + 12
        PixelFont.drawOutlined(fb, bigBannerTitle, x: fb.width / 2, y: ty, color: bigBannerColor, outline: rgb(0x140C1D), shadow: rgb(0x08050D), scale: titleScale, align: .center, ditherHighlight: rgb(0xFFF8E0))
        var ly = ty + 7 * titleScale + 9
        for line in lines {
            PixelFont.draw(fb, line, x: fb.width / 2, y: ly, color: rgb(0xEDE2D4), scale: 1, align: .center, shadow: rgb(0x09060F))
            ly += 11
        }
    }

    private func titleWidth(_ text: String) -> Int {
        max(PixelFont.width(text, scale: 3), 1)
    }

    // MARK: - Pause overlay

    private func currentObjective() -> String {
        if !player.swordUpgraded { return "FIND THE EMBERBRAND IN THE CATACOMBS" }
        if !player.shieldUpgraded { return "CLAIM THE AEGIS CORE FROM THE RELIQUARY" }
        if !wardBroken { return "RAISE THE AEGIS [K] TO SHATTER THE HEX WARD" }
        if !bossDefeated { return "ENTER THE THRONE OF ASH AND DEFEAT THE HOLLOW KING" }
        return "THE KEEP IS QUIET"
    }

    private func renderPauseOverlay() {
        fb.blendRect(0, 0, fb.width, fb.height, rgb(0x05030A), 172)
        let px = 74, py = 28, pw = 332, ph = 214
        fb.rect(px - 2, py - 2, pw + 4, ph + 4, rgb(0x0D0917))
        fb.rect(px, py, pw, ph, rgb(0x181126))
        fb.rect(px, py, pw, ph, rgb(0x221832))
        fb.rect(px + 2, py + 2, pw - 4, ph - 4, rgb(0x171024))
        // Gold frame with corner notches.
        fb.hLine(px, py, pw, rgb(0xE5B45A))
        fb.hLine(px, py + ph - 1, pw, rgb(0xE5B45A))
        fb.vLine(px, py, ph, rgb(0xE5B45A))
        fb.vLine(px + pw - 1, py, ph, rgb(0xE5B45A))
        fb.hLine(px + 6, py + 5, pw - 12, rgb(0x6E4E35))
        fb.hLine(px + 6, py + ph - 6, pw - 12, rgb(0x6E4E35))
        // Ornaments.
        for dx in [px + 8, px + pw - 11] {
            fb.rect(dx, py + 8, 3, 3, rgb(0xFFE08A))
            fb.rect(dx, py + ph - 11, 3, 3, rgb(0xFFE08A))
        }

        PixelFont.drawOutlined(fb, "PAUSED", x: fb.width / 2, y: py + 14, color: rgb(0xFFE2A8), outline: rgb(0x1A0F26), shadow: rgb(0x08050D), scale: 3, align: .center, ditherHighlight: rgb(0xFFF8E4))
        PixelFont.draw(fb, "THE EMBER WAITS", x: fb.width / 2, y: py + 43, color: rgb(0xA99BC2), scale: 1, align: .center)

        // Controls table.
        let rows: [(String, String)] = [
            ("MOVE", "A / D  OR  ARROWS"),
            ("JUMP", "SPACE / W   (DOWN + JUMP DROPS)"),
            ("ATTACK", "J / Z"),
            ("BLOCK", "HOLD K / X   (TURN WITH A / D)"),
            ("DODGE ROLL", "L / C / SHIFT"),
            ("REST AT SHRINE", "E / ENTER"),
        ]
        var ry = py + 60
        fb.hLine(px + 18, ry - 5, pw - 36, rgb(0x3D2E57))
        for (action, keys) in rows {
            PixelFont.draw(fb, action, x: px + 24, y: ry, color: rgb(0xFFD98A), scale: 1)
            PixelFont.draw(fb, keys, x: px + 122, y: ry, color: rgb(0xE8E0F2), scale: 1)
            ry += 12
        }
        fb.hLine(px + 18, ry - 2, pw - 36, rgb(0x3D2E57))

        // Equipment status.
        let gearY = ry + 5
        drawSwordIcon(fb: fb, x: px + 26, y: gearY, upgraded: player.swordUpgraded)
        PixelFont.draw(fb, player.swordUpgraded ? "EMBERBRAND" : "WORN BLADE", x: px + 39, y: gearY + 2, color: player.swordUpgraded ? rgb(0xFFC56A) : rgb(0xA79FB8), scale: 1)
        drawShieldIcon(fb: fb, x: px + 132, y: gearY, upgraded: player.shieldUpgraded)
        PixelFont.draw(fb, player.shieldUpgraded ? "AEGIS CORE" : "PLAIN SHIELD", x: px + 145, y: gearY + 2, color: player.shieldUpgraded ? rgb(0x8DF4FF) : rgb(0xA79FB8), scale: 1)
        PixelFont.draw(fb, "MOTES \(stats.motes)/3", x: px + pw - 24, y: gearY + 2, color: rgb(0xFFE0A0), scale: 1, align: .right)

        // Objective.
        PixelFont.draw(fb, "OBJECTIVE", x: fb.width / 2, y: py + ph - 48, color: rgb(0x8C82A6), scale: 1, align: .center)
        PixelFont.draw(fb, currentObjective(), x: fb.width / 2, y: py + ph - 37, color: rgb(0x9BE8E0), scale: 1, align: .center, shadow: rgb(0x08050F))
        if Int(uiTime * 2) % 2 == 0 {
            PixelFont.draw(fb, "ESC / ENTER - RESUME     R - RESTART AT SHRINE", x: fb.width / 2, y: py + ph - 20, color: rgb(0xFFE4B0), scale: 1, align: .center)
        } else {
            PixelFont.draw(fb, "ESC / ENTER - RESUME     R - RESTART AT SHRINE", x: fb.width / 2, y: py + ph - 20, color: rgb(0xC5B48A), scale: 1, align: .center)
        }
    }

    // MARK: - Ending overlay

    private func renderEndingOverlay() {
        fb.blendRect(0, 0, fb.width, fb.height, rgb(0x05030A), 190)
        let px = 52, py = 18, pw = 376, ph = 236
        fb.rect(px - 2, py - 2, pw + 4, ph + 4, rgb(0x0B0712))
        fb.rect(px, py, pw, ph, rgb(0x1A1226))
        fb.rect(px + 2, py + 2, pw - 4, ph - 4, rgb(0x140E1F))
        fb.hLine(px, py, pw, rgb(0xE5B45A)); fb.hLine(px, py + ph - 1, pw, rgb(0xE5B45A))
        fb.vLine(px, py, ph, rgb(0xE5B45A)); fb.vLine(px + pw - 1, py, ph, rgb(0xE5B45A))
        fb.hLine(px + 7, py + 6, pw - 14, rgb(0x6E4E35)); fb.hLine(px + 7, py + ph - 7, pw - 14, rgb(0x6E4E35))
        for dx in [px + 10, px + pw - 13] {
            fb.rect(dx, py + 9, 3, 3, rgb(0xFFE08A)); fb.rect(dx, py + ph - 12, 3, 3, rgb(0xFFE08A))
        }
        // Warm inner glow behind the title.
        fb.blendCircle(fb.width / 2, py + 34, 90, rgb(0xFF8A4A), 12)

        PixelFont.drawOutlined(fb, "THE KEEP IS QUIET", x: fb.width / 2, y: py + 17, color: rgb(0xFFE2A8), outline: rgb(0x1A0F26), shadow: rgb(0x08050D), scale: 2, align: .center, ditherHighlight: rgb(0xFFF8E4))
        let sub = bossDefeated ? "THE HOLLOW KING FALLS. THE EMBER CROWN IS BROKEN." : "THE EMBER FADES..."
        PixelFont.draw(fb, sub, x: fb.width / 2, y: py + 38, color: rgb(0xD5C7E4), scale: 1, align: .center, shadow: rgb(0x09060F))

        // Divider with a small sword ornament.
        let divY = py + 54
        fb.hLine(px + 28, divY, pw - 96, rgb(0x4A3A64))
        fb.hLine(px + 68 + 32, divY, pw - 96, rgb(0x4A3A64))
        fb.rect(fb.width / 2 - 2, divY - 2, 4, 4, rgb(0xE5B45A))
        fb.rect(fb.width / 2 - 1, divY - 1, 2, 2, rgb(0xFFF0C8))

        // Stats in two columns.
        let rows: [(String, String)] = [
            ("TIME", formatTime(stats.time)),
            ("FOES FELLED", "\(stats.kills)"),
            ("FALLEN", "\(stats.deaths)"),
            ("EMBER MOTES", "\(stats.motes) / 3"),
            ("RANK", computeRank()),
        ]
        let sy = py + 66
        let leftLabel = px + 38, leftValue = fb.width / 2 - 18
        let rightLabel = fb.width / 2 + 20, rightValue = px + pw - 38
        for (i, pair) in rows.enumerated() {
            let col = i % 2
            let row = i / 2
            let labelX = col == 0 ? leftLabel : rightLabel
            let valueX = col == 0 ? leftValue : rightValue
            let y = sy + row * 15
            PixelFont.draw(fb, pair.0, x: labelX, y: y, color: rgb(0xA99BC2), scale: 1)
            let valColor: Pixel = pair.0 == "RANK" ? rgb(0xFFE08A) : rgb(0xF6EAD6)
            PixelFont.draw(fb, pair.1, x: valueX, y: y, color: valColor, scale: 1, align: .right, shadow: rgb(0x08050F))
            fb.hLine(labelX, y + 10, valueX - labelX, rgb(0x2E2444))
        }

        // Big rank medal.
        let rank = computeRank()
        let medalY = py + 124
        let rankColor: Pixel
        switch rank {
        case "S": rankColor = rgb(0xFFE08A)
        case "A": rankColor = rgb(0xFFB45A)
        case "B": rankColor = rgb(0x8DF4FF)
        default: rankColor = rgb(0xB8B0D0)
        }
        drawGlow(fb, cx: fb.width / 2, cy: medalY + 7, radius: 28, color: rankColor, strength: 30)
        fb.ring(fb.width / 2, medalY + 7, 17, withAlpha(rankColor, 180))
        fb.ring(fb.width / 2, medalY + 7, 15, withAlpha(rankColor, 110))
        PixelFont.drawOutlined(fb, rank, x: fb.width / 2, y: medalY - 6, color: rankColor, outline: rgb(0x170E22), shadow: rgb(0x09060F), scale: 3, align: .center, ditherHighlight: rgb(0xFFF8E4))
        PixelFont.draw(fb, "RANK", x: fb.width / 2, y: medalY + 28, color: rgb(0xA99BC2), scale: 1, align: .center)

        // Flavour text.
        let l1 = "THE LAST EMBER WAKES TO A QUIETER DAWN."
        let l2: String
        if stats.motes == 3 { l2 = "EVERY EMBER MOTE ANSWERED YOUR CALL." }
        else if stats.deaths == 0 { l2 = "NOT ONCE DID THE EMBER FALTER." }
        else { l2 = "THE KEEP REMEMBERS THOSE WHO ROSE AGAIN." }
        PixelFont.draw(fb, l1, x: fb.width / 2, y: py + 162, color: rgb(0xE5D7C6), scale: 1, align: .center)
        PixelFont.draw(fb, l2, x: fb.width / 2, y: py + 174, color: rgb(0xC4B6D8), scale: 1, align: .center)

        // Prompt.
        let prompt = "ENTER - RISE AGAIN      ESC - QUIT"
        if Int(uiTime * 2.2) % 2 == 0 {
            PixelFont.draw(fb, prompt, x: fb.width / 2, y: py + ph - 25, color: rgb(0xFFF0CC), scale: 1, align: .center, shadow: rgb(0x07050D))
        } else {
            PixelFont.draw(fb, prompt, x: fb.width / 2, y: py + ph - 25, color: rgb(0xC7B389), scale: 1, align: .center, shadow: rgb(0x07050D))
        }
    }

    // MARK: - Title screen

    func renderTitleScreen() {
        drawTitleBackdrop(fb: fb, time: uiTime)

        // A rocky outcrop for the knight to stand on.
        for x in 38...146 {
            let edge = max(0.0, abs(Double(x - 92)) - 24.0) / 26.0
            let y = 201 + Int(round(pow(edge, 1.75) * 34.0 + 1.5 * sin(Double(x) * 0.33)))
            fb.vLine(x, y, 270 - y, rgb(0x0B0714))
            fb.setPixel(x, y, rgb(0x2C1C40))
            if x % 6 == 0 {
                fb.setPixel(x, y - 1, rgb(0x3E2A57))
                fb.vLine(x, y - 2, 2, rgb(0x1A1129))
            }
        }
        // Small lantern-fire beside the knight on the outcrop.
        drawGlow(fb, cx: 58, cy: 196, radius: 24, color: rgb(0xFF9B4A), strength: 34)
        drawFlame(fb, cx: 58, baseY: 204, time: uiTime, seed: 2.3, outer: rgb(0xFF9B3D), core: rgb(0xFFE9A8), withGlow: false, scale: 1)
        fb.rect(54, 203, 9, 2, rgb(0x140D1E))
        fb.rect(55, 204, 7, 2, rgb(0x5A4050))

        // The knight, larger than life on the title cliff (drawn at 2x pixel scale).
        let sx = 92, sy = 203
        drawWorldShadow(fb, cx: sx, y: sy + 1, width: 30, alpha: 110)
        drawPlayerSprite(fb: fb, sx: sx, sy: sy, facing: 1, pose: .idle, animTime: uiTime, attackElapsed: 0,
                         swordUpgraded: false, shieldUpgraded: false, vy: 0, iFrames: 0, dodgeProgress: 0,
                         drawShadow: false, scale: 2)
        fb.blendCircle(sx + 18, sy - 24, 24, rgb(0xFF9B4A), 12)

        // --- Logo ---
        let titleX = fb.width / 2
        PixelFont.drawOutlined(fb, "AEGIS", x: titleX, y: 18, color: rgb(0xF2C15A), outline: rgb(0x170D22), shadow: rgb(0x511A2C), scale: 7, align: .center, ditherHighlight: rgb(0xFFF4CC))
        PixelFont.drawOutlined(fb, "OF ASH", x: titleX, y: 72, color: rgb(0xF7E1B2), outline: rgb(0x170D22), shadow: rgb(0x511A2C), scale: 5, align: .center, ditherHighlight: rgb(0xFFFBF0))
        // Decorative embers and lines flanking the subtitle.
        let sub = "A TINY METROIDVANIA"
        PixelFont.draw(fb, sub, x: titleX, y: 112, color: rgb(0xF2CFA2), scale: 2, align: .center, shadow: rgb(0x0A0714))
        let subW = PixelFont.width(sub, scale: 2)
        for dir in [-1, 1] {
            let lineX = titleX + dir * (subW / 2 + 12)
            let w = 44
            let x0 = dir > 0 ? lineX : lineX - w
            fb.hLine(x0, 120, w, rgb(0xD9A45C))
            fb.rect(dir > 0 ? x0 - 5 : x0 + w + 2, 118, 4, 4, rgb(0xFFE08A))
        }

        // Prompt.
        if Int(uiTime * 2.2) % 2 == 0 {
            PixelFont.drawOutlined(fb, "PRESS ENTER TO BEGIN", x: titleX, y: 140, color: rgb(0xFFF6DA), outline: rgb(0x1A1026), shadow: rgb(0x08050D), scale: 2, align: .center, ditherHighlight: rgb(0xFFFFFF))
        } else {
            PixelFont.drawOutlined(fb, "PRESS ENTER TO BEGIN", x: titleX, y: 140, color: rgb(0xFFCB73), outline: rgb(0x1A1026), shadow: rgb(0x08050D), scale: 2, align: .center, ditherHighlight: rgb(0xFFF0C8))
        }
        PixelFont.draw(fb, "ONE KEEP. TWO RELICS. ONE HOLLOW KING.", x: titleX, y: 164, color: rgb(0xC8B6DA), scale: 1, align: .center, shadow: rgb(0x0A0714))

        // Controls strip along the bottom.
        fb.blendRect(0, 226, fb.width, 44, rgb(0x07050E), 200)
        fb.blendHLine(0, 226, fb.width, rgb(0xD9A45C), 150)
        fb.blendHLine(0, 228, fb.width, rgb(0x5A3C30), 110)
        // Row 1: action keys, colour-coded gold for keys.
        let row1: [(String, String)] = [("A D", "MOVE"), ("SPACE", "JUMP"), ("J", "ATTACK"), ("K", "BLOCK"), ("L", "DODGE")]
        var x = 28
        let y1 = 235
        for (key, action) in row1 {
            let kw = PixelFont.width(key)
            PixelFont.draw(fb, key, x: x, y: y1, color: rgb(0xFFD98A), scale: 1, shadow: rgb(0x08050D))
            x += kw + 5
            PixelFont.draw(fb, action, x: x, y: y1, color: rgb(0xE5DDF0), scale: 1, shadow: rgb(0x08050D))
            x += PixelFont.width(action) + 15
            fb.rect(x - 8, y1 + 3, 2, 2, rgb(0x8A6A4A))
        }
        let row2: [(String, String)] = [("E", "REST"), ("ESC", "PAUSE"), ("F", "FULLSCREEN"), ("M", "MUTE"), ("DOWN + JUMP", "DROP THROUGH")]
        x = 28
        let y2 = 248
        for (key, action) in row2 {
            let kw = PixelFont.width(key)
            PixelFont.draw(fb, key, x: x, y: y2, color: rgb(0xFFD98A), scale: 1, shadow: rgb(0x08050D))
            x += kw + 5
            PixelFont.draw(fb, action, x: x, y: y2, color: rgb(0xCFC4DF), scale: 1, shadow: rgb(0x08050D))
            x += PixelFont.width(action) + 15
            fb.rect(x - 8, y2 + 3, 2, 2, rgb(0x8A6A4A))
        }
        // Tiny footer mark.
        PixelFont.draw(fb, "A NATIVE MAC GAME", x: fb.width - 18, y: 258, color: rgb(0x7D7196), scale: 1, align: .right)
    }
}
