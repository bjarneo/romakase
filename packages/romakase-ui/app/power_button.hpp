#pragma once

#include "font.hpp"
#include "gl_renderer.hpp"
#include "input.hpp"
#include "types.hpp"

#include <atomic>
#include <thread>
#include <vector>

namespace rk {

// Reads the power button. While this runs, systemd-logind leaves the button alone, so the launcher can ask first.
// Without the launcher, logind turns the device off after a press. A thread reads the button, so a long press
// turns the device off also when the launcher or a game does not answer.
class PowerButton {
public:
    void start();
    // Return true one time after each press.
    bool take() { return pressed_.exchange(false); }

private:
    void run(std::stop_token stop);

    std::atomic<bool> pressed_{false};
    std::jthread thread_;
};

// The question before the device turns off.
class PowerPrompt {
public:
    enum class Answer { None, Stay, TurnOff };

    // During an update of the system, the device must stay on.
    void open(bool in_game, bool updating);
    void close() { open_ = false; }
    bool is_open() const { return open_; }

    // An answer closes the question.
    Answer update(const std::vector<Action>& actions);
    void render(GlRenderer& renderer, FontManager& fonts, const Scheme& scheme) const;

private:
    bool open_ = false;
    bool in_game_ = false;
    bool updating_ = false;
    bool turn_off_ = false; // the selected button
};

} // namespace rk
