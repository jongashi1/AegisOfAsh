// Aegis of Ash — C bridge implementation. This is the only file that includes the
// portable game headers on macOS; it is compiled as plain C++ (no Cocoa), so the
// game's global identifiers never collide with Apple's legacy MacTypes.h names.
#include "render.hpp"
#include "sound.hpp"
#include "macos_bridge.hpp"

static Game &game() {
    static Game g;
    return g;
}
static SoundEngine &sound() {
    static SoundEngine s;
    return s;
}

extern "C" {

void aegis_start_audio(void) {
    // Construct the audio engine (starts the looping soundtrack) and route game
    // sound effects straight into it.
    game().onSound = [](SoundEffect e) { sound().play(e); };
    (void)sound();
}

void aegis_set_quit_callback(void (*fn)(void *), void *ctx) {
    game().requestQuit = [fn, ctx]() { if (fn) fn(ctx); };
}

void aegis_step(const AegisInput *in, double dt) {
    InputState s;
    s.left = in->left;
    s.right = in->right;
    s.down = in->down;
    s.up = in->up;
    s.jumpPressed = in->jumpPressed;
    s.jumpHeld = in->jumpHeld;
    s.attackPressed = in->attackPressed;
    s.attackHeld = in->attackHeld;
    s.blockPressed = in->blockPressed;
    s.blockHeld = in->blockHeld;
    s.dodgePressed = in->dodgePressed;
    s.dodgeHeld = in->dodgeHeld;
    s.interactPressed = in->interactPressed;
    s.pausePressed = in->pausePressed;
    s.confirmPressed = in->confirmPressed;
    s.restartPressed = in->restartPressed;
    game().step(s, dt);
}

void aegis_render(void) { game().render(); }

const uint32_t *aegis_framebuffer(void) { return game().fb.pixels.data(); }

int aegis_fb_width(void) { return Framebuffer::W; }
int aegis_fb_height(void) { return Framebuffer::H; }

void aegis_toggle_mute(void) { sound().toggleMute(); }

} // extern "C"
