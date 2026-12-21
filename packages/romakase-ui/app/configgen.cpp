#include "configgen.hpp"

#include <algorithm>
#include <cctype>
#include <cstdio>
#include <cstdlib>
#include <filesystem>
#include <fstream>
#include <map>
#include <string>
#include <unistd.h>
#include <unordered_map>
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

std::string ra_bool(bool b) {
    return b ? "true" : "false";
}

struct Settings {
    std::map<std::string, std::string> flat;      // shader, scaling, aspect, core, ...
    std::map<std::string, std::string> hotkeys;   // enable, exit, menu, ...
    std::map<std::string, std::string> retroarch; // verbatim retroarch options
};

void apply_kv(Settings& dst, const std::string& dotted, const std::string& val) {
    if (dotted.rfind("hotkeys.", 0) == 0) {
        dst.hotkeys[dotted.substr(8)] = val;
    } else if (dotted.rfind("retroarch.", 0) == 0) {
        dst.retroarch[dotted.substr(10)] = val;
    } else {
        dst.flat[dotted] = val;
    }
}

void merge_settings(Settings& dst, const Settings& src) {
    for (const auto& [k, v] : src.flat) dst.flat[k] = v;
    for (const auto& [k, v] : src.hotkeys) dst.hotkeys[k] = v;
    for (const auto& [k, v] : src.retroarch) dst.retroarch[k] = v;
}

