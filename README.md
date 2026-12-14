# Aegis of Ash

**A tiny pixel-art metroidvania for macOS — one keep, two relics, one Hollow King.**

![Aegis of Ash title screen](docs/screenshots/title.png)

Aegis of Ash is a complete, self-contained 2D metroidvania written in **native Swift** with AppKit, CoreGraphics and AVFoundation. There is no HTML, no browser, no Electron, no game engine, no third-party packages and no external art or audio files. Every sprite, tile, backdrop, font glyph, sound effect and even the app icon is drawn or synthesized in code at runtime on a 480 × 270 pixel framebuffer, then scaled with crisp nearest-neighbour pixels.

---

## Play now

The app is already built at **`build/Aegis of Ash.app`**.

Three ways to launch it:

1. **Double-click `Play Aegis of Ash.command`** in Finder. It rebuilds if needed and opens the game.
2. Run **`./run.sh`** in Terminal from this folder.
3. Open **`build/Aegis of Ash.app`** directly (or `open "build/Aegis of Ash.app"`).

The game is a universal binary for Apple Silicon and Intel Macs (macOS 13 or later).

> If you copy the `.app` to another Mac and Gatekeeper complains because it is locally/ad-hoc signed, right-click the app and choose **Open**, or run `./run.sh` to rebuild it on that machine.

![Gatehouse](docs/screenshots/gatehouse.png)

---

## Controls

| Action | Keys |
| --- | --- |
| Move | `A` / `D` or `←` / `→` |
| Jump | `Space`, `W` or `↑` (hold for a full jump, tap for a short hop) |
| Drop through a one-way platform | `S` / `↓` + Jump |
| Sword attack | `J` or `Z` |
| Block / raise shield | Hold `K` or `X` |
| Turn while blocking | Hold a direction while blocking |
| Dodge roll | `L`, `C` or `Shift` |
| Rest at an Ember Shrine / Interact | `E` or `Enter` |
| Pause | `Esc` or `P` |
| Toggle full screen | `F` (or `⌃⌘F`) |
| Mute / unmute | `M` |
| Quit | `Esc` on the title or ending screen, or `⌘Q` |

Gameplay notes:

- **Block** only works from the front. Hold a direction while blocking to turn the shield.
- The guard bar under your hearts drains when you block. If it empties, your guard breaks and the shield drops for a moment. It recharges while you are not blocking.
- **Dodge roll** makes you briefly invulnerable and moves you quickly in the direction you are facing (or holding). There is a short cooldown.
- You can drop through the one-way platforms of the two vertical ladders with `Down + Jump` — this is the quick way down the Reliquary shaft.

---

## What's in the game

### The hero's kit

- **Sword — a snappy slash.** Base damage 1; the starter Ash Husk takes three hits.
- **Shield — directional block** that absorbs melee blows, bolts, embers and shockwaves at the cost of guard.
- **Dodge roll** with i-frames, afterimages and dust.

### Two one-time upgrades

- **Emberbrand** *(Catacombs)* — the sword upgrade. The blade takes an ember edge: damage rises to 2 per slash, and slashes now shatter **cracked stone** walls and gates. You need it to leave the Ashen Gate and to enter the Reliquary.
- **Aegis Core** *(Reliquary)* — the shield upgrade. The shield becomes a dawning wall: blocking spends much less guard, blocked bolts/embers are **reflected back** at your foes, and holding block next to a **hex ward** unmakes it. You need it to open the way to the Hollow King.

Both upgrades fully heal you when collected and are kept when you die or restart from a shrine.

### Three enemy types

| Enemy | Behaviour |
| --- | --- |
| **Ash Husk** | Patrols, chases, winds up with a red telegraph, then lunges with long claws. Tougher than it looks — three hits from the base blade. |
| **Cinder Bat** | Flutters around a roost, then swoops at the hero in a curved dive with a looping retreat. Fragile (two base hits) but erratic. |
| **Rune Sentinel** | A hooded archer that paints a dotted ember sight-line, charges a glowing bolt and fires. Its bolts can be blocked (destroyed by the plain shield) or reflected by the Aegis Core for 2 damage. |

There are 12 regular enemies placed across the keep and optional side paths.

### The final boss — The Hollow King

A two-phase duel in the Throne of Ash, behind a portcullis that slams shut when you enter.

