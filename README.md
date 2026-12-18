# Aegis of Ash — Godot 4 Edition

This folder is a native Godot 4 conversion of **Aegis of Ash**. The original C++
game and prebuilt apps in the parent folder are untouched.

## Running

Open `project.godot` in Godot 4.3+ (built and tested with **Godot 4.8**) and press
Play, or run from a terminal:

```bash
godot --path godot
```

The game runs at **1280×720**. The 480×270 pixel-art canvas is scaled by 8/3 to
fill the 1280×720 output, with nearest-neighbour filtering. Use **F** to toggle
fullscreen.

## Controls

| Action | Keys |
| --- | --- |
| Move | `A` / `D` or arrows |
| Jump | `Space` / `W` / `Up` |
| Drop through platform | `Down` / `S` (drops one platform per press; hold does not chain) |
| Attack | `J` / `Z` |
| Block | Hold `K` / `X` (turn with `A` / `D`) |
| Dodge roll | `L` / `C` / `Shift` |
| Interact / rest at shrine | `E` / `Enter` |
| Heal (spend an Ember Mote for 1 heart) | `H` |
| Inventory (weapon / shield / armor) | `Tab` — select a box to open its item grid |
| Pause | `Esc` / `P` |
| Menu buttons | Arrows / `A` `D` to select, `Enter` / click to activate |
| Back / close a menu screen | `Esc` |
| Restart at shrine (paused) | `R` |
| Quit to desktop (main menu or paused) | **QUIT** button or `Q` (paused) |

### Controller

| Controller input | Equivalent keys |
| --- | --- |
| D-pad up / down / left / right | `W` / `S` / `A` / `D` (move, jump, drop, menus) |
| `A` | `J` — attack (also confirms menu selections) |
| `B` | `L` — dodge roll |
| `X` | `H` — heal |
| `Y` | `K` — block (hold) |
| `Start` | Pause / back |
| `Back` | Inventory |

### Remapping controls

Open **Options** from the main menu to rebind controls. Select a row with
the arrow keys or d-pad (or click it), press `Enter` / `Space` / controller `A`,
then press the new keyboard key or controller button. `Esc` cancels a pending
rebind; **Reset Defaults** restores the original bindings and **Back** returns
to the main menu. Bindings are saved to `user://controls.cfg`.

Defeated enemies have a small chance to drop an Ember Mote. Carry up to three;
each one spent with `H` restores one heart.

The keep hides optional secrets: a cracked vault in the Gatehouse (Iron Mail,
Medium Protection), a cracked balcony vault in the Ramparts (two secret Ember
Motes), high platforms in the Gatehouse, the spike wing of the Catacombs, and
an inner Reliquary vault sealed by a hex ward (Ember Plate, High Protection).
Armor is found rather than given and sets a Protection stat instead of adding
hearts: Weak damage deals 1 heart at Low and half a heart at Medium/High,
Medium damage deals 1 heart at Low/Medium and half at High, Strong damage
deals 2 hearts at Low, 1 at Medium and half at High, and Boss damage deals
2 hearts at Low/Medium and 1 heart at High, with half a heart as the minimum.
Weapon damage is split into physical and magical: the Worn Blade deals 1
physical damage, while Emberbrand deals 1 physical + 1 magical (50/50).
Weapon Range is shown as 1 for the Worn Blade and 2 for Emberbrand, while
their actual hitbox lengths remain unchanged.
Shrines are placed in safe pockets near the entry of each level, including
the Reliquary. The final boss room is unchanged.

The main menu has **Play** (New Game / Areas chapter select), **Options**
(controls) and **Quit**. The pause menu adds **Main Menu** to abandon the
current run and return to the title screen.

### Touch controls (Android / touchscreen)

On mobile and touchscreen devices, translucent on-screen controls appear during
gameplay: movement (`<`, `>`, `DN`) on the bottom left; attack, jump, block,
dodge, heal and interact on the bottom right; inventory and pause at the top
right. Touch controls follow the current action remappings. Menus, pause,
inventory and the ending screen respond to taps as clicks.

### Android build

The project exports to Android with the **Android** preset (`com.jongashi.aegisofash`,
landscape orientation, arm64-v8a, debug-signed APK):

