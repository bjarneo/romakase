#include "config.hpp"

#include <cstdio>
#include <filesystem>
#include <fstream>
#include <sstream>

namespace fs = std::filesystem;

namespace rk {

const std::vector<Scheme>& all_schemes() {
    static const std::vector<Scheme> kSchemes = {
        {
            "tokyo-night", "Tokyo Night",
            Color::from_hex(0x1a1b26), Color::from_hex(0xa9b1d6), Color::from_hex(0xc0caf5),
            Color::from_hex(0x565f89), Color::from_hex(0x414868), Color::from_hex(0x7aa2f7),
            Color::from_hex(0x292e42),
        },
        {
            "catppuccin", "Catppuccin",
            Color::from_hex(0x1e1e2e), Color::from_hex(0xcdd6f4), Color::from_hex(0xcdd6f4),
            Color::from_hex(0x6c7086), Color::from_hex(0x585b70), Color::from_hex(0x89b4fa),
            Color::from_hex(0x45475a),
        },
        {
            "gruvbox", "Gruvbox",
            Color::from_hex(0x282828), Color::from_hex(0xd4be98), Color::from_hex(0xd4be98),
            Color::from_hex(0x7c6f64), Color::from_hex(0x665c54), Color::from_hex(0x7daea3),
            Color::from_hex(0x504945),
        },
        {
            "nord", "Nord",
            Color::from_hex(0x2e3440), Color::from_hex(0xd8dee9), Color::from_hex(0xd8dee9),
            Color::from_hex(0x667080), Color::from_hex(0x4c566a), Color::from_hex(0x81a1c1),
            Color::from_hex(0x434c5e),
        },
        {
            "everforest", "Everforest",
            Color::from_hex(0x2d353b), Color::from_hex(0xd3c6aa), Color::from_hex(0xd3c6aa),
            Color::from_hex(0x4f585e), Color::from_hex(0x475258), Color::from_hex(0x7fbbb3),
            Color::from_hex(0x3d484d),
        },
        {
            "kanagawa", "Kanagawa",
            Color::from_hex(0x1f1f28), Color::from_hex(0xdcd7ba), Color::from_hex(0xdcd7ba),
            Color::from_hex(0x727169), Color::from_hex(0x54546d), Color::from_hex(0xdcd7ba),
            Color::from_hex(0x363646),
        },
        {
            "matte-black", "Matte Black",
            Color::from_hex(0x121212), Color::from_hex(0xbebebe), Color::from_hex(0xbebebe),
            Color::from_hex(0x555555), Color::from_hex(0x333333), Color::from_hex(0xe68e0d),
            Color::from_hex(0x2a2a2a),
        },
        {
            "ristretto", "Ristretto",
            Color::from_hex(0x2c2525), Color::from_hex(0xe6d9db), Color::from_hex(0xe6d9db),
            Color::from_hex(0x72696a), Color::from_hex(0x72696a), Color::from_hex(0xf38d70),
            Color::from_hex(0x403e41),
        },
        {
            "retro-82", "Retro 82",
            Color::from_hex(0x05182e), Color::from_hex(0xf6dcac), Color::from_hex(0xf6dcac),
            Color::from_hex(0x3f8f8a), Color::from_hex(0x2a6b78), Color::from_hex(0xfaa968),
            Color::from_hex(0x134e5a),
        },
        {
            "hackerman", "Hackerman",
            Color::from_hex(0x0b0c16), Color::from_hex(0xddf7ff), Color::from_hex(0xddf7ff),
            Color::from_hex(0x6a6e95), Color::from_hex(0x2d3450), Color::from_hex(0x82fb9c),
            Color::from_hex(0x1f253a),
        },
        {
            "lumon", "Lumon",
            Color::from_hex(0x16242d), Color::from_hex(0xd6e2ee), Color::from_hex(0xf2fcff),
            Color::from_hex(0x4d86b0), Color::from_hex(0x304860), Color::from_hex(0x8bc9eb),
            Color::from_hex(0x243d56),
        },
        {
            "ethereal", "Ethereal",
            Color::from_hex(0x060b1e), Color::from_hex(0xffcead), Color::from_hex(0xffcead),
            Color::from_hex(0x6d7db6), Color::from_hex(0x6d7db6), Color::from_hex(0x7d82d9),
            Color::from_hex(0x252e56),
        },
    };
    return kSchemes;
}

int find_scheme_index(const std::string& id) {
    const auto& schemes = all_schemes();
    for (int i = 0; i < static_cast<int>(schemes.size()); ++i) {
        if (schemes[i].id == id) return i;
    }
    return 0;
}

const std::vector<SystemDef>& all_systems() {
    // Primary ring order matches DESIGN.md and Hero.astro; regional aliases follow.
    static const std::vector<SystemDef> kSystems = {
        {"romakase", "Romakase", "sushi-bar", 0.45f, "love", "crt", false,
         {".love"}},
        {"snes", "Super Nintendo", "snes", 0.42f, "snes9x", "crt", false,
         {".sfc", ".smc", ".swc", ".fig", ".bs", ".st", ".zip", ".7z"}},
        {"megadrive", "Mega Drive", "megadrive", 0.42f, "genesis_plus_gx", "crt", false,
         {".md", ".smd", ".gen", ".bin", ".68k", ".sgd", ".zip", ".7z"}},
        {"n64", "Nintendo 64", "n64", 0.42f, "mupen64plus_next", "sharp", false,
         {".z64", ".n64", ".v64", ".ndd", ".zip", ".7z"}},
        {"mastersystem", "Master System", "mastersystem", 0.42f, "genesis_plus_gx", "crt", false,
         {".sms", ".bin", ".sg", ".zip", ".7z"}},
        {"gb", "Game Boy", "gb", 0.50f, "mgba", "lcd", false,
         {".gb", ".dmg", ".zip", ".7z"}},
        {"gamegear", "Game Gear", "gamegear", 0.42f, "genesis_plus_gx", "lcd", false,
         {".gg", ".bin", ".sms", ".zip", ".7z"}},
        {"pcengine", "PC Engine", "pcengine", 0.42f, "mednafen_pce_fast", "crt", false,
         {".pce", ".sgx", ".zip", ".7z"}},
        {"psx", "PlayStation", "psx", 0.42f, "mednafen_psx_hw", "sharp", true,
         {".chd", ".cue", ".m3u", ".pbp", ".iso", ".bin", ".img"}},
        {"gba", "Game Boy Advance", "gba", 0.42f, "mgba", "lcd", false,
         {".gba", ".agb", ".mb", ".bin", ".zip", ".7z"}},
        {"nes", "Nintendo Entertainment System", "nes", 0.42f, "nestopia", "crt", false,
         {".nes", ".unf", ".unif", ".fds", ".zip", ".7z"}},
        {"gbc", "Game Boy Color", "gbc", 0.50f, "mgba", "lcd", false,
         {".gbc", ".gb", ".zip", ".7z"}},
        {"dos", "MS-DOS", "dos", 0.42f, "dosbox_pure", "sharp", false,
         {".zip", ".dosz", ".exe", ".com", ".bat", ".iso", ".chd", ".cue", ".img", ".ima", ".vhd", ".m3u", ".m3u8"}},
        {"c64", "Commodore 64", "c64", 0.42f, "vice_x64", "crt", false,
         {".d64", ".d71", ".d81", ".g64", ".t64", ".tap", ".prg", ".p00", ".crt", ".m3u", ".zip", ".7z"}},
        {"amiga", "Amiga", "amiga", 0.42f, "puae2021", "crt", false,
         {".adf", ".adz", ".dms", ".fdi", ".hdf", ".hdz", ".lha", ".cue", ".ccd", ".iso", ".chd", ".m3u", ".uae",
          ".zip", ".7z"}},

        // Regional and add-on folders from config/defaults.yml
        {"sfc", "Super Famicom", "sfc", 0.42f, "snes9x", "crt", false,
         {".sfc", ".smc", ".swc", ".fig", ".bs", ".st", ".zip", ".7z"}},
        {"famicom", "Famicom", "famicom", 0.42f, "nestopia", "crt", false,
         {".nes", ".unf", ".unif", ".fds", ".zip", ".7z"}},
        {"fds", "Famicom Disk System", "fds", 0.42f, "nestopia", "crt", false,
         {".fds", ".nes", ".zip", ".7z"}},
        {"sg-1000", "SG-1000", "sg-1000", 0.42f, "genesis_plus_gx", "crt", false,
         {".sg", ".sc", ".sf7", ".bin", ".zip", ".7z"}},
        {"genesis", "Sega Genesis", "genesis", 0.42f, "genesis_plus_gx", "crt", false,
         {".md", ".smd", ".gen", ".bin", ".68k", ".sgd", ".zip", ".7z"}},
        {"segacd", "Sega CD", "segacd", 0.42f, "genesis_plus_gx", "crt", true,
         {".chd", ".cue", ".iso", ".m3u"}},
        {"megacd", "Mega-CD", "megacd", 0.42f, "genesis_plus_gx", "crt", true,
         {".chd", ".cue", ".iso", ".m3u"}},
        {"pcenginecd", "PC Engine CD", "pcenginecd", 0.42f, "mednafen_pce_fast", "crt", true,
         {".chd", ".cue", ".ccd", ".m3u"}},
        {"tg16", "TurboGrafx-16", "tg16", 0.42f, "mednafen_pce_fast", "crt", false,
         {".pce", ".sgx", ".zip", ".7z"}},
        {"tg-cd", "TurboGrafx-CD", "tg-cd", 0.42f, "mednafen_pce_fast", "crt", true,
         {".chd", ".cue", ".ccd", ".m3u"}},
    };
    return kSystems;
}

size_t conf_separator(const std::string& line) {
    const size_t eq = line.find('=');
    const size_t game = line.find("[\"");
    if (game == std::string::npos || game > eq) return eq;
    const size_t end = line.find("\"].", game + 2);
    return end == std::string::npos ? eq : line.find('=', end);
}

static std::string trim(const std::string& s) {
    size_t a = 0;
    while (a < s.size() && (s[a] == ' ' || s[a] == '\t' || s[a] == '\r' || s[a] == '\n')) ++a;
    size_t b = s.size();
    while (b > a && (s[b - 1] == ' ' || s[b - 1] == '\t' || s[b - 1] == '\r' || s[b - 1] == '\n')) --b;
    return s.substr(a, b - a);
}

static bool split_conf_line(const std::string& raw, std::string& out_key, std::string& out_val) {
    std::string line = trim(raw);
    if (line.empty() || line[0] == '#') return false;
    size_t eq = conf_separator(line);
    if (eq == std::string::npos) return false;
    out_key = trim(line.substr(0, eq));
    out_val = trim(line.substr(eq + 1));
    if (out_val.size() >= 2 && out_val.front() == out_val.back() &&
        (out_val.front() == '"' || out_val.front() == '\'')) {
        out_val = out_val.substr(1, out_val.size() - 2);
    }
    return !out_key.empty();
}

std::string RomakaseConf::make_full_key(const std::string& scope, const std::string& game, const std::string& key) {
    if (game.empty()) return scope + "." + key;
    return scope + "[\"" + game + "\"]." + key;
}

bool RomakaseConf::load(const std::string& path) {
    lines_.clear();
    values_.clear();
    std::ifstream in(path);
    if (!in) return false;
    std::string line;
    while (std::getline(in, line)) {
        lines_.push_back(line);
        std::string k, v;
        if (split_conf_line(line, k, v)) {
            values_[k] = v;
        }
    }
    return true;
}

bool RomakaseConf::save(const std::string& path) const {
    std::error_code ec;
    fs::path p(path);
    if (p.has_parent_path()) fs::create_directories(p.parent_path(), ec);
    std::string tmp = path + ".tmp";
    {
        std::ofstream out(tmp, std::ios::trunc);
        if (!out) return false;
        for (const auto& line : lines_) {
            out << line << '\n';
        }
        if (!out.good()) return false;
    }
    fs::rename(tmp, path, ec);
    return !ec;
}

std::string RomakaseConf::get(const std::string& scope, const std::string& game, const std::string& key) const {
    auto it = values_.find(make_full_key(scope, game, key));
    return it == values_.end() ? std::string{} : it->second;
}

void RomakaseConf::set(const std::string& scope, const std::string& game, const std::string& key, const std::string& value) {
    std::string full = make_full_key(scope, game, key);
    values_[full] = value;
    std::string formatted = full + "=" + value;
    int last_match = -1;
    for (int i = 0; i < static_cast<int>(lines_.size()); ++i) {
        std::string k, v;
        if (split_conf_line(lines_[i], k, v) && k == full) {
            last_match = i;
        }
    }
    if (last_match >= 0) {
        lines_[last_match] = formatted;
    } else {
        lines_.push_back(formatted);
    }
}

void RomakaseConf::remove(const std::string& scope, const std::string& game, const std::string& key) {
    std::string full = make_full_key(scope, game, key);
    values_.erase(full);
    std::vector<std::string> kept;
    kept.reserve(lines_.size());
    for (const auto& line : lines_) {
        std::string k, v;
        if (split_conf_line(line, k, v) && k == full) continue;
        kept.push_back(line);
    }
    lines_ = std::move(kept);
}

// --- Minimal JSON persistence for UserState ---

static std::string json_escape(const std::string& s) {
    std::string out;
    out.reserve(s.size() + 8);
    for (unsigned char c : s) {
        switch (c) {
            case '"': out += "\\\""; break;
            case '\\': out += "\\\\"; break;
            case '\n': out += "\\n"; break;
            case '\r': out += "\\r"; break;
            case '\t': out += "\\t"; break;
            default:
                if (c < 0x20) {
                    char buf[8];
                    std::snprintf(buf, sizeof(buf), "\\u%04x", c);
                    out += buf;
                } else {
                    out.push_back(static_cast<char>(c));
                }
        }
    }
    return out;
}

struct JsonCursor {
    const std::string& src;
    size_t pos = 0;

