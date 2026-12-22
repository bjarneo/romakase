#pragma once

#include <string>
#include <sys/types.h>

namespace rk {

// Start romakase-configgen --system <sys> --rom <rom>, which becomes the game.
// Returns the process, or -1 when it cannot start.
pid_t start_game(const std::string& configgen_bin, const std::string& system_id, const std::string& rom_path);

// Returns true when the game has ended. `status` then has its exit code, or -1 after a crash.
// With `wait`, the function returns only after the end of the game.
bool game_ended(pid_t game, bool wait, int& status);

// System helper commands for the appliance overlay.
int read_volume_percent();
void set_volume_percent(int pct);
void run_system_power_action(const char* systemctl_verb);

// Set the password for SSH and Web Drop. `current` is empty when there is no password.
// Returns the answer of romakase-access for the player.
std::string set_access_password(const std::string& current, const std::string& password);

// Start or stop SSH and Web Drop after a change in romakase.conf.
void apply_system_settings();

} // namespace rk
