// Aegis of Ash — native Windows GUI front-end (Win32 + GDI + WinMM audio).
// Compile with MinGW-w64: see build_windows.sh / README.md.
#define NOMINMAX
#include <windows.h>
#include <mmsystem.h>
#include <windowsx.h>
#include <chrono>
#include <cstdlib>
#include <string>
#include <vector>
#include "render.hpp"
#include "sound.hpp"

static const int kClientW = 480, kClientH = 270;

class AegisApp {
public:
    AegisApp(HINSTANCE inst) : hInst(inst) {}
    ~AegisApp() { cleanup(); }

    bool create(int nCmdShow) {
        WNDCLASSEXW wc = {};
        wc.cbSize = sizeof(wc);
        wc.style = CS_HREDRAW | CS_VREDRAW;
        wc.lpfnWndProc = &AegisApp::wndProc;
        wc.hInstance = hInst;
        wc.hCursor = LoadCursorW(nullptr, IDC_ARROW);
        HICON icon = LoadIconW(hInst, L"AEGIS_ICON");
        if (!icon) icon = LoadIconW(nullptr, IDI_APPLICATION);
        wc.hIcon = icon;
        wc.hIconSm = icon;
        wc.hbrBackground = (HBRUSH)GetStockObject(BLACK_BRUSH);
        wc.lpszClassName = L"AegisOfAshWindow";
        if (!RegisterClassExW(&wc)) return false;

        // Choose a 2x or 3x window that fits the primary monitor's work area.
        POINT origin{0, 0};
        HMONITOR mon = MonitorFromPoint(origin, MONITOR_DEFAULTTOPRIMARY);
        MONITORINFO mi = {sizeof(mi)};
        GetMonitorInfoW(mon, &mi);
        int workW = mi.rcWork.right - mi.rcWork.left, workH = mi.rcWork.bottom - mi.rcWork.top;
        int scale = (workW >= 1500 && workH >= 870) ? 3 : 2;
        RECT rc = {0, 0, kClientW * scale, kClientH * scale};
        DWORD style = WS_OVERLAPPEDWINDOW;
        AdjustWindowRectEx(&rc, style, FALSE, 0);
        int w = rc.right - rc.left, h = rc.bottom - rc.top;
        int px = mi.rcWork.left + (workW - w) / 2, py = mi.rcWork.top + (workH - h) / 2;

        hwnd = CreateWindowExW(0, L"AegisOfAshWindow", L"Aegis of Ash", style, px, py, w, h,
                               nullptr, nullptr, hInst, this);
        if (!hwnd) return false;

        // Framebuffer presentation surface (top-down 32-bit DIB).
        HDC screen = GetDC(hwnd);
        hdcDib = CreateCompatibleDC(screen);
        ReleaseDC(hwnd, screen);
        bmi = {};
        bmi.bmiHeader.biSize = sizeof(BITMAPINFOHEADER);
        bmi.bmiHeader.biWidth = kClientW;
        bmi.bmiHeader.biHeight = -kClientH;
        bmi.bmiHeader.biPlanes = 1;
        bmi.bmiHeader.biBitCount = 32;
        bmi.bmiHeader.biCompression = BI_RGB;
        dib = CreateDIBSection(hdcDib, &bmi, DIB_RGB_COLORS, &dibBits, nullptr, 0);
        if (!dib) return false;
        SelectObject(hdcDib, dib);

        game.requestQuit = [this]() { if (hwnd) PostMessageW(hwnd, WM_CLOSE, 0, 0); };
        game.onSound = [this](SoundEffect e) { sound.play(e); };
        game.render();
        copyToDIB();

        ShowWindow(hwnd, nCmdShow);
        UpdateWindow(hwnd);
        SetForegroundWindow(hwnd);
        SetFocus(hwnd);
        return true;
    }

