#pragma once

// The play time of kids mode. The launcher counts it and ends the game. The game shows the countdown.
// romakase-play and love-window.so both use this file, so it needs no C++ library.

#include <cstdio>
#include <cstdlib>
#include <ctime>

namespace rk {

// The end of the play time for a game, in seconds of this clock.
constexpr const char* kStopAt = "ROMAKASE_STOP_AT";

// This clock stands still while the device sleeps.
inline double play_clock() {
    timespec now{};
    clock_gettime(CLOCK_MONOTONIC, &now);
    return static_cast<double>(now.tv_sec) + static_cast<double>(now.tv_nsec) * 1e-9;
}

// The countdown shows for 8 seconds when 5 minutes are left, and in the last minute.
inline bool play_time_notice(char (&text)[8]) {
    static const char* const end = std::getenv(kStopAt);
    static const double stop_at = end ? std::atof(end) : 0.0;
    if (!end) return false;
    const double left = stop_at - play_clock();
    if (left > 300.0 || (left >= 60.0 && left < 292.0)) return false;
    const unsigned seconds = left > 0.0 ? static_cast<unsigned>(left) : 0;
    std::snprintf(text, sizeof(text), "%u:%02u", seconds / 60 % 10, seconds % 60);
    return true;
}

} // namespace rk
