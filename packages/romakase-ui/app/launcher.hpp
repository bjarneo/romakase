#pragma once

#include <string>

namespace rk {

// Spawns romakase-configgen --system <sys> --rom <rom> and blocks until exit.
// Returns child exit status or -1 on fork/exec failure.
int launch_game_blocking(const std::string& configgen_bin,
                         const std::string& system_id,
                         const std::string& rom_path);

// System helper commands for the appliance overlay.
int read_volume_percent();
void set_volume_percent(int pct);
void run_system_power_action(const char* systemctl_verb);

} // namespace rk
