#pragma once

#include <functional>
#include <optional>
#include <string>
#include <sys/types.h>

namespace rk {

// Start romakase-configgen --system <sys> --rom <rom>, which becomes the game.
// `profile` has the saves. `seconds` is the play time that is left in kids mode. The game then shows a countdown.
// Returns the process, or -1 when it cannot start.
pid_t start_game(const std::string& configgen_bin, const std::string& system_id, const std::string& rom_path,
                 const std::string& profile, std::optional<int> seconds = {});

// Returns true when the game has ended. `status` then has its exit code, or -1 after a crash.
// With `wait`, the function returns only after the end of the game.
bool game_ended(pid_t game, bool wait, int& status);

// Wait for the end of a game, and end it when `seconds` are over or when `end_now` returns true. The game first
// gets the time to save. `played` gets the seconds since its last call, each minute and at the end.
void wait_with_limit(pid_t game, double seconds, const std::function<void(int)>& played, int& status,
                     double save_seconds = 10.0, const std::function<bool()>& end_now = {});

// System helper commands for the appliance overlay.
int read_volume_percent();
void set_volume_percent(int pct);
void run_system_power_action(const char* systemctl_verb);

// The number of times that the device slept, and that it could not sleep, since its start.
struct SleepCounts {
    int done = 0;
    int failed = 0;
};
SleepCounts sleep_counts(const std::string& stats_dir = "/sys/power/suspend_stats");

// Turn the screen backlight off before sleep and back on after it.
void set_backlight_power(bool on, const std::string& backlight_dir = "/sys/class/backlight");

// Let the device sleep, and return true after it wakes. Returns false when it stays awake.
bool sleep_device(const std::string& stats_dir = "/sys/power/suspend_stats", double timeout_seconds = 10.0);

// Set the password for SSH and Web Drop. `current` is empty when there is no password.
// Returns the answer of romakase-access for the player.
std::string set_access_password(const std::string& current, const std::string& password);

// Start or stop SSH and Web Drop after a change in romakase.conf.
void apply_system_settings();

} // namespace rk
