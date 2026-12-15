// Aegis of Ash — native macOS GUI front-end (Cocoa + CoreGraphics + CoreAudio).
// Talks to the portable C++ game core through the C bridge in macos_bridge.cpp,
// so this file never includes the game headers directly (avoiding clashes between
// the game's global names and Cocoa's legacy MacTypes.h).
#import <Cocoa/Cocoa.h>
#import <QuartzCore/QuartzCore.h>
#include <cfloat>
#include <cstdint>
#include <cstdlib>
#include <set>
#include "macos_bridge.hpp"

// Keyboard state, mirroring the Swift front-end: macOS key codes for held/pressed.
static std::set<uint16_t> gHeld;
static std::set<uint16_t> gPressed;

static AegisInput buildInput() {
    AegisInput in{};
    auto held = [](uint16_t c) { return gHeld.count(c) != 0; };
    auto pressed = [](uint16_t c) { return gPressed.count(c) != 0; };
    in.left = held(0) || held(123);
    in.right = held(2) || held(124);
    in.down = held(1) || held(125);
    in.up = held(13) || held(126);
    in.jumpHeld = held(49) || held(13) || held(126);
    in.attackHeld = held(38) || held(6);
    in.blockHeld = held(40) || held(7);
    in.dodgeHeld = held(37) || held(8) || held(60);

    in.jumpPressed = pressed(49) || pressed(13) || pressed(126);
    in.attackPressed = pressed(38) || pressed(6);
    in.blockPressed = pressed(40) || pressed(7);
    in.dodgePressed = pressed(37) || pressed(8) || pressed(60);
    in.interactPressed = pressed(14) || pressed(36) || pressed(76);
    in.pausePressed = pressed(53) || pressed(35);
    in.confirmPressed = pressed(36) || pressed(76) || pressed(49);
    in.restartPressed = pressed(15);
    return in;
}

// Build a CGImage that wraps the game framebuffer. The framebuffer stores 32-bit
// pixels in memory as BGRA (little-endian ARGB); CoreGraphics "byteOrder32Little +
// noneSkipFirst" is exactly BGRX. Rows are stored top-down, which matches CGImage's
// own top-down memory layout, so no vertical flip is needed when drawing.
static CGImageRef makeFBImage() {
    const uint32_t *pixels = aegis_framebuffer();
    int w = aegis_fb_width();
    int h = aegis_fb_height();
    CGDataProviderRef provider = CGDataProviderCreateWithData(nullptr, pixels, size_t(w) * h * 4, nullptr);
    if (!provider) return nullptr;
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    CGBitmapInfo info = CGBitmapInfo(kCGImageAlphaNoneSkipFirst) | CGBitmapInfo(kCGBitmapByteOrder32Little);
    CGImageRef image = CGImageCreate(w, h, 8, 32, w * 4, cs, info,
                                     provider, nullptr, false, kCGRenderingIntentDefault);
    CGColorSpaceRelease(cs);
    CGDataProviderRelease(provider);
    return image;
}

@interface AegisView : NSView
- (void)start;
@end

@implementation AegisView {
    NSTimer *_timer;
    double _lastTime;
    double _accumulator;
    double _captureAt;
    NSString *_capturePath;
}

- (instancetype)initWithFrame:(NSRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        aegis_set_quit_callback([](void *) { [NSApp terminate:nil]; }, nullptr);
        _lastTime = 0;
        _accumulator = 0;
        _captureAt = DBL_MAX;
        const char *cp = getenv("AEGIS_CAPTURE_PATH");
        _capturePath = cp ? [NSString stringWithUTF8String:cp] : nil;
        if (_capturePath) {
            const char *d = getenv("AEGIS_CAPTURE_DELAY");
            double delay = d ? atof(d) : 1.5;
            _captureAt = delay;
        }
    }
    return self;
}

- (BOOL)acceptsFirstResponder { return YES; }
- (BOOL)isOpaque { return YES; }
- (BOOL)acceptsFirstMouse:(NSEvent *)event { return YES; }

- (void)viewDidMoveToWindow {
    [super viewDidMoveToWindow];
    if (!self.window) {
        [_timer invalidate];
        _timer = nil;
    }
}

- (void)start {
    if (_timer) return;
    _lastTime = CACurrentMediaTime();
    __weak AegisView *weakSelf = self;
    _timer = [NSTimer timerWithTimeInterval:1.0 / 120.0 repeats:YES block:^(NSTimer *t) {
        [weakSelf tick];
    }];
    [[NSRunLoop mainRunLoop] addTimer:_timer forMode:NSRunLoopCommonModes];
    self.needsDisplay = YES;
}

