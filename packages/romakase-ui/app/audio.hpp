#pragma once

#include <SDL2/SDL.h>
#include <atomic>
#include <mutex>
#include <sndfile.h>
#include <string>

namespace rk {

class AudioPlayer {
public:
    AudioPlayer() = default;
    ~AudioPlayer();

    AudioPlayer(const AudioPlayer&) = delete;
    AudioPlayer& operator=(const AudioPlayer&) = delete;

    // Initializes SDL audio and opens the music file for streaming.
    // Fails silently if no audio hardware or file exists.
    bool init(const std::string& bgm_path, bool enabled);
    void shutdown();

    void set_enabled(bool enabled);
    bool is_enabled() const { return enabled_.load(std::memory_order_relaxed); }

    // Smoothly duck volume during screensaver dim.
    void set_ducked(bool ducked);

    // Close and reopen the SDL audio device around RetroArch game launches.
    void suspend();
    void resume();

private:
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
    std::atomic<bool> enabled_{true};
    std::atomic<bool> ducked_{false};
    bool suspended_ = false;
    bool initialized_ = false;
    float current_gain_ = 0.0f;
};

} // namespace rk
