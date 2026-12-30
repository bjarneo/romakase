#include "launcher.hpp"
#include "play_time.hpp"
#include "process.hpp"

#include <algorithm>
#include <cerrno>
#include <cmath>
#include <csignal>
#include <cstdio>
#include <cstdlib>
#include <fcntl.h>
#include <filesystem>
#include <fstream>
#include <string_view>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

namespace rk {

pid_t start_game(const std::string& configgen_bin, const std::string& system_id, const std::string& rom_path,
                 const std::string& profile, std::optional<int> seconds) {
    setenv("ROMAKASE_PROFILE", profile.c_str(), 1);
    if (seconds) setenv(kStopAt, std::to_string(play_clock() + *seconds).c_str(), 1);
    else unsetenv(kStopAt);

    // Resolve executable path BEFORE fork() so the forked child only calls async-signal-safe execv().
    std::string exe_path;
    std::error_code ec;
    auto self = std::filesystem::read_symlink("/proc/self/exe", ec);
    if (!ec && !self.empty()) {
        exe_path = self.string();
    } else if (!configgen_bin.empty()) {
        exe_path = configgen_bin;
    } else {
        exe_path = "/usr/bin/romakase-ui";
    }

    std::string arg0 = "romakase-configgen";
    std::string flag_sys = "--system";
    std::string flag_rom = "--rom";
    std::string sys_copy = system_id;
    std::string rom_copy = rom_path;

    char* const argv[] = {
        arg0.data(),
        flag_sys.data(),
        sys_copy.data(),
        flag_rom.data(),
        rom_copy.data(),
        nullptr,
    };

    const pid_t pid = fork();
    if (pid == 0) {
        execv(exe_path.c_str(), argv);
        _exit(127);
    }
    return pid;
}

bool game_ended(pid_t game, bool wait, int& status) {
    status = -1;
    if (game <= 0) return true;
    int raw = 0;
    pid_t got;
    do {
        got = waitpid(game, &raw, wait ? 0 : WNOHANG);
    } while (got < 0 && errno == EINTR);
    if (got == 0) return false;
    if (got == game && WIFEXITED(raw)) status = WEXITSTATUS(raw);
    return true;
}

void wait_with_limit(pid_t game, double seconds, const std::function<void(int)>& played, int& status,
                     double save_seconds, const std::function<bool()>& end_now) {
    const double start = play_clock();
    double counted = start, asked_at = 0.0;
    bool asked = false, killed = false;
    const auto count = [&](double now) {
        const int whole = static_cast<int>(now - counted);
        if (whole > 0) played(whole);
        counted += whole;
    };
    while (!game_ended(game, false, status)) {
        const bool end = !asked && end_now && end_now();
        const double now = play_clock();
        if (now - counted >= 60.0) count(now);
        if (!asked && (end || now - start >= seconds)) {
            kill(game, SIGTERM); // SDL closes the window, so the game saves
            asked = true;
            asked_at = now;
        } else if (asked && !killed && now - asked_at >= save_seconds) {
            kill(game, SIGKILL);
            killed = true;
        }
        constexpr timespec kPause{0, 30'000'000};
        nanosleep(&kPause, nullptr);
    }
    count(play_clock());
}

int read_volume_percent() {
    FILE* pipe = popen("wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null", "r");
    if (!pipe) return -1;
    char buf[128] = {};
    int pct = -1;
    if (std::fgets(buf, sizeof(buf), pipe)) {
        float vol = 0.0f;
        if (std::sscanf(buf, "Volume: %f", &vol) == 1) {
            pct = std::clamp(static_cast<int>(std::lround(vol * 100.0f)), 0, 100);
        }
    }
    pclose(pipe);
    return pct;
}

void set_volume_percent(int pct) {
    pct = std::clamp(pct, 0, 100);
    char arg[16];
    std::snprintf(arg, sizeof(arg), "%d%%", pct);

    // Double-fork so wpctl runs asynchronously without blocking UI frames or leaving zombies.
    pid_t pid = fork();
    if (pid < 0) return;
    if (pid == 0) {
        pid_t gc = fork();
        if (gc == 0) {
            int devnull = open("/dev/null", O_WRONLY);
            if (devnull >= 0) {
                dup2(devnull, STDOUT_FILENO);
                dup2(devnull, STDERR_FILENO);
                close(devnull);
            }
            execlp("wpctl", "wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", arg, nullptr);
            _exit(127);
        }
        _exit(0);
    }
    while (waitpid(pid, nullptr, 0) < 0 && errno == EINTR) {}
}

void run_system_power_action(const char* systemctl_verb) {
    pid_t pid = fork();
    if (pid == 0) {
        execlp("systemctl", "systemctl", systemctl_verb, nullptr);
        _exit(127);
    }
}

SleepCounts sleep_counts(const std::string& stats_dir) {
    const auto read_count = [&](const char* name) {
        int count = 0;
        std::ifstream(stats_dir + "/" + name) >> count;
        return count;
    };
    return {read_count("success"), read_count("fail")};
}

void set_backlight_power(bool on, const std::string& backlight_dir) {
    std::error_code ec;
    for (const auto& entry : std::filesystem::directory_iterator(backlight_dir, ec)) {
        std::ofstream out(entry.path() / "bl_power");
        if (out) out << (on ? "0\n" : "4\n"); // FB_BLANK_UNBLANK / FB_BLANK_POWERDOWN
    }
}

bool sleep_device(const std::string& stats_dir, double timeout_seconds) {
    const SleepCounts before = sleep_counts(stats_dir);
    std::string out;
    if (run_capture({"systemctl", "suspend"}, out) != 0) {
        std::fprintf(stderr, "romakase-ui: cannot sleep: %s\n", out.c_str());
        return false;
    }
    // systemctl does not wait for the sleep. Always check once more after thawing,
    // because CLOCK_MONOTONIC still advances during sync, driver suspend and resume.
    const double start = play_clock();
    for (;;) {
        const SleepCounts now = sleep_counts(stats_dir);
        if (now.done > before.done) return true;
        if (now.failed > before.failed) break;
        if (play_clock() - start >= timeout_seconds) break;
        constexpr timespec kPause{0, 30'000'000};
        nanosleep(&kPause, nullptr);
    }
    std::fprintf(stderr, "romakase-ui: the device did not sleep\n");
    return false;
}

std::string set_access_password(const std::string& current, const std::string& password) {
    std::string out;
    run_capture({"sudo", "-n", "/usr/local/bin/romakase-access", "set"}, out, current + "\n" + password + "\n");
    while (!out.empty() && out.back() == '\n') out.pop_back();
    if (const auto line = out.rfind('\n'); line != std::string::npos) out.erase(0, line + 1);
    constexpr std::string_view kPrefix = "romakase-access: ";
    if (out.starts_with(kPrefix)) out.erase(0, kPrefix.size());
    return out.empty() ? "Could not set the password." : out;
}

void apply_system_settings() {
    std::string out;
    run_capture({"sudo", "-n", "/usr/local/bin/romakase-system-setup"}, out);
}

} // namespace rk