    void run() {
        timeBeginPeriod(1);
        using clock = std::chrono::steady_clock;
        auto last = clock::now();
        auto startTime = last;
        const char *capEnv = std::getenv("AEGIS_CAPTURE_PATH");
        std::string capturePath = capEnv ? capEnv : "";
        double captureDelay = 1.5;
        if (const char *d = std::getenv("AEGIS_CAPTURE_DELAY")) captureDelay = std::atof(d);
        const char *scriptEnv = std::getenv("AEGIS_GUI_SCRIPT");
        bool scriptPlay = scriptEnv && std::string(scriptEnv) == "play";
        int scriptStep = 0;
        bool captureDone = false;
        double accumulator = 0.0;
        const double fixed = 1.0 / 60.0;
        bool running = true;
        while (running) {
            MSG msg;
            while (PeekMessageW(&msg, nullptr, 0, 0, PM_REMOVE)) {
                if (msg.message == WM_QUIT) { running = false; break; }
                TranslateMessage(&msg);
                DispatchMessageW(&msg);
            }
            if (!running) break;
            auto now = clock::now();
            double elapsed = std::chrono::duration<double>(now - startTime).count();
            if (scriptPlay) {
                struct SEvent { double t; WPARAM vk; bool down; };
                static const SEvent events[6] = {{0.35, VK_RETURN, true}, {0.43, VK_RETURN, false}, {0.80, 'D', true},
                                                 {1.75, 'D', false}, {1.95, 'J', true}, {2.03, 'J', false}};
                while (scriptStep < 6 && elapsed >= events[scriptStep].t) {
                    PostMessageW(hwnd, events[scriptStep].down ? WM_KEYDOWN : WM_KEYUP, events[scriptStep].vk, 0);
                    ++scriptStep;
                }
            }
            if (!captureDone && !capturePath.empty() && elapsed >= captureDelay) {
                captureDone = true;
                game.render();
                copyToDIB();
                game.fb.writeBMP(capturePath);
                PostQuitMessage(0);
                break;
            }
            double dt = std::chrono::duration<double>(now - last).count();
            last = now;
            if (dt < 0) dt = fixed;
            if (dt > 0.1) dt = 0.1;
            accumulator += dt;
            int steps = 0;
            bool first = true;
            while (accumulator >= fixed && steps < 5) {
                InputState in = buildInput();
                if (first) keyPressed.clear(); else in.clearEdges();
                first = false;
                game.step(in, fixed);
                accumulator -= fixed;
                ++steps;
            }
            if (steps == 5) accumulator = 0;
            if (steps > 0) {
                game.render();
                copyToDIB();
                InvalidateRect(hwnd, nullptr, FALSE);
                UpdateWindow(hwnd);
                // Drain paint messages that UpdateWindow queued.
                while (PeekMessageW(&msg, nullptr, WM_PAINT, WM_PAINT, PM_REMOVE)) { TranslateMessage(&msg); DispatchMessageW(&msg); }
            } else {
                Sleep(1);
            }
        }
        timeEndPeriod(1);
    }

private:
    HINSTANCE hInst = nullptr;
    HWND hwnd = nullptr;
    HDC hdcDib = nullptr;
    HBITMAP dib = nullptr;
    void *dibBits = nullptr;
    BITMAPINFO bmi = {};
    Game game;
    SoundEngine sound;
    bool keyHeld[256] = {};
    std::vector<WPARAM> keyPressed;
    bool fullscreen = false;
    LONG_PTR windowedStyle = 0;
    RECT windowedRect = {};
    bool cursorHidden = false;

    void cleanup() {
        if (hdcDib) { DeleteDC(hdcDib); hdcDib = nullptr; }
        if (dib) { DeleteObject(dib); dib = nullptr; }
    }

    void copyToDIB() {
        if (dibBits) std::memcpy(dibBits, game.fb.pixels.data(), size_t(kClientW) * kClientH * 4);
    }

    static bool contains(const std::vector<WPARAM> &v, WPARAM code) {
        return std::find(v.begin(), v.end(), code) != v.end();
    }

    InputState buildInput() {
        InputState in;
        auto held = [&](int vk) { return keyHeld[vk & 0xFF] != 0; };
        in.left = held('A') || held(VK_LEFT);
        in.right = held('D') || held(VK_RIGHT);
        in.down = held('S') || held(VK_DOWN);
        in.up = held('W') || held(VK_UP);
        in.jumpHeld = held(VK_SPACE) || held('W') || held(VK_UP);
        in.attackHeld = held('J') || held('Z');
        in.blockHeld = held('K') || held('X');
        in.dodgeHeld = held('L') || held('C') || held(VK_SHIFT);
        auto pressed = [&](int vk) { return contains(keyPressed, WPARAM(vk)); };
        in.jumpPressed = pressed(VK_SPACE) || pressed('W') || pressed(VK_UP);
        in.attackPressed = pressed('J') || pressed('Z');
        in.blockPressed = pressed('K') || pressed('X');
        in.dodgePressed = pressed('L') || pressed('C') || pressed(VK_SHIFT);
        in.interactPressed = pressed('E') || pressed(VK_RETURN);
        in.pausePressed = pressed(VK_ESCAPE) || pressed('P');
        in.confirmPressed = pressed(VK_RETURN) || pressed(VK_SPACE);
        in.restartPressed = pressed('R');
        return in;
    }

    void clearInput() {
        std::memset(keyHeld, 0, sizeof(keyHeld));
        keyPressed.clear();
    }

    void toggleFullscreen() {
        if (!fullscreen) {
            windowedStyle = GetWindowLongPtrW(hwnd, GWL_STYLE);
            GetWindowRect(hwnd, &windowedRect);
            HMONITOR mon = MonitorFromWindow(hwnd, MONITOR_DEFAULTTONEAREST);
            MONITORINFO mi = {sizeof(mi)};
            GetMonitorInfoW(mon, &mi);
            SetWindowLongPtrW(hwnd, GWL_STYLE, (windowedStyle & ~(WS_OVERLAPPEDWINDOW)) | WS_POPUP | WS_VISIBLE);
            SetWindowPos(hwnd, HWND_TOP, mi.rcMonitor.left, mi.rcMonitor.top, mi.rcMonitor.right - mi.rcMonitor.left,
                         mi.rcMonitor.bottom - mi.rcMonitor.top, SWP_FRAMECHANGED);
            fullscreen = true;
        } else {
            SetWindowLongPtrW(hwnd, GWL_STYLE, windowedStyle);
            SetWindowPos(hwnd, HWND_NOTOPMOST, windowedRect.left, windowedRect.top, windowedRect.right - windowedRect.left,
                         windowedRect.bottom - windowedRect.top, SWP_FRAMECHANGED);
            fullscreen = false;
        }
    }

