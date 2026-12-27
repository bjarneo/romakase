#include "config.hpp"
#include "avatars.hpp"
#include "json.hpp"

#include <cstdlib>
#include <algorithm>
#include <filesystem>
#include <fstream>
#include <sstream>

namespace fs = std::filesystem;

namespace rk {

// The first scheme is the default. The colours come from the Omarchy themes of
// Pristine and from the themes that Omarchy ships.
static const std::vector<Scheme>& builtin_schemes() {
    static constexpr struct {
        const char *id, *label;
        uint32_t bg, fg, bright_fg, dark_fg, muted, accent, selection;
    } kPalettes[] = {
        // Dark schemes
        {"romakase", "Romakase", 0x0e1f1b, 0xdfe5dc, 0xf8faf6, 0x8b9b92, 0x3a564d, 0xff6b4a, 0x29463e},
        {"amber-console", "Amber Console", 0x100600, 0xff6c0a, 0xffa86d, 0xdd5800, 0xdd5800, 0xffa86d, 0x542303},
        {"ayu-dark", "Ayu Dark", 0x0b0e14, 0xbfbdb6, 0xd0cfca, 0x737372, 0x515253, 0xffb454, 0x253340},
        {"ayu-mirage", "Ayu Mirage", 0x1f2430, 0xcccac2, 0xdad8d2, 0x838485, 0x626569, 0xffcc66, 0x343f4c},
        {"catppuccin", "Catppuccin", 0x1e1e2e, 0xcdd6f4, 0xcdd6f4, 0x6c7086, 0x585b70, 0x89b4fa, 0x45475a},
        {"darcula", "Darcula", 0x2b2b2b, 0xacb9c8, 0xc0cad5, 0x747c85, 0x5c6267, 0xffa657, 0x414956},
        {"dracula", "Dracula", 0x282a36, 0xf8f8f2, 0xfafaf6, 0xa1a1a3, 0x797a7f, 0xbd93f9, 0x44475a},
        {"ethereal", "Ethereal", 0x060b1e, 0xffcead, 0xffcead, 0x6d7db6, 0x6d7db6, 0x7d82d9, 0x252e56},
        {"ethereal-dark", "Ethereal Dark", 0x060b1e, 0xffcead, 0xffe3d0, 0x6d7db6, 0x7082bd, 0x7d82d9, 0x252e56},
        {"everforest", "Everforest", 0x2d353b, 0xd3c6aa, 0xd3c6aa, 0x777e83, 0x475258, 0x7fbbb3, 0x3d484d},
        {"evergreen-dark", "Evergreen Dark", 0x101913, 0xa1af9c, 0xb9c3b5, 0x798375, 0x4a684a, 0x4a9a68, 0x28302b},
        {"fire-goat-dark", "Fire Goat Dark", 0x181112, 0xf0dfc9, 0xf4e8d8, 0x95887c, 0x6c6159, 0xefc174, 0x493131},
        {"github-dark", "GitHub Dark", 0x0d1117, 0xe6edf3, 0xedf2f6, 0x8b9197, 0x62676d, 0x58a6ff, 0x264466},
        {"gruvbox", "Gruvbox", 0x282828, 0xd4be98, 0xd4be98, 0x7c6f64, 0x665c54, 0x7daea3, 0x504945},
        {"hackerman", "Hackerman", 0x0b0c16, 0xddf7ff, 0xddf7ff, 0x6a6e95, 0x2d3450, 0x82fb9c, 0x1f253a},
        {"horizon", "Horizon", 0x1c1e26, 0xd5d8da, 0xe0e3e4, 0x878a8e, 0x64676c, 0xe95678, 0x36394a},
        {"kanagawa", "Kanagawa", 0x1f1f28, 0xdcd7ba, 0xdcd7ba, 0x727169, 0x54546d, 0xdcd7ba, 0x363646},
        {"kanagawa-dragon", "Kanagawa Dragon", 0x181616, 0xc5c9c5, 0xdcd7ba, 0xa6a69c, 0x625e5a, 0x658594, 0x282727},
        {"lumon", "Lumon", 0x16242d, 0xd6e2ee, 0xf2fcff, 0x4d86b0, 0x304860, 0x8bc9eb, 0x243d56},
        {"material-ocean", "Material Ocean", 0x0f111a, 0xb2ccd6, 0xc7dae1, 0x6e7d87, 0x4f5a63, 0x89ddff, 0x273446},
        {"matte-black", "Matte Black", 0x121212, 0xbebebe, 0xbebebe, 0x555555, 0x333333, 0xe68e0d, 0x2a2a2a},
        {"monokai", "Monokai", 0x0a1220, 0xf0f2f5, 0xffffff, 0xb3bdcc, 0x555c65, 0x78dce8, 0x555c65},
        {"night-owl", "Night Owl", 0x011627, 0xd6deeb, 0xe1e7f0, 0x7d8a99, 0x546473, 0x82aaff, 0x1d3b53},
        {"nord", "Nord", 0x2e3440, 0xe5e9f0, 0xeceff4, 0x5e81ac, 0x4c566a, 0x88c0d0, 0x434c5e},
        {"one-dark", "One Dark", 0x282c34, 0xb3b9c5, 0xc2c7d0, 0x747a85, 0x5b606a, 0x61afef, 0x3e4451},
        {"palenight", "Palenight", 0x292d3e, 0xc8d3f5, 0xd7dff8, 0x858da8, 0x676e85, 0xc792ea, 0x414863},
        {"poimandres", "Poimandres", 0x1b1e28, 0xe4f0fb, 0xebf4fc, 0x9098a2, 0x69707a, 0x5de4c7, 0x303340},
        {"retro-82", "Retro 82", 0x05182e, 0xf6dcac, 0xf6dcac, 0x3f8f8a, 0x2a6b78, 0xfaa968, 0x134e5a},
        {"ristretto", "Ristretto", 0x2c2525, 0xe6d9db, 0xe6d9db, 0x72696a, 0x72696a, 0xf38d70, 0x403e41},
        {"romance", "Romance", 0x1b111c, 0xf6e3e6, 0xfff5ef, 0xb993a6, 0xa17c91, 0xff8baa, 0x53243d},
        {"rose-pine", "Rosé Pine", 0x191724, 0xe0def4, 0xe8e7f7, 0x8c8a9d, 0x676575, 0xc4a7e7, 0x403d52},
        {"solarized", "Solarized", 0x002b36, 0xa9b4b4, 0xb0baba, 0x5c757a, 0x395960, 0x2aa198, 0x073642},
        {"synthwave-84", "SynthWave ’84", 0x262335, 0xf8f8f2, 0xfafaf6, 0xa09fa3, 0x78767f, 0xff7edb, 0x463465},
        {"tokyo-night", "Tokyo Night", 0x1a1b26, 0xa9b1d6, 0xc0caf5, 0x5d658e, 0x414868, 0x7aa2f7, 0x292e42},
        {"trollsk", "Trollsk", 0x131918, 0xddd6bf, 0xf3ead2, 0x8e9890, 0x78837d, 0xd6b779, 0x354442},
        {"vantablack", "Vantablack", 0x000000, 0xffffff, 0xffffff, 0x5a5a5a, 0x7a7a7a, 0x8d8d8d, 0x1a1a1a},
        {"zenburn", "Zenburn", 0x3f3f3f, 0xdcdccc, 0xe5e5da, 0x9a9a91, 0x7c7c76, 0xf0dfaf, 0x505550},
        // Light schemes
        {"ayu-light", "Ayu Light", 0xfafafa, 0x475764, 0x35404a, 0x899199, 0xb5bbc0, 0xcb7f14, 0xd1e4f0},
        {"catppuccin-latte", "Catppuccin Latte", 0xeff1f5, 0x4c4f69, 0x4c4f69, 0x868a97, 0xacb0be, 0x1e66f5, 0xccd0da},
        {"dayfox", "Dayfox", 0xf6f2ee, 0x3d2b5a, 0x2d1f42, 0x8b7f98, 0xaea4b4, 0x2848a9, 0xe4dcd4},
        {"ethereal-light", "Ethereal Light", 0xfcf7f2, 0x212646, 0x060b1e, 0x626680, 0x8b829d, 0x5359a7, 0xdedff3},
        {"everforest-light", "Everforest Light", 0xfdf6e3, 0x405258, 0x2f3c40, 0x888f8b, 0xb3b6ad, 0x33a077, 0xe6e2cc},
        {"evergreen-light", "Evergreen Light", 0xf1f5eb, 0x22382d, 0x192921, 0x79877d, 0xa0aba1, 0x276742, 0xd1e3cd},
        {"fire-goat-light", "Fire Goat Light", 0xfaf3e3, 0x382824, 0x291d1a, 0x897d74, 0xaea499, 0xac3326, 0xead8be},
        {"flexoki", "Flexoki", 0xfffcf0, 0x100f0f, 0x100f0f, 0x878580, 0xb7b5ac, 0x205ea6, 0xcecdc3},
        {"github-light", "GitHub Light", 0xffffff, 0x1f2328, 0x171a1d, 0x7d7f82, 0xa8a9ab, 0x0969da, 0xb6d7fc},
        {"gruvbox-light", "Gruvbox Light", 0xfbf1c7, 0x3c3836, 0x2c2927, 0x8c8673, 0xb1a98e, 0x076678, 0xebdab2},
        {"kanagawa-lotus", "Kanagawa Lotus", 0xf1e9d2, 0x4b4b59, 0x43436c, 0x87867d, 0x8a8980, 0x4d699b, 0xc9cbd1},
        {"light-owl", "Light Owl", 0xfbfbfb, 0x403f53, 0x2f2e3d, 0x8f8e9a, 0xb2b2b9, 0x4876d6, 0xdce9ef},
        {"lupine", "Lupine", 0xfafafa, 0x212121, 0x000000, 0x757575, 0x9e9e9e, 0x3264eb, 0xd0d0d0},
        {"material-lighter", "Material Lighter", 0xfafafa, 0x44545c, 0x323d43, 0x899296, 0xb3b9bc, 0x397d8e, 0xd7e6ed},
        {"one-light", "One Light", 0xfafafa, 0x383a42, 0x292a30, 0x898b8f, 0xaeafb2, 0x4078f2, 0xd9e4f2},
        {"papercolor-light", "PaperColor Light", 0xeeeeee, 0x444444, 0x323232, 0x888888, 0xacacac, 0x005f87, 0xd0d0d0},
        {"rose-pine-dawn", "Rosé Pine Dawn", 0xfaf4ed, 0x534e73, 0x575279, 0x8f8a9b, 0xcecacd, 0x56949f, 0xdfdad9},
        {"solarized-light", "Solarized Light", 0xfdf6e3, 0x405662, 0x30414a, 0x87908f, 0xb4b9b2, 0x268bd2, 0xeee8d5},
        {"tokyo-night-day", "Tokyo Night Day", 0xe1e2e7, 0x34446b, 0x26324e, 0x777f97, 0x9ea4b7, 0x2e7de9, 0xc4c8da},
        {"white", "White", 0xffffff, 0x000000, 0x000000, 0x949494, 0x808080, 0x6e6e6e, 0xc0c0c0},
    };
    static const std::vector<Scheme> kSchemes = [] {
        std::vector<Scheme> list;
        for (const auto& p : kPalettes) {
            list.push_back({p.id, p.label, Color::from_hex(p.bg), Color::from_hex(p.fg), Color::from_hex(p.bright_fg),
                            Color::from_hex(p.dark_fg), Color::from_hex(p.muted), Color::from_hex(p.accent),
                            Color::from_hex(p.selection)});
        }
        return list;
    }();
    return kSchemes;
}

static std::vector<Scheme>& scheme_list() {
    static std::vector<Scheme> list = builtin_schemes();
    return list;
}

const std::vector<Scheme>& all_schemes() { return scheme_list(); }

int find_scheme_index(const std::string& id) {
    const auto& schemes = all_schemes();
    const auto it = std::find_if(schemes.begin(), schemes.end(), [&](const Scheme& s) { return s.id == id; });
    return it == schemes.end() ? 0 : static_cast<int>(it - schemes.begin());
}

bool is_builtin_scheme(const std::string& id) {
    const auto& schemes = builtin_schemes();
    return std::any_of(schemes.begin(), schemes.end(), [&](const Scheme& s) { return s.id == id; });
}

// --- Colour schemes and shaders from files ---

bool valid_look_id(const std::string& id) {
    return !id.empty() && id.size() <= 40 && id[0] != '-' &&
           id.find_first_not_of("abcdefghijklmnopqrstuvwxyz0123456789-") == std::string::npos;
}

static std::vector<std::string> look_ids(const std::string& dir, const char* extension) {
    std::vector<std::string> ids;
    std::error_code ec;
    for (const auto& entry : fs::directory_iterator(dir, ec)) {
        const std::string id = entry.path().stem().string();
        if (entry.path().extension() == extension && valid_look_id(id) && entry.is_regular_file(ec)) ids.push_back(id);
    }
    std::sort(ids.begin(), ids.end());
    return ids;
}

static std::string trim(const std::string& s);

std::optional<Scheme> parse_scheme(const std::string& id, const std::string& text) {
    Scheme scheme;
    scheme.id = scheme.label = id;
    const struct { const char* key; Color& color; } colors[] = {
        {"bg", scheme.bg}, {"fg", scheme.fg}, {"bright_fg", scheme.bright_fg}, {"dark_fg", scheme.dark_fg},
        {"muted", scheme.muted}, {"accent", scheme.accent}, {"selection", scheme.selection}};
    size_t found = 0;
    std::istringstream in(text);
    for (std::string line; std::getline(in, line);) {
        line = trim(line);
        const size_t eq = line.find('=');
        if (line.empty() || line[0] == '#' || eq == std::string::npos) continue;
        const std::string key = trim(line.substr(0, eq)), value = trim(line.substr(eq + 1));
        if (key == "label" && !value.empty()) scheme.label = value;
        for (const auto& c : colors) {
            if (key != c.key) continue;
            if (value.size() != 7 || value[0] != '#' || value.find_first_not_of("0123456789abcdefABCDEF", 1) != std::string::npos) return {};
            c.color = Color::from_hex(static_cast<uint32_t>(std::stoul(value.substr(1), nullptr, 16)));
            ++found;
        }
    }
    if (found != std::size(colors)) return {};
    return scheme;
}

void load_user_schemes(const std::string& dir) {
    auto& schemes = scheme_list();
    schemes = builtin_schemes();
    for (const auto& id : look_ids(dir, ".conf")) {
        std::ifstream in(fs::path(dir) / (id + ".conf"));
        std::ostringstream text;
        text << in.rdbuf();
        if (is_builtin_scheme(id)) continue;
        if (auto scheme = parse_scheme(id, text.str())) schemes.push_back(std::move(*scheme));
    }
}

bool is_builtin_shader(const std::string& name) { return name == "sharp" || name == "crt" || name == "lcd" || name == "none"; }

std::vector<std::string> user_shaders(const std::string& dir) {
    auto ids = look_ids(dir, ".glsl");
    std::erase_if(ids, is_builtin_shader);
    return ids;
}

std::string shader_source(const std::string& dir, const std::string& name) {
    if (name.empty() || name[0] == '/' || is_builtin_shader(name)) return name;
    return (fs::path(dir) / (name + ".glsl")).string();
}

const std::vector<SystemDef>& all_systems() {
    // Primary ring order matches DESIGN.md and Hero.astro; regional aliases follow.
    static const std::vector<SystemDef> kSystems = {
        {"romakase", "Romakase", "Romakase", "sushi-bar", 0.45f, "love", "crt", false,
         {".love", ".b2d"}},
        {"snes", "Super Nintendo", "SNES", "snes", 0.50f, "snes9x", "crt", false,
         {".sfc", ".smc", ".swc", ".fig", ".bs", ".st", ".zip", ".7z"}},
        {"megadrive", "Mega Drive", "Mega Drive", "megadrive", 0.46f, "genesis_plus_gx", "crt", false,
         {".md", ".smd", ".gen", ".bin", ".68k", ".sgd", ".zip", ".7z"}},
        {"n64", "Nintendo 64", "N64", "n64", 0.50f, "mupen64plus_next", "sharp", false,
         {".z64", ".n64", ".v64", ".ndd", ".zip", ".7z"}},
        {"mastersystem", "Master System", "SMS", "mastersystem", 0.50f, "genesis_plus_gx", "crt", false,
         {".sms", ".bin", ".sg", ".zip", ".7z"}},
        {"gb", "Game Boy", "GB", "gb", 0.50f, "mgba", "lcd", false,
         {".gb", ".dmg", ".zip", ".7z"}},
        {"gamegear", "Game Gear", "GG", "gamegear", 0.50f, "genesis_plus_gx", "lcd", false,
         {".gg", ".bin", ".sms", ".zip", ".7z"}},
        {"pcengine", "PC Engine", "PCE", "pcengine", 0.50f, "mednafen_pce_fast", "crt", false,
         {".pce", ".sgx", ".zip", ".7z"}},
        {"psx", "PlayStation", "PS1", "psx", 0.50f, "mednafen_psx_hw", "sharp", true,
         {".chd", ".cue", ".m3u", ".pbp", ".iso", ".bin", ".img"}},
        {"gba", "Game Boy Advance", "GBA", "gba", 0.50f, "mgba", "lcd", false,
         {".gba", ".agb", ".mb", ".bin", ".zip", ".7z"}},
        {"nes", "Nintendo", "NES", "nes", 0.515f, "nestopia", "crt", false,
         {".nes", ".unf", ".unif", ".fds", ".zip", ".7z"}},
        {"gbc", "Game Boy Color", "GBC", "gbc", 0.50f, "mgba", "lcd", false,
         {".gbc", ".gb", ".zip", ".7z"}},
        {"dos", "MS-DOS", "MS-DOS", "dos", 0.50f, "dosbox_pure", "sharp", false,
         {".zip", ".dosz", ".exe", ".com", ".bat", ".iso", ".chd", ".cue", ".img", ".ima", ".vhd", ".m3u", ".m3u8"}},
        {"c64", "Commodore 64", "C64", "c64", 0.50f, "vice_x64", "crt", false,
         {".d64", ".d71", ".d81", ".g64", ".t64", ".tap", ".prg", ".p00", ".crt", ".m3u", ".zip", ".7z"}},
        {"amiga", "Amiga", "Amiga", "amiga", 0.50f, "puae2021", "crt", false,
         {".adf", ".adz", ".dms", ".fdi", ".hdf", ".hdz", ".lha", ".cue", ".ccd", ".iso", ".chd", ".m3u", ".uae",
          ".zip", ".7z"}},

        // Regional and add-on folders from config/defaults.yml
        {"sfc", "Super Famicom", "SFC", "sfc", 0.50f, "snes9x", "crt", false,
         {".sfc", ".smc", ".swc", ".fig", ".bs", ".st", ".zip", ".7z"}},
        {"famicom", "Famicom", "Famicom", "famicom", 0.50f, "nestopia", "crt", false,
         {".nes", ".unf", ".unif", ".fds", ".zip", ".7z"}},
        {"fds", "Famicom Disk System", "FDS", "fds", 0.50f, "nestopia", "crt", false,
         {".fds", ".nes", ".zip", ".7z"}},
        {"sg-1000", "SG-1000", "SG-1000", "sg-1000", 0.50f, "genesis_plus_gx", "crt", false,
         {".sg", ".sc", ".sf7", ".bin", ".zip", ".7z"}},
        {"genesis", "Sega Genesis", "Genesis", "genesis", 0.50f, "genesis_plus_gx", "crt", false,
         {".md", ".smd", ".gen", ".bin", ".68k", ".sgd", ".zip", ".7z"}},
        {"segacd", "Sega CD", "Sega CD", "segacd", 0.50f, "genesis_plus_gx", "crt", true,
         {".chd", ".cue", ".iso", ".m3u"}},
        {"megacd", "Mega-CD", "Mega-CD", "megacd", 0.50f, "genesis_plus_gx", "crt", true,
         {".chd", ".cue", ".iso", ".m3u"}},
        {"pcenginecd", "PC Engine CD", "PC Engine CD", "pcenginecd", 0.50f, "mednafen_pce_fast", "crt", true,
         {".chd", ".cue", ".ccd", ".m3u"}},
        {"tg16", "TurboGrafx-16", "TurboGrafx-16", "tg16", 0.50f, "mednafen_pce_fast", "crt", false,
         {".pce", ".sgx", ".zip", ".7z"}},
        {"tg-cd", "TurboGrafx-CD", "TurboGrafx-CD", "tg-cd", 0.50f, "mednafen_pce_fast", "crt", true,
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

// --- Profiles ---

bool valid_profile(const std::string& id) {
    if (id == kMainProfile) return true;
    return id.size() >= 2 && id.size() <= 4 && id[0] == 'p' &&
           std::all_of(id.begin() + 1, id.end(), [](char c) { return c >= '0' && c <= '9'; });
}

std::vector<Profile> load_profiles(const RomakaseConf& conf) {
    std::vector<Profile> profiles;
    std::istringstream list(std::string(kMainProfile) + "," + conf.get("profile", "", "list"));
    for (std::string id; std::getline(list, id, ',') && profiles.size() < kMaxProfiles;) {
        id = trim(id);
        if (!valid_profile(id) || std::any_of(profiles.begin(), profiles.end(), [&](const Profile& p) { return p.id == id; }))
            continue;
        std::string name = conf.get("profile", "", id + ".name");
        if (name.empty()) name = "Player " + (id == kMainProfile ? "1" : id.substr(1));
        // Without a choice, each profile gets another picture.
        int avatar = id == kMainProfile ? 0 : std::atoi(id.c_str() + 1) * 17 % kAvatarCount;
        const std::string chosen = conf.get("profile", "", id + ".avatar");
        for (int i = 0; i < kAvatarCount; ++i) {
            if (kAvatars[i] == chosen) avatar = i;
        }
        profiles.push_back({id, name, avatar});
    }
    return profiles;
}

std::string active_profile(const RomakaseConf& conf) {
    const std::string active = conf.get("profile", "", "active");
    for (const auto& profile : load_profiles(conf)) {
        if (profile.id == active) return active;
    }
    return kMainProfile;
}

// --- UserState ---

std::string UserState::game_key(const std::string& system_id, const std::string& filename) {
    return system_id + "/" + filename;
}

bool UserState::load(const std::string& path) {
    last_system.clear();
    games.clear();
    kids_day.clear();
    kids_seconds = kids_extra = 0;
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
        } else if (key == "kids_day") {
            cur.parse_string(kids_day);
        } else if (key == "kids_seconds") {
            cur.parse_int64(kids_seconds);
        } else if (key == "kids_extra") {
            cur.parse_int64(kids_extra);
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
        if (!kids_day.empty()) {
            out << "  \"kids_day\": \"" << json_escape(kids_day) << "\",\n";
            out << "  \"kids_seconds\": " << kids_seconds << ",\n";
            out << "  \"kids_extra\": " << kids_extra << ",\n";
        }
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
