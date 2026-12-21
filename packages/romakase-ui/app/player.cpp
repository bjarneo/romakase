#include "configgen.hpp"

#include <cstdio>

namespace rk {

int run_player_with_config(const PlayerConfig& cfg) {
    std::fprintf(stderr, "romakase-play: player not yet initialized for %s (%s)\n",
                 cfg.system_id.c_str(), cfg.core_so_path.c_str());
    return 1;
}

} // namespace rk
