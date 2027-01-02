# Aegis of Ash — Godot 4 Edition

This folder is a native Godot 4 conversion of **Aegis of Ash**. The original C++
game and prebuilt apps in the parent folder are untouched.

## Running

Open `project.godot` in Godot 4.3+ (built and tested with **Godot 4.8**) and press
Play, or run from a terminal:

```bash
godot --path .
```

The game runs at **1280×720**. The 480×270 pixel-art canvas is scaled by 8/3 to
fill the 1280×720 output, with nearest-neighbour filtering. Use **F** / **F11**
to toggle fullscreen and **M** to mute.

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
| Inventory (weapon / shield / armor) | `Tab` |
| Pause | `Esc` / `P` |
| Fullscreen | `F` / `F11` |
| Mute | `M` |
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

Open **Options** from the main menu or pause menu to rebind controls. Select a row with
the arrow keys or d-pad (or click it), press `Enter` / `Space` / controller `A`,
then press the new keyboard key or controller button. `Esc` cancels a pending
rebind; **Reset Defaults** restores the original bindings and **Back** returns
to the previous menu. Bindings are saved to `user://controls.cfg`.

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
Fist is always available as a minimal bare-handed weapon dealing 0.5 physical
damage at Range 0.5 with a 0.5 Attack Speed and a forward poke animation.
Weapon Range is shown as 1 for the Worn Blade and Fist and 2 for Emberbrand.
Attack Speed is 0.7 for the Worn Blade, 1.0 for Emberbrand and 0.5 for Fist;
the value scales the attack animation, active hit window and recovery cooldown,
and is listed in each weapon's inventory description. The knight's in-game weapon and shield sprites use the
equipped artwork (Worn Blade / Emberbrand and Plain Shield / Aegis Core),
including during attacks and blocking. The shield inventory grid also includes a NO SHIELD
option; with it selected the knight cannot block, reflect bolts or shatter
hex wards, and the shield is hidden from the HUD and character sprite.
Shields share standardized inventory attributes: **Block Type** (NONE/FRONT/BACK/FULL),
**Block Damage** (PHYSICAL/MAGICAL/BOTH), and **Block Cost** shown as a +/- percentage
over the 10-point base stamina cost (scaled against the 10/20/30/40 damage tiers).
Plain Shield is FRONT / BOTH / +0%; Aegis Core is FRONT / BOTH / -20% and keeps
its Reflection ability; NO SHIELD lists only Block Type NONE.
Choosing NO SHIELD gives the FREE HAND special ability: a +0.3 Attack Speed
bonus (Worn Blade 1.0, Emberbrand 1.3). The armor grid similarly includes a
NO ARMOR option with the LIGHTWEIGHT special ability: a +0.5 Attack Speed
bonus and improved movement. NO ARMOR
uses NONE protection and takes 1.5 / 2.0 / 2.5 / 3.0 hearts from Weak /
Medium / Strong / Boss damage. The Ramparts balcony secret also hides the
**Strawlmet** armor set: LOW Protection with the **GUM** ability, which raises
Fist range to 4.0 while equipped.
Shrines are placed in safe pockets near the entry of each level, including
the Reliquary. The final boss room is unchanged.

Character progression is tracked separately from run statistics and persists
across room transitions and respawning, resetting on a new game. Every stat
stores a base value, current upgrade level (0–10) and maximum upgrade level:
Health (3–8 hearts, +0.5/level, also raising current health by the gained
amount), Vigor (50–100 stamina capacity, +5/level), Physical Strength (0–10,
+1/level), Magical Attunement (0–10, +1/level), Ashen Kinship (3–13, +1/level)
and Agility (0–10, +1/level). Vigor sets the maximum stamina resource shown by
the HUD bar; stamina regenerates with the existing guard timings at a slower
passive refill rate. Attacks and
dodges cost 10 stamina, and blocking costs 10 stamina for weak damage plus 10
for each higher damage tier (10/20/30/40), with no shield discount. Physical Strength
adds +5% physical weapon damage per point, Magical Attunement adds +5% magical
weapon damage per point (reflected bolts stay at their fixed damage), and
Agility adds +2% movement speed and reduces dodge cooldown by 2% per point.
Ashen Kinship sets the Ember Mote carry cap (3 to 13), and Ember Mote healing
doubles from one to two hearts at Kinship upgrade level 5. The Stats page
lists every stat's value, increment and upgrade level, with an effect tooltip
for the hovered or selected stat (mouse, keyboard/controller, or touch). The
SPARK currency item is shown at the top-left of the Stats page; one Spark buys
one upgrade level for the selected stat via Confirm or the SPEND button.
Sparks currently have no gameplay source/drop yet (left as a code TODO).

FLAMES are earned from defeated enemies (BAT 100, HUSK 200, SENTINEL 300; the
current boss awards 1500) and are displayed as a number in the **Inventory**
page of the Tab menu. Gains merge into a temporary top-right counter animation that rolls the
total up and clears itself when finished. Flames persist through respawning
and reset on a new game; their spending use is not implemented yet.

