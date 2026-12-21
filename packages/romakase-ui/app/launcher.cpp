#include "launcher.hpp"

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <sys/wait.h>
#include <unistd.h>

namespace rk {

int launch_game_blocking(const std::string& configgen_bin,
                         const std::string& system_id,
                         const std::string& rom_path) {
    pid_t pid = fork();
    if (pid < 0) return -1;
    if (pid == 0) {
        const char* argv[] = {
            configgen_bin.c_str(),
            "--system",
            system_id.c_str(),
            "--rom",
            rom_path.c_str(),
            nullptr,
        };
        execvp(configgen_bin.c_str(), const_cast<char* const*>(argv));
        std::perror("romakase-ui: exec romakase-configgen failed");
        _exit(127);
    }

    int status = 0;
    while (waitpid(pid, &status, 0) < 0) {
        if (errno != EINTR) return -1;
    }
    if (WIFEXITED(status)) return WEXITSTATUS(status);
    return -1;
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
    char cmd[128];
    std::snprintf(cmd, sizeof(cmd), "wpctl set-volume @DEFAULT_AUDIO_SINK@ %d%% >/dev/null 2>&1", pct);
    int rc = std::system(cmd);
    (void)rc;
}

void run_system_power_action(const char* systemctl_verb) {
    pid_t pid = fork();
    if (pid == 0) {
        execlp("systemctl", "systemctl", systemctl_verb, nullptr);
        _exit(127);
    }
}

} // namespace rk
