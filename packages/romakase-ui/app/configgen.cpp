#include "configgen.hpp"
#include "config.hpp"
#include "play_time.hpp"

#include <algorithm>
#include <cctype>
#include <cerrno>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <filesystem>
#include <fstream>
#include <map>
#include <string>
#include <unistd.h>
#include <unordered_set>
#include <vector>

namespace fs = std::filesystem;

namespace rk {

namespace {

std::string env_or(const char* name, const char* fallback) {
    const char* v = std::getenv(name);
    return (v && *v) ? std::string(v) : std::string(fallback);
}

std::string trim(const std::string& s) {
    size_t a = 0;
    while (a < s.size() && (s[a] == ' ' || s[a] == '\t' || s[a] == '\r' || s[a] == '\n')) ++a;
    size_t b = s.size();
    while (b > a && (s[b - 1] == ' ' || s[b - 1] == '\t' || s[b - 1] == '\r' || s[b - 1] == '\n')) --b;
    return s.substr(a, b - a);
}

std::string unquote(std::string s) {
    s = trim(s);
    if (s.size() >= 2 && s.front() == s.back() && (s.front() == '"' || s.front() == '\'')) {
        return s.substr(1, s.size() - 2);
    }
    return s;
}

std::string strip_comment(const std::string& line) {
    bool in_s = false, in_d = false;
    for (size_t i = 0; i < line.size(); ++i) {
        char c = line[i];
        if (c == '\'' && !in_d) in_s = !in_s;
        else if (c == '"' && !in_s) in_d = !in_d;
        else if (c == '#' && !in_s && !in_d && (i == 0 || line[i - 1] == ' ' || line[i - 1] == '\t')) {
            return line.substr(0, i);
        }
    }
    return line;
}

std::string lower_str(std::string s) {
    for (char& c : s) c = static_cast<char>(std::tolower(static_cast<unsigned char>(c)));
    return s;
}

bool as_bool(const std::string& v, bool fallback = false) {
    if (v.empty()) return fallback;
    std::string l = lower_str(trim(v));
    if (l == "1" || l == "true" || l == "yes" || l == "on") return true;
    if (l == "0" || l == "false" || l == "no" || l == "off") return false;
    return fallback;
}

int as_int(const std::string& v, int fallback) {
    if (v.empty()) return fallback;
    try {
        return std::stoi(trim(v));
    } catch (...) {
        return fallback;
    }
}

// The launcher names the profile. Without it, the profile of romakase.conf plays.
std::string running_profile() {
    const std::string profile = env_or("ROMAKASE_PROFILE", "");
    if (!profile.empty() && valid_profile(profile)) return profile;
    RomakaseConf conf;
    conf.load(env_or("ROMAKASE_CONF", "/userdata/system/romakase.conf"));
    return active_profile(conf);
}

// The folder with the saves and the states of the profile.
std::string profile_folder(const std::string& userdata) {
    const std::string profile = running_profile();
    return profile == kMainProfile ? userdata : userdata + "/profiles/" + profile;
}

struct Settings {
    std::map<std::string, std::string> flat;         // shader, scaling, aspect, core, vsync, ...
    std::map<std::string, std::string> hotkeys;      // enable, exit, menu, ...
    std::map<std::string, std::string> core_options; // libretro core option overrides
    std::map<std::string, std::string> legacy_ra;    // graceful migration for old romakase.conf lines
};

void apply_kv(Settings& dst, const std::string& dotted, const std::string& val) {
    if (dotted.rfind("hotkeys.", 0) == 0) {
        dst.hotkeys[dotted.substr(8)] = val;
    } else if (dotted.rfind("core_opt.", 0) == 0) {
        dst.core_options[dotted.substr(9)] = val;
    } else if (dotted.rfind("core_options.", 0) == 0) {
        dst.core_options[dotted.substr(13)] = val;
    } else if (dotted.rfind("retroarch.", 0) == 0) {
        dst.legacy_ra[dotted.substr(10)] = val;
    } else {
        dst.flat[dotted] = val;
    }
}

void merge_settings(Settings& dst, const Settings& src) {
    for (const auto& [k, v] : src.flat) dst.flat[k] = v;
    for (const auto& [k, v] : src.hotkeys) dst.hotkeys[k] = v;
    for (const auto& [k, v] : src.core_options) dst.core_options[k] = v;
    for (const auto& [k, v] : src.legacy_ra) dst.legacy_ra[k] = v;
}

// Lightweight parser for /usr/share/romakase/defaults.yml.
bool load_defaults_yml(const std::string& path,
                       Settings& out_global,
                       std::map<std::string, Settings>& out_systems) {
    std::ifstream in(path);
    if (!in) return false;

    std::string top_section;   // "global" or "systems"
    std::string sub_section;   // "hotkeys", "core_options", "retroarch", or system name
    std::string nested_section; // e.g. "core_options" under a system
    std::string line;

    while (std::getline(in, line)) {
        std::string clean = strip_comment(line);
        if (trim(clean).empty()) continue;

        int indent = 0;
        while (indent < static_cast<int>(clean.size()) && clean[indent] == ' ') ++indent;
        std::string content = trim(clean);

        size_t colon = content.find(':');
        if (colon == std::string::npos) continue;
        std::string key = trim(content.substr(0, colon));
        std::string val = trim(content.substr(colon + 1));

        if (indent == 0) {
            top_section = key;
            sub_section.clear();
            nested_section.clear();
            continue;
        }

        if (top_section == "global") {
            if (indent == 2) {
                nested_section.clear();
                if (val.empty()) {
                    sub_section = key;
                } else {
                    sub_section.clear();
                    out_global.flat[key] = unquote(val);
                }
            } else if (indent >= 4 && !sub_section.empty()) {
                if (sub_section == "hotkeys") {
                    out_global.hotkeys[key] = unquote(val);
                } else if (sub_section == "core_options") {
                    out_global.core_options[key] = unquote(val);
                } else if (sub_section == "retroarch") {
                    out_global.legacy_ra[key] = unquote(val);
                } else if (sub_section == "player") {
                    out_global.flat[key] = unquote(val);
                }
            }
        } else if (top_section == "systems") {
            if (indent == 2) {
                sub_section = key;
                nested_section.clear();
                auto& sys_set = out_systems[key];
                // Inline YAML mapping: `{ core: snes9x, shader: crt }`
                if (val.size() >= 2 && val.front() == '{' && val.back() == '}') {
                    std::string inner = val.substr(1, val.size() - 2);
                    size_t pos = 0;
                    while (pos < inner.size()) {
                        size_t comma = inner.find(',', pos);
                        std::string item = (comma == std::string::npos)
                            ? inner.substr(pos)
                            : inner.substr(pos, comma - pos);
                        size_t ic = item.find(':');
                        if (ic != std::string::npos) {
                            std::string ik = trim(item.substr(0, ic));
                            std::string iv = unquote(item.substr(ic + 1));
                            apply_kv(sys_set, ik, iv);
                        }
                        if (comma == std::string::npos) break;
                        pos = comma + 1;
                    }
                    sub_section.clear();
                }
            } else if (indent == 4 && !sub_section.empty()) {
                if (val.empty()) {
                    nested_section = key;
                } else {
                    nested_section.clear();
                    apply_kv(out_systems[sub_section], key, unquote(val));
                }
            } else if (indent >= 6 && !sub_section.empty() && !nested_section.empty()) {
                apply_kv(out_systems[sub_section], nested_section + "." + key, unquote(val));
            }
        }
    }
    return true;
}

void load_user_conf(const std::string& path,
                    std::map<std::string, Settings>& scopes,
                    std::map<std::pair<std::string, std::string>, Settings>& games) {
    std::ifstream in(path);
    if (!in) return;

    std::string raw;
    while (std::getline(in, raw)) {
        std::string line = trim(raw);
        if (line.empty() || line[0] == '#') continue;
        size_t eq = conf_separator(line);
        if (eq == std::string::npos) continue;
        std::string lhs = trim(line.substr(0, eq));
        std::string val = unquote(line.substr(eq + 1));

        // Match `<scope>["<game>"].<key>` or `<scope>.<key>`
        size_t br = lhs.find("[\"");
        if (br != std::string::npos) {
            size_t end_br = lhs.find("\"].", br + 2);
            if (end_br == std::string::npos) continue;
            std::string scope = lhs.substr(0, br);
            std::string game = lhs.substr(br + 2, end_br - (br + 2));
            std::string key = lhs.substr(end_br + 3);
            apply_kv(games[{scope, game}], key, val);
        } else {
            size_t dot = lhs.find('.');
            if (dot == std::string::npos) continue;
            std::string scope = lhs.substr(0, dot);
            std::string key = lhs.substr(dot + 1);
            apply_kv(scopes[scope], key, val);
        }
    }
}

bool valid_button_name(const std::string& btn) {
    static const std::unordered_set<std::string> kValid = {
        "", "none",
        "south", "a", "east", "b", "west", "x", "north", "y",
        "select", "back", "guide", "home", "start",
        "l1", "r1", "l2", "r2", "l3", "r3",
        "dpad_up", "dpad_down", "dpad_left", "dpad_right",
    };
    return kValid.count(btn) > 0;
}

std::string extension_of(const std::string& path) { return lower_str(fs::path(path).extension().string()); }

// Games of the romakase section. LÖVE plays a .love file. A .b2d file is a program itself.
bool is_native_game(const std::string& rom_path) {
    const std::string ext = extension_of(rom_path);
    return ext == ".love" || ext == ".b2d";
}

int launch_native_game(const std::string& system_id, const std::string& rom_path, bool dry_run) {
    std::error_code ec;
    std::string rom_abs = fs::weakly_canonical(rom_path, ec).string();
    if (ec || rom_abs.empty()) rom_abs = fs::absolute(rom_path, ec).string();
    if (!fs::exists(rom_abs, ec)) {
        std::fprintf(stderr, "romakase-configgen: game not found: %s\n", rom_abs.c_str());
        return 1;
    }

    // These games draw their own picture, so only show_fps applies to them. The game also starts when the
    // settings have an error.
    PlayerConfig cfg;
    std::string err;
    if (!resolve_player_config(system_id, rom_abs, cfg, err)) {
        std::fprintf(stderr, "romakase-configgen: %s\n", err.c_str());
        cfg = PlayerConfig{};
    }
    const bool b2d = extension_of(rom_abs) == ".b2d";
    const std::string save_dir = profile_folder(env_or("ROMAKASE_USERDATA", "/userdata")) + "/saves/" + system_id;
    if (dry_run) {
        std::printf("show_fps = \"%s\"\n", cfg.show_fps ? "true" : "false");
        std::printf("saves_dir = \"%s\"\n", save_dir.c_str());
        std::printf("# %s%s\n", b2d ? "" : "love ", rom_abs.c_str());
        return 0;
    }
    fs::create_directories(save_dir, ec);
    setenv("XDG_DATA_HOME", save_dir.c_str(), 1);
    setenv("SDL_GAMECONTROLLER_USE_BUTTON_LABELS", "1", 0);

    const bool countdown = std::getenv(kStopAt) != nullptr;
    if (cfg.show_fps || countdown) {
        const Scheme& scheme = all_schemes()[static_cast<size_t>(find_scheme_index(cfg.scheme_id))];
        const auto hex = [](const Color& c) {
            const auto part = [](float v) { return static_cast<unsigned>(std::lround(v * 255.0f)); };
            return part(c.r) << 16 | part(c.g) << 8 | part(c.b);
        };
        char colors[24];
        std::snprintf(colors, sizeof(colors), "%06x,%06x,%06x", hex(scheme.bg), hex(scheme.muted), hex(scheme.bright_fg));
        setenv("ROMAKASE_LOVE_COLORS", colors, 1);
        if (cfg.show_fps) setenv("ROMAKASE_LOVE_FPS", "1", 1);
    }
    // See love_window.cpp and b2d_window.cpp. A b2d game always needs its library, for the names of the buttons.
    const std::string hooks = b2d ? env_or("ROMAKASE_B2D_WINDOW", "/usr/lib/romakase/b2d-window.so")
                                  : env_or("ROMAKASE_LOVE_WINDOW", "/usr/lib/romakase/love-window.so");
    if ((b2d || cfg.show_fps || countdown || env_or("ROMAKASE_DISPLAY", "") == "gamescope") && fs::exists(hooks, ec)) {
        setenv("LD_PRELOAD", hooks.c_str(), 1);
    }
    if (b2d) {
        // Web Drop and a copy over the network do not mark a file as a program.
        fs::permissions(rom_abs, fs::perms::owner_exec, fs::perm_options::add, ec);
        char* argv[] = {const_cast<char*>(rom_abs.c_str()), nullptr};
        execv(rom_abs.c_str(), argv);
        // ENOEXEC is a file for another processor, or a file that is not a program.
        std::fprintf(stderr, "romakase-configgen: cannot start %s: %s\n", rom_abs.c_str(),
                     errno == ENOEXEC ? "this game is not for the processor of this device" : std::strerror(errno));
        return 127;
    }
    char* argv[] = {const_cast<char*>("love"), const_cast<char*>(rom_abs.c_str()), nullptr};
    execvp("love", argv);
    std::perror("romakase-configgen: exec love failed");
    return 127;
}

void print_dry_run(const PlayerConfig& cfg) {
    std::printf("system = \"%s\"\n", cfg.system_id.c_str());
    std::printf("core = \"%s\"\n", cfg.core_so_path.c_str());
    std::printf("rom = \"%s\"\n", cfg.rom_path.c_str());
    std::printf("shader = \"%s\"\n", cfg.shader.c_str());
    std::printf("scaling = \"%s\"\n", cfg.scaling.c_str());
    std::printf("aspect = \"%s\"\n", cfg.aspect.c_str());
    std::printf("smooth = \"%s\"\n", cfg.smooth ? "true" : "false");
    std::printf("vsync = \"%s\"\n", cfg.vsync ? "true" : "false");
    std::printf("autosave = \"%s\"\n", cfg.autosave ? "true" : "false");
    std::printf("rewind = \"%s\"\n", cfg.rewind ? "true" : "false");
    std::printf("rewind_buffer_mb = \"%d\"\n", cfg.rewind_buffer_mb);
    std::printf("runahead = \"%d\"\n", cfg.runahead);
    std::printf("show_fps = \"%s\"\n", cfg.show_fps ? "true" : "false");
    std::printf("audio_latency = \"%d\"\n", cfg.audio_latency_ms);
    std::printf("fast_forward_rate = \"%d\"\n", cfg.fast_forward_rate);
    std::printf("bios_dir = \"%s\"\n", cfg.bios_dir.c_str());
    std::printf("saves_dir = \"%s\"\n", cfg.saves_dir.c_str());
    std::printf("states_dir = \"%s\"\n", cfg.states_dir.c_str());
    std::printf("screenshots_dir = \"%s\"\n", cfg.screenshots_dir.c_str());
    std::printf("core_options_dir = \"%s\"\n", cfg.core_options_dir.c_str());
    for (const auto& [k, v] : cfg.hotkeys) {
        std::printf("hotkeys.%s = \"%s\"\n", k.c_str(), v.c_str());
    }
    for (const auto& [k, v] : cfg.core_options) {
        std::printf("core_opt.%s = \"%s\"\n", k.c_str(), v.c_str());
    }
    std::printf("# romakase-play --system %s --rom %s\n", cfg.system_id.c_str(), cfg.rom_path.c_str());
}

} // namespace

bool resolve_player_config(const std::string& system_id,
                           const std::string& rom_input,
                           PlayerConfig& out,
                           std::string& err,
                           const std::string& core_override) {
    const std::string defaults_path = env_or("ROMAKASE_DEFAULTS", "/usr/share/romakase/defaults.yml");
    const std::string user_conf_path = env_or("ROMAKASE_CONF", "/userdata/system/romakase.conf");
    const std::string userdata = env_or("ROMAKASE_USERDATA", "/userdata");
    const std::string core_dir = env_or("ROMAKASE_CORE_DIR", "/usr/lib/libretro");

    std::error_code ec;
    fs::path rom_p = fs::absolute(rom_input, ec);
    std::string rom_abs = ec ? rom_input : rom_p.string();
    if (!fs::exists(rom_abs, ec)) {
        err = "ROM not found: " + rom_abs;
        return false;
    }

    Settings global_def;
    std::map<std::string, Settings> systems_def;
    if (!load_defaults_yml(defaults_path, global_def, systems_def)) {
        err = "missing " + defaults_path;
        return false;
    }

    auto sit = systems_def.find(system_id);
    if (sit == systems_def.end()) {
        err = "unknown system '" + system_id + "'";
        return false;
    }

    std::map<std::string, Settings> user_scopes;
    std::map<std::pair<std::string, std::string>, Settings> user_games;
    load_user_conf(user_conf_path, user_scopes, user_games);

    const bool handheld = as_bool(env_or("ROMAKASE_HANDHELD", "0"), false);

    Settings resolved = global_def;
    merge_settings(resolved, sit->second);

    // Hardware-appropriate baseline defaults (still overridable by romakase.conf).
    if (handheld) {
        resolved.flat["shader"] = "sharp";
        resolved.flat["audio_latency"] = "64";
        resolved.flat["rewind_buffer_mb"] = "32";
        if (system_id == "gba") {
            resolved.flat["scaling"] = "fit";
        }
        if (system_id == "psx") {
            if (fs::is_regular_file(fs::path(core_dir) / "pcsx_rearmed_libretro.so", ec)) {
                resolved.flat["core"] = "pcsx_rearmed";
            }
            resolved.core_options["beetle_psx_hw_renderer"] = "software";
        }
        if (system_id == "n64") {
            resolved.core_options["mupen64plus-43screensize"] = "320x240";
            resolved.core_options["mupen64plus-HybridFilter"] = "False";
            resolved.core_options["mupen64plus-BilinearMode"] = "standard";
            resolved.core_options["mupen64plus-EnableCopyColorToRDRAM"] = "Off";
            resolved.core_options["mupen64plus-EnableCopyDepthToRDRAM"] = "Off";
            resolved.core_options["mupen64plus-EnableLODEmulation"] = "False";
            resolved.core_options["mupen64plus-MaxTxCacheSize"] = "1500";
            resolved.core_options["mupen64plus-FrameDuping"] = "True";
        }
    } else {
        if (system_id == "psx" && !resolved.core_options.count("beetle_psx_hw_renderer")) {
#if defined(__aarch64__) || defined(__arm__)
            resolved.core_options["beetle_psx_hw_renderer"] = "software";
#else
            resolved.core_options["beetle_psx_hw_renderer"] = "hardware_gl";
#endif
        }
    }

    bool user_set_vsync = false;
    bool user_set_latency = false;
    auto check_user_flat = [&](const Settings& s) {
        if (s.flat.count("vsync")) user_set_vsync = true;
        if (s.flat.count("audio_latency")) user_set_latency = true;
    };

    if (auto it = user_scopes.find("global"); it != user_scopes.end()) { merge_settings(resolved, it->second); check_user_flat(it->second); }
    if (auto it = user_scopes.find(system_id); it != user_scopes.end()) { merge_settings(resolved, it->second); check_user_flat(it->second); }
    std::string rom_base = fs::path(rom_abs).filename().string();
    if (auto it = user_games.find({system_id, rom_base}); it != user_games.end()) {
        merge_settings(resolved, it->second);
        check_user_flat(it->second);
    }

    auto get_flat = [&](const char* k, const char* def = "") -> std::string {
        auto it = resolved.flat.find(k);
        return (it != resolved.flat.end() && !it->second.empty()) ? it->second : std::string(def);
    };

    const std::string core = core_override.empty() ? get_flat("core") : core_override;
    if (core.empty()) {
        err = "no core configured for '" + system_id + "'";
        return false;
    }

    out = PlayerConfig{};
    out.system_id = system_id;
    out.rom_path = rom_abs;
    out.rom_filename = rom_base;
    out.rom_stem = fs::path(rom_abs).stem().string();
    out.core_name = core;
    out.core_so_path = (core[0] == '/') ? core : (core_dir + "/" + core + "_libretro.so");

    out.userdata_dir = userdata;
    out.bios_dir = userdata + "/bios";
    const std::string own = profile_folder(userdata);
    out.saves_dir = own + "/saves/" + system_id;
    out.states_dir = own + "/states/" + system_id;
    // Both PSX cores use the same memory card format, but their save states are incompatible.
    if (system_id == "psx" && fs::path(out.core_so_path).filename() == "pcsx_rearmed_libretro.so") {
        out.states_dir += "/pcsx_rearmed";
    }
    out.screenshots_dir = userdata + "/screenshots";
    out.core_options_dir = userdata + "/system/core-options";
    out.shaders_dir = userdata + "/system/shaders";
    load_user_schemes(userdata + "/system/schemes");
    out.conf_path = user_conf_path;
    out.fonts_dir = env_or("ROMAKASE_FONTS", "/usr/share/fonts/TTF");

    if (auto uit = user_scopes.find("ui"); uit != user_scopes.end()) {
        auto sc = uit->second.flat.find("scheme");
        if (sc != uit->second.flat.end() && !sc->second.empty()) {
            out.scheme_id = sc->second;
        }
    }
    if (auto pit = user_scopes.find("profile"); pit != user_scopes.end()) {
        auto sc = pit->second.flat.find(running_profile() + ".ui.scheme");
        if (sc != pit->second.flat.end() && !sc->second.empty()) out.scheme_id = sc->second;
    }

    out.shader = get_flat("shader", "sharp");
    if (out.shader == "none" || out.shader.empty()) out.shader = "sharp";
    // A person can remove a shader that a setting still names. The game starts without it.
    if (!is_builtin_shader(out.shader) && out.shader[0] != '/' &&
        (!valid_look_id(out.shader) || !fs::exists(shader_source(out.shaders_dir, out.shader), ec))) {
        std::fprintf(stderr, "romakase-configgen: no shader '%s', using sharp\n", out.shader.c_str());
        out.shader = "sharp";
    }

    out.scaling = get_flat("scaling", "integer");
    if (out.scaling != "integer" && out.scaling != "fit" && out.scaling != "stretch") {
        err = "unknown scaling '" + out.scaling + "' (integer, fit, stretch)";
        return false;
    }

    out.aspect = get_flat("aspect", "core");
    if (out.aspect != "core" && out.aspect != "4:3" && out.aspect != "16:9" &&
        out.aspect != "8:7" && out.aspect != "square" && out.aspect != "full") {
        err = "unknown aspect '" + out.aspect + "'";
        return false;
    }

    out.smooth = as_bool(get_flat("smooth", "false"), false);
    out.autosave = as_bool(get_flat("autosave", "true"), true);
    out.rewind = as_bool(get_flat("rewind", "false"), false);
    out.show_fps = as_bool(get_flat("show_fps", "false"), false);
    out.vsync = as_bool(get_flat("vsync", "true"), true);
    out.runahead = std::clamp(as_int(get_flat("runahead", "0"), 0), 0, 4);
    out.audio_latency_ms = std::clamp(as_int(get_flat("audio_latency", handheld ? "64" : "48"), 48), 16, 200);
    out.fast_forward_rate = std::clamp(as_int(get_flat("fast_forward_rate", "4"), 4), 0, 16);
    out.rewind_buffer_mb = std::clamp(as_int(get_flat("rewind_buffer_mb", handheld ? "32" : "64"), 64), 8, 512);
    out.handheld = handheld;
    out.swap_ab_menu = as_bool(env_or("ROMAKASE_SWAP_AB", "0"), false);

    // Graceful migration for users upgrading with legacy `*.retroarch.*` entries in romakase.conf.
    if (!resolved.legacy_ra.empty()) {
        if (auto it = resolved.legacy_ra.find("video_vsync"); it != resolved.legacy_ra.end() && !user_set_vsync) {
            out.vsync = as_bool(it->second, out.vsync);
        }
        if (auto it = resolved.legacy_ra.find("audio_latency"); it != resolved.legacy_ra.end() && !user_set_latency) {
            out.audio_latency_ms = std::clamp(as_int(it->second, out.audio_latency_ms), 16, 200);
        }
    }

    for (const auto& [action, raw_btn] : resolved.hotkeys) {
        std::string btn = lower_str(trim(raw_btn));
        if (!valid_button_name(btn)) {
            err = "unknown hotkey button '" + btn + "' for '" + action + "'";
            return false;
        }
        out.hotkeys[action] = btn.empty() ? "none" : btn;
    }

    out.core_options = resolved.core_options;
    return true;
}

int run_configgen_cli(int argc, char** argv) {
    std::string system_id;
    std::string rom_path;
    bool dry_run = false;
    bool windowed = false;
    int req_w = 1280;
    int req_h = 720;

    for (int i = 1; i < argc; ++i) {
        std::string a = argv[i];
        if (a == "--configgen") continue;
        if ((a == "--system" || a == "-system") && i + 1 < argc) {
            system_id = argv[++i];
        } else if ((a == "--rom" || a == "-rom") && i + 1 < argc) {
            rom_path = argv[++i];
        } else if (a == "--dry-run") {
            dry_run = true;
        } else if (a == "--windowed") {
            windowed = true;
        } else if (a == "--size" && i + 1 < argc) {
            std::sscanf(argv[++i], "%dx%d", &req_w, &req_h);
        } else if (a == "-h" || a == "--help") {
            std::printf("Usage: romakase-configgen --system <sys> --rom <path> [--dry-run] [--windowed]\n");
            return 0;
        }
    }

    if (system_id.empty() || rom_path.empty()) {
        std::fprintf(stderr, "romakase-configgen: --system and --rom are required\n");
        return 2;
    }

    // LÖVE and b2d games start directly, without a libretro core.
    if (is_native_game(rom_path)) {
        return launch_native_game(system_id, rom_path, dry_run);
    }

    PlayerConfig cfg;
    std::string err;
    if (!resolve_player_config(system_id, rom_path, cfg, err)) {
        std::fprintf(stderr, "romakase-configgen: %s\n", err.c_str());
        return 1;
    }
    cfg.windowed = windowed;
    cfg.window_w = req_w;
    cfg.window_h = req_h;

    if (dry_run) {
        print_dry_run(cfg);
        return 0;
    }

    return run_player_with_config(cfg);
}

int run_player_cli(int argc, char** argv) {
    std::string system_id;
    std::string rom_path;
    std::string core_override;
    std::string shader_override;
    bool windowed = false;
    int req_w = 1280;
    int req_h = 720;

    for (int i = 1; i < argc; ++i) {
        std::string a = argv[i];
        if (a == "--play") continue;
        if ((a == "--system" || a == "-system") && i + 1 < argc) {
            system_id = argv[++i];
        } else if ((a == "--rom" || a == "-rom") && i + 1 < argc) {
            rom_path = argv[++i];
        } else if (a == "--core" && i + 1 < argc) {
            core_override = argv[++i];
        } else if (a == "--shader" && i + 1 < argc) {
            shader_override = argv[++i];
        } else if (a == "--windowed") {
            windowed = true;
        } else if (a == "--size" && i + 1 < argc) {
            std::sscanf(argv[++i], "%dx%d", &req_w, &req_h);
        } else if (a == "-h" || a == "--help") {
            std::printf("Usage: romakase-play --system <sys> --rom <path> [--core <so>] [--shader <name>] [--windowed] [--size WxH]\n");
            return 0;
        }
    }

    if (system_id.empty() || rom_path.empty()) {
        std::fprintf(stderr, "romakase-play: --system and --rom are required\n");
        return 2;
    }

    if (is_native_game(rom_path)) {
        return launch_native_game(system_id, rom_path, false);
    }

    PlayerConfig cfg;
    std::string err;
    if (!resolve_player_config(system_id, rom_path, cfg, err, core_override)) {
        std::fprintf(stderr, "romakase-play: %s\n", err.c_str());
        return 1;
    }
    if (!shader_override.empty()) cfg.shader = shader_override;
    cfg.windowed = windowed;
    cfg.window_w = req_w;
    cfg.window_h = req_h;

    return run_player_with_config(cfg);
}

} // namespace rk
