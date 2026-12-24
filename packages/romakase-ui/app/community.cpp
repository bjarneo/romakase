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

struct Field {
    const char* name;
    std::string& value;
};

// Reads one object. The other keys do not matter, so the website can add more of them.
bool read_object(JsonCursor& cur, std::initializer_list<Field> fields, std::int64_t* size = nullptr) {
    if (!cur.consume('{')) return false;
    while (cur.pos < cur.src.size() && !cur.consume('}')) {
        std::string key;
        if (!cur.parse_string(key) || !cur.consume(':')) return false;
        const auto field = std::find_if(fields.begin(), fields.end(), [&](const Field& f) { return key == f.name; });
        if (size && key == "size") cur.parse_int64(*size);
        else if (field == fields.end() || !cur.parse_string(field->value)) cur.skip_value();
        cur.consume(',');
    }
    return true;
}

// The first line of each file from the website. A file without it belongs to a person.
constexpr const char* kSchemeMark = "# romakase-community";
constexpr const char* kShaderMark = "// romakase-community";

// A name is a part of the file, so it cannot start a new line.
std::string one_line(std::string text) {
    std::replace_if(text.begin(), text.end(), [](unsigned char c) { return c < ' '; }, ' ');
    return text;
}

bool read_scheme(JsonCursor& cur, std::vector<CommunityLook>& schemes) {
    CommunityLook s;
    std::string bg, fg, bright, dark, muted, accent, selection;
    if (!read_object(cur, {{"id", s.id}, {"name", s.name}, {"desc", s.desc}, {"author", s.author}, {"bg", bg}, {"fg", fg},
                           {"bright_fg", bright}, {"dark_fg", dark}, {"muted", muted}, {"accent", accent},
                           {"selection", selection}})) return false;
    s.name = one_line(s.name);
    s.text = std::string(kSchemeMark) + "\n# Colour scheme by " + one_line(s.author) + "\nlabel=" + s.name;
    for (const auto& [key, value] : {std::pair{"bg", bg}, {"fg", fg}, {"bright_fg", bright}, {"dark_fg", dark}, {"muted", muted},
                                     {"accent", accent}, {"selection", selection}}) {
        s.text += std::string("\n") + key + "=" + one_line(value);
    }
    s.text += "\n";
    const auto scheme = parse_scheme(s.id, s.text);
    if (!scheme || !valid_look_id(s.id) || is_builtin_scheme(s.id) || s.name.empty()) return true;
    s.scheme = *scheme;
    schemes.push_back(std::move(s));
    return true;
}

bool read_shader(JsonCursor& cur, std::vector<CommunityLook>& shaders) {
    CommunityLook s;
    s.kind = CommunityLook::Kind::Shader;
    std::string code;
    if (!read_object(cur, {{"id", s.id}, {"name", s.name}, {"desc", s.desc}, {"author", s.author}, {"cover", s.cover},
                           {"code", code}})) return false;
    s.text = std::string(kShaderMark) + "\n// " + one_line(s.name) + " by " + one_line(s.author) + "\n" + code;
    // The player adds the line with #version, which is different on a PC and on a handheld.
    if (valid_look_id(s.id) && !is_builtin_shader(s.id) && !s.name.empty() && code.find("void main") != std::string::npos &&
        code.find("#version") == std::string::npos) shaders.push_back(std::move(s));
    return true;
}

// Reads the list of the website and installed.json. Both have the same fields.
CommunityList parse_list(const std::string& text, std::int64_t& format) {
    CommunityList list;
    JsonCursor cur{text, 0};
    format = 0;
    if (!cur.consume('{')) return list;
    while (cur.pos < text.size() && !cur.consume('}')) {
        std::string key;
        if (!cur.parse_string(key) || !cur.consume(':')) break;
        if (key == "format") {
            cur.parse_int64(format);
        } else if ((key == "games" || key == "schemes" || key == "shaders") && cur.consume('[')) {
            while (cur.pos < text.size() && !cur.consume(']')) {
                if (key == "schemes" ? !read_scheme(cur, list.schemes) : key == "shaders" && !read_shader(cur, list.shaders)) return list;
                if (key == "games") {
                    CommunityGame g;
                    if (!read_object(cur, {{"id", g.id}, {"name", g.name}, {"desc", g.desc}, {"genre", g.genre},
                                           {"players", g.players}, {"author", g.author}, {"repo", g.repo}, {"cover", g.cover},
                                           {"version", g.version}, {"date", g.date}, {"file", g.file}, {"sha256", g.sha256}},
                                     &g.size)) return list;
                    if (valid_look_id(g.id) && !g.name.empty() && web_address(g.file) && g.sha256.size() == 64 && g.size > 0) {
                        list.games.push_back(std::move(g));
                    }
                }
                cur.consume(',');
            }
        } else {
            cur.skip_value();
        }
        cur.consume(',');
    }
    return list;
}