    void skip_ws() {
        while (pos < src.size() && (src[pos] == ' ' || src[pos] == '\t' || src[pos] == '\r' || src[pos] == '\n')) {
            ++pos;
        }
    }
    bool consume(char c) {
        skip_ws();
        if (pos < src.size() && src[pos] == c) {
            ++pos;
            return true;
        }
        return false;
    }
    bool parse_string(std::string& out) {
        skip_ws();
        if (pos >= src.size() || src[pos] != '"') return false;
        ++pos;
        out.clear();
        while (pos < src.size()) {
            char c = src[pos++];
            if (c == '"') return true;
            if (c == '\\' && pos < src.size()) {
                char e = src[pos++];
                switch (e) {
                    case '"': out.push_back('"'); break;
                    case '\\': out.push_back('\\'); break;
                    case '/': out.push_back('/'); break;
                    case 'n': out.push_back('\n'); break;
                    case 'r': out.push_back('\r'); break;
                    case 't': out.push_back('\t'); break;
                    default: out.push_back(e); break;
                }
            } else {
                out.push_back(c);
            }
        }
        return false;
    }
    bool parse_int64(std::int64_t& out) {
        skip_ws();
        size_t start = pos;
        if (pos < src.size() && src[pos] == '-') ++pos;
        while (pos < src.size() && src[pos] >= '0' && src[pos] <= '9') ++pos;
        if (pos == start) return false;
        try {
            out = std::stoll(src.substr(start, pos - start));
            return true;
        } catch (...) {
            return false;
        }
    }
    bool parse_bool(bool& out) {
        skip_ws();
        if (src.compare(pos, 4, "true") == 0) {
            pos += 4;
            out = true;
            return true;
        }
        if (src.compare(pos, 5, "false") == 0) {
            pos += 5;
            out = false;
            return true;
        }
        return false;
    }
    void skip_value() {
        skip_ws();
        if (pos >= src.size()) return;
        char c = src[pos];
        if (c == '"') {
            std::string dummy;
            parse_string(dummy);
        } else if (c == '{') {
            ++pos;
            while (pos < src.size() && !consume('}')) {
                std::string k;
                if (!parse_string(k)) break;
                consume(':');
                skip_value();
                consume(',');
            }
        } else if (c == '[') {
            ++pos;
            while (pos < src.size() && !consume(']')) {
                skip_value();
                consume(',');
            }
        } else {
            while (pos < src.size() && src[pos] != ',' && src[pos] != '}' && src[pos] != ']') ++pos;
        }
    }
};

std::string UserState::game_key(const std::string& system_id, const std::string& filename) {
    return system_id + "/" + filename;
}

bool UserState::load(const std::string& path) {
    last_system.clear();
    games.clear();
    std::ifstream in(path);
    if (!in) return false;
    std::ostringstream ss;
    ss << in.rdbuf();
    std::string content = ss.str();

    JsonCursor cur{content, 0};
    if (!cur.consume('{')) return false;
    while (cur.pos < content.size() && !cur.consume('}')) {
        std::string key;
        if (!cur.parse_string(key) || !cur.consume(':')) break;
        if (key == "last_system") {
            cur.parse_string(last_system);
        } else if (key == "games") {
            if (cur.consume('{')) {
                while (cur.pos < content.size() && !cur.consume('}')) {
                    std::string gkey;
                    if (!cur.parse_string(gkey) || !cur.consume(':')) break;
                    GameState st;
                    if (cur.consume('{')) {
                        while (cur.pos < content.size() && !cur.consume('}')) {
                            std::string f;
                            if (!cur.parse_string(f) || !cur.consume(':')) break;
                            if (f == "last_played") {
                                cur.parse_int64(st.last_played);
                            } else if (f == "play_count") {
                                std::int64_t n = 0;
                                if (cur.parse_int64(n)) st.play_count = static_cast<int>(n);
                            } else if (f == "favorite") {
                                cur.parse_bool(st.favorite);
                            } else if (f == "kids") {
                                bool kids = false;
                                if (cur.parse_bool(kids)) st.kids = kids;
                            } else {
                                cur.skip_value();
                            }
                            cur.consume(',');
                        }
                    } else {
                        cur.skip_value();
                    }
                    games[gkey] = st;
                    cur.consume(',');
                }
            }
        } else {
            cur.skip_value();
        }
        cur.consume(',');
    }
    return true;
}

bool UserState::save(const std::string& path) const {
    std::error_code ec;
    fs::path p(path);
    if (p.has_parent_path()) fs::create_directories(p.parent_path(), ec);
    std::string tmp = path + ".tmp";
    {
        std::ofstream out(tmp, std::ios::trunc);
        if (!out) return false;
        out << "{\n";
        out << "  \"last_system\": \"" << json_escape(last_system) << "\",\n";
        out << "  \"games\": {\n";
        bool first = true;
        for (const auto& [k, st] : games) {
            if (!first) out << ",\n";
            first = false;
            out << "    \"" << json_escape(k) << "\": {\"last_played\": " << st.last_played
                << ", \"play_count\": " << st.play_count
                << ", \"favorite\": " << (st.favorite ? "true" : "false");
            if (st.kids) out << ", \"kids\": " << (*st.kids ? "true" : "false");
            out << "}";
        }
        out << "\n  }\n}\n";
        if (!out.good()) return false;
    }
    fs::rename(tmp, path, ec);
    return !ec;
}

GameState UserState::get_game(const std::string& system_id, const std::string& filename) const {
    auto it = games.find(game_key(system_id, filename));
    return it == games.end() ? GameState{} : it->second;
}

void UserState::record_play(const std::string& system_id, const std::string& filename, std::int64_t timestamp) {
    auto& st = games[game_key(system_id, filename)];
    st.last_played = timestamp;
    st.play_count += 1;
}

std::string format_relative_time(std::int64_t epoch_seconds, std::int64_t now_seconds) {
    if (epoch_seconds <= 0) return "new";
    std::int64_t diff = now_seconds - epoch_seconds;
    if (diff < 60) return "just now";
    if (diff < 3600) {
        std::int64_t m = diff / 60;
        return std::to_string(m) + (m == 1 ? " min ago" : " mins ago");
    }
    if (diff < 86400) {
        std::int64_t h = diff / 3600;
        return std::to_string(h) + (h == 1 ? " hour ago" : " hours ago");
    }
    std::int64_t d = diff / 86400;
    if (d < 30) return std::to_string(d) + (d == 1 ? " day ago" : " days ago");
    std::int64_t mo = d / 30;
    if (mo < 12) return std::to_string(mo) + (mo == 1 ? " month ago" : " months ago");
    std::int64_t y = d / 365;
    return std::to_string(y) + (y == 1 ? " year ago" : " years ago");
}

} // namespace rk
