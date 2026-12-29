#include "power_button.hpp"
#include "launcher.hpp"
#include "play_time.hpp"

#include <algorithm>
#include <cerrno>
#include <csignal>
#include <cstdint>
#include <fcntl.h>
#include <filesystem>
#include <linux/input.h>
#include <map>
#include <poll.h>
#include <string>
#include <sys/eventfd.h>
#include <sys/inotify.h>
#include <sys/ioctl.h>
#include <sys/prctl.h>
#include <sys/wait.h>
#include <unistd.h>

namespace rk {

namespace {

constexpr double kHoldSeconds = 3.0;
constexpr double kWakeSeconds = 1.0; // the press that wakes the device can arrive later than the wake

bool has_power_key(int fd) {
    std::uint8_t keys[KEY_MAX / 8 + 1] = {};
    return ioctl(fd, EVIOCGBIT(EV_KEY, sizeof(keys)), keys) >= 0 && (keys[KEY_POWER / 8] >> (KEY_POWER % 8) & 1);
}

// The kernel can lose the end of a press while the device sleeps, so ask for the button before the device turns off.
// This call also deletes the events that wait, so do not use it for a short press.
bool power_key_down(int fd) {
    std::uint8_t keys[KEY_MAX / 8 + 1] = {};
    return ioctl(fd, EVIOCGKEY(sizeof(keys)), keys) >= 0 && (keys[KEY_POWER / 8] >> (KEY_POWER % 8) & 1);
}

// Open the devices with a power button that are not open yet.
void find_buttons(std::map<std::string, int>& buttons) {
    std::error_code ec;
    for (const auto& entry : std::filesystem::directory_iterator("/dev/input", ec)) {
        const std::string path = entry.path().string();
        if (!entry.path().filename().string().starts_with("event") || buttons.contains(path)) continue;
        const int fd = open(path.c_str(), O_RDONLY | O_NONBLOCK | O_CLOEXEC);
        if (fd < 0) continue;
        if (has_power_key(fd)) buttons[path] = fd;
        else close(fd);
    }
}

// logind ignores the power button while this process runs. It ends together with the launcher.
pid_t start_lock() {
    const pid_t pid = fork();
    if (pid != 0) return pid;
    prctl(PR_SET_PDEATHSIG, SIGTERM);
    const int null = open("/dev/null", O_WRONLY);
    if (null >= 0) dup2(null, STDERR_FILENO); // it fails until D-Bus runs
    execlp("systemd-inhibit", "systemd-inhibit", "--what=handle-power-key", "--mode=block", "--who=RomakaseOS",
           "--why=The launcher asks before it turns the device off", "sleep", "infinity", nullptr);
    _exit(127);
}

} // namespace

PowerKey::Result PowerKey::change(bool down, double now) {
    if (down) {
        if (now - woke_at_ < kWakeSeconds) return Result::None;
        held_since_ = now;
        return on_release_ ? Result::None : Result::Press;
    }
    const bool held = held_since_ >= 0.0;
    const Result late = check(now);
    held_since_ = -1.0;
    if (late != Result::None) return late;
    return held && on_release_ ? Result::Press : Result::None;
}

PowerKey::Result PowerKey::check(double now) {
    if (held_since_ < 0.0 || now - held_since_ < kHoldSeconds) return Result::None;
    held_since_ = -1.0;
    return Result::TurnOff;
}

void PowerKey::woke(double now) {
    woke_at_ = now;
    held_since_ = -1.0;
}

double PowerKey::wait(double now) const {
    return held_since_ < 0.0 ? -1.0 : std::max(held_since_ + kHoldSeconds - now, 0.0);
}

PowerButton::~PowerButton() {
    thread_ = {};
    if (wake_fd_ >= 0) close(wake_fd_);
}

void PowerButton::start(bool on_release) {
    if (!thread_.joinable()) {
        if (wake_fd_ < 0) wake_fd_ = eventfd(0, EFD_NONBLOCK | EFD_CLOEXEC);
        thread_ = std::jthread([this, on_release](std::stop_token stop) { run(stop, on_release); });
    }
}

void PowerButton::woke() {
    if (wake_fd_ >= 0) eventfd_write(wake_fd_, 1);
}

void PowerButton::run(std::stop_token stop, bool on_release) {
    const int quit = eventfd(0, EFD_CLOEXEC);
    const std::stop_callback wake(stop, [quit] { eventfd_write(quit, 1); });
    // udev changes the access to a device after the kernel adds it.
    const int changes = inotify_init1(IN_NONBLOCK | IN_CLOEXEC);
    inotify_add_watch(changes, "/dev/input", IN_CREATE | IN_ATTRIB);

    std::map<std::string, int> buttons;
    find_buttons(buttons);
    pid_t lock = -1;
    PowerKey key(on_release);
    int sleeps = sleep_counts().done; // the launcher does not start each sleep: a closed lid does it too
    const auto act = [&](PowerKey::Result result) {
        if (result == PowerKey::Result::Press) pressed_ = true;
        else if (result == PowerKey::Result::TurnOff) run_system_power_action("poweroff");
    };

    while (!stop.stop_requested()) {
        if (lock > 0 && waitpid(lock, nullptr, WNOHANG) != 0) lock = -1;
        if (lock <= 0) lock = start_lock();

        std::vector<pollfd> fds{{quit, POLLIN, 0}, {changes, POLLIN, 0}};
        if (wake_fd_ >= 0) fds.push_back({wake_fd_, POLLIN, 0});
        for (const auto& [path, fd] : buttons) fds.push_back({fd, POLLIN, 0});
        const double left = key.wait(play_clock());
        poll(fds.data(), fds.size(), static_cast<int>((left < 0.0 ? 2.0 : std::min(left, 2.0)) * 1000.0) + 1);

        if (wake_fd_ >= 0 && fds[2].revents) {
            eventfd_t skip = 0;
            eventfd_read(wake_fd_, &skip);
        }

        if (const int count = sleep_counts().done; count != sleeps) {
            sleeps = count;
            key.woke(play_clock());
        }

        if (fds[1].revents) {
            alignas(inotify_event) char skip[4096];
            while (read(changes, skip, sizeof(skip)) > 0) {}
            find_buttons(buttons);
        }
        for (auto it = buttons.begin(); it != buttons.end();) {
            input_event event{};
            ssize_t got;
            while ((got = read(it->second, &event, sizeof(event))) == sizeof(event)) {
                // The value 2 is a repeat of a button that is down.
                if (event.type != EV_KEY || event.code != KEY_POWER || event.value > 1) continue;
                act(key.change(event.value == 1, play_clock()));
            }
            const bool gone = got < 0 && errno == ENODEV;
            if (gone) close(it->second);
            it = gone ? buttons.erase(it) : std::next(it);
        }
        const PowerKey::Result held = key.check(play_clock());
        if (held != PowerKey::Result::None &&
            std::any_of(buttons.begin(), buttons.end(), [](const auto& button) { return power_key_down(button.second); })) {
            act(held);
        }
    }

    for (const auto& [path, fd] : buttons) close(fd);
    if (lock > 0) {
        kill(lock, SIGTERM);
        waitpid(lock, nullptr, 0);
    }
    close(changes);
    close(quit);
}

void PowerPrompt::open(bool in_game, bool updating) {
    open_ = true;
    in_game_ = in_game;
    updating_ = updating;
    turn_off_ = false;
}

PowerPrompt::Answer PowerPrompt::update(const std::vector<Action>& actions) {
    for (const Action action : actions) {
        if (!open_) break;
        switch (action) {
            case Action::Left:
            case Action::Up:
                turn_off_ = false;
                break;
            case Action::Right:
            case Action::Down:
                turn_off_ = !updating_;
                break;
            case Action::Accept:
                open_ = false;
                return turn_off_ ? Answer::TurnOff : Answer::Stay;
            case Action::Back:
                open_ = false;
                return Answer::Stay;
            default:
                break;
        }
    }
    return Answer::None;
}

void PowerPrompt::render(GlRenderer& renderer, FontManager& fonts, const Scheme& scheme) const {
    if (!open_) return;
    const float vw = renderer.vw(), vh = renderer.vh();
    constexpr float kPad = 44.0f, kGap = 24.0f, kText = 27.0f, kButtonText = 31.0f;
    const float box_w = std::min(1040.0f, vw - 60.0f), text_w = box_w - 2 * kPad;
    const float line_h = 38.0f + 8.0f * fonts.readability_boost(), button_h = 84.0f;

    std::vector<std::string> lines;
    const auto add = [&](const char* text) {
        for (auto& line : fonts.wrap(FontWeight::Regular, kText, text, text_w, 3)) lines.push_back(std::move(line));
    };
    if (in_game_) add("The game is paused.");
    if (updating_) add("An update installs now. Wait until it ends.");
    else if (in_game_) add("You can lose what you did after the last save.");
    if (!updating_) add("To turn off at once, hold the power button for 3 seconds.");

    const float box_h = 128.0f + static_cast<float>(lines.size()) * line_h + 36.0f + button_h + kPad;
    const float x = (vw - box_w) * 0.5f, y0 = (vh - box_h) * 0.5f;
    renderer.draw_rect(0, 0, vw, vh, scheme.bg.with_alpha(0.78f));
    renderer.draw_rect(x, y0, box_w, box_h, scheme.bg);
    renderer.draw_rect_outline(x, y0, box_w, box_h, 3.0f, scheme.accent);

    const std::string title = "Turn off the device?";
    fonts.draw_text(renderer, FontWeight::Display, fonts.fit_display(81, 54, title, text_w), title, x + kPad, y0 + 74.0f,
                    scheme.bright_fg, TextAlign::Left, text_w);
    float y = y0 + 128.0f + line_h * 0.5f;
    for (const auto& line : lines) {
        fonts.draw_text(renderer, FontWeight::Regular, kText, line, x + kPad, y, scheme.fg, TextAlign::Left, text_w);
        y += line_h;
    }

    const float top = y0 + box_h - kPad - button_h;
    const float button_w = updating_ ? text_w : (text_w - kGap) * 0.5f;
    const auto button = [&](float bx, const char* label, bool selected) {
        renderer.draw_rect(bx, top, button_w, button_h, selected ? scheme.accent : scheme.selection);
        fonts.draw_text(renderer, FontWeight::Bold, kButtonText, label, bx + button_w * 0.5f, top + button_h * 0.5f,
                        selected ? scheme.bg : scheme.bright_fg, TextAlign::Center, button_w - 20.0f);
    };
    button(x + kPad, in_game_ ? "Keep playing" : "Stay on", !turn_off_);
    if (!updating_) button(x + kPad + button_w + kGap, "Turn off", turn_off_);
}

} // namespace rk
