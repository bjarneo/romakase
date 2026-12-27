#pragma once

#include "config.hpp"
#include "types.hpp"

#include <cstdint>
#include <string>
#include <utility>
#include <vector>

namespace rk {

class InotifyWatcher {
public:
    InotifyWatcher();
    ~InotifyWatcher();

    InotifyWatcher(const InotifyWatcher&) = delete;
    InotifyWatcher& operator=(const InotifyWatcher&) = delete;

    // Watches both folders of games. The second card can arrive and go away at any time.
    void reset(const std::string& roms_dir, const std::string& card_roms_dir);
    bool poll_changed(double now_seconds);

private:
    void clear_watches();
    // The drive and the number of the folder on the second card, or zeros without the card.
    std::pair<std::uint64_t, std::uint64_t> card_id() const;

    int fd_ = -1;
    std::vector<int> watch_fds_;
    bool pending_ = false;
    double last_event_time_ = 0.0;
    std::string card_roms_dir_;
    std::pair<std::uint64_t, std::uint64_t> card_{0, 0};
    double next_card_check_ = 0.0;
};

// With kids_only, the result has only the games for kids.
std::vector<SystemLibrary> scan_library(const Paths& paths, const UserState& state, bool kids_only = false);

} // namespace rk
