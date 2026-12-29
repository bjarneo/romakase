#pragma once

#include "font.hpp"
#include "gl_renderer.hpp"
#include "input.hpp"
#include "types.hpp"

#include <atomic>
#include <thread>
#include <vector>

namespace rk {

// What the player does with the power button. A press of 3 seconds turns the device off. On a computer, a shorter
// press counts at once. On a handheld it counts when the player lets go, because the device can sleep after it.
class PowerKey {
public:
    enum class Result { None, Press, TurnOff };

    explicit PowerKey(bool on_release) : on_release_(on_release) {}

    // The kernel reports a change of the button. `now` is play_clock().
    Result change(bool down, double now);
    // Call this at least each time wait() ends.
    Result check(double now);
    // The device was asleep. The press that wakes it does nothing else.
    void woke(double now);
    // The seconds until check() can have a result, or a negative number.
    double wait(double now) const;

private:
    bool on_release_;
    double held_since_ = -1.0;
    double woke_at_ = -1.0e9;
};

// Reads the power button. While this runs, systemd-logind leaves the button alone, so the launcher decides.
// Without the launcher, logind turns the device off after a press. A thread reads the button, so a long press
// turns the device off also when the launcher or a game does not answer.
class PowerButton {
public:
    ~PowerButton();

    // With `on_release`, a press counts when it ends. See PowerKey.
    void start(bool on_release);
    // Return true one time after each press.
    bool take() { return pressed_.exchange(false); }
    // Wake the thread right after a sleep ends, so it records the wake time at once.
    void woke();

private:
    void run(std::stop_token stop, bool on_release);

    std::atomic<bool> pressed_{false};
    int wake_fd_ = -1;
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
