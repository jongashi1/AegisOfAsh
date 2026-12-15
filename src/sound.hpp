// Aegis of Ash — synthesized chiptune sound effects and looping soundtrack.
// The synth is portable C++; playback uses WinMM waveOut on Windows.
#pragma once
#include "core.hpp"
#include <array>
#ifdef _WIN32
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>
#include <mmsystem.h>
#endif

namespace synth {

constexpr double SR = 44100.0;
enum class Wave { square, triangle, sine, saw, noise };

inline double midi(int note) { return 440.0 * std::pow(2.0, double(note - 69) / 12.0); }

inline void add(std::vector<float> &samples, double start, double dur, double f0, double f1, bool hasF1, Wave wave,
                double gain, double attack = 0.004, double decay = 0, double release = 0.02,
                double vibratoHz = 0, double vibratoDepth = 0, double lowpass = 0.6, uint64_t seed = 0x1234) {
    size_t startIndex = start > 0 ? size_t(start * SR) : 0;
    size_t count = size_t(dur * SR);
    if (count == 0 || startIndex >= samples.size()) return;
    double phase = 0.0;
    uint64_t noiseState = seed * 6364136223846793005ULL + 1442695040888963407ULL;
    double filtered = 0.0;
    const double twoPi = 2.0 * PI;
    double endFreq = hasF1 ? f1 : f0;
    for (size_t i = 0; i < count; ++i) {
        size_t idx = startIndex + i;
        if (idx >= samples.size()) break;
        double t = double(i) / SR;
        double u = double(i) / double(std::max<size_t>(1, count - 1));
        double f = f0 + (endFreq - f0) * u;
        if (vibratoDepth != 0) f += std::sin(twoPi * vibratoHz * t) * vibratoDepth;
        phase += twoPi * f / SR;
        double v;
        switch (wave) {
            case Wave::square: v = std::sin(phase) >= 0 ? 1.0 : -1.0; break;
            case Wave::triangle: { double p = std::fmod(phase / twoPi, 1.0); v = 4.0 * std::fabs(p - 0.5) - 1.0; break; }
            case Wave::sine: v = std::sin(phase); break;
            case Wave::saw: { double p = std::fmod(phase / twoPi, 1.0); v = 2.0 * p - 1.0; break; }
            case Wave::noise: {
                noiseState = noiseState * 6364136223846793005ULL + 1442695040888963407ULL;
                double raw = double((noiseState >> 33) & 0x7FFFFFFF) / double(0x7FFFFFFF) * 2.0 - 1.0;
                filtered += (raw - filtered) * lowpass;
                v = filtered;
                break;
            }
            default: v = 0; break;
        }
        double env = 1.0;
        if (attack > 0) env *= std::min(1.0, t / attack);
        if (decay > 0) env *= std::exp(-t * decay);
        if (release > 0) {
            double rem = dur - t;
            if (rem < release) env *= std::max(0.0, rem / release);
        }
        samples[idx] += float(v * env * gain);
    }
}

inline void add(std::vector<float> &s, double start, double dur, double f0, Wave wave, double gain,
                double attack = 0.004, double decay = 0, double release = 0.02, double vibratoHz = 0, double vibratoDepth = 0) {
    add(s, start, dur, f0, f0, false, wave, gain, attack, decay, release, vibratoHz, vibratoDepth);
}
inline void addSweep(std::vector<float> &s, double start, double dur, double f0, double f1, Wave wave, double gain,
                     double attack = 0.004, double decay = 0, double release = 0.02, double vibratoHz = 0, double vibratoDepth = 0) {
    add(s, start, dur, f0, f1, true, wave, gain, attack, decay, release, vibratoHz, vibratoDepth);
}
inline void addNoise(std::vector<float> &s, double start, double dur, double gain, double attack = 0.003,
                     double decay = 18, double release = 0.015, double lowpass = 0.5, uint64_t seed = 7) {
    add(s, start, dur, 0, 0, false, Wave::noise, gain, attack, decay, release, 0, 0, lowpass, seed);
}

inline void master(std::vector<float> &s, double drive = 1.0, double fadeIn = 0.002, double fadeOut = 0.02) {
    for (float &v : s) v = float(std::tanh(double(v) * drive));
    size_t inN = std::min(s.size(), size_t(fadeIn * SR));
    for (size_t i = 0; i < inN; ++i) s[i] *= float(double(i) / double(inN));
    size_t outN = std::min(s.size(), size_t(fadeOut * SR));
    for (size_t i = 0; i < outN; ++i) s[s.size() - 1 - i] *= float(double(i) / double(outN));
}

inline std::vector<float> makeSFX(SoundEffect effect) {
    auto make = [](double dur, const std::function<void(std::vector<float> &)> &body) {
        std::vector<float> s(size_t(dur * SR), 0.0f);
        body(s);
        master(s, 1.1);
        return s;
    };
    switch (effect) {
        case SoundEffect::jump: return make(0.16, [](std::vector<float> &s) {
            addSweep(s, 0, 0.11, 280, 560, Wave::square, 0.17, 0.004, 12, 0.02);
            addSweep(s, 0, 0.10, 520, 720, Wave::triangle, 0.08, 0.004, 14, 0.02);
        });
        case SoundEffect::attack: return make(0.20, [](std::vector<float> &s) {
            addNoise(s, 0, 0.13, 0.32, 0.015, 22, 0.015, 0.55, 11);
            addSweep(s, 0, 0.10, 780, 300, Wave::square, 0.09, 0.004, 20, 0.02);
        });
        case SoundEffect::hit: return make(0.14, [](std::vector<float> &s) {
            addNoise(s, 0, 0.07, 0.38, 0.001, 45, 0.015, 0.82, 12);
            addSweep(s, 0, 0.10, 175, 70, Wave::square, 0.24, 0.004, 24, 0.02);
            addSweep(s, 0, 0.07, 420, 160, Wave::triangle, 0.14, 0.004, 28, 0.02);
        });
        case SoundEffect::hurt: return make(0.34, [](std::vector<float> &s) {
            addSweep(s, 0, 0.25, 270, 85, Wave::saw, 0.22, 0.004, 7, 0.04);
            addSweep(s, 0, 0.12, 520, 180, Wave::square, 0.10, 0.004, 14, 0.02);
            addNoise(s, 0, 0.12, 0.24, 0.003, 20, 0.015, 0.45, 13);
        });
        case SoundEffect::block: return make(0.28, [](std::vector<float> &s) {
            add(s, 0, 0.16, 1046, Wave::triangle, 0.20, 0.001, 22, 0.05);
            add(s, 0, 0.12, 1568, Wave::square, 0.10, 0.001, 30, 0.04);
            add(s, 0, 0.10, 784, Wave::sine, 0.14, 0.001, 26, 0.04);
            addNoise(s, 0, 0.045, 0.28, 0.001, 60, 0.015, 0.9, 14);
        });
        case SoundEffect::guardBreak: return make(0.45, [](std::vector<float> &s) {
            addSweep(s, 0, 0.34, 660, 105, Wave::saw, 0.26, 0.004, 7, 0.05);
            addSweep(s, 0, 0.22, 330, 70, Wave::square, 0.12, 0.004, 10, 0.04);
            addNoise(s, 0, 0.28, 0.28, 0.003, 13, 0.015, 0.5, 15);
        });
        case SoundEffect::dodge: return make(0.20, [](std::vector<float> &s) {
            addNoise(s, 0, 0.17, 0.26, 0.035, 16, 0.015, 0.22, 16);
            addSweep(s, 0, 0.15, 260, 130, Wave::sine, 0.08, 0.004, 12, 0.03);
        });
        case SoundEffect::pickup: return make(0.95, [](std::vector<float> &s) {
            const double notes[5] = {523.25, 659.25, 783.99, 1046.5, 1318.5};
            for (int i = 0; i < 5; ++i) {
                double t = double(i) * 0.085, g = i == 4 ? 0.20 : 0.15, f = notes[i];
                add(s, t, 0.45, f, Wave::triangle, g, 0.004, 7, 0.1);
                add(s, t, 0.25, f * 2, Wave::square, 0.035, 0.003, 12, 0.06);
            }
            add(s, 0.42, 0.9, 1046.5, Wave::sine, 0.10, 0.05, 3, 0.4);
            add(s, 0.42, 0.9, 1568.0, Wave::sine, 0.06, 0.05, 3, 0.4);
            add(s, 0.42, 0.9, 784.0, Wave::triangle, 0.07, 0.03, 3, 0.4);
        });
        case SoundEffect::shatter: return make(0.55, [](std::vector<float> &s) {
            addNoise(s, 0, 0.34, 0.36, 0.002, 11, 0.015, 0.68, 17);
            addSweep(s, 0, 0.22, 130, 45, Wave::square, 0.24, 0.004, 13, 0.04);
            addNoise(s, 0.06, 0.04, 0.24, 0.003, 40, 0.015, 0.95, 18);
            addNoise(s, 0.14, 0.04, 0.20, 0.003, 40, 0.015, 0.9, 19);
            addNoise(s, 0.23, 0.05, 0.17, 0.003, 36, 0.015, 0.85, 20);
        });
        case SoundEffect::reflect: return make(0.30, [](std::vector<float> &s) {
            add(s, 0, 0.18, 1318.5, Wave::triangle, 0.20, 0.001, 22, 0.06);
            add(s, 0, 0.12, 1760, Wave::square, 0.10, 0.001, 30, 0.04);
            addSweep(s, 0, 0.10, 700, 1700, Wave::sine, 0.10, 0.004, 10, 0.02);
        });
        case SoundEffect::bossRoar: return make(1.25, [](std::vector<float> &s) {
            addSweep(s, 0, 1.05, 135, 55, Wave::saw, 0.25, 0.05, 2.6, 0.25, 12, 8);
            addSweep(s, 0, 0.95, 96, 48, Wave::square, 0.13, 0.04, 3, 0.2, 7, 4);
            addNoise(s, 0, 0.8, 0.20, 0.06, 4, 0.015, 0.14, 21);
        });
        case SoundEffect::bossSlam: return make(0.55, [](std::vector<float> &s) {
            addSweep(s, 0, 0.42, 115, 36, Wave::sine, 0.46, 0.002, 9, 0.08);
            addSweep(s, 0, 0.3, 72, 40, Wave::square, 0.18, 0.002, 13, 0.05);
            addNoise(s, 0, 0.3, 0.34, 0.001, 15, 0.015, 0.24, 22);
        });
        case SoundEffect::bossCast: return make(0.28, [](std::vector<float> &s) {
            addSweep(s, 0, 0.22, 150, 270, Wave::saw, 0.15, 0.02, 7, 0.04);
            addNoise(s, 0, 0.14, 0.16, 0.02, 16, 0.015, 0.3, 23);
        });
        case SoundEffect::bossHit: return make(0.24, [](std::vector<float> &s) {
            addNoise(s, 0, 0.09, 0.38, 0.001, 32, 0.015, 0.74, 24);
            addSweep(s, 0, 0.14, 150, 60, Wave::square, 0.26, 0.004, 20, 0.03);
            addSweep(s, 0, 0.10, 430, 200, Wave::triangle, 0.12, 0.004, 24, 0.03);
        });
        case SoundEffect::bossDeath: return make(1.9, [](std::vector<float> &s) {
            const double notes[7] = {329.6, 261.6, 196.0, 146.8, 110.0, 82.4, 55.0};
            for (int i = 0; i < 7; ++i) {
                double t = double(i) * 0.15, f = notes[i];
                add(s, t, 0.5, f, Wave::saw, 0.17, 0.005, 5, 0.12);
                add(s, t, 0.4, f * 0.5, Wave::square, 0.08, 0.005, 7, 0.1);
            }
            addNoise(s, 0.95, 0.8, 0.26, 0.01, 5, 0.015, 0.18, 25);
            addSweep(s, 1.12, 0.55, 80, 30, Wave::sine, 0.36, 0.004, 6, 0.12);
        });
        case SoundEffect::death: return make(0.85, [](std::vector<float> &s) {
            addSweep(s, 0, 0.68, 310, 64, Wave::square, 0.20, 0.004, 4.6, 0.08);
            addSweep(s, 0, 0.62, 155, 40, Wave::saw, 0.15, 0.004, 5, 0.08);
            addNoise(s, 0, 0.35, 0.18, 0.003, 10, 0.015, 0.28, 26);
        });
        case SoundEffect::rest: return make(1.0, [](std::vector<float> &s) {
            const double notes[5] = {392.0, 523.25, 659.25, 783.99, 1046.5};
            for (int i = 0; i < 5; ++i) {
                double t = double(i) * 0.10, f = notes[i];
                add(s, t, 0.6, f, Wave::sine, 0.12, 0.02, 5, 0.2);
                add(s, t, 0.5, f, Wave::triangle, 0.07, 0.02, 6, 0.15);
            }
            add(s, 0.28, 0.8, 523.25, Wave::sine, 0.07, 0.1, 2.5, 0.35);
        });
        case SoundEffect::ward: return make(0.26, [](std::vector<float> &s) {
            add(s, 0, 0.22, 150, Wave::square, 0.18, 0.004, 10, 0.04, 26, 22);
            addNoise(s, 0, 0.12, 0.14, 0.003, 20, 0.015, 0.4, 27);
        });
        case SoundEffect::deny: return make(0.24, [](std::vector<float> &s) {
            add(s, 0, 0.09, 196, Wave::square, 0.16, 0.004, 9, 0.02);
            add(s, 0.11, 0.10, 147, Wave::square, 0.16, 0.004, 9, 0.02);
        });
        case SoundEffect::denySoft: return make(0.16, [](std::vector<float> &s) {
            addSweep(s, 0, 0.11, 240, 185, Wave::square, 0.12, 0.004, 14, 0.03);
        });
        case SoundEffect::select: return make(0.24, [](std::vector<float> &s) {
            add(s, 0, 0.07, 660, Wave::square, 0.14, 0.004, 10, 0.02);
            add(s, 0.075, 0.12, 990, Wave::square, 0.14, 0.004, 10, 0.04);
            add(s, 0.075, 0.12, 1320, Wave::triangle, 0.09, 0.004, 12, 0.04);
        });
        case SoundEffect::step: return make(0.09, [](std::vector<float> &s) {
            addNoise(s, 0, 0.055, 0.10, 0.002, 40, 0.015, 0.22, 28);
        });
        case SoundEffect::mote: return make(0.5, [](std::vector<float> &s) {
            const double notes[4] = {1046.5, 1318.5, 1568.0, 2093.0};
            for (int i = 0; i < 4; ++i) {
                double t = double(i) * 0.055, f = notes[i];
                add(s, t, 0.25, f, Wave::triangle, 0.13, 0.002, 12, 0.08);
                add(s, t, 0.18, f * 2, Wave::sine, 0.04, 0.002, 16, 0.05);
            }
        });
        default: return {};
    }
}

// "Ember Lullaby": four bars of pad, bass and plucked arpeggio in D minor.
inline std::vector<float> makeMusic() {
    const double bpm = 76.0, beat = 60.0 / bpm, bar = beat * 4.0;
    const int bars = 4;
    const double total = bar * double(bars);
    std::vector<float> s(size_t(total * SR), 0.0f);
    struct Chord { int bass; int pad[3]; };
    const Chord chords[4] = {{38, {50, 53, 57}}, {34, {46, 50, 53}}, {41, {53, 57, 60}}, {36, {48, 52, 55}}};
    const int pattern[8] = {0, 1, 2, 3, 2, 1, 2, 1};
    for (int i = 0; i < bars; ++i) {
        double barStart = double(i) * bar;
        for (int j = 0; j < 3; ++j) {
            double f = midi(chords[i].pad[j]);
            add(s, barStart, bar - 0.1, f, Wave::triangle, 0.050, 0.55, 0.05, 0.65, 0.27, 0.8);
            add(s, barStart, bar - 0.1, f * 1.004, Wave::sine, 0.040, 0.8, 0.02, 0.6);
        }
        for (int half = 0; half < 2; ++half) {
            double t = barStart + double(half) * beat * 2.0, f = midi(chords[i].bass);
            add(s, t, beat * 2.0 - 0.05, f, Wave::sine, 0.15, 0.04, 0.9, 0.25);
            add(s, t, beat * 1.8, f, Wave::triangle, 0.055, 0.03, 1.6, 0.22);
        }
        int tones[3] = {chords[i].pad[0] + 12, chords[i].pad[1] + 12, chords[i].pad[2] + 12};
        for (int step = 0; step < 8; ++step) {
            int idx = pattern[step];
            int note = idx == 3 ? tones[0] + 12 : tones[idx];
            double f = midi(note), t = barStart + double(step) * beat * 0.5;
            double accent = step % 4 == 0 ? 1.0 : 0.72;
            bool isLast = i == bars - 1 && step == 7;
            add(s, t, isLast ? beat * 0.55 : beat * 1.25, f, Wave::triangle, 0.105 * accent, 0.006, isLast ? 7.0 : 4.6, 0.16);
            add(s, t, beat * 0.6, f * 2, Wave::sine, 0.028 * accent, 0.004, 8.5, 0.1);
        }
        add(s, barStart, 1.7, midi(chords[i].pad[2] + 24), Wave::sine, 0.034, 0.01, 2.2, 0.4);
        add(s, barStart + beat * 2.5, 1.3, midi(chords[i].pad[0] + 24), Wave::sine, 0.024, 0.01, 2.6, 0.35);
    }
    master(s, 1.05, 0.04, 0.12);
    return s;
}

} // namespace synth