- **Phase 1:** Royal Cleave (close-range sweep), Dash Slash (charge; a well-timed block **rebounds** him and staggers him for a big punish window), Leap Slam (lands and sends two ground shockwaves racing along the floor — jump, roll or shield them) and Ember Volley (a fanned bolt spread you can block or reflect).
- **Phase 2** (below half health): his armour cracks with ember light, his cape flares, his attacks get faster, his cleave becomes a two-swing combo, his volley widens to five embers and his shockwaves speed up.
- **30 HP.** Reflected embers hurt him for 2, so a brave blocker can turn his own fire against him.
- Defeating him triggers a small death cinematic and a stats/rank ending screen.

### One continuous level

The map is a single hand-built 106 × 42 tile world (1,696 × 672 pixels) with five named areas plus the throne room, all connected in one Metroidvania loop:

```
THE ASHEN GATE  →  shaft  →  THE CATACOMBS  →  Emberbrand
      ↑                                             │
      │                                   break cracked wall
      │                                             ↓
THE KING'S APPROACH  ←  hex ward  ←  THE BROKEN RAMPARTS
      │                                   │
      │                        break cracked gate → fall
      │                                   ↓
      │                            THE RELIQUARY  →  Aegis Core
      │                                   │
      └──────── climb ladder ─────────────┘
      ↓
THE THRONE OF ASH  →  The Hollow King  →  ending
```

- **4 Ember Shrines** act as checkpoints, heal you, refill guard and respawn regular enemies when rested at.
- **3 hidden Ember Motes** are optional collectibles that influence your ending rank.
- Falling, spikes and enemies reset you at your last shrine; upgrades, broken walls, shattered wards and collected motes persist.

### Look and feel

- Hand-coded 5 × 7 pixel font, pixel sprites, damage flashes, sword arcs, shield wards, particles, screen shake and hit-stop.
- Layered parallax backdrops: moonlit keeps, cavern arches, an autumn rampart sunset, the teal stained-glass Reliquary and the burning throne hall.
- A complete original chiptune soundtrack (**"Ember Lullaby"** — pad, bass and plucked arpeggio in D minor) plus synthesized sound effects for every action and event. All generated in code with `AVAudioEngine`.
- Title screen, zone intro banners, relic pickup banners, tutorial/hint toasts, pause screen with objectives and upgrade status, boss health bar, ending card with time, kills, deaths, motes and a rank (S/A/B/C).

![Catacombs](docs/screenshots/catacombs.png)
![Boss phase 2](docs/screenshots/boss_phase2.png)

More screenshots are in [`docs/screenshots`](docs/screenshots).

---

## Tips for new players

- The glowing hole in the floor of the Ashen Gate is the way into the Catacombs. Step in.
- You cannot break cracked stone without Emberbrand; if you see cracked blocks, come back after the Catacombs.
- The Emberbrand dais is at the far right of the Catacombs. Collect it, then head back to the left and climb the three-rung ladder (jump straight up each rung) to the surface.
- In the Reliquary, land on the top rung below the broken gate and use `Down + Jump` to drop rung by rung.
- The Aegis Core sits on the raised dais at the far right of the Reliquary, past the second spike bed. Use the block + bridge route, then the ladder to climb back out.
- At the hex ward on the gatehouse ledge, hold `K` **and face right** (tap `D` while blocking if needed).
- Against the Hollow King: block the dash to stagger him, block his volley to reflect it, and jump or roll through ground waves. Keep some guard in reserve for phase 2.
- You can pause any time with `Esc` to see the current objective and controls.

---

## Build from source

Requirements:

- macOS 13 or later
- Xcode Command Line Tools (`xcode-select --install`) which provide `swiftc`, `sips`, `iconutil` and `codesign`
- No other dependencies

```bash
./build.sh          # compiles, renders the icon, builds the universal .app bundle
./run.sh            # builds if needed and opens the app
./run.sh --no-open  # builds if needed and runs attached to the terminal (shows logs)
```

