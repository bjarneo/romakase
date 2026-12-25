#include "audio.hpp"

#include <algorithm>
#include <cmath>
#include <cstring>
#include <filesystem>

namespace fs = std::filesystem;

namespace rk {

namespace {
constexpr float kBaseVolume = 0.55f;
constexpr float kDuckVolume = 0.25f;
} // namespace

AudioPlayer::~AudioPlayer() {
    shutdown();
}

bool AudioPlayer::init(const std::string& bgm_path, bool enabled) {
    shutdown();
    enabled_.store(enabled, std::memory_order_relaxed);
    path_ = bgm_path;

    if ((SDL_WasInit(SDL_INIT_AUDIO) & SDL_INIT_AUDIO) == 0) {
        if (SDL_InitSubSystem(SDL_INIT_AUDIO) != 0) {
            return false;
        }
    }

    std::error_code ec;
    if (!path_.empty() && fs::is_regular_file(path_, ec)) {
        sf_info_ = {};
        sf_ = sf_open(path_.c_str(), SFM_READ, &sf_info_);
        if (sf_ && (sf_info_.channels <= 0 || sf_info_.samplerate <= 0)) {
            sf_close(sf_);
            sf_ = nullptr;
        }
    }

    current_gain_ = 0.0f;
    // Open device for UI SFX even if BGM starts muted.
    const bool ok = open_device();
    initialized_ = true; // last, because init() can run beside the main thread
    return ok;
}

void AudioPlayer::shutdown() {
    close_device();
    std::lock_guard<std::mutex> lock(mutex_);
    if (sf_) {
        sf_close(sf_);
        sf_ = nullptr;
    }
    for (auto& v : voices_) v.active = false;
    initialized_ = false;
    suspended_ = false;
    faded_ = false;
    current_gain_ = 0.0f;
}

bool AudioPlayer::open_device() {
    if (dev_ != 0) return true;

    SDL_AudioSpec want{};
    want.freq = sf_ ? sf_info_.samplerate : 48000;
    want.format = AUDIO_F32SYS;
    want.channels = static_cast<Uint8>(sf_ ? std::clamp(sf_info_.channels, 1, 2) : 2);
    want.samples = 1024;
    want.callback = &AudioPlayer::sdl_callback;
    want.userdata = this;

    SDL_AudioSpec have{};
    dev_ = SDL_OpenAudioDevice(nullptr, 0, &want, &have, 0);
    if (dev_ == 0) return false;

    out_channels_ = have.channels;
    out_rate_ = have.freq;
    SDL_PauseAudioDevice(dev_, 0);
    return true;
}

void AudioPlayer::close_device() {
    if (dev_ != 0) {
        SDL_CloseAudioDevice(dev_);
        dev_ = 0;
    }
}

void AudioPlayer::set_enabled(bool enabled) {
    bool prev = enabled_.exchange(enabled, std::memory_order_relaxed);
    if (prev == enabled || !initialized_ || suspended_) return;
    if (enabled) open_device();
}

void AudioPlayer::play_sfx(SfxKind kind) {
    if (!initialized_ || suspended_ || dev_ == 0) return;
    Voice v;
    v.active = true;
    v.pos = 0;
    const float sr = static_cast<float>(std::max(8000, out_rate_));
    switch (kind) {
        case SfxKind::Move:
            v.f0 = 420.0f; v.f1 = 520.0f; v.total = static_cast<int>(sr * 0.032f); v.amp = 0.09f;
            break;
        case SfxKind::Accept:
            v.f0 = 523.25f; v.f1 = 783.99f; v.total = static_cast<int>(sr * 0.085f); v.amp = 0.13f;
            break;
        case SfxKind::Back:
            v.f0 = 440.0f; v.f1 = 311.13f; v.total = static_cast<int>(sr * 0.068f); v.amp = 0.11f;
            break;
        case SfxKind::Favorite:
            v.f0 = 659.25f; v.f1 = 1046.50f; v.total = static_cast<int>(sr * 0.110f); v.amp = 0.13f;
            break;
    }

    std::lock_guard<std::mutex> lock(mutex_);
    for (auto& slot : voices_) {
        if (!slot.active) {
            slot = v;
            return;
        }
    }
    voices_[0] = v;
}

void AudioPlayer::set_ducked(bool ducked) {
    ducked_.store(ducked, std::memory_order_relaxed);
}

void AudioPlayer::fade_out() {
    faded_.store(true, std::memory_order_relaxed);
}

void AudioPlayer::suspend() {
    if (!initialized_ || suspended_) return;
    suspended_ = true;
    close_device();
    current_gain_ = 0.0f;
}

void AudioPlayer::resume() {
    if (!initialized_ || !suspended_) return;
    suspended_ = false;
    faded_.store(false, std::memory_order_relaxed);
    current_gain_ = 0.0f;
    open_device();
}

void AudioPlayer::sdl_callback(void* userdata, Uint8* stream, int len) {
    auto* self = static_cast<AudioPlayer*>(userdata);
    float* out = reinterpret_cast<float*>(stream);
    int total_samples = len / static_cast<int>(sizeof(float));
    int frames = total_samples / std::max(1, self->out_channels_);
    self->fill_buffer(out, frames);
}

void AudioPlayer::fill_buffer(float* out, int frames) {
    std::lock_guard<std::mutex> lock(mutex_);
    const int ch = std::max(1, out_channels_);
    const int total = frames * ch;

    const bool on = enabled_.load(std::memory_order_relaxed) && !faded_.load(std::memory_order_relaxed);
    const bool duck = ducked_.load(std::memory_order_relaxed);
    const float target_gain = on ? (duck ? (kBaseVolume * kDuckVolume) : kBaseVolume) : 0.0f;

    if (!sf_ || (!on && current_gain_ <= 0.0005f)) {
        current_gain_ = 0.0f;
        std::memset(out, 0, static_cast<size_t>(total) * sizeof(float));
    } else {
        int filled = 0;
        while (filled < frames) {
            sf_count_t got = sf_readf_float(sf_, out + filled * ch, frames - filled);
            if (got <= 0) {
                if (sf_seek(sf_, 0, SEEK_SET) < 0) {
                    std::memset(out + filled * ch, 0, static_cast<size_t>((frames - filled) * ch) * sizeof(float));
                    break;
                }
                got = sf_readf_float(sf_, out + filled * ch, frames - filled);
                if (got <= 0) {
                    std::memset(out + filled * ch, 0, static_cast<size_t>((frames - filled) * ch) * sizeof(float));
                    break;
                }
            }
            filled += static_cast<int>(got);
        }

        if (current_gain_ == target_gain) {
            const float g = current_gain_;
            for (int i = 0; i < total; ++i) out[i] *= g;
        } else {
            const float step = (target_gain > current_gain_)
                ? (kBaseVolume / (0.35f * static_cast<float>(std::max(1, out_rate_))))
                : (kBaseVolume / (0.20f * static_cast<float>(std::max(1, out_rate_))));

            for (int f = 0; f < frames; ++f) {
                if (current_gain_ < target_gain) current_gain_ = std::min(target_gain, current_gain_ + step);
                else if (current_gain_ > target_gain) current_gain_ = std::max(target_gain, current_gain_ - step);
                float g = current_gain_;
                for (int c = 0; c < ch; ++c) out[f * ch + c] *= g;
            }
        }
    }

    // Mix synthesized triangle-wave UI sound effects.
    const float inv_sr = 1.0f / static_cast<float>(std::max(8000, out_rate_));
    for (auto& v : voices_) {
        if (!v.active) continue;
        for (int f = 0; f < frames; ++f) {
            if (v.pos >= v.total) {
                v.active = false;
                break;
            }
            float p = static_cast<float>(v.pos) / static_cast<float>(v.total);
            float freq = v.f0 + (v.f1 - v.f0) * (p > 0.45f ? 1.0f : 0.0f);
            v.phase += freq * inv_sr;
            if (v.phase >= 1.0f) v.phase -= 1.0f;
            float tri = 1.0f - 4.0f * std::abs(v.phase - 0.5f);
            float env = (1.0f - p) * (1.0f - p);
            float sample = tri * env * v.amp;
            for (int c = 0; c < ch; ++c) {
                out[f * ch + c] = std::clamp(out[f * ch + c] + sample, -0.98f, 0.98f);
            }
            ++v.pos;
        }
    }
}

} // namespace rk