#if defined(__APPLE__) && defined(AEGIS_AUDIO_COREAUDIO)
// Native macOS audio: a CoreAudio AudioUnit pulls mixed music + SFX from a render callback.
#include <atomic>
// AudioToolbox/AudioUnit transitively include MacTypes.h, whose legacy global names
// (Point/Size/Rect/outline) collide with the portable game core. Rename them only
// while those headers are being processed.
#define Point AegisMacPoint
#define Size AegisMacSize
#define Rect AegisMacRect
#define outline AegisMacOutline
#include <AudioToolbox/AudioToolbox.h>
#include <AudioUnit/AudioUnit.h>
#undef Point
#undef Size
#undef Rect
#undef outline
class SoundEngine {
public:
    static constexpr int VOICES = 16;
    SoundEngine() { init(); }
    ~SoundEngine() { shutdown(); }
    void play(SoundEffect effect) {
        int id = int(effect);
        if (id < 0 || id >= int(sfx.size()) || sfx[id].empty() || muted.load()) return;
        int slot = -1;
        for (int i = 0; i < VOICES; ++i) if (voiceEffect[i].load() < 0) { slot = i; break; }
        if (slot < 0) slot = nextSteal.fetch_add(1) % VOICES;
        voicePos[slot].store(0);
        voiceEffect[slot].store(id);
    }
    void toggleMute() { muted.store(!muted.load()); }
    bool isMuted() const { return muted.load(); }

private:
    AudioUnit au = nullptr;
    std::array<std::vector<float>, int(SoundEffect::COUNT)> sfx;
    std::vector<float> music;
    size_t musicPos = 0;
    std::array<std::atomic<int>, VOICES> voiceEffect;
    std::array<std::atomic<size_t>, VOICES> voicePos;
    std::atomic<int> nextSteal{0};
    std::atomic<bool> muted{false};