`build.sh` compiles all Swift files in `Sources/` into a universal `arm64 + x86_64` binary (falls back to the host architecture if the other slice's SDK is unavailable), generates `AppIcon.icns` from the in-code icon renderer, writes `Info.plist`, ad-hoc signs, and places the result at `build/Aegis of Ash.app`.

---

## Automated checks

The project ships with a headless test mode that drives the real game loop and physics. No extra tools are needed:

```bash
./run.sh --selftest        # 109 checks: map, movement, ladders, combat, upgrades, boss, UI state, bots
./run.sh --bot             # verbose full-level traversal bot (normal inputs, enemies removed)
./run.sh --bossbot         # verbose duel bot that fights the Hollow King with the upgraded kit
./run.sh --render <dir>    # renders 14 developer screenshots into <dir>
```

What the self-test covers:

- Map integrity, tile characters, bounds, spawn points.
- Walking, full/short jump heights, wall collisions and one-way platform drops.
- Every jump in both vertical ladders, both spike beds, the daises, blocks and bridges, and all three Ember Motes.
- Spikes, shrine resting, death/respawn, checkpoint persistence.
- Sword damage, Emberbrand damage and cluster-breaking, cracked-wall denial with hints.
- Blocking, guard costs, front-only blocking, turning the shield, guard break, dodge i-frames, bolt reflection, hex ward denial/breaking.
- All three regular enemies' AI (husk telegraph/lunge, bat swoop, sentinel aim/fire, reflection hurting the sentinel).
- Boss intro, gate, damage, phase shift invulnerability, phase 2, every attack type in a long stress simulation, death cinematic, ending, New Run, and boss reset after player death.
- Pause/resume freezing.
- A whole-level traversal bot using ordinary movement/jump/attack/block inputs.
- A duel bot that actually beats the Hollow King with the upgraded sword and shield.

Developer-only extras: `--icon <path>` renders the 1024 px app icon, and the live window can be snapshotted for debugging with `AEGIS_CAPTURE_PATH=/tmp/shot.png AEGIS_CAPTURE_DELAY=1.5`.

---

## Project layout

```
Aegis of Ash/
├── Play Aegis of Ash.command   double-click launcher
├── run.sh                      build + launch + test entry point
├── build.sh                    universal .app bundle builder
├── Sources/
│   ├── main.swift              NSApplication, window, input, game loop, live-window test hooks
│   ├── Core.swift              pixel buffer, colours, RNG, input state, PNG export
│   ├── PixelFont.swift         hand-built 5×7 bitmap font + outlined/wrapped text
│   ├── MapData.swift           the 106×42 level (ASCII tile map)
│   ├── World.swift             tile types, collision/physics, zones, themes/palettes
│   ├── Game.swift              state machine: player, combat, enemies, boss, pickups, camera
│   ├── GameRender.swift        world render pass, tiles, decor, HUD, pause/ending/title overlays
│   ├── Backgrounds.swift       parallax backdrops for every zone and the title
│   ├── Draw.swift              mirrored pixel canvas, flames, shrines, relics, HUD icons
│   ├── CharactersPlayer.swift  knight animation, sword arcs, shield wards, dodge roll
│   ├── CharactersEnemies.swift Ash Husk, Cinder Bat, Rune Sentinel
│   ├── CharactersBoss.swift    The Hollow King and his royal slash arc
│   ├── EffectsRender.swift     projectiles and particles
│   ├── Sound.swift             chiptune synthesizer + looping soundtrack + AVAudioEngine
│   ├── AppIcon.swift           programmatic 1024 px icon renderer
│   ├── SelfTest.swift          automated checks and screenshot scenarios
│   ├── BotRun.swift            full-level traversal bot
│   └── BossBot.swift           boss duel balance bot
├── docs/screenshots/           rendered screenshots
└── build/Aegis of Ash.app      built universal macOS app
```

---

## Design notes & limitations

- **One level, by design.** The request was for a simple 2D metroidvania with one level; the whole game is a single interconnected map rather than separate stages. A run takes roughly 15–25 minutes for a first-time player.
- **Keyboard only.** There is no gamepad or mouse control (mouse click focuses the window).
- **No cross-launch save file.** The game keeps all progress in memory for the session — checkpoints persist through death and pause-menu restarts, and upgrades persist until you finish or start a new run. Quitting and relaunching starts fresh.
- **No external assets.** All pixel art is drawn procedurally per frame or from compact pixel canvases; all audio is synthesized at launch. If no audio output device is available the game silently falls back to no sound.
- **Runs on macOS 13+**, universal `arm64 + x86_64`. Built and tested on macOS 27.2 (Apple Silicon) with Swift 6.4.
- **Ad-hoc signed.** It is not notarized for distribution outside this Mac; on another Mac, right-click → Open or rebuild with `./build.sh`.

Have fun, and mind the guard bar.
