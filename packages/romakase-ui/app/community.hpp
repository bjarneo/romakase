#pragma once

#include "config.hpp"

#include <cstdint>
#include <stop_token>
#include <string>
#include <vector>

namespace rk {

// A game that a player shared on the website. The website writes the list, see
// site/src/data/community.ts. Nobody checks these games.
struct CommunityGame {
    enum class State { New, Installed, Update };
    std::string id; // the name of the file without .love
    std::string name;
    std::string desc;
    std::string genre;
    std::string players;
    std::string author;
    std::string repo; // the page on GitHub
    std::string cover;
    std::string version;
    std::string date;
    std::string file;
    std::string sha256;
    std::int64_t size = 0;
    State state = State::New;
    std::string cover_path; // on this device, after the download
};

// A colour scheme or a shader from the website. Its files are in this repository, and a pull request adds them.
// The list has the whole text, so an install needs no download.
struct CommunityLook {
    enum class Kind { Scheme, Shader };
    Kind kind = Kind::Scheme;
    std::string id; // the name of the file
    std::string name;
    std::string desc;
    std::string author;
    std::string text; // the file for this device
    Scheme scheme;    // only for a colour scheme
    std::string cover; // the preview of a shader
    std::string cover_path;
    CommunityGame::State state = CommunityGame::State::New;
};

struct CommunityList {
    std::vector<CommunityGame> games; // the newest release comes first
    std::vector<CommunityLook> schemes;
    std::vector<CommunityLook> shaders;
    std::string error;                // one sentence for the player
};

// Downloads the list. Blocks until the answer is there or `stop` asks to end.
CommunityList fetch_community_games(const Paths& paths, std::stop_token stop);

// Downloads the covers that are not on this device yet, and deletes the old ones.
void fetch_community_covers(const Paths& paths, const CommunityList& list, std::stop_token stop);

// Compares the list with the games on this device.
void mark_community_games(const Paths& paths, std::vector<CommunityGame>& games);

// Downloads a game, checks it and puts it into the Romakase folder. It also installs a new version.
// Returns an empty string, or the reason of a failure.
std::string install_community_game(const Paths& paths, const CommunityGame& game, std::stop_token stop);
std::int64_t community_download_size(const Paths& paths); // bytes of the running install

// Deletes the game. Its saves stay.
std::string remove_community_game(const Paths& paths, const std::string& id);

// The same three steps for a colour scheme or a shader. A file that a person made stays as it is.
void mark_community_looks(const Paths& paths, CommunityList& list);
std::string install_community_look(const Paths& paths, const CommunityLook& look);
std::string remove_community_look(const Paths& paths, const CommunityLook& look);

// The games that install_community_game() installed.
std::vector<CommunityGame> installed_community_games(const Paths& paths);

} // namespace rk