    static OSStatus renderProc(void *ref, AudioUnitRenderActionFlags *, const AudioTimeStamp *, UInt32, UInt32 frames,
                               AudioBufferList *data) {
        float *out = static_cast<float *>(data->mBuffers[0].mData);
        static_cast<SoundEngine *>(ref)->fill(out, frames);
        return noErr;
    }
    void init() {
        for (int i = 0; i < int(SoundEffect::COUNT); ++i) {
            sfx[i] = synth::makeSFX(SoundEffect(i));
            voiceEffect[i].store(-1);
            voicePos[i].store(0);
        }
        music = synth::makeMusic();
        AudioComponentDescription desc = {};
        desc.componentType = kAudioUnitType_Output;
        desc.componentSubType = kAudioUnitSubType_DefaultOutput;
        desc.componentManufacturer = kAudioUnitManufacturer_Apple;
        AudioComponent comp = AudioComponentFindNext(nullptr, &desc);
        if (!comp) return;
        if (AudioComponentInstanceNew(comp, &au) != noErr) { au = nullptr; return; }
        AudioStreamBasicDescription fmt = {};
        fmt.mSampleRate = synth::SR;
        fmt.mFormatID = kAudioFormatLinearPCM;
        fmt.mFormatFlags = AudioFormatFlags(kAudioFormatFlagsNativeFloatPacked) | AudioFormatFlags(kAudioFormatFlagIsNonInterleaved);
        fmt.mBytesPerPacket = 4;
        fmt.mFramesPerPacket = 1;
        fmt.mBytesPerFrame = 4;
        fmt.mChannelsPerFrame = 1;
        fmt.mBitsPerChannel = 32;
        if (AudioUnitSetProperty(au, kAudioUnitProperty_StreamFormat, kAudioUnitScope_Input, 0, &fmt, sizeof(fmt)) != noErr) { shutdown(); return; }
        AURenderCallbackStruct cb;
        cb.inputProc = renderProc;
        cb.inputProcRefCon = this;
        if (AudioUnitSetProperty(au, kAudioUnitProperty_SetRenderCallback, kAudioUnitScope_Input, 0, &cb, sizeof(cb)) != noErr) { shutdown(); return; }
        if (AudioUnitInitialize(au) != noErr) { shutdown(); return; }
        if (AudioOutputUnitStart(au) != noErr) { shutdown(); return; }
    }
    void shutdown() {
        if (!au) return;
        AudioOutputUnitStop(au);
        AudioUnitUninitialize(au);
        AudioComponentInstanceDispose(au);
        au = nullptr;
    }
    void fill(float *out, size_t frames) {
        static const double musicVol = 0.52, sfxVol = 0.62;
        bool m = muted.load();
        for (size_t i = 0; i < frames; ++i) {
            double mix = 0.0;
            if (!music.empty()) {
                mix += double(music[musicPos]) * musicVol;
                if (++musicPos >= music.size()) musicPos = 0;
            }
            for (int v = 0; v < VOICES; ++v) {
                int eff = voiceEffect[v].load();
                if (eff < 0) continue;
                size_t pos = voicePos[v].load();
                const std::vector<float> &buf = sfx[eff];
                if (pos < buf.size()) {
                    mix += double(buf[pos]) * sfxVol;
                    voicePos[v].store(pos + 1);
                }
                if (pos + 1 >= buf.size()) voiceEffect[v].store(-1);
            }
            if (m) mix = 0.0;
            double x = std::max(-1.0, std::min(1.0, mix));
            out[i] = float(x);
        }
    }
};
#elif defined(_WIN32)
// Native Windows audio: a small waveOut mixer thread streams the synthesized music + SFX.
class SoundEngine {
public:
    static constexpr int SR = 44100;
    static constexpr int BUFFERS = 4;
    static constexpr int FRAMES = 1024;
    static constexpr int VOICES = 16;