- (void)tick {
    double now = CACurrentMediaTime();
    double frameDt = now - _lastTime;
    _lastTime = now;
    if (frameDt < 0) frameDt = 1.0 / 60.0;
    if (frameDt > 0.1) frameDt = 0.1;

    // Window-level keys (not part of gameplay input).
    if (gPressed.count(3)) {         // F
        gPressed.erase(3);
        if (self.window) [self.window toggleFullScreen:nil];
    }
    if (gPressed.count(46)) {        // M
        gPressed.erase(46);
        aegis_toggle_mute();
    }

    _accumulator += frameDt;
    const double fixed = 1.0 / 60.0;
    int steps = 0;
    while (_accumulator >= fixed && steps < 5) {
        AegisInput in = buildInput();
        gPressed.clear();
        aegis_step(&in, fixed);
        _accumulator -= fixed;
        ++steps;
    }
    if (steps == 5) _accumulator = 0;
    if (steps > 0) {
        aegis_render();
        self.needsDisplay = YES;
    }

    if (_capturePath && now >= _captureAt) {
        _captureAt = DBL_MAX;
        self.needsDisplay = YES;
        [self displayIfNeeded];
        [self captureToPath:_capturePath];
        [NSApp terminate:nil];
    }
}

- (void)captureToPath:(NSString *)path {
    NSBitmapImageRep *rep = [self bitmapImageRepForCachingDisplayInRect:self.bounds];
    if (!rep) return;
    [self cacheDisplayInRect:self.bounds toBitmapImageRep:rep];
    NSData *data = [rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
    if (data) [data writeToFile:path atomically:YES];
}

- (void)keyDown:(NSEvent *)event {
    if (event.modifierFlags & NSEventModifierFlagCommand) {
        [super keyDown:event];
        return;
    }
    uint16_t code = event.keyCode;
    if (!event.isARepeat) {
        if (gHeld.count(code) == 0) gPressed.insert(code);
        gHeld.insert(code);
    }
}

- (void)keyUp:(NSEvent *)event {
    gHeld.erase(event.keyCode);
}

- (void)flagsChanged:(NSEvent *)event {
    // Treat either Shift key as the dodge modifier (represented as key code 60).
    if (event.keyCode == 56 || event.keyCode == 60) {
        if (event.modifierFlags & NSEventModifierFlagShift) {
            if (gHeld.count(60) == 0) gPressed.insert(60);
            gHeld.insert(60);
        } else {
            gHeld.erase(60);
        }
    }
}

- (void)mouseDown:(NSEvent *)event {
    [self.window makeFirstResponder:self];
}

- (void)drawRect:(NSRect)dirtyRect {
    CGContextRef ctx = [[NSGraphicsContext currentContext] CGContext];
    NSRect bounds = self.bounds;

    CGContextSetFillColorWithColor(ctx, [NSColor blackColor].CGColor);
    CGContextFillRect(ctx, bounds);

    CGImageRef image = makeFBImage();
    if (!image) return;

    double scale = MIN(bounds.size.width / double(aegis_fb_width()), bounds.size.height / double(aegis_fb_height()));
    double w = double(aegis_fb_width()) * scale;
    double h = double(aegis_fb_height()) * scale;
    double ox = (bounds.size.width - w) * 0.5;
    double oy = (bounds.size.height - h) * 0.5;

    CGContextSaveGState(ctx);
    CGContextSetInterpolationQuality(ctx, kCGInterpolationNone);
    CGContextSetShouldAntialias(ctx, false);
    // Framebuffer and CGImage are both top-down (row 0 = top of the image), so
    // draw directly without any vertical flip.
    CGContextDrawImage(ctx, CGRectMake(ox, oy, w, h), image);
    CGContextRestoreGState(ctx);

    CGImageRelease(image);
}

@end

@interface AppDelegate : NSObject <NSApplicationDelegate>
@end

@implementation AppDelegate {
    NSWindow *_window;
    AegisView *_view;
}

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    aegis_start_audio();
    [self buildMenu];

    NSRect visible = [NSScreen mainScreen].visibleFrame;
    int scale = (visible.size.width >= 1466 && visible.size.height >= 856) ? 3 : 2;
    NSRect contentRect = NSMakeRect(0, 0, 480 * scale, 270 * scale);

    NSWindow *window = [[NSWindow alloc] initWithContentRect:contentRect
                                                   styleMask:(NSWindowStyleMaskTitled | NSWindowStyleMaskClosable |
                                                              NSWindowStyleMaskMiniaturizable | NSWindowStyleMaskResizable)
                                                     backing:NSBackingStoreBuffered
                                                       defer:NO];
    window.title = @"Aegis of Ash";
    window.contentAspectRatio = NSMakeSize(480, 270);
    window.contentMinSize = NSMakeSize(640, 360);
    window.backgroundColor = [NSColor blackColor];
    window.collectionBehavior = NSWindowCollectionBehaviorFullScreenPrimary;
    window.releasedWhenClosed = NO;

    AegisView *view = [[AegisView alloc] initWithFrame:contentRect];
    window.contentView = view;
    [window center];

    _window = window;
    _view = view;

    [window makeKeyAndOrderFront:nil];
    [window makeFirstResponder:view];
    [NSApp activateIgnoringOtherApps:YES];
    [view start];
}

- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)sender { return YES; }

- (void)buildMenu {
    NSMenu *main = [[NSMenu alloc] init];

    NSMenuItem *appItem = [[NSMenuItem alloc] init];
    [main addItem:appItem];
    NSMenu *appMenu = [[NSMenu alloc] init];
    appItem.submenu = appMenu;
    NSString *appName = @"Aegis of Ash";
    [appMenu addItemWithTitle:[NSString stringWithFormat:@"About %@", appName]
                       action:@selector(orderFrontStandardAboutPanel:)
                keyEquivalent:@""];
    [appMenu addItem:[NSMenuItem separatorItem]];
    [appMenu addItemWithTitle:[NSString stringWithFormat:@"Hide %@", appName]
                       action:@selector(hide:)
                keyEquivalent:@"h"];
    NSMenuItem *hideOthers = [appMenu addItemWithTitle:@"Hide Others"
                                                action:@selector(hideOtherApplications:)
                                         keyEquivalent:@"h"];
    hideOthers.keyEquivalentModifierMask = NSEventModifierFlagCommand | NSEventModifierFlagOption;
    [appMenu addItemWithTitle:@"Show All" action:@selector(unhideAllApplications:) keyEquivalent:@""];
    [appMenu addItem:[NSMenuItem separatorItem]];
    [appMenu addItemWithTitle:[NSString stringWithFormat:@"Quit %@", appName]
                       action:@selector(terminate:)
                keyEquivalent:@"q"];

    NSMenuItem *gameItem = [[NSMenuItem alloc] init];
    [main addItem:gameItem];
    NSMenu *gameMenu = [[NSMenu alloc] initWithTitle:@"Game"];
    gameItem.submenu = gameMenu;
    NSMenuItem *fullScreen = [gameMenu addItemWithTitle:@"Enter Full Screen"
                                                 action:@selector(toggleFullScreen:)
                                          keyEquivalent:@"f"];
    fullScreen.keyEquivalentModifierMask = NSEventModifierFlagCommand | NSEventModifierFlagControl;
    NSMenuItem *mute = [gameMenu addItemWithTitle:@"Mute / Unmute Sound (M in game)"
                                           action:@selector(toggleMuteFromMenu)
                                    keyEquivalent:@""];
    mute.target = self;
    [gameMenu addItem:[NSMenuItem separatorItem]];
    [gameMenu addItemWithTitle:@"Close Window" action:@selector(performClose:) keyEquivalent:@"w"];

    NSMenuItem *windowItem = [[NSMenuItem alloc] init];
    [main addItem:windowItem];
    NSMenu *windowMenu = [[NSMenu alloc] initWithTitle:@"Window"];
    windowItem.submenu = windowMenu;
    [windowMenu addItemWithTitle:@"Minimize" action:@selector(performMiniaturize:) keyEquivalent:@"m"];
    [windowMenu addItemWithTitle:@"Zoom" action:@selector(performZoom:) keyEquivalent:@""];
    [NSApp setWindowsMenu:windowMenu];

    NSApp.mainMenu = main;
}

- (void)toggleMuteFromMenu {
    aegis_toggle_mute();
}

@end

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        NSApplication *app = [NSApplication sharedApplication];
        AppDelegate *delegate = [[AppDelegate alloc] init];
        app.delegate = delegate;
        [app setActivationPolicy:NSApplicationActivationPolicyRegular];
        [app run];
    }
    return 0;
}
