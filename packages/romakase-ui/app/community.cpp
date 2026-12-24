#include "community.hpp"
#include "json.hpp"
#include "process.hpp"

#include <algorithm>
#include <cctype>
#include <cstdio>
#include <fcntl.h>
#include <filesystem>
#include <fstream>
#include <openssl/evp.h>
#include <sstream>
#include <string_view>
#include <unistd.h>

namespace fs = std::filesystem;

namespace rk {

namespace {

constexpr int kFormat = 1; // of the list. A higher number needs a newer launcher.
constexpr std::int64_t kFreeSpace = 64 << 20; // stays free after an install
constexpr size_t kCoverBatch = 8;
constexpr const char* kSmallFile = "8M"; // more than any list or cover

fs::path rom_path(const Paths& paths, const std::string& id) {
    return fs::path(paths.roms_dir) / "romakase" / (id + ".love");
}
fs::path media_path(const Paths& paths, const std::string& id) {
    return fs::path(paths.media_dir) / "romakase/covers" / (id + ".webp");
}
fs::path covers_dir(const Paths& paths) { return fs::path(paths.community_dir) / "covers"; }
fs::path download_path(const Paths& paths) { return fs::path(paths.community_dir) / "game.part"; }
fs::path installed_path(const Paths& paths) { return fs::path(paths.community_dir) / "installed.json"; }

// The id becomes a file name, so it cannot leave the folder.
bool valid_id(const std::string& id) {
    return !id.empty() && id.size() <= 40 && id[0] != '-' &&
           id.find_first_not_of("abcdefghijklmnopqrstuvwxyz0123456789-") == std::string::npos;
}

// The last part of the address. The website puts a hash in it, so a new cover has a new name.
std::string cover_name(const std::string& url) {
    const std::string name = url.substr(url.rfind('/') + 1);
    const bool plain = std::all_of(name.begin(), name.end(), [](unsigned char c) {
        return std::isalnum(c) || c == '.' || c == '_' || c == '-';
    });
    return plain && name.size() > 5 && name.size() < 120 && name[0] != '.' && name.ends_with(".webp") ? name : "";
}

// Only the characters of an address, so that the address cannot end a line or a text for curl.
bool web_address(const std::string& url) {
    return (url.starts_with("https://") || url.starts_with("http://")) &&
           std::all_of(url.begin(), url.end(), [](unsigned char c) { return c > ' ' && c < 0x7F && c != '"' && c != '\\'; });
}

std::string read_file(const fs::path& path) {
    std::ifstream in(path);
    std::ostringstream text;
    text << in.rdbuf();
    return text.str();
}

// Reads the list of the website and installed.json. Both have the same fields.
std::vector<CommunityGame> parse_games(const std::string& text, std::int64_t& format) {
    std::vector<CommunityGame> games;
    JsonCursor cur{text, 0};
    format = 0;
    if (!cur.consume('{')) return games;
    while (cur.pos < text.size() && !cur.consume('}')) {
        std::string key;
        if (!cur.parse_string(key) || !cur.consume(':')) break;
        if (key == "format") {
            cur.parse_int64(format);
        } else if (key == "games" && cur.consume('[')) {
            while (cur.pos < text.size() && !cur.consume(']')) {
                if (!cur.consume('{')) return games;
                CommunityGame g;
                const struct { const char* name; std::string& value; } fields[] = {
                    {"id", g.id}, {"name", g.name}, {"desc", g.desc}, {"genre", g.genre}, {"players", g.players},
                    {"author", g.author}, {"repo", g.repo}, {"cover", g.cover}, {"version", g.version},
                    {"date", g.date}, {"file", g.file}, {"sha256", g.sha256}};
                while (cur.pos < text.size() && !cur.consume('}')) {
                    if (!cur.parse_string(key) || !cur.consume(':')) return games;
                    const auto field = std::find_if(std::begin(fields), std::end(fields),
                                                    [&](const auto& f) { return key == f.name; });
                    if (key == "size") cur.parse_int64(g.size);
                    else if (field == std::end(fields) || !cur.parse_string(field->value)) cur.skip_value();
                    cur.consume(',');
                }
                if (valid_id(g.id) && !g.name.empty() && web_address(g.file) && g.sha256.size() == 64 && g.size > 0) {
                    games.push_back(std::move(g));
                }
                cur.consume(',');
            }
        } else {
            cur.skip_value();
        }
        cur.consume(',');
    }
    return games;
}

bool write_installed(const Paths& paths, const std::vector<CommunityGame>& games) {
    const fs::path path = installed_path(paths), part = path.string() + ".tmp";
    {
        std::ofstream out(part, std::ios::trunc);
        out << "{\"format\": " << kFormat << ", \"games\": [";
        const char* separator = "\n";
        for (const auto& g : games) {
            out << separator << "  {\"id\": \"" << g.id << '"';
            const auto field = [&](const char* name, const std::string& value) {
                out << ", \"" << name << "\": \"" << json_escape(value) << '"';
            };
            field("name", g.name);
            field("desc", g.desc);
            field("genre", g.genre);
            field("players", g.players);
            field("author", g.author);
            field("repo", g.repo);
            field("version", g.version);
            field("file", g.file);
            field("sha256", g.sha256);
            out << ", \"size\": " << g.size << '}';
            separator = ",\n";
        }
        out << "\n]}\n";
        if (!out.flush()) return false;
    }
    std::error_code ec;
    fs::rename(part, path, ec);
    return !ec;
}

// Runs curl. The list comes over HTTPS, and then each other address and each redirect must use HTTPS too.
int run_curl(const Paths& paths, std::initializer_list<std::string> options, std::stop_token stop) {
    std::vector<std::string> args = {
        "curl", "--fail", "--silent", "--location", "--proto",
        paths.community_url.starts_with("https:") ? "=https" : "=http,https",
        "--connect-timeout", "15", "--speed-limit", "1", "--speed-time", "30", "--retry", "2", "--remove-on-error"};
    args.insert(args.end(), options);
    return run_program(args, {}, [](std::string_view) {}, stop);
}

// Also writes the file to the drive, so that a power cut after the install does not damage it.
std::string file_sha256(const fs::path& path) {
    const int fd = open(path.c_str(), O_RDONLY | O_CLOEXEC);
    if (fd < 0) return {};
    EVP_MD_CTX* ctx = EVP_MD_CTX_new();
    EVP_DigestInit_ex(ctx, EVP_sha256(), nullptr);
    std::vector<unsigned char> buf(1 << 16);
    ssize_t n;
    while ((n = read(fd, buf.data(), buf.size())) > 0) EVP_DigestUpdate(ctx, buf.data(), static_cast<size_t>(n));
    unsigned char digest[EVP_MAX_MD_SIZE];
    unsigned size = 0;
    EVP_DigestFinal_ex(ctx, digest, &size);
    EVP_MD_CTX_free(ctx);
    const bool ok = n == 0 && fsync(fd) == 0;
    close(fd);
    if (!ok) return {};
    std::string hex;
    char part[3];
    for (unsigned i = 0; i < size; ++i) {
        std::snprintf(part, sizeof(part), "%02x", digest[i]);
        hex += part;
    }
    return hex;
}

} // namespace

std::vector<CommunityGame> installed_community_games(const Paths& paths) {
    std::int64_t format = 0;
    return parse_games(read_file(installed_path(paths)), format);
}

void mark_community_games(const Paths& paths, std::vector<CommunityGame>& games) {
    const auto installed = installed_community_games(paths);
    std::error_code ec;
    for (auto& game : games) {
        const auto it = std::find_if(installed.begin(), installed.end(), [&](const auto& g) { return g.id == game.id; });
        if (it == installed.end() || !fs::exists(rom_path(paths, game.id), ec)) game.state = CommunityGame::State::New;
        else game.state = it->sha256 == game.sha256 ? CommunityGame::State::Installed : CommunityGame::State::Update;
    }
}

CommunityList fetch_community_games(const Paths& paths, std::stop_token stop) {
    CommunityList list;
    std::error_code ec;
    fs::create_directories(covers_dir(paths), ec);
    const fs::path part = fs::path(paths.community_dir) / "list.part";
    if (run_curl(paths, {"--max-filesize", kSmallFile, "--output", part.string(), "--url", paths.community_url}, stop) != 0) {
        list.error = "The list of games did not load. Check the network, then try again.";
        return list;
    }
    std::int64_t format = 0;
    list.games = parse_games(read_file(part), format);
    fs::remove(part, ec);
    if (format != kFormat) {
        list.games.clear();
        list.error = format > kFormat ? "This list needs a newer system. Open System update in the settings."
                                      : "The website sent a list with an error. Try again later.";
        return list;
    }
    for (auto& game : list.games) {
        const std::string name = cover_name(game.cover);
        if (!name.empty() && web_address(game.cover)) game.cover_path = (covers_dir(paths) / name).string();
    }
    mark_community_games(paths, list.games);
    return list;
}

void fetch_community_covers(const Paths& paths, const std::vector<CommunityGame>& games, std::stop_token stop) {
    std::error_code ec;
    std::vector<fs::path> old;
    for (const auto& entry : fs::directory_iterator(covers_dir(paths), ec)) {
        const bool used = std::any_of(games.begin(), games.end(), [&](const auto& g) { return g.cover_path == entry.path(); });
        if (!used) old.push_back(entry.path());
    }
    for (const auto& path : old) fs::remove(path, ec);

    std::vector<const CommunityGame*> missing;
    for (const auto& game : games) {
        if (!game.cover_path.empty() && !fs::exists(game.cover_path, ec)) missing.push_back(&game);
    }
    for (size_t at = 0; at < missing.size() && !stop.stop_requested(); at += kCoverBatch) {
        const size_t end = std::min(missing.size(), at + kCoverBatch);
        std::string config; // curl reads the pairs of file and address from its input
        for (size_t i = at; i < end; ++i) {
            config += "output = \"" + missing[i]->cover_path + ".part\"\nurl = \"" + missing[i]->cover + "\"\n";
        }
        const std::string pairs = (fs::path(paths.community_dir) / "covers.part").string();
        if (!(std::ofstream(pairs, std::ios::trunc) << config).flush()) return;
        run_curl(paths, {"--parallel", "--max-filesize", kSmallFile, "--config", pairs}, stop);
        fs::remove(pairs, ec);
        for (size_t i = at; i < end; ++i) fs::rename(missing[i]->cover_path + ".part", missing[i]->cover_path, ec);
    }
}

std::int64_t community_download_size(const Paths& paths) {
    std::error_code ec;
    const auto size = fs::file_size(download_path(paths), ec);
    return ec ? 0 : static_cast<std::int64_t>(size);
}

std::string install_community_game(const Paths& paths, const CommunityGame& game, std::stop_token stop) {
    std::error_code ec;
    const fs::path rom = rom_path(paths, game.id), part = download_path(paths);
    auto installed = installed_community_games(paths);
    const auto same = [&](const CommunityGame& g) { return g.id == game.id; };
    const bool known = std::any_of(installed.begin(), installed.end(), same);
    if (!known && fs::exists(fs::symlink_status(rom, ec))) {
        return "The Romakase folder has another " + game.id + ".love. Delete or rename that file first.";
    }
    fs::create_directories(rom.parent_path(), ec);
    fs::create_directories(paths.community_dir, ec);
    const auto space = fs::space(paths.community_dir, ec);
    if (!ec && static_cast<std::int64_t>(space.available) < game.size + kFreeSpace) return "The drive has not enough free space.";

    fs::remove(part, ec);
    const int status = run_curl(paths, {"--max-filesize", std::to_string(game.size), "--output", part.string(),
                                        "--url", game.file}, stop);
    std::string error;
    if (status != 0) error = "The download did not finish. Check the network, then try again.";
    else if (file_sha256(part) != game.sha256) error = "The file is not the one from the list. Try again tomorrow.";
    if (!error.empty()) {
        fs::remove(part, ec);
        return error;
    }

    // The launcher looks at the folder when the game arrives. The cover and the text must be there first.
    const fs::path media = media_path(paths, game.id);
    fs::create_directories(media.parent_path(), ec);
    fs::copy_file(game.cover_path, media, fs::copy_options::overwrite_existing, ec);
    const auto before = installed;
    std::erase_if(installed, same);
    installed.push_back(game);
    if (write_installed(paths, installed)) {
        fs::rename(part, rom, ec);
        if (!ec) return {};
        write_installed(paths, before);
    }
    fs::remove(part, ec);
    return "The launcher could not save the game.";
}

std::string remove_community_game(const Paths& paths, const std::string& id) {
    auto installed = installed_community_games(paths);
    if (std::erase_if(installed, [&](const auto& g) { return g.id == id; }) == 0) return "This game is not installed.";
    std::error_code ec;
    fs::remove(rom_path(paths, id), ec);
    if (ec) return "The launcher could not delete the game.";
    fs::remove(media_path(paths, id), ec);
    write_installed(paths, installed);
    return {};
}

} // namespace rk