    SoundEngine() { init(); }
    ~SoundEngine() { shutdown(); }

    void play(SoundEffect effect) {
        int id = int(effect);
        if (id < 0 || id >= int(sfx.size()) || sfx[id].empty() || muted) return;
        EnterCriticalSection(&cs);
        int slot = -1;
        for (int i = 0; i < VOICES; ++i) if (voices[i].effect < 0) { slot = i; break; }
        if (slot < 0) slot = nextSteal++ % VOICES;
        voices[slot].effect = id;
        voices[slot].pos = 0;
        LeaveCriticalSection(&cs);
    }
    void toggleMute() { muted = !muted; }
    bool isMuted() const { return muted; }

private:
    struct Voice { int effect = -1; size_t pos = 0; };
    HWAVEOUT hwo = nullptr;
    WAVEHDR hdr[BUFFERS] = {};
    std::vector<int16_t> pcm[BUFFERS];
    HANDLE thread = nullptr;
    CRITICAL_SECTION cs;
    std::array<std::vector<float>, int(SoundEffect::COUNT)> sfx;
    std::vector<float> music;
    size_t musicPos = 0;
    Voice voices[VOICES];
    int nextSteal = 0;
    volatile bool muted = false;
    volatile bool running = false;
    bool ready = false;

    static DWORD WINAPI threadProc(LPVOID param) {
        static_cast<SoundEngine *>(param)->audioLoop();
        return 0;
    }

