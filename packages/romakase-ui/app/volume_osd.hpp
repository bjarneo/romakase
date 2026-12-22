#pragma once

#include "font.hpp"
#include "gl_renderer.hpp"
#include "types.hpp"

#include <ctime>

namespace rk {

// Shows the volume after a press of a hardware volume button. romakase-h700-keys changes the
// volume in another process. It replaces a small file with the new level after each press.
class VolumeOsd {
public:
    VolumeOsd() { sync(); }

    // Ignore the presses before this call.
    void sync();
    // Return true when a press changed the file since the last call.
    bool poll(double now_sec);

    int percent() const { return percent_; }
    bool visible(double now_sec) const { return now_sec < until_; }
    // Draw the level in the horizontal center. y is the top of the box.
    void render(GlRenderer& renderer, FontManager& fonts, const Scheme& scheme, double now_sec,
                float y = 24.0f) const;

private:
    std::timespec stamp_{};
    int percent_ = 0;
    double until_ = 0.0;
};

} // namespace rk