fs::path look_path(const Paths& paths, const CommunityLook& look) {
    return look.kind == CommunityLook::Kind::Scheme ? fs::path(paths.schemes_dir) / (look.id + ".conf")
                                                    : fs::path(paths.shaders_dir) / (look.id + ".glsl");
}

bool from_website(const CommunityLook& look, const std::string& text) {
    return text.starts_with(look.kind == CommunityLook::Kind::Scheme ? kSchemeMark : kShaderMark);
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
    return parse_list(read_file(installed_path(paths)), format).games;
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
        list.error = "The list did not load. Check the network, then try again.";
        return list;
    }
    std::int64_t format = 0;
    list = parse_list(read_file(part), format);
    fs::remove(part, ec);
    if (format != kFormat) {
        list = {};
        list.error = format > kFormat ? "This list needs a newer system. Open System update in the settings."
                                      : "The website sent a list with an error. Try again later.";
        return list;
    }
    const auto place = [&](const std::string& url) {
        const std::string name = cover_name(url);
        return name.empty() || !web_address(url) ? "" : (covers_dir(paths) / name).string();
    };
    for (auto& game : list.games) game.cover_path = place(game.cover);
    for (auto& shader : list.shaders) shader.cover_path = place(shader.cover);
    mark_community_games(paths, list.games);
    mark_community_looks(paths, list);
    return list;
}

void fetch_community_covers(const Paths& paths, const CommunityList& list, std::stop_token stop) {
    std::vector<std::pair<std::string, std::string>> covers; // the address and the file
    for (const auto& game : list.games) covers.emplace_back(game.cover, game.cover_path);
    for (const auto& shader : list.shaders) covers.emplace_back(shader.cover, shader.cover_path);

    std::error_code ec;
    std::vector<fs::path> old;
    for (const auto& entry : fs::directory_iterator(covers_dir(paths), ec)) {
        const bool used = std::any_of(covers.begin(), covers.end(), [&](const auto& c) { return c.second == entry.path(); });
        if (!used) old.push_back(entry.path());
    }
    for (const auto& path : old) fs::remove(path, ec);

    std::erase_if(covers, [&](const auto& c) { return c.second.empty() || fs::exists(c.second, ec); });
    for (size_t at = 0; at < covers.size() && !stop.stop_requested(); at += kCoverBatch) {
        const size_t end = std::min(covers.size(), at + kCoverBatch);
        std::string config; // curl reads the pairs of file and address from its input
        for (size_t i = at; i < end; ++i) {
            config += "output = \"" + covers[i].second + ".part\"\nurl = \"" + covers[i].first + "\"\n";
        }
        const std::string pairs = (fs::path(paths.community_dir) / "covers.part").string();
        if (!(std::ofstream(pairs, std::ios::trunc) << config).flush()) return;
        run_curl(paths, {"--parallel", "--max-filesize", kSmallFile, "--config", pairs}, stop);
        fs::remove(pairs, ec);
        for (size_t i = at; i < end; ++i) fs::rename(covers[i].second + ".part", covers[i].second, ec);
    }
}

void mark_community_looks(const Paths& paths, CommunityList& list) {
    for (auto* looks : {&list.schemes, &list.shaders}) {
        for (auto& look : *looks) {
            const std::string text = read_file(look_path(paths, look));
            look.state = !from_website(look, text) ? CommunityGame::State::New
                       : text == look.text         ? CommunityGame::State::Installed
                                                   : CommunityGame::State::Update;
        }
    }
}

std::string install_community_look(const Paths& paths, const CommunityLook& look) {
    const fs::path path = look_path(paths, look), part = path.string() + ".part";
    std::error_code ec;
    if (fs::exists(fs::symlink_status(path, ec)) && !from_website(look, read_file(path))) {
        return "You have another file with the name " + path.filename().string() + ". Delete or rename that file first.";
    }
    fs::create_directories(path.parent_path(), ec);
    const bool written = static_cast<bool>((std::ofstream(part, std::ios::trunc) << look.text).flush());
    if (written) fs::rename(part, path, ec);
    if (written && !ec) return {};
    fs::remove(part, ec);
    return "The launcher could not save the file.";
}

std::string remove_community_look(const Paths& paths, const CommunityLook& look) {
    const fs::path path = look_path(paths, look);
    std::error_code ec;
    if (!from_website(look, read_file(path))) return "This file is not from the website.";
    fs::remove(path, ec);
    return ec ? "The launcher could not delete the file." : "";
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