    void init() {
        InitializeCriticalSection(&cs);
        for (int i = 0; i < int(SoundEffect::COUNT); ++i) sfx[i] = synth::makeSFX(SoundEffect(i));
        music = synth::makeMusic();
        WAVEFORMATEX fmt = {};
        fmt.wFormatTag = WAVE_FORMAT_PCM;
        fmt.nChannels = 1;
        fmt.nSamplesPerSec = SR;
        fmt.wBitsPerSample = 16;
        fmt.nBlockAlign = 2;
        fmt.nAvgBytesPerSec = SR * 2;
        fmt.cbSize = 0;
        if (waveOutOpen(&hwo, WAVE_MAPPER, &fmt, 0, 0, CALLBACK_NULL) != MMSYSERR_NOERROR) { hwo = nullptr; return; }
        for (int i = 0; i < BUFFERS; ++i) {
            pcm[i].assign(FRAMES, 0);
            hdr[i].lpData = reinterpret_cast<LPSTR>(pcm[i].data());
            hdr[i].dwBufferLength = FRAMES * 2;
            hdr[i].dwFlags = 0;
            waveOutPrepareHeader(hwo, &hdr[i], sizeof(WAVEHDR));
        }
        running = true;
        thread = CreateThread(nullptr, 0, threadProc, this, 0, nullptr);
        ready = true;
    }