    void onKeyDown(WPARAM vk, bool repeat) {
        if (repeat) return;
        if (vk == 'F') { toggleFullscreen(); return; }
        if (vk == 'M') { sound.toggleMute(); return; }
        if (vk == VK_F11) { toggleFullscreen(); return; }
        keyHeld[vk & 0xFF] = true;
        keyPressed.push_back(vk);
    }
    void onKeyUp(WPARAM vk) { keyHeld[vk & 0xFF] = false; }

    void paint(HDC hdc) {
        RECT cr;
        GetClientRect(hwnd, &cr);
        int cw = cr.right - cr.left, ch = cr.bottom - cr.top;
        HBRUSH black = (HBRUSH)GetStockObject(BLACK_BRUSH);
        FillRect(hdc, &cr, black);
        if (!dibBits || cw <= 0 || ch <= 0) return;
        double scale = std::min(double(cw) / double(kClientW), double(ch) / double(kClientH));
        int dw = std::max(1, int(kClientW * scale)), dh = std::max(1, int(kClientH * scale));
        int dx = (cw - dw) / 2, dy = (ch - dh) / 2;
        SetStretchBltMode(hdc, COLORONCOLOR);
        SetBrushOrgEx(hdc, 0, 0, nullptr);
        StretchDIBits(hdc, dx, dy, dw, dh, 0, 0, kClientW, kClientH, dibBits, &bmi, DIB_RGB_COLORS, SRCCOPY);
    }

    static LRESULT CALLBACK wndProc(HWND hwnd, UINT msg, WPARAM wParam, LPARAM lParam) {
        AegisApp *app = nullptr;
        if (msg == WM_NCCREATE) {
            CREATESTRUCTW *cs = reinterpret_cast<CREATESTRUCTW *>(lParam);
            app = static_cast<AegisApp *>(cs->lpCreateParams);
            SetWindowLongPtrW(hwnd, GWLP_USERDATA, (LONG_PTR)app);
            app->hwnd = hwnd;
        } else {
            app = reinterpret_cast<AegisApp *>(GetWindowLongPtrW(hwnd, GWLP_USERDATA));
        }
        if (!app) return DefWindowProcW(hwnd, msg, wParam, lParam);
        switch (msg) {
            case WM_CLOSE:
                DestroyWindow(hwnd);
                return 0;
            case WM_DESTROY:
                PostQuitMessage(0);
                return 0;
            case WM_ERASEBKGND:
                return 1;
            case WM_PAINT: {
                PAINTSTRUCT ps;
                HDC hdc = BeginPaint(hwnd, &ps);
                app->paint(hdc);
                EndPaint(hwnd, &ps);
                return 0;
            }
            case WM_KEYDOWN:
            case WM_SYSKEYDOWN: {
                bool repeat = (lParam & (1LL << 30)) != 0;
                if (msg == WM_SYSKEYDOWN && wParam == VK_RETURN && (GetKeyState(VK_MENU) & 0x8000)) {
                    if (!repeat) app->toggleFullscreen();
                    return 0;
                }
                if (msg == WM_KEYDOWN) { app->onKeyDown(wParam, repeat); return 0; }
                break;
            }
            case WM_KEYUP:
            case WM_SYSKEYUP:
                if (msg == WM_KEYUP) app->onKeyUp(wParam);
                break;
            case WM_KILLFOCUS:
            case WM_ACTIVATEAPP:
                if (msg == WM_KILLFOCUS || wParam == 0) app->clearInput();
                break;
            case WM_GETMINMAXINFO: {
                MINMAXINFO *mmi = reinterpret_cast<MINMAXINFO *>(lParam);
                RECT rc = {0, 0, 640, 360};
                DWORD style = (DWORD)GetWindowLongPtrW(hwnd, GWL_STYLE);
                AdjustWindowRectEx(&rc, style, FALSE, 0);
                mmi->ptMinTrackSize.x = std::max<LONG>(720, rc.right - rc.left);
                mmi->ptMinTrackSize.y = std::max<LONG>(420, rc.bottom - rc.top);
                return 0;
            }
            default: break;
        }
        return DefWindowProcW(hwnd, msg, wParam, lParam);
    }
};

int WINAPI WinMain(HINSTANCE hInstance, HINSTANCE, LPSTR, int nCmdShow) {
    SetProcessDPIAware();
    AegisApp app(hInstance);
    if (!app.create(nCmdShow)) return 1;
    app.run();
    return 0;
}
