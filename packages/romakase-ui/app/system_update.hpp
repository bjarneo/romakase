#pragma once

#include "config.hpp"

#include <cstdint>
#include <stop_token>
#include <string>
#include <string_view>

namespace rk {

struct SystemUpdate {
    enum class State { Unknown, Checking, Current, Available, Installing, Restart, Failed };
    State state = State::Unknown;
    std::string version;   // the newest release, or the release that the next start uses
    std::string date;      // its build date, for example 2026-12-22
    std::string step;      // download, copy or check
    std::string error;     // one sentence for the player
    std::int64_t size = 0; // bytes to download
    int percent = 0;       // of the step
};

// Reads one line that romakase-update --porcelain prints.
void parse_update_line(std::string_view line, SystemUpdate& update);

// Asks the server for the newest release. Blocks until the answer is there or `stop` asks to end.
SystemUpdate check_system_update(const Paths& paths, std::stop_token stop);

// Starts romakase-update.service, which installs the newest release. The service continues when
// the launcher stops. Returns an empty string, or the reason when it did not start.
std::string start_system_update();

// Makes the previous system the installed one. Returns an empty string, or the reason of a failure.
std::string roll_back_system(const Paths& paths);

// The state of an install, or a system that waits for the restart. Reads only local files.
SystemUpdate read_update_state(const Paths& paths);

// Versions of the running system and of the system that roll_back_system() installs.
std::string running_version(const Paths& paths);
std::string previous_version(const Paths& paths);

} // namespace rk
