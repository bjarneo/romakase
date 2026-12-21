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
    if (path_.empty()) return false;

    std::error_code ec;
    if (!fs::is_regular_file(path_, ec)) return false;

    if ((SDL_WasInit(SDL_INIT_AUDIO) & SDL_INIT_AUDIO) == 0) {
        if (SDL_InitSubSystem(SDL_INIT_AUDIO) != 0) {
            return false;
        }
    }

    sf_info_ = {};
    sf_ = sf_open(path_.c_str(), SFM_READ, &sf_info_);
    if (!sf_ || sf_info_.channels <= 0 || sf_info_.samplerate <= 0) {
        if (sf_) sf_close(sf_);
        sf_ = nullptr;
        return false;
    }

    initialized_ = true;
    current_gain_ = 0.0f;
    if (enabled) {
        open_device();
    }
    return true;
}

void AudioPlayer::shutdown() {
    close_device();
    std::lock_guard<std::mutex> lock(mutex_);
    if (sf_) {
        sf_close(sf_);
        sf_ = nullptr;
    }
    initialized_ = false;
    suspended_ = false;
    current_gain_ = 0.0f;
}

bool AudioPlayer::open_device() {
    if (dev_ != 0 || !sf_) return dev_ != 0;

    SDL_AudioSpec want{};
    want.freq = sf_info_.samplerate;
    want.format = AUDIO_F32SYS;
    want.channels = static_cast<Uint8>(std::clamp(sf_info_.channels, 1, 2));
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
    if (enabled) {
        open_device();
    }
    // When turning off, keep device open briefly while gain ramps smoothly to 0
    // inside fill_buffer; zero CPU when silent.
}

void AudioPlayer::set_ducked(bool ducked) {
    ducked_.store(ducked, std::memory_order_relaxed);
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
    current_gain_ = 0.0f;
    if (enabled_.load(std::memory_order_relaxed)) {
        open_device();
    }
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

    const bool on = enabled_.load(std::memory_order_relaxed);
    const bool duck = ducked_.load(std::memory_order_relaxed);
    const float target_gain = on ? (duck ? (kBaseVolume * kDuckVolume) : kBaseVolume) : 0.0f;

    if (!sf_ || (!on && current_gain_ <= 0.0005f)) {
        current_gain_ = 0.0f;
        std::memset(out, 0, static_cast<size_t>(total) * sizeof(float));
        return;
    }

    int filled = 0;
    while (filled < frames) {
        sf_count_t got = sf_readf_float(sf_, out + filled * ch, frames - filled);
        if (got <= 0) {
            // Seamless loop back to start of track.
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

    // Smooth linear gain ramp (~350ms fade-in, ~200ms fade-out) to prevent clicks.
    const float step = (target_gain > current_gain_)
        ? (kBaseVolume / (0.35f * static_cast<float>(std::max(1, out_rate_))))
        : (kBaseVolume / (0.20f * static_cast<float>(std::max(1, out_rate_))));

    for (int f = 0; f < frames; ++f) {
        if (current_gain_ < target_gain) {
            current_gain_ = std::min(target_gain, current_gain_ + step);
        } else if (current_gain_ > target_gain) {
            current_gain_ = std::max(target_gain, current_gain_ - step);
        }
        float g = current_gain_;
        for (int c = 0; c < ch; ++c) {
            out[f * ch + c] *= g;
        }
    }
}

} // namespace rk
