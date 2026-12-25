#pragma once

#include <SDL2/SDL.h>
#include <array>
#include <atomic>
#include <mutex>
#include <sndfile.h>
#include <string>

namespace rk {

enum class SfxKind {
    Move,
    Accept,
    Back,
    Favorite,
};

class AudioPlayer {
public:
    AudioPlayer() = default;
    ~AudioPlayer();

    AudioPlayer(const AudioPlayer&) = delete;
    AudioPlayer& operator=(const AudioPlayer&) = delete;

    bool init(const std::string& bgm_path, bool enabled);
    void shutdown();

    void set_enabled(bool enabled);
    bool is_enabled() const { return enabled_.load(std::memory_order_relaxed); }

    void play_sfx(SfxKind kind);
    void set_ducked(bool ducked);

    void fade_out(); // the music, until resume()
    void suspend();
    void resume();

private:
    struct Voice {
        bool active = false;
        float phase = 0.0f;
        float f0 = 440.0f;
        float f1 = 440.0f;
        int pos = 0;
        int total = 1;
        float amp = 0.12f;
    };

    static void sdl_callback(void* userdata, Uint8* stream, int len);
    void fill_buffer(float* out, int frames);
    bool open_device();
    void close_device();

    std::string path_;
    SNDFILE* sf_ = nullptr;
    SF_INFO sf_info_{};
    SDL_AudioDeviceID dev_ = 0;
    int out_channels_ = 2;
    int out_rate_ = 48000;

    std::mutex mutex_;
    std::array<Voice, 4> voices_{};
    std::atomic<bool> enabled_{true};
    std::atomic<bool> ducked_{false};
    std::atomic<bool> faded_{false};
    bool suspended_ = false;
    std::atomic<bool> initialized_{false};
    float current_gain_ = 0.0f;
};

} // namespace rk