`Tab` opens the inventory interface directly on the **INVENTORY** page. A top
navigation bar switches between **Inventory** and **Stats** (click the tabs, or
use `Q` / `E`, `Page Up` / `Page Down`, or controller `LB` / `RB`). Inside
Inventory, category tabs (`WEAPON`, `SHIELD`,
`ARMOR`) sit above a 6x5 grid of compact item squares, with a smaller item
preview above a wide stats/information panel on the right (only the Aegis Core
has a special ability, Reflection). Click a category tab or use `A`/`D` to
switch category; click an owned square or use `W`/`S` to select it; press
`Enter` / `Space`, click **Equip**, or click the selected square again to equip
it. `Tab` or `Esc` closes the interface from either page.

The main menu has **Play** (New Game / Areas chapter select), **Options**
(controls) and **Quit**. The pause menu has **Resume**, **Restart**,
**Main Menu**, **Options** and **Quit**; **Main Menu** abandons the current run
and returns to the title screen, and **Options** opens the same controls screen
as the main menu.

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

## Areas, rooms and transitions

The keep is split into three macro areas and five camera/visibility rooms, each
with its own bounds, culling rules and active entities:

1. **The Ashen Gate + The Catacombs** (Emberbrand)
2. **The Broken Ramparts + The Reliquary** (Aegis Core)
3. **The King's Approach + The Throne of Ash** (The Hollow King)

The Areas chapter-select menu currently groups all five checkpointed levels under
one `AREA I - THE ASHEN GATE` header; the three macro areas above remain the
runtime grouping for zones, cameras and backgrounds.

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
no screen strip ever shows a neighboring room or a gap. Each level's background
picture is a pre-rendered PNG inside its folder under `levels/`, anchored to the
back of the screen and crossfaded during room transitions. The runtime renderer
draws these PNGs directly; `levels/*/background_painter.gd`,
`scripts/backgrounds.gd` and `scripts/background_helpers.gd` are only used by
`tests/gen_backgrounds.gd` to regenerate the pictures, not at runtime.

## Project layout

- `project.godot`, `main.tscn`, `export_presets.cfg`, `icon.png` and
  `scripts/main.gd` — Godot entry point, fixed 60 Hz simulation loop,
  1280×720 rendering scale, keyboard/controller input, fullscreen/mute
  handling, and the Android export preset.
- `scripts/controls.gd` — remappable keyboard and controller bindings, conflict
  handling and saving/loading `user://controls.cfg`.
- `scripts/game_state.gd` — renderer-independent game rules: player, enemies,
  boss (The Hollow King), projectiles, particles, pickups, checkpoints, zones,
  room boundaries, continuous room transitions and camera easing.
- `scripts/world.gd` — level map, tile collision and body physics.
- `scripts/data.gd` — shared world constants, zone/room helpers, runtime
  `ROOM_CAMERA` bounds, palettes and colour utilities. It reads level content
  from `levels/`.
- `scripts/renderer.gd` — frame composition, room culling, pre-rendered
  background picture crossfades, door-frame borders, world/HUD drawing,
  banners, overlays, title screen.
- `scripts/draw.gd`, `pixel_canvas.gd`, `pixel_font.gd` — pixel drawing helpers,
  bitmap font, glows, flames, icons, shrines and relics.
- `scripts/backgrounds.gd`, `scripts/background_helpers.gd` — background painter
  dispatch, shared paint helpers and the title-screen backdrop, used only by
  `tests/gen_backgrounds.gd` to pre-render the background PNGs (not at runtime).
- `scripts/tiles.gd`, `sprites.gd`, `boss_sprite.gd`, `effects.gd` — tile,
  knight, enemy, boss, particle and projectile artwork.
- `scripts/audio.gd`, `audio/` — the original synthesized chiptune soundtrack
  and sound effects (pre-rendered to WAV for Godot's audio player).
- `assets/icons/` — weapon, shield and armor icon artwork; `assets/android/` —
  Android launcher icon artwork.
- `levels/` — one folder per level: `gatehouse`, `catacombs`, `ramparts`,
  `reliquary`, `approach` and `throne`. Each folder contains its own
  `level.gd` (title, camera, theme, checkpoint, enemy/item/torch placements),
  `map.txt` (its slice of the world grid), pre-rendered background PNG(s) and
  `background_painter.gd` (used only by the background generator).
  `levels/levels.gd` registers the folders and assembles the shared world grid.
- `backgrounds/` — the pre-rendered title-screen backdrop PNG.
- `tests/` — development checks and tools (not part of the shipped game scene):
  `test_runner.gd`, `render_test.gd`/`.tscn`, `gen_backgrounds.gd` and
  `bench.gd`/`.tscn`.

## Tests / developer tools

```bash
# Game-rule self-tests (original suite + platform-drop + room-transition tests)
godot --headless --path . --script res://tests/test_runner.gd

# Draw every scene through the real renderer (add -- --shots <dir> with a
# display to save 1280x720 screenshots)
godot --path . res://tests/render_test.tscn

# Regenerate the static background pictures in levels/ and backgrounds/ (needs a display)
godot --path . --script res://tests/gen_backgrounds.gd

# Rough render benchmark (needs a display)
godot --path . res://tests/bench.tscn
```
