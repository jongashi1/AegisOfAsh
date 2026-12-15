# Aegis of Ash — cross-platform build

This folder contains the single portable C++ game codebase that runs natively on
**macOS** and **Windows**, plus prebuilt apps in `Apps/`.

## Prebuilt apps

- `Apps/Aegis of Ash.app` — macOS
- `Apps/AegisOfAsh.exe` — Windows (statically linked, no DLLs)

## Build from source

- macOS: `./build_macos.sh` → `build/Aegis of Ash.app`
- Windows (on macOS with MinGW-w64, or MSYS2/w64devkit on Windows): `./build_windows.sh` → `AegisOfAsh.exe`

## Controls

Move `A`/`D` or arrows · Jump `Space`/`W`/`↑` · Attack `J`/`Z` · Block `K`/`X` ·
Dodge `L`/`C`/`Shift` · Interact `E`/`Enter` · Pause `Esc`/`P` · Full screen `F` · Mute `M`
