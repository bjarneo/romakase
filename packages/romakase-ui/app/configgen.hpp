#pragma once

#include <string>

namespace rk {

// Entry point for `romakase-configgen` symlink or `romakase-ui --configgen`.
int run_configgen_cli(int argc, char** argv);

// Resolves settings, writes RetroArch config, and execs retroarch (never returns on success).
[[noreturn]] void exec_configgen_game(const std::string& system_id, const std::string& rom_path);

} // namespace rk
