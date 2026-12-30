#pragma once

#include "types.hpp"

#include <cstdint>
#include <map>
#include <optional>
#include <string>
#include <unordered_map>
#include <vector>

namespace rk {

struct Paths {
    std::string roms_dir = "/userdata/roms";
    std::string card_roms_dir = "/mnt/card/roms";                 // the second card, from romakase-card
    std::string media_dir = "/userdata/media";
    std::string esde_gamelists_dir = "/userdata/system/es-de/gamelists";
    std::string conf_path = "/userdata/system/romakase.conf";
    std::string state_path = "/userdata/system/state.json";
    std::string profiles_dir = "/userdata/profiles";              // the saves of all profiles except the first
    std::string scenes_dir = "/usr/share/romakase/scenes";
    std::string bgm_path = "/usr/share/romakase/audio/bgm.opus";
    std::string fonts_dir = "/usr/share/fonts/TTF";
    std::string configgen_bin = "/usr/local/bin/romakase-configgen";
    std::string password_flag = "/run/romakase/has-password";     // from romakase-access
    std::string webdrop_code_path = "/run/romakase-webdrop/code"; // from romakase-webdrop
    std::string pad_code_path = "/run/romakase-webdrop/pad";      // the same, for the phone gamepad
    std::string update_bin = "/usr/local/bin/romakase-update";
    std::string update_progress = "/run/romakase/update-progress"; // from romakase-update.service
    std::string update_group = "/sys/fs/cgroup/system.slice/romakase-update.service"; // exists while it runs
    std::string boot_dir = "/run/romakase/boot";                   // the ROMAKASE partition
    std::string release_file = "/etc/romakase-release";            // the running system
    std::string community_url = "https://bjarneo.github.io/romakase/games/index.json";
    std::string community_dir = "/userdata/system/community";      // covers and installed.json
    std::string schemes_dir = "/userdata/system/schemes";          // more colour schemes, <id>.conf
    std::string shaders_dir = "/userdata/system/shaders";          // more shaders, <id>.glsl
    std::string zoneinfo_dir = "/usr/share/zoneinfo";
};

// The built-in colour schemes, then the ones of load_user_schemes().
const std::vector<Scheme>& all_schemes();
int find_scheme_index(const std::string& id); // 0 for an unknown id
bool is_builtin_scheme(const std::string& id);
// Reads the folder of colour schemes again. Each reference from all_schemes() ends here.
void load_user_schemes(const std::string& dir);
// Reads the text of one <id>.conf. The answer is empty when a colour is absent or wrong.
std::optional<Scheme> parse_scheme(const std::string& id, const std::string& text);

// The id of a colour scheme or a shader is the name of its file: small letters, digits and hyphens.
bool valid_look_id(const std::string& id);
bool is_builtin_shader(const std::string& name);
std::vector<std::string> user_shaders(const std::string& dir);
// The name for CoreVideo: a built-in shader stays, and an id becomes the path of its file.
std::string shader_source(const std::string& dir, const std::string& name);

const std::vector<SystemDef>& all_systems();

// The position of the '=' after the key of a romakase.conf line. The name of a game can contain a '=' too.
size_t conf_separator(const std::string& line);

class RomakaseConf {
public:
    bool load(const std::string& path);
    bool save(const std::string& path) const;

    std::string get(const std::string& scope, const std::string& game, const std::string& key) const;
    void set(const std::string& scope, const std::string& game, const std::string& key, const std::string& value);
    void remove(const std::string& scope, const std::string& game, const std::string& key);

private:
    static std::string make_full_key(const std::string& scope, const std::string& game, const std::string& key);

    std::vector<std::string> lines_;
    std::unordered_map<std::string, std::string> values_;
};

// One person who plays, with own saves, play history and colours. The first profile uses the folders and the
// settings of a system without profiles.
struct Profile {
    std::string id; // "main", "p2", "p3" and so on
    std::string name;
    int avatar = 0; // the place in kAvatars
};

inline constexpr const char* kMainProfile = "main";
inline constexpr size_t kMaxProfiles = 8;

// An id is a part of a path, so all other text is wrong.
bool valid_profile(const std::string& id);
std::vector<Profile> load_profiles(const RomakaseConf& conf);
std::string active_profile(const RomakaseConf& conf);

struct GameState {
    std::int64_t last_played = 0;
    int play_count = 0;
    bool favorite = false;
    std::optional<bool> kids; // empty until the player picks: gamelist.xml then decides
};

class UserState {
public:
    bool load(const std::string& path);
    bool save(const std::string& path) const;

    std::string last_system;
    std::map<std::string, GameState> games; // key: "<system>/<filename>"
    std::string kids_day;                   // the day of kids_seconds, as 2026-12-24
    std::int64_t kids_seconds = 0;          // play time in kids mode on that day
    std::int64_t kids_extra = 0;            // seconds that the PIN added on that day
    bool gamelist_history = true;           // gamelist.xml has the history and the favorites of the first profile

    static std::string game_key(const std::string& system_id, const std::string& filename);
    GameState get_game(const std::string& system_id, const std::string& filename) const;
    void record_play(const std::string& system_id, const std::string& filename, std::int64_t timestamp);
};

std::string format_relative_time(std::int64_t epoch_seconds, std::int64_t now_seconds);

} // namespace rk
