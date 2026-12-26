#pragma once

#include <map>
#include <string>

namespace rk {

struct PlayerConfig {
    std::string system_id;
    std::string rom_path;
    std::string rom_filename;
    std::string rom_stem;
    std::string core_name;
    std::string core_so_path;

    std::string userdata_dir;
    std::string bios_dir;
    std::string saves_dir;
    std::string states_dir;
    std::string screenshots_dir;
    std::string core_options_dir;
    std::string shaders_dir;
    std::string conf_path;
    std::string fonts_dir;

    std::string scheme_id = "romakase";
    std::string shader = "sharp";        // sharp | crt | lcd | <id> of a file in shaders_dir | /abs/path.glsl
    std::string scaling = "integer";     // integer | fit | stretch
    std::string aspect = "core";         // core | 4:3 | 16:9 | 8:7 | square | full
    bool smooth = false;
    bool autosave = true;
    bool rewind = false;
    bool show_fps = false;
    bool vsync = true;
    int runahead = 0;                    // 0..4
    int audio_latency_ms = 48;           // 16..200
    int fast_forward_rate = 4;           // 0 = uncapped, >=2 = multiplier
    int rewind_buffer_mb = 64;           // RAM budget for rewind ring buffer

    bool handheld = false;
    bool swap_ab_menu = false;
    bool windowed = false;
    int window_w = 1280;
    int window_h = 720;

    // Hotkeys: action -> button name (south/east/west/north/select/start/guide/l1/r1/l3/r3/dpad_*/none)
    std::map<std::string, std::string> hotkeys;

    // Omakase + user core option overrides (`core_options:` in defaults.yml, `<scope>.core_opt.<k>=<v>` in romakase.conf)
    std::map<std::string, std::string> core_options;
};

// Resolves defaults.yml + handheld defaults + romakase.conf (global, system, game) into PlayerConfig.
bool resolve_player_config(const std::string& system_id,
                           const std::string& rom_input,
                           PlayerConfig& out,
                           std::string& err,
                           const std::string& core_override = {});

// Entry point for `romakase-configgen` symlink or `romakase-ui --configgen`.
int run_configgen_cli(int argc, char** argv);

// Entry point for `romakase-play` symlink or `romakase-ui --play`.
int run_player_cli(int argc, char** argv);

// Executes a resolved PlayerConfig directly (never returns on success for .love and .b2d; returns exit code for libretro).
int run_player_with_config(const PlayerConfig& cfg);

} // namespace rk
