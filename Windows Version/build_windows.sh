#!/bin/bash
# Builds AegisOfAsh.exe (64-bit Windows GUI executable, statically linked C/C++ runtime).
# On macOS:   brew install mingw-w64 && ./build_windows.sh
# On Windows: run inside a MinGW-w64 shell (MSYS2) where g++ and windres are on PATH.
set -euo pipefail
cd "$(dirname "$0")"

if [ -z "${CXX:-}" ]; then
    if command -v x86_64-w64-mingw32-g++ >/dev/null 2>&1; then CXX=x86_64-w64-mingw32-g++; else CXX=g++; fi
fi
if [ -z "${WINDRES:-}" ]; then
    if command -v x86_64-w64-mingw32-windres >/dev/null 2>&1; then WINDRES=x86_64-w64-mingw32-windres; else WINDRES=windres; fi
fi

mkdir -p build
echo "Compiling resources (icon + version info)..."
"$WINDRES" app.rc -O coff -o build/app.res

echo "Compiling Aegis of Ash for Windows with $CXX..."
"$CXX" -std=c++20 -O2 -DNDEBUG -DUNICODE -D_UNICODE -mwindows \
    -static -static-libgcc -static-libstdc++ -Isrc \
    -o AegisOfAsh.exe src/main_win32.cpp build/app.res \
    -lgdi32 -luser32 -lwinmm -lshell32 -lole32

echo "Built: $(pwd)/AegisOfAsh.exe"