// Lightweight parser for /usr/share/romakase/defaults.yml.
bool load_defaults_yml(const std::string& path,
                       Settings& out_global,
                       std::map<std::string, Settings>& out_systems) {
    std::ifstream in(path);
    if (!in) return false;

    std::string top_section;  // "global" or "systems"
    std::string sub_section;  // "hotkeys", "retroarch", or system name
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
            continue;
        }

        if (top_section == "global") {
            if (indent == 2) {
                if (val.empty()) {
                    sub_section = key;
                } else {
                    sub_section.clear();
                    out_global.flat[key] = unquote(val);
                }
            } else if (indent >= 4 && !sub_section.empty()) {
                if (sub_section == "hotkeys") {
                    out_global.hotkeys[key] = unquote(val);
                } else if (sub_section == "retroarch") {
                    out_global.retroarch[key] = unquote(val);
                }
            }
        } else if (top_section == "systems") {
            if (indent == 2) {
                sub_section = key;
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
            } else if (indent >= 4 && !sub_section.empty()) {
                apply_kv(out_systems[sub_section], key, unquote(val));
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
        size_t eq = line.find('=');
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

bool build_retroarch_plan(
    const std::string& system_id,
    const std::string& rom_input,
    std::map<std::string, std::string>& out_cfg,
    std::string& out_core_so,
    std::string& out_shader,
    std::string& out_rom_abs,
    std::string& err) {
    const std::string defaults_path = env_or("ROMAKASE_DEFAULTS", "/usr/share/romakase/defaults.yml");
    const std::string user_conf_path = env_or("ROMAKASE_CONF", "/userdata/system/romakase.conf");
    const std::string userdata = env_or("ROMAKASE_USERDATA", "/userdata");
    const std::string core_dir = "/usr/lib/libretro";

    std::error_code ec;
    fs::path rom_p = fs::absolute(rom_input, ec);
    out_rom_abs = ec ? rom_input : rom_p.string();
    if (!fs::exists(out_rom_abs, ec)) {
        err = "ROM not found: " + out_rom_abs;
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

    Settings resolved = global_def;
    merge_settings(resolved, sit->second);
    if (as_bool(env_or("ROMAKASE_HANDHELD", "0"), false)) {
        // Handheld GPUs (e.g. Mali-G31 Panfrost) stall on glFinish hard sync and
        // multi-tap CRT shaders; use fast defaults that romakase.conf can still override.
        resolved.flat["shader"] = "sharp";
        resolved.retroarch["video_hard_sync"] = "false";
        resolved.retroarch["video_threaded"] = "true";
        resolved.retroarch["audio_latency"] = "64";
    }
    if (auto it = user_scopes.find("global"); it != user_scopes.end()) merge_settings(resolved, it->second);
    if (auto it = user_scopes.find(system_id); it != user_scopes.end()) merge_settings(resolved, it->second);
    std::string rom_base = fs::path(out_rom_abs).filename().string();
    if (auto it = user_games.find({system_id, rom_base}); it != user_games.end()) {
        merge_settings(resolved, it->second);
    }

    auto get_flat = [&](const char* k, const char* def = "") -> std::string {
        auto it = resolved.flat.find(k);
        return (it != resolved.flat.end() && !it->second.empty()) ? it->second : std::string(def);
    };

    std::string core = get_flat("core");
    if (core.empty()) {
        err = "no core configured for '" + system_id + "'";
        return false;
    }
    out_core_so = (!core.empty() && core[0] == '/') ? core : (core_dir + "/" + core + "_libretro.so");

    out_cfg.clear();
    for (const auto& [k, v] : resolved.retroarch) {
        out_cfg[k] = v;
    }
    if (env_or("ROMAKASE_DISPLAY", "") == "cage" && out_cfg["video_driver"] == "vulkan") {
#if defined(__aarch64__) || defined(__arm__)
        out_cfg["video_driver"] = env_or("ROMAKASE_RA_VIDEO_DRIVER", "gl");
#else
        out_cfg["video_driver"] = env_or("ROMAKASE_RA_VIDEO_DRIVER", "glcore");
#endif
    }
    const bool use_glsl = (out_cfg["video_driver"] == "gl");
    const std::string shader_dir = use_glsl
        ? "/usr/share/libretro/shaders"
        : "/usr/share/libretro/shaders/shaders_slang";
    const std::string shader_ext = use_glsl ? ".glslp" : ".slangp";

    std::string saves = userdata + "/saves/" + system_id;
    std::string states = userdata + "/states/" + system_id;
    std::string ra_home = userdata + "/system/retroarch";

    out_cfg["system_directory"] = userdata + "/bios";
    out_cfg["savefile_directory"] = saves;
    out_cfg["savestate_directory"] = states;
    out_cfg["screenshot_directory"] = userdata + "/screenshots";
    out_cfg["core_options_path"] = ra_home + "/retroarch-core-options.cfg";
    out_cfg["input_remapping_directory"] = ra_home + "/remaps";
    out_cfg["rgui_config_directory"] = ra_home + "/config";
    out_cfg["libretro_directory"] = core_dir;
    out_cfg["libretro_info_path"] = "/usr/share/libretro/info";
    out_cfg["video_shader_dir"] = shader_dir;

    bool autosave = as_bool(get_flat("autosave", "true"), true);
    out_cfg["savestate_auto_save"] = ra_bool(autosave);
    out_cfg["savestate_auto_load"] = ra_bool(autosave);
    out_cfg["rewind_enable"] = ra_bool(as_bool(get_flat("rewind", "false"), false));
    out_cfg["fps_show"] = ra_bool(as_bool(get_flat("show_fps", "false"), false));
    out_cfg["video_smooth"] = ra_bool(as_bool(get_flat("smooth", "false"), false));

    int runahead = 0;
    try { runahead = std::stoi(get_flat("runahead", "0")); } catch (...) { runahead = 0; }
    out_cfg["run_ahead_enabled"] = ra_bool(runahead > 0);
    out_cfg["run_ahead_frames"] = std::to_string(std::max(runahead, 1));

    static const std::unordered_map<std::string, int> kAspect = {
        {"4:3", 0}, {"16:9", 1}, {"8:7", 15}, {"square", 21}, {"core", 22}, {"full", 24},
    };
    std::string scaling = get_flat("scaling", "integer");
    std::string aspect = get_flat("aspect", "core");
    if (scaling != "integer" && scaling != "fit" && scaling != "stretch") {
        err = "unknown scaling '" + scaling + "' (integer, fit, stretch)";
        return false;
    }
    if (!kAspect.count(aspect)) {
        err = "unknown aspect '" + aspect + "'";
        return false;
    }
    out_cfg["video_scale_integer"] = ra_bool(scaling == "integer");
    out_cfg["aspect_ratio_index"] = std::to_string(kAspect.at(scaling == "stretch" ? "full" : aspect));

    // RetroPad -> SDL GameController default mapping for players 1..4
    static const std::pair<const char*, const char*> kPadBtns[] = {
        {"b", "0"}, {"a", "1"}, {"y", "2"}, {"x", "3"}, {"select", "4"}, {"start", "6"},
        {"l3", "7"}, {"r3", "8"}, {"l", "9"}, {"r", "10"},
        {"up", "11"}, {"down", "12"}, {"left", "13"}, {"right", "14"},
    };
    static const std::pair<const char*, const char*> kPadAxes[] = {
        {"l2", "+4"}, {"r2", "+5"},
        {"l_x_plus", "+0"}, {"l_x_minus", "-0"}, {"l_y_plus", "+1"}, {"l_y_minus", "-1"},
        {"r_x_plus", "+2"}, {"r_x_minus", "-2"}, {"r_y_plus", "+3"}, {"r_y_minus", "-3"},
    };
    for (int p = 1; p <= 4; ++p) {
        std::string pref = "input_player" + std::to_string(p) + "_";
        for (const auto& [b, idx] : kPadBtns) out_cfg.emplace(pref + b + "_btn", idx);
        for (const auto& [a, val] : kPadAxes) out_cfg.emplace(pref + a + "_axis", val);
    }

    static const std::unordered_map<std::string, int> kButtons = {
        {"south", 0}, {"a", 0}, {"east", 1}, {"b", 1}, {"west", 2}, {"x", 2}, {"north", 3}, {"y", 3},
        {"select", 4}, {"back", 4}, {"guide", 5}, {"home", 5}, {"start", 6},
        {"l3", 7}, {"r3", 8}, {"l1", 9}, {"r1", 10},
        {"dpad_up", 11}, {"dpad_down", 12}, {"dpad_left", 13}, {"dpad_right", 14},
    };
    static const std::unordered_map<int, const char*> kKeyboard = {
        {0, "z"}, {1, "x"}, {2, "a"}, {3, "s"}, {4, "rshift"}, {6, "enter"},
        {9, "q"}, {10, "w"}, {11, "up"}, {12, "down"}, {13, "left"}, {14, "right"},
    };
    static const std::pair<const char*, const char*> kHotkeyKeys[] = {
        {"enable", "input_enable_hotkey_btn"},
        {"exit", "input_exit_emulator_btn"},
        {"menu", "input_menu_toggle_btn"},
        {"save_state", "input_save_state_btn"},
        {"load_state", "input_load_state_btn"},
        {"state_slot_up", "input_state_slot_increase_btn"},
        {"state_slot_down", "input_state_slot_decrease_btn"},
        {"fast_forward", "input_toggle_fast_forward_btn"},
        {"rewind", "input_rewind_btn"},
        {"screenshot", "input_screenshot_btn"},
        {"pause", "input_pause_toggle_btn"},
    };

    for (const auto& [action, ra_key] : kHotkeyKeys) {
        std::string btn = lower_str(trim(resolved.hotkeys.count(action) ? resolved.hotkeys[action] : ""));
        std::string kb_key = ra_key;
        if (kb_key.size() > 4 && kb_key.substr(kb_key.size() - 4) == "_btn") {
            kb_key.resize(kb_key.size() - 4);
        }
        if (btn.empty() || btn == "none") {
            out_cfg[ra_key] = "nul";
            out_cfg[kb_key] = "nul";
        } else if (auto it = kButtons.find(btn); it != kButtons.end()) {
            out_cfg[ra_key] = std::to_string(it->second);
            auto kit = kKeyboard.find(it->second);
            out_cfg[kb_key] = kit != kKeyboard.end() ? kit->second : "nul";
        } else {
            err = "unknown hotkey button '" + btn + "' for '" + action + "'";
            return false;
        }
    }

    std::string shader_name = get_flat("shader", "sharp");
    out_shader.clear();
    if (shader_name == "crt") {
        out_shader = shader_dir + "/crt/crt-easymode" + shader_ext;
    } else if (shader_name == "lcd") {
        out_shader = shader_dir + "/handheld/lcd3x" + shader_ext;
    } else if (shader_name == "sharp" || shader_name == "none" || shader_name.empty()) {
        out_shader.clear();
    } else if (shader_name[0] == '/') {
        out_shader = shader_name;
    } else {
        err = "unknown shader '" + shader_name + "'";
        return false;
    }
    out_cfg["video_shader_enable"] = ra_bool(!out_shader.empty());
    return true;
}

bool write_ra_cfg(const std::map<std::string, std::string>& cfg, const std::string& path) {
    std::string tmp = path + ".tmp";
    {
        std::ofstream out(tmp, std::ios::trunc);
        if (!out) return false;
        out << "# Generated by romakase-configgen. Do not edit; use /userdata/system/romakase.conf.\n";
        for (const auto& [k, v] : cfg) {
            out << k << " = \"";
            for (char c : v) {
                if (c == '"') out << "\\\"";
                else out << c;
            }
            out << "\"\n";
        }
        if (!out.good()) return false;
    }
    std::error_code ec;
    fs::rename(tmp, path, ec);
    return !ec;
}

int execute_configgen(const std::string& system_id, const std::string& rom_path, bool dry_run) {
    // LÖVE 2D games (.love) launch directly via the native love runtime.
    {
        std::string ext = lower_str(fs::path(rom_path).extension().string());
        if (ext == ".love") {
            std::error_code ec;
            std::string rom_abs = fs::weakly_canonical(rom_path, ec).string();
            if (ec || rom_abs.empty()) rom_abs = fs::absolute(rom_path, ec).string();
            if (!fs::exists(rom_abs, ec)) {
                std::fprintf(stderr, "romakase-configgen: game not found: %s\n", rom_abs.c_str());
                return 1;
            }
            if (dry_run) {
                std::printf("# love %s\n", rom_abs.c_str());
                return 0;
            }
            const std::string userdata = env_or("ROMAKASE_USERDATA", "/userdata");
            std::string love_save = userdata + "/saves/" + system_id;
            fs::create_directories(love_save, ec);
            setenv("XDG_DATA_HOME", love_save.c_str(), 1);
            char* argv[] = {const_cast<char*>("love"), const_cast<char*>(rom_abs.c_str()), nullptr};
            execvp("love", argv);
            std::perror("romakase-configgen: exec love failed");
            return 127;
        }
    }

    std::map<std::string, std::string> cfg;
    std::string core_so, shader, rom_abs, err;
    if (!build_retroarch_plan(system_id, rom_path, cfg, core_so, shader, rom_abs, err)) {
        std::fprintf(stderr, "romakase-configgen: %s\n", err.c_str());
        return 1;
    }

    const std::string out_cfg_path = env_or("ROMAKASE_RA_CFG", "/tmp/retroarch-romakase.cfg");

    std::vector<std::string> cmd = {"retroarch", "-L", core_so, "--appendconfig", out_cfg_path};
    if (!shader.empty()) {
        cmd.push_back("--set-shader");
        cmd.push_back(shader);
    }
    cmd.push_back(rom_abs);

    if (dry_run) {
        for (const auto& [k, v] : cfg) {
            std::printf("%s = \"%s\"\n", k.c_str(), v.c_str());
        }
        std::printf("#");
        for (const auto& arg : cmd) std::printf(" %s", arg.c_str());
        std::printf("\n");
        return 0;
    }

    std::error_code ec;
    if (!fs::exists(core_so, ec)) {
        std::fprintf(stderr, "romakase-configgen: core not installed: %s\n", core_so.c_str());
        return 1;
    }
    if (!shader.empty() && !fs::exists(shader, ec)) {
        std::fprintf(stderr, "romakase-configgen: shader missing, running without: %s\n", shader.c_str());
        cmd = {"retroarch", "-L", core_so, "--appendconfig", out_cfg_path, rom_abs};
        cfg["video_shader_enable"] = "false";
    }

    for (const char* dir_key : {"savefile_directory", "savestate_directory", "screenshot_directory",
                                "input_remapping_directory", "rgui_config_directory"}) {
        fs::create_directories(cfg[dir_key], ec);
    }

    if (!write_ra_cfg(cfg, out_cfg_path)) {
        std::fprintf(stderr, "romakase-configgen: cannot write %s\n", out_cfg_path.c_str());
        return 1;
    }

    std::vector<char*> argv;
    argv.reserve(cmd.size() + 1);
    for (auto& s : cmd) argv.push_back(s.data());
    argv.push_back(nullptr);
    execvp("retroarch", argv.data());
    std::perror("romakase-configgen: exec retroarch failed");
    return 127;
}

} // namespace

int run_configgen_cli(int argc, char** argv) {
    std::string system_id;
    std::string rom_path;
    bool dry_run = false;

    for (int i = 1; i < argc; ++i) {
        std::string a = argv[i];
        if (a == "--configgen") continue;
        if ((a == "--system" || a == "-system") && i + 1 < argc) {
            system_id = argv[++i];
        } else if ((a == "--rom" || a == "-rom") && i + 1 < argc) {
            rom_path = argv[++i];
        } else if (a == "--dry-run") {
            dry_run = true;
        } else if (a == "-h" || a == "--help") {
            std::printf("Usage: romakase-configgen --system <sys> --rom <path> [--dry-run]\n");
            return 0;
        }
    }

    if (system_id.empty() || rom_path.empty()) {
        std::fprintf(stderr, "romakase-configgen: --system and --rom are required\n");
        return 2;
    }
    return execute_configgen(system_id, rom_path, dry_run);
}

[[noreturn]] void exec_configgen_game(const std::string& system_id, const std::string& rom_path) {
    int rc = execute_configgen(system_id, rom_path, false);
    _exit(rc);
}

} // namespace rk