    void shutdown() {
        if (!hwo) return;
        running = false;
        if (thread) { WaitForSingleObject(thread, 500); CloseHandle(thread); thread = nullptr; }
        waveOutReset(hwo);
        for (int i = 0; i < BUFFERS; ++i) waveOutUnprepareHeader(hwo, &hdr[i], sizeof(WAVEHDR));
        waveOutClose(hwo);
        hwo = nullptr;
        ready = false;
    }

    void fill(int b) {
        static const double musicVol = 0.52, sfxVol = 0.62;
        bool m = muted;
        int16_t *out = pcm[b].data();
        EnterCriticalSection(&cs);
        for (int i = 0; i < FRAMES; ++i) {
            double mix = 0.0;
            if (!music.empty()) {
                mix += double(music[musicPos]) * musicVol;
                if (++musicPos >= music.size()) musicPos = 0;
            }
            for (int v = 0; v < VOICES; ++v) {
                if (voices[v].effect < 0) continue;
                const std::vector<float> &buf = sfx[voices[v].effect];
                if (voices[v].pos < buf.size()) {
                    mix += double(buf[voices[v].pos]) * sfxVol;
                    ++voices[v].pos;
                }
                if (voices[v].pos >= buf.size()) voices[v].effect = -1;
            }
            if (m) mix = 0.0;
            double x = std::max(-1.0, std::min(1.0, mix));
            out[i] = int16_t(x * 32767.0);
        }
        LeaveCriticalSection(&cs);
    }

    void audioLoop() {
        int idx = 0, queued = 0;
        while (running) {
            if (queued >= BUFFERS) {
                while (running && !(hdr[idx].dwFlags & WHDR_DONE)) Sleep(1);
                if (!running) break;
            }
            fill(idx);
            hdr[idx].dwBufferLength = FRAMES * 2;
            waveOutWrite(hwo, &hdr[idx], sizeof(WAVEHDR));
            queued++;
            idx = (idx + 1) % BUFFERS;
        }
    }
};
#else
// Headless/harness builds have no audio backend.
class SoundEngine {
public:
    void play(SoundEffect) {}
    void toggleMute() { muted = !muted; }
    bool muted = false;
};
#endif
