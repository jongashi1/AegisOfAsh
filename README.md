# Aegis of Ash

> A tiny pixel-art metroidvania, written from scratch in portable C++20.

**Aegis of Ash** is a small action-platformer about a lone knight returning fire to a
dead keep. Fight through six connected zones, claim the **Emberbrand** and the
**Aegis Core**, shatter the hex ward, and defeat the **Hollow King** on the Throne of
Ash.

The entire game — logic, physics, rendering, audio, and a headless test harness — lives
in a single portable C++ codebase that runs natively on **macOS** and **Windows**.

## Features

- Tight melee combat: attack, guard with a stamina-style guard meter, and dodge-roll with i-frames.
- Six hand-built zones: **The Ashen Gate**, **The Catacombs**, **The Broken Ramparts**,
  **The Reliquary**, **The King's Approach**, and **The Throne of Ash**.
- Three enemy types (husk, bat, sentinel) plus a multi-phase boss with cleave, dash,
  leap, and volley moves.
- Two upgrade items that change how the game plays: the **Emberbrand** (sword) and the
  **Aegis Core** (shield).
- Shrine checkpoints, three hidden ember motes, particle effects, camera shake, hit-stop,
  and a software-rendered 480×270 pixel framebuffer scaled up for crisp pixels.
- No external engine or runtime dependencies — pure C++20, with a thin native front-end
  per platform.

## Play

Prebuilt binaries are checked into the repo:

- macOS: `build/Aegis of Ash.app`
- Windows: `AegisOfAsh.exe` — produced by the Windows build and statically linked (no DLLs).

## Build from source

You need a **C++20** compiler. Everything else is bundled in the tree — there are no
third-party libraries to fetch.

### macOS

```sh
./build_macos.sh
```

Produces `build/Aegis of Ash.app`. Uses `clang++` with a Cocoa / CoreGraphics /
CoreAudio front-end, and generates the `.icns` icon with the bundled `iconutil`/`sips`.

### Windows (cross-compile from macOS)

```sh
brew install mingw-w64
./build_windows.sh
```

Produces `AegisOfAsh.exe` in the repo root (statically linked, Win32 + GDI + WinMM).

### Windows (native)

From an **MSYS2** or **w64devkit** shell where `g++` and `windres` are on `PATH`:

```bat
build_on_windows.bat
```

or

```sh
./build_windows.sh
```

## Controls

| Action | Keys |
| --- | --- |
| Move | `A` / `D` or `←` / `→` |
| Jump | `Space` / `W` / `↑` |
| Drop through a platform | `↓` + Jump |
| Attack | `J` / `Z` |
| Block | hold `K` / `X` (turn with `A` / `D`) |
| Dodge roll | `L` / `C` / `Shift` |
| Interact / rest at shrine | `E` / `Enter` |
| Pause / resume | `Esc` / `P` |
| Restart at shrine | `R` (while paused) |
| Full screen | `F` / `F11` |
| Mute | `M` |

## The world

The objective at the top of the pause menu always points the way:

1. **The Ashen Gate** — where the last ember wakes.
2. **The Catacombs** — descend to find the **Emberbrand**.
3. **The Broken Ramparts** — the upgraded blade can cleave cracked stone.
4. **The Reliquary** — claim the **Aegis Core** from behind its ward.
5. **The King's Approach** — only the Hollow King remains.
6. **The Throne of Ash** — the final arena and the boss fight.

## Development

The game core is front-end agnostic and ships with a headless harness
(`src/headless_main.cpp`) for testing and screenshots:

```sh
clang++ -std=c++20 -O2 -Isrc src/headless_main.cpp -o build/harness
./build/harness --selftest          # run the automated checks
./build/harness --bot               # scripted full-game traversal bot
./build/harness --bossbot           # scripted boss-fight bot
./build/harness --render out/       # dump numbered BMP screenshots
```

## Project structure

```
assets/             icon source art (icon_1024.png, icon.ico)
src/                portable C++20 game core + per-platform front-ends
  core.hpp          types, colour, RNG, pixel framebuffer
  game.hpp          Game class; logic split across game_*.ipp
  world.hpp         level map, zones, tile palette
  render*.hpp/.ipp  software renderer, HUD, world, effects
  sound.hpp         CoreAudio (macOS) / WinMM (Windows) sound
  main_macos.mm     Cocoa front-end (via macos_bridge.cpp C bridge)
  main_win32.cpp    Win32 + GDI front-end
  headless_main.cpp test & screenshot harness
tools/              build helpers (make_ico.py)
app.rc              Windows icon + version resources
build_macos.sh      macOS build script
build_windows.sh    Windows build script (cross or native)
build_on_windows.bat  native Windows build script
```
