#pragma once

#include "config.hpp"
#include "types.hpp"

#include <string>
#include <vector>

namespace rk {

class InotifyWatcher {
public:
    InotifyWatcher();
    ~InotifyWatcher();

    InotifyWatcher(const InotifyWatcher&) = delete;
    InotifyWatcher& operator=(const InotifyWatcher&) = delete;

    void reset(const std::string& roms_dir);
    bool poll_changed(double now_seconds);

private:
    void clear_watches();

    int fd_ = -1;
    std::vector<int> watch_fds_;
    bool pending_ = false;
    double last_event_time_ = 0.0;
};

// With kids_only, the result has only the games for kids.
std::vector<SystemLibrary> scan_library(const Paths& paths, const UserState& state, bool kids_only = false);

} // namespace rk
