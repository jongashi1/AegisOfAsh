@echo off
rem Rebuilds AegisOfAsh.exe on Windows using a MinGW-w64 toolchain (MSYS2 / w64devkit).
setlocal
cd /d "%~dp0"
where g++ >nul 2>nul
if errorlevel 1 (
    echo MinGW-w64 g++ was not found on PATH.
    echo Install MSYS2 or w64devkit, or just run the included AegisOfAsh.exe.
    pause
    exit /b 1
)
if not exist build mkdir build
echo Compiling resources...
windres app.rc -O coff -o build\app.res
if errorlevel 1 exit /b 1
echo Compiling Aegis of Ash...
g++ -std=c++20 -O2 -DNDEBUG -DUNICODE -D_UNICODE -mwindows -static -static-libgcc -static-libstdc++ -Isrc -o AegisOfAsh.exe src\main_win32.cpp build\app.res -lgdi32 -luser32 -lwinmm -lshell32 -lole32
if errorlevel 1 exit /b 1
echo Built AegisOfAsh.exe
pause
