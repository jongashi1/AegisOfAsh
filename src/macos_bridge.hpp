// Aegis of Ash — C bridge between the ObjC++ Cocoa front-end (main_macos.mm) and
// the portable C++ game core. Kept in a separate translation unit so the game's
// global names (Point/Size/Rect/outline/...) never clash with Cocoa's MacTypes.h.
#pragma once
#include <cstdint>

extern "C" {

struct AegisInput {
    bool left, right, down, up;
    bool jumpPressed, jumpHeld;
    bool attackPressed, attackHeld;
    bool blockPressed, blockHeld;
    bool dodgePressed, dodgeHeld;
    bool interactPressed;
    bool pausePressed;
    bool confirmPressed;
    bool restartPressed;
};

void aegis_start_audio(void);
void aegis_set_quit_callback(void (*fn)(void *), void *ctx);
void aegis_step(const AegisInput *in, double dt);
void aegis_render(void);
const uint32_t *aegis_framebuffer(void);
int aegis_fb_width(void);
int aegis_fb_height(void);
void aegis_toggle_mute(void);

} // extern "C"