```bash
godot --headless --path . --export-debug Android build/AegisOfAsh-debug.apk
```
| Fullscreen | `F` / `F11` |
| Mute | `M` |

## Areas, rooms and transitions

The keep is split into three macro areas and five camera/visibility rooms, each
with its own bounds, culling rules and active entities:

1. **The Ashen Gate + The Catacombs** (Emberbrand)
2. **The Broken Ramparts + The Reliquary** (Aegis Core)
3. **The King's Approach + The Throne of Ash** (The Hollow King)

Doorways are aligned to room edges and adjacent rooms are culled/hidden until
the player physically walks through the doorway. Room changes are seamless:
the destination room becomes active immediately, the knight keeps full
control (no scripted walk, input lock, or teleport), and only the camera,
background picture and surface/underground covers blend over a gentle
smootherstep handoff. Zone titles wait until the handoff finishes so entering
a new area never interrupts movement.

- Cracked wall (columns 36–37): Gatehouse <-> Ramparts, left/right.
- Cracked floor gate (columns 56–57): Ramparts <-> Reliquary, down/up.
- Hex ward (columns 63–64): Ramparts <-> Approach, left/right.
- Open shaft: Gatehouse <-> Catacombs, down/up.

Each level is built around a set-piece: the Catacombs Emberbrand vault is
entered by dropping through its roof and exited by shattering its cracked wall
with the new blade; the Reliquary Aegis room sits past a spike bridge behind a
cracked door, with an inner hex ward hiding Ember Plate. The Ramparts act as
the hub connecting Gatehouse, Reliquary and the climb over the King's Approach
divider wall.

Narrow framed rooms (Ramparts, Reliquary) use solid stone door-jamb borders so
no screen strip ever shows a neighboring room or a gap. The area backgrounds
are static pictures in `backgrounds/` anchored to the back of the screen and
crossfaded during room transitions.

## Project layout

- `project.godot`, `main.tscn`, `scripts/main.gd` — Godot entry point, fixed
  60 Hz simulation loop, 1280×720 rendering scale, keyboard/controller input,
  fullscreen/mute handling.
- `scripts/controls.gd` — remappable keyboard and controller bindings, conflict
  handling and saving/loading `user://controls.cfg`.
- `scripts/game_state.gd` — renderer-independent game rules: player, enemies,
  boss (The Hollow King), projectiles, particles, pickups, checkpoints, zones,
  room boundaries, continuous room transitions and camera easing.
- `scripts/world.gd` — level map, tile collision and body physics.
- `scripts/data.gd` — map rows, area/room definitions and camera bounds, zone helpers,
  palettes, colour utilities.
- `scripts/renderer.gd` — frame composition, room culling, background picture
  crossfades, door-frame borders, world/HUD drawing, banners, overlays, title screen.
- `scripts/draw.gd`, `pixel_canvas.gd`, `pixel_font.gd` — pixel drawing helpers,
  bitmap font, glows, flames, icons, shrines and relics.
- `scripts/backgrounds.gd` — procedural painters used to pre-render the
  background pictures in `backgrounds/`.
- `scripts/tiles.gd`, `sprites.gd`, `boss_sprite.gd`, `effects.gd` — tile,
  knight, enemy, boss, particle and projectile artwork.
- `scripts/audio.gd`, `audio/` — the original synthesized chiptune soundtrack
  and sound effects (pre-rendered to WAV for Godot's audio player).
- `backgrounds/` — static background pictures for every zone, the title screen
  and the enraged throne room.
- `tests/` — development checks and tools (not part of the shipped game scene).

## Tests / developer tools

```bash
# Game-rule self-tests (original suite + platform-drop + room-transition tests)
godot --headless --path godot --script res://tests/test_runner.gd

# Draw every scene through the real renderer (add -- --shots <dir> with a
# display to save 1280x720 screenshots)
godot --path godot res://tests/render_test.tscn

# Regenerate the static background pictures in backgrounds/
godot --path godot --script res://tests/gen_backgrounds.gd

# Rough render benchmark
godot --path godot res://tests/bench.tscn
```
