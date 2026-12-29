#!/usr/bin/env bash
#
# Test kids mode, the introduction, the profiles, the power button, the
# developer mode, the colour schemes and the games of the second card. The
# script compiles the launcher without its window and presses the buttons of a
# gamepad.
#
# Needs a C++20 compiler, pkg-config and the headers of SDL2, FreeType, libwebp,
# libpng, libjpeg, libsndfile and OpenSSL.
#
# Usage: ./scripts/test-kids.sh
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP="$ROOT/packages/romakase-ui/app"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

cat >"$TMP/test.cpp" <<'CPP'
#include "configgen.hpp"
#include "launcher.hpp"
#include "play_time.hpp"
#include "power_button.hpp"
#include "ui.hpp"
#include "webdrop_auth.hpp"

#include <cmath>
#include <cstdio>
#include <ctime>
#include <filesystem>
#include <fstream>
#include <iterator>
#include <set>
#include <sstream>
#include <unistd.h>

namespace fs = std::filesystem;
using rk::Action;

// The test reads the settings of a game and starts no emulator.
int rk::run_player_with_config(const PlayerConfig&) { return 0; }

static int failures = 0;
static void check(const char* name, bool ok) {
    std::printf("%s  %s\n", ok ? "PASS" : "FAIL", name);
    if (!ok) ++failures;
}
static std::string read(const fs::path& path) {
    std::ifstream in(path);
    return {std::istreambuf_iterator<char>(in), {}};
}
static void write(const fs::path& path, const std::string& text) {
    fs::create_directories(path.parent_path());
    std::ofstream(path) << text;
}
static bool has(const std::string& text, const char* part) { return text.find(part) != std::string::npos; }

// One start of the launcher. Nothing draws, so it needs no window and no GPU.
struct Launcher {
    rk::GlRenderer renderer;
    rk::FontManager fonts;
    rk::TextureCache textures{1 << 20};
    rk::AudioPlayer audio;
    rk::RomakaseUi ui;
    rk::LaunchRequest last;
    double now = 1.0;

    explicit Launcher(const rk::Paths& paths) : ui(paths, renderer, fonts, textures, audio) {
        ui.load_settings("");
        ui.init_library(rk::ViewMode::System);
        ui.open_welcome();
    }
    // Presses buttons and types numbers. Returns the games that start.
    std::string press(const std::string& keys) {
        std::istringstream in(keys);
        std::string started;
        for (std::string key; in >> key;) {
            Action act = Action::None;
            if (key == "a") act = Action::Accept;
            else if (key == "b") act = Action::Back;
            else if (key == "x") act = Action::ActionX;
            else if (key == "y") act = Action::ActionY;
            else if (key == "up") act = Action::Up;
            else if (key == "down") act = Action::Down;
            else if (key == "left") act = Action::Left;
            else if (key == "right") act = Action::Right;
            else if (key == "l1") act = Action::PagePrev;
            else if (key == "r1") act = Action::PageNext;
            else if (key == "start") act = Action::Menu;
            else if (key == "select") act = Action::Filter;
            else if (key == "enter") key = "\n";
            rk::LaunchRequest req;
            now += 0.05;
            if (act == Action::None) ui.update(now, 0.05, {}, true, 1, &req, key);
            else ui.update(now, 0.05, {act}, true, 1, &req);
            if (!req.rom_path.empty()) started += req.system_id + "/" + req.rom_filename + " ";
            if (!req.rom_path.empty()) last = req;
        }
        return started;
    }
};

// The date of another day, as romakase-ui writes it.
static std::string day(int offset) {
    const std::time_t t = std::time(nullptr) + offset * 86400;
    char text[16]{};
    std::strftime(text, sizeof(text), "%Y-%m-%d", std::localtime(&t));
    return text;
}

// Plays a "game", a shell script, with a limit in seconds. Returns the time that it ran.
static double play(const char* script, double limit, double save, int& counted, int& calls) {
    const pid_t game = fork();
    if (game == 0) {
        execl("/bin/sh", "sh", "-c", script, nullptr);
        _exit(127);
    }
    const double start = rk::play_clock();
    int status = 0;
    counted = calls = 0;
    rk::wait_with_limit(game, limit, [&](int s) { counted += s; ++calls; }, status, save);
    return rk::play_clock() - start;
}

int main(int, char** argv) {
    const fs::path data = argv[1];
    rk::Paths paths;
    paths.roms_dir = data / "roms";
    paths.card_roms_dir = data / "card/roms";
    paths.media_dir = data / "media";
    paths.esde_gamelists_dir = data / "gamelists";
    paths.conf_path = data / "romakase.conf";
    paths.state_path = data / "state.json";
    paths.profiles_dir = data / "profiles";
    paths.webdrop_code_path = data / "code";
    paths.password_flag = data / "has-password";
    paths.release_file = data / "release";
    paths.boot_dir = data / "boot";
    paths.update_progress = data / "progress";

    for (const char* game : {"romakase/calm.love", "romakase/wild.love", "snes/one.sfc", "snes/two.sfc"})
        write(data / "roms" / game, "x");
    write(data / "roms/romakase/gamelist.xml",
          "<gameList><game><path>./calm.love</path><name>Calm</name><favorite>true</favorite><kidgame>true</kidgame></game>"
          "<game><path>./wild.love</path><name>Wild</name></game></gameList>");
    write(paths.conf_path, "# a comment\nui.scheme=nord\n");
    write(paths.state_path, R"({"last_system": "", "games": {"romakase/wild.love": {"last_played": 1700000000, "play_count": 3, "favorite": false}}})");

    // The colour schemes. The website has the same list.
    {
        std::set<std::string> ids;
        std::string wrong;
        const std::string site = read(argv[2]);
        for (const auto& s : rk::all_schemes()) {
            std::string line = "{ id: '" + s.id + "', label: '" + s.label + "'";
            const std::pair<const char*, rk::Color> colors[] = {{"bg", s.bg}, {"fg", s.fg}, {"brightFg", s.bright_fg}, {"darkFg", s.dark_fg},
                                                                {"muted", s.muted}, {"accent", s.accent}, {"selection", s.selection}};
            for (const auto& [key, c] : colors) {
                char text[40];
                std::snprintf(text, sizeof text, ", %s: '#%02x%02x%02x'", key, static_cast<int>(c.r * 255 + 0.5f),
                              static_cast<int>(c.g * 255 + 0.5f), static_cast<int>(c.b * 255 + 0.5f));
                line += text;
            }
            if (!rk::valid_look_id(s.id) || !ids.insert(s.id).second || !has(site, (line + " }").c_str())) wrong += s.id + " ";
        }
        check("the launcher and the website have the same colour schemes", wrong.empty());
        if (!wrong.empty()) std::printf("      %s\n", wrong.c_str());
        const size_t start = site.find("Scheme[] = [");
        size_t count = 0;
        for (size_t at = start; (at = site.find("{ id: '", at)) != std::string::npos; ++at) ++count;
        check("the website has no other colour scheme", start != std::string::npos && count == ids.size());
        Launcher l(paths);
        check("an unknown scheme gives Romakase", rk::all_schemes()[static_cast<size_t>(rk::find_scheme_index("gone"))].id == "romakase" &&
              rk::PlayerConfig{}.scheme_id == "romakase");
    }

    // The first list is Continue Playing with Wild, then Romakase and Super Nintendo.
    {
        Launcher l(paths);
        check("the introduction takes the buttons at the first start", l.press("a a").empty());
        check("the introduction is not complete yet", !has(read(paths.conf_path), "ui.welcome"));
        l.press("start");
        check("START ends the introduction", has(read(paths.conf_path), "ui.welcome=done"));
        check("the other settings stay", has(read(paths.conf_path), "# a comment\nui.scheme=nord\n"));
        check("a game starts after the introduction", l.press("a") == "romakase/wild.love ");
    }
    {
        Launcher l(paths);
        check("the second start has no introduction", l.press("a") == "romakase/wild.love ");
    }

    // Kids mode from the last screen of the introduction. The picks are Romakase, Calm, Wild, SNES, one, two.
    write(paths.conf_path, "ui.scheme=nord\n");
    {
        Launcher l(paths);
        l.press("a right a a down a");
        check("the introduction changes the colours", has(read(paths.conf_path), "ui.scheme=one-dark"));
        l.press("down a start");
        check("no PIN without a game", l.press("1234").empty() && !has(read(paths.conf_path), "kids.pin"));
        l.press("a r1 down a start 123 a");
        check("a PIN has 4 digits", !has(read(paths.conf_path), "kids.pin"));
        l.press("b start 1234 a");
        const std::string conf = read(paths.conf_path), state = read(paths.state_path);
        check("kids mode is on", has(conf, "kids.enabled=1") && has(conf, "kids.pin="));
        check("the file does not show the PIN", !has(conf, "1234"));
        check("the introduction is complete", has(conf, "ui.welcome=done"));
        check("a pick keeps the favorite of gamelist.xml",
              has(state, R"("romakase/calm.love": {"last_played": 0, "play_count": 0, "favorite": true, "kids": true})"));
        check("a pick keeps the play history", has(state, R"("play_count": 3)"));
    }
    {
        Launcher l(paths);
        check("Continue Playing hides the other games", l.press("a") == "romakase/calm.love ");
        check("the list has 1 game", l.press("down a") == "romakase/calm.love ");
        check("the other systems have only the picks", l.press("right a right a down a") == "snes/one.sfc romakase/calm.love romakase/calm.love ");
        l.press("b x");
        check("the search does not find the other games", l.press("wild y a b").empty());
        check("the search finds the picks", l.press("x one y a") == "snes/one.sfc ");
    }
    {
        // The groups in kids mode: Colours, Sound, Connections, Players, System.
        Launcher l(paths);
        const std::string before = read(paths.conf_path);
        l.press("start up up a down a");
        l.press("0000 a a 9999 a b");
        check("a wrong PIN changes nothing", read(paths.conf_path) == before);
        l.press("a 1111 1111 1111 1234 a");
        check("5 wrong PINs block the page", has(read(paths.conf_path), "kids.enabled=1"));
        l.now += 31;
        l.press("1234 a");
        check("the PIN turns kids mode off after the wait", has(read(paths.conf_path), "kids.enabled=0"));
        check("all games are back", l.press("left a") == "romakase/wild.love ");
        check("the PIN stays", has(read(paths.conf_path), "kids.pin="));
    }
    {
        write(paths.conf_path, "kids.enabled=1\n");
        Launcher l(paths);
        check("kids mode has no introduction, because it opens the Wi-Fi settings", l.press("a") == "romakase/calm.love ");
        l.press("start up up a down a a");
        check("kids mode without a PIN can end", has(read(paths.conf_path), "kids.enabled=0"));
    }
    // The play time. The only game for kids is Calm again.
    const auto save_state = [&](const std::string& date, int seconds) {
        write(paths.state_path, "{\"kids_day\": \"" + date + "\", \"kids_seconds\": " + std::to_string(seconds) + ", \"games\": {}}");
    };
    fs::remove_all(data / "roms/snes");
    save_state("", 0);
    const std::string pin = rk::make_password_key("1234");
    const std::string kids = "ui.welcome=done\nkids.enabled=1\nkids.pin=" + pin + "\n";
    write(paths.conf_path, kids);
    {
        Launcher l(paths);
        check("no limit without a setting", !l.ui.kids_seconds_left());
        l.press("start up up a down a 1234 down down right right");
        check("the parent sets 30 minutes", has(read(paths.conf_path), "kids.minutes=30") && l.ui.kids_seconds_left() == 1800);
        l.press("left left");
        check("the limit goes back to none", has(read(paths.conf_path), "kids.minutes=0") && !l.ui.kids_seconds_left());
        l.press("left");
        check("the choices are a circle", has(read(paths.conf_path), "kids.minutes=180"));
    }
    write(paths.conf_path, kids + "kids.minutes=30\n");
    save_state(day(0), 1700);
    {
        Launcher l(paths);
        check("the time of today counts after a restart", l.ui.kids_seconds_left() == 100);
        check("a game starts while time is left", l.press("a") == "romakase/calm.love ");
        l.ui.add_kids_seconds(60);
        check("the played time is in the file at once", has(read(paths.state_path), "\"kids_seconds\": 1760"));
        l.ui.add_kids_seconds(60);
        check("no time is left", l.ui.kids_seconds_left() == 0);
    }
    {
        Launcher l(paths);
        check("no game starts after the limit", l.press("a a").empty());
        l.press("b");
        check("A asks for the PIN again after B", l.press("a").empty());
        l.press("b x");
        check("no game starts from the search", l.press("calm y a").empty());
        l.press("9999");
        check("a wrong PIN gives no time", l.ui.kids_seconds_left() == 0);
        l.press("1234");
        check("the PIN gives 30 minutes", l.ui.kids_seconds_left() == 1780);
        check("a game starts again", l.press("a") == "romakase/calm.love ");
        check("the PIN for more time does not open the settings", has(read(paths.conf_path), "kids.enabled=1"));
    }
    {
        Launcher l(paths);
        check("the extra time stays after a restart", l.ui.kids_seconds_left() == 1780);
    }
    save_state(day(-1), 1800);
    {
        Launcher l(paths);
        check("the next day has the full time", l.ui.kids_seconds_left() == 1800);
        l.ui.add_kids_seconds(60);
        check("the new day counts from zero", l.ui.kids_seconds_left() == 1740 && has(read(paths.state_path), day(0).c_str()));
    }
    save_state(day(1), 1800);
    {
        Launcher l(paths);
        check("an old date of the clock gives no new time", l.ui.kids_seconds_left() == 0);
    }
    write(paths.conf_path, "ui.welcome=done\nkids.minutes=30\n");
    {
        Launcher l(paths);
        check("the limit applies only in kids mode", !l.ui.kids_seconds_left() && l.press("a") == "romakase/calm.love ");
    }

    // The profiles. Continue Playing of the first profile has Wild, and gamelist.xml has a favorite.
    const fs::path second = data / "profiles/p2";
    const std::string first_state = R"({"last_system": "", "games": {"romakase/wild.love": {"last_played": 1700000000, "play_count": 3, "favorite": false}}})";
    write(paths.conf_path, "ui.welcome=done\nui.scheme=nord\n");
    write(paths.state_path, first_state);
    {
        Launcher l(paths);
        check("the first profile is active", l.ui.profile() == "main" && l.press("a") == "romakase/wild.love ");
        l.press("b select down a Bo enter");
        check("a new profile asks for its avatar", l.press("a") == "");
        const std::string conf = read(paths.conf_path);
        check("a new profile", has(conf, "profile.list=p2\n") && has(conf, "profile.active=p2\n") && has(conf, "profile.p2.name=Bo\n"));
        check("a new profile has no history", l.ui.profile() == "p2" && l.press("a") == "romakase/calm.love ");
        l.press("y");
        check("the favorites of gamelist.xml belong to the first profile", has(read(second / "state.json"), R"("favorite": true)"));
        l.ui.on_game_returned(l.last, false);
        check("the history goes to the profile", has(read(second / "state.json"), R"("play_count": 1)"));
        check("the history of the first profile stays", read(paths.state_path) == first_state);
        l.press("start right");
        check("each profile has its own colours", has(read(paths.conf_path), "ui.scheme=nord\n") && has(read(paths.conf_path), "profile.p2.ui.scheme=one-dark\n"));
    }
    {
        Launcher l(paths);
        check("the profile stays after a restart", l.ui.profile() == "p2" && l.ui.active_scheme().id == "one-dark");
        l.press("select y x x Kim enter");
        check("a new name", has(read(paths.conf_path), "profile.p2.name=Kim\n"));
        l.press("y z x x x x enter");
        check("a name is never empty", has(read(paths.conf_path), "profile.p2.name=Kim\n"));
        l.press("y x x x abcdefghijklmnop enter b b");
        check("a name has 12 characters", has(read(paths.conf_path), "profile.p2.name=abcdefghijkl\n"));
        l.press("select x a");
        check("the active profile stays", l.ui.profile() == "p2" && fs::exists(second));
        l.press("select up a");
        check("back to the first profile", l.ui.profile() == "main" && l.ui.active_scheme().id == "nord" && l.press("a") == "romakase/wild.love ");
    }
    {
        setenv("ROMAKASE_CONF", paths.conf_path.c_str(), 1);
        setenv("ROMAKASE_USERDATA", "/u", 1);
        rk::PlayerConfig cfg;
        std::string err;
        write(data / "roms/snes/one.sfc", "x");
        const auto saves = [&](const char* profile) {
            if (profile) setenv("ROMAKASE_PROFILE", profile, 1);
            else unsetenv("ROMAKASE_PROFILE");
            return rk::resolve_player_config("snes", data / "roms/snes/one.sfc", cfg, err) ? cfg.saves_dir + " " + cfg.states_dir + " " + cfg.scheme_id : err;
        };
        check("the first profile keeps its folders", saves("main") == "/u/saves/snes /u/states/snes nord");
        check("the second profile has own folders", saves("p2") == "/u/profiles/p2/saves/snes /u/profiles/p2/states/snes one-dark");
        check("a wrong profile is not a path", saves("../../etc") == "/u/saves/snes /u/states/snes nord");
        check("a game without the launcher uses the active profile", saves(nullptr) == "/u/saves/snes /u/states/snes nord");
        fs::remove_all(data / "roms/snes");
    }
    {
        const auto rom = data / "test.cue";
        const auto cores = data / "cores";
        const auto conf = data / "psx.conf";
        write(rom, "x");
        setenv("ROMAKASE_CONF", conf.c_str(), 1);
        setenv("ROMAKASE_CORE_DIR", cores.c_str(), 1);
        setenv("ROMAKASE_HANDHELD", "1", 1);
        rk::PlayerConfig cfg;
        std::string err;
        const auto psx = [&](const std::string& core = "") {
            return rk::resolve_player_config("psx", rom, cfg, err, core);
        };
        check("a handheld without PCSX uses Beetle", psx() && cfg.core_name == "mednafen_psx_hw");
        write(cores / "pcsx_rearmed_libretro.so", "x");
        check("PCSX shares memory cards but not states with Beetle", psx() && cfg.core_name == "pcsx_rearmed" &&
              cfg.saves_dir == "/u/saves/psx" && cfg.states_dir == "/u/states/psx/pcsx_rearmed");
        check("--core selects the matching states", psx("mednafen_psx_hw") && cfg.states_dir == "/u/states/psx");
        write(conf, "psx[\"test.cue\"].core=mednafen_psx_hw\n");
        check("a game can resume its Beetle state", psx() && cfg.core_name == "mednafen_psx_hw" &&
              cfg.states_dir == "/u/states/psx" && cfg.core_options.at("beetle_psx_hw_renderer") == "software");
        unsetenv("ROMAKASE_HANDHELD");
        setenv("ROMAKASE_CONF", paths.conf_path.c_str(), 1);
        check("the PC still uses Beetle with both cores installed", psx() && cfg.core_name == "mednafen_psx_hw");
        unsetenv("ROMAKASE_CORE_DIR");
    }
    write(paths.conf_path, read(paths.conf_path) + "kids.pin=" + pin + "\nprofile.p2.kids.enabled=1\n");
    {
        Launcher l(paths);
        check("kids mode of another profile changes nothing here", l.press("a") == "romakase/wild.love ");
        l.press("b select down a");
        check("the second profile has kids mode", l.ui.profile() == "p2" && l.press("a right a") == "romakase/calm.love romakase/calm.love ");
        l.press("b select up a b start up up a a up a b b b");
        check("a child cannot leave the profile", l.ui.profile() == "p2");
        l.press("select 1234 up a");
        check("the PIN opens the other profiles", l.ui.profile() == "main" && l.press("a") == "romakase/wild.love ");
        l.press("b select x a");
        check("the first profile stays", read(paths.state_path) == first_state);
        l.press("select down x b b b");
        check("no deletion without a yes", fs::exists(second / "state.json"));
        l.press("select down x a b b");
        check("the profile and its saves are away", !fs::exists(second) && !has(read(paths.conf_path), "profile."));
        fs::create_directories(second);
        l.press("select down a Z x enter b");
        check("the folder of a deleted profile stays free", l.ui.profile() == "p3" && has(read(paths.conf_path), "profile.list=p3\n"));
        check("a profile without a name", !has(read(paths.conf_path), "p3.name"));
    }
    write(paths.conf_path, "ui.welcome=done\nprofile.list=../../x, p2,p2,main\nprofile.active=../../x\n");
    {
        Launcher l(paths);
        check("a wrong line in romakase.conf is not a path", l.ui.profile() == "main");
        l.press("select down a");
        check("the list has only the real profile", l.ui.profile() == "p2");
    }

    // The question at each start.
    write(paths.conf_path, "ui.welcome=done\nprofile.list=p2,p3\nprofile.p2.kids.enabled=1\nprofile.p3.kids.enabled=1\nkids.pin=" + pin + "\n");
    {
        Launcher l(paths);
        l.ui.open_picker();
        check("the start waits for a profile", l.press("b start x select") == "" && l.ui.profile() == "main");
        l.press("y right down a");
        check("the picker saves an avatar", has(read(paths.conf_path), "profile.main.avatar=viking\n") == false && has(read(paths.conf_path), "profile.main.avatar=wizard\n"));
        l.press("y down b");
        check("B keeps the avatar", has(read(paths.conf_path), "profile.main.avatar=wizard\n"));
        l.press("right a");
        check("a parent opens the profile of a child without a PIN", l.ui.profile() == "p2" && !l.press("a").empty());
    }
    {
        Launcher l(paths);
        l.ui.open_picker();
        l.press("right a");
        check("a child opens the profile of another child", l.ui.profile() == "p3");
        l.ui.open_picker();
        l.press("left left a 9999");
        check("a wrong PIN does not open the profile of a parent", l.ui.profile() == "p3");
        l.press("b y a");
        check("a child does not change the avatar of a parent", l.ui.profile() == "p3" && has(read(paths.conf_path), "profile.main.avatar=wizard\n"));
        l.press("b right right right a");
        l.press("Eve enter");
        check("a new profile needs the PIN", !has(read(paths.conf_path), "Eve"));
        l.press("b left left left a 1234");
        check("the PIN opens the profile of a parent", l.ui.profile() == "main" && !l.press("a").empty());
    }
    {
        Launcher l(paths);
        l.ui.open_picker();
        l.press("left a b");
        check("B leaves the name of a new profile", l.press("a b") == "" && l.ui.profile() == "main");
        l.press("a Eve enter left a");
        check("the picker adds a profile", l.ui.profile() == "p4" && has(read(paths.conf_path), "profile.p4.name=Eve\n") && has(read(paths.conf_path), "profile.p4.avatar="));
        check("the new profile plays at once", !l.press("a").empty());
        l.press("b select down down a b b");
        check("the question at the start can go away", has(read(paths.conf_path), "ui.pick_profile=0\n"));
        l.ui.open_picker();
        check("no question at the start", !l.press("a").empty());
    }
    fs::remove_all(second);

    write(paths.conf_path, "ui.welcome=done\n");
    {
        Launcher l(paths);
        l.press("start up a down a a");
        check("the developer mode keeps the device awake", has(read(paths.conf_path), "system.nosleep=1\n"));
    }

    // Time format (24-hour and 12-hour).
    {
        const auto fmt = [](int hour, int min, bool use_12h) {
            std::tm tm{};
            tm.tm_hour = hour;
            tm.tm_min = min;
            return rk::format_clock_time(tm, use_12h);
        };
        check("24-hour time formatting",
              fmt(0, 0, false) == "00:00" && fmt(1, 5, false) == "01:05" &&
              fmt(12, 0, false) == "12:00" && fmt(13, 5, false) == "13:05" &&
              fmt(23, 59, false) == "23:59");
        check("12-hour time formatting",
              fmt(0, 0, true) == "12:00 AM" && fmt(1, 5, true) == "1:05 AM" &&
              fmt(12, 0, true) == "12:00 PM" && fmt(13, 5, true) == "1:05 PM" &&
              fmt(23, 59, true) == "11:59 PM");
    }
    write(paths.conf_path, "ui.welcome=done\n");
    {
        Launcher l(paths);
        check("time format defaults to 24-hour", !l.ui.is_clock_12h());
        l.press("start up a down down right");
        check("System > Time format switches to 12-hour", l.ui.is_clock_12h() && has(read(paths.conf_path), "ui.clock=12h\n"));
        l.press("left");
        check("System > Time format switches back to 24-hour", !l.ui.is_clock_12h() && has(read(paths.conf_path), "ui.clock=24h\n"));
        l.press("a");
        check("A toggles Time format to 12-hour", l.ui.is_clock_12h() && has(read(paths.conf_path), "ui.clock=12h\n"));
    }
    {
        Launcher l(paths);
        check("12-hour time format persists after restart", l.ui.is_clock_12h());
    }

    // The home screen and the menu. The systems are Continue Playing, Romakase and Super Nintendo.
    write(data / "roms/snes/one.sfc", "x");
    write(data / "roms/snes/two.sfc", "x");
    write(paths.conf_path, "ui.welcome=done\n");
    write(paths.state_path, first_state);
    {
        Launcher l(paths);
        check("up and down select a game", l.press("right right down a up a") == "snes/two.sfc snes/one.sfc ");
        check("left and right change the system", l.press("left a right right a") == "romakase/calm.love romakase/wild.love ");
        check("B goes back to the system", l.press("left down b up a") == "snes/two.sfc ");
        l.press("b y");
        check("Y works on the highlighted game", has(read(paths.state_path), R"("snes/two.sfc": {"last_played": 0, "play_count": 0, "favorite": true)"));
        check("SELECT shows only the favorites of the system", l.press("down select a down a") == "snes/two.sfc snes/two.sfc ");
        check("R1 stops at the last game", l.press("select l1 a r1 r1 a") == "snes/one.sfc snes/two.sfc ");
    }
    write(paths.state_path, first_state);
    {
        Launcher l(paths);
        l.press("right right start down down a down right b b");
        check("a menu row without a selected game applies to all systems", has(read(paths.conf_path), "global.scaling=integer\n"));
        l.press("down start down down a down right right right");
        check("a menu row with a selected game applies to its system", has(read(paths.conf_path), "snes.scaling="));
        l.press("b b");
        check("B leaves the rows, then the menu", !l.press("a").empty());
        l.press("start up a left");
        check("left goes back to the groups", l.press("b a") != "");
    }

    // Time zone picker and helpers.
    {
        check("time zone labels strip continent and underscores",
              rk::format_timezone_label("UTC") == "UTC" &&
              rk::format_timezone_label("America/New_York") == "New York" &&
              rk::format_timezone_label("America/Argentina/Buenos_Aires") == "Argentina / Buenos Aires" &&
              rk::format_timezone_label("Europe/Oslo") == "Oslo" &&
              rk::format_timezone_label("Etc/GMT+5") == "Etc / GMT+5");
        check("UTC offset formatting",
              rk::format_utc_offset(0) == "UTC+0" &&
              rk::format_utc_offset(-18000) == "UTC-5" &&
              rk::format_utc_offset(3600) == "UTC+1" &&
              rk::format_utc_offset(19800) == "UTC+5:30" &&
              rk::format_utc_offset(-12600) == "UTC-3:30");
        const std::time_t winter = 1798389300; // 2026-12-27 16:35:00 UTC
        check("TZif UTC offsets match expected zones",
              rk::timezone_utc_offset(paths.zoneinfo_dir, "UTC", winter) == 0 &&
              rk::timezone_utc_offset(paths.zoneinfo_dir, "Asia/Tokyo", winter) == 9 * 3600 &&
              rk::timezone_utc_offset(paths.zoneinfo_dir, "America/New_York", winter) == -5 * 3600 &&
              !rk::timezone_utc_offset(paths.zoneinfo_dir, "No/Zone", winter));
    }
    write(paths.conf_path, "ui.welcome=done\nsystem.timezone=Asia/Tokyo\n");
    {
        Launcher l(paths);
        const std::time_t noon = 12 * 3600; // in UTC
        check("the clock has the time zone from romakase.conf", std::localtime(&noon)->tm_hour == 21 && l.ui.timezone() == "Asia/Tokyo");
        // System > Time zone opens on the active region (Asia) and city (Tokyo); B cancels cleanly.
        l.press("start up a down down down a a b b b b");
        check("B leaves the time zone picker without changing it", l.ui.timezone() == "Asia/Tokyo");
        // Pick UTC directly from the region list (jump up from Asia to UTC or wrap).
        // Regions: UTC, Africa, America, Antarctica, Arctic, Asia, ...
        l.press("start up a down down down a up up up up up a");
        check("selecting UTC updates romakase.conf and TZ immediately",
              l.ui.timezone() == "UTC" && has(read(paths.conf_path), "system.timezone=UTC\n") &&
              std::localtime(&noon)->tm_hour == 12);
        // From Main menu (cursor still on Time zone), open again -> cursor on UTC -> down x2 = America -> A -> R1 (B*) -> A.
        l.press("a down down a r1 a");
        const std::string picked = l.ui.timezone();
        check("picking a city after R1 letter jump saves and applies it",
              picked.starts_with("America/B") && has(read(paths.conf_path), ("system.timezone=" + picked + "\n").c_str()));
        // Open again -> cursor starts on America -> A -> L1 jumps back to 'A' -> A selects an America/A* zone.
        l.press("a a l1 a");
        check("L1 jumps back to the previous letter", l.ui.timezone().starts_with("America/A"));
    }
    {
        Launcher l(paths);
        check("selected time zone persists after restart", l.ui.timezone().starts_with("America/A"));
    }
    unsetenv("TZ");
    write(paths.conf_path, "ui.welcome=done\nsystem.timezone=No/Zone\n");
    {
        Launcher l(paths);
        check("an unknown time zone changes nothing", !getenv("TZ"));
    }
    tzset();

    int counted = 0, calls = 0;
    const std::string saved = (data / "saved").string();
    double ran = play(("trap 'echo yes >" + saved + "; exit 0' TERM; while :; do sleep 0.05; done").c_str(), 1.2, 5, counted, calls);
    check("a game saves when the time is over", has(read(saved), "yes") && ran >= 1.2 && ran < 2.5 && counted == 1);
    ran = play("trap '' TERM; while :; do sleep 0.05; done", 0.5, 1.0, counted, calls);
    check("a game that does not stop ends after the time to save", ran >= 1.5 && ran < 3.0);
    ran = play("sleep 0.3", 60, 5, counted, calls);
    check("a game can end before the limit", ran < 1.5 && counted == 0 && calls == 0);

    char text[8];
    setenv(rk::kStopAt, std::to_string(rk::play_clock() + 42.5).c_str(), 1);
    check("the countdown shows the last minute", rk::play_time_notice(text) && std::string(text) == "0:42");

    // The second card of a handheld.
    {
        const fs::path both = data / "both";
        rk::Paths p = paths;
        p.roms_dir = both / "system";
        p.card_roms_dir = both / "card/roms";
        p.state_path = both / "state.json";
        p.conf_path = both / "romakase.conf";
        write(p.conf_path, "ui.welcome=done\n");
        write(p.state_path, R"({"last_system": "psx", "games": {}})");
        write(both / "system/snes/one.sfc", "x");
        write(both / "system/snes/both.sfc", "x");
        const auto names = [&] {
            std::string out;
            for (const auto& lib : rk::scan_library(p, {}))
                for (const auto& g : lib.games) out += lib.def.id + "/" + g.title + (g.path.starts_with(p.card_roms_dir) ? "@card " : " ");
            return out;
        };
        check("the library works without a second card", names() == "snes/both snes/one ");

        Launcher l(p);
        const auto wait = [&](double seconds) {
            for (const double end = l.now + seconds; l.now < end; l.now += 0.1) l.ui.update(l.now, 0.05, {}, false, 1, nullptr);
        };
        wait(2.0);
        write(both / "new/snes/both.sfc", "x");
        write(both / "new/snes/two.sfc", "x");
        write(both / "new/snes/gamelist.xml", "<gameList><game><path>./two.sfc</path><name>Zwei</name></game></gameList>");
        write(both / "new/psx/disc.cue", "x");
        write(both / "new/psx/disc.bin", "x");
        fs::create_directories(both / "card");
        fs::rename(both / "new", both / "card/roms");
        check("the library shows the games of both cards", names() == "snes/both snes/one snes/Zwei@card psx/disc@card ");
        wait(2.0);
        check("the launcher finds the card and selects the last system", l.press("a") == "psx/disc.cue " &&
              l.last.rom_path == (both / "card/roms/psx/disc.cue").string());
        l.press("b");
        fs::create_directories(both / "card/roms/nes");
        wait(1.0);
        write(both / "card/roms/nes/new.nes", "x");
        wait(1.0);
        check("a new game on the card shows without a restart", has(l.press("right a b right a"), "nes/new.nes"));
        fs::rename(both / "card/roms", both / "gone");
        wait(2.0);
        check("the games go away with the card", names() == "snes/both snes/one " && has(l.press("b a"), "snes/"));
    }

    // The power button. A game that ignores the end gets the time to save, then it stops.
    {
        const pid_t game = fork();
        if (game == 0) {
            execl("/bin/sh", "sh", "-c", "trap '' TERM; while :; do sleep 0.1; done", nullptr);
            _exit(127);
        }
        const double start = rk::play_clock();
        int status = 0;
        rk::wait_with_limit(game, HUGE_VAL, [](int) {}, status, 0.5, [&] { return rk::play_clock() - start > 0.3; });
        const double ran = rk::play_clock() - start;
        check("the power button ends a game without a time limit", ran >= 0.8 && ran < 2.0);

        using Answer = rk::PowerPrompt::Answer;
        rk::PowerPrompt prompt;
        prompt.open(true, false);
        check("the first button keeps the device on", prompt.update({Action::Accept}) == Answer::Stay && !prompt.is_open());
        prompt.open(true, false);
        check("the second button turns the device off", prompt.update({Action::Right, Action::Accept}) == Answer::TurnOff);
        prompt.open(true, false);
        check("B keeps the device on", prompt.update({Action::Right, Action::Back, Action::Accept}) == Answer::Stay);
        prompt.open(false, true);
        check("the device stays on during an update", prompt.update({Action::Right, Action::Accept}) == Answer::Stay);

        using Press = rk::PowerKey::Result;
        rk::PowerKey pc(false);
        check("on a computer, a press counts at once", pc.change(true, 10.0) == Press::Press && pc.change(false, 10.2) == Press::None);
        check("a press of 3 seconds turns a computer off", pc.change(true, 20.0) == Press::Press &&
              pc.check(22.9) == Press::None && pc.check(23.0) == Press::TurnOff && pc.change(false, 23.5) == Press::None);
        rk::PowerKey hand(true);
        check("on a handheld, a press counts when it ends", hand.change(true, 10.0) == Press::None &&
              hand.check(10.1) == Press::None && hand.change(false, 10.2) == Press::Press);
        check("a press of 3 seconds turns a handheld off and does not let it sleep", hand.change(true, 20.0) == Press::None &&
              hand.check(23.0) == Press::TurnOff && hand.change(false, 23.5) == Press::None);
        check("a late report of a long press turns a handheld off", hand.change(true, 30.0) == Press::None &&
              hand.change(false, 33.5) == Press::TurnOff);
        check("the thread wakes up for the end of a long press", hand.wait(40.0) < 0.0 && hand.change(true, 40.0) == Press::None &&
              std::abs(hand.wait(41.0) - 2.0) < 1e-9 && hand.change(false, 41.0) == Press::Press && hand.wait(41.0) < 0.0);
        hand.woke(50.0);
        check("the press that wakes a handheld does nothing else", hand.change(true, 50.4) == Press::None &&
              hand.check(54.0) == Press::None && hand.change(false, 54.0) == Press::None);
        check("the next press lets it sleep again", hand.change(true, 55.0) == Press::None && hand.change(false, 55.1) == Press::Press);
        hand.change(true, 60.0);
        hand.woke(70.0);
        check("a press from before the sleep does not turn a handheld off", hand.check(70.0) == Press::None &&
              hand.change(false, 70.1) == Press::None);

        write(data / "stats/success", "4\n");
        write(data / "stats/fail", "1\n");
        const auto counts = rk::sleep_counts(data / "stats");
        const auto none = rk::sleep_counts(data / "no-stats");
        check("the launcher reads how often the device slept", counts.done == 4 && counts.failed == 1 && none.done == 0 && none.failed == 0);

        write(data / "backlight/panel/bl_power", "0\n");
        rk::set_backlight_power(false, data / "backlight");
        check("backlight blanks before sleep", read(data / "backlight/panel/bl_power") == "4\n");
        rk::set_backlight_power(true, data / "backlight");
        check("backlight unblanks after sleep", read(data / "backlight/panel/bl_power") == "0\n");

        // A slow suspend whose CLOCK_MONOTONIC jump exceeds the timeout still succeeds once stats increment.
        write(data / "stats/success", "4\n");
        write(data / "stats/fail", "0\n");
        write(data / "bin/systemctl", "#!/bin/sh\n(sleep 0.015; echo 5 > \"" + (data / "stats/success").string() + "\") >/dev/null 2>&1 &\n");
        std::filesystem::permissions(data / "bin/systemctl", std::filesystem::perms::owner_all);
        const char* old_path = std::getenv("PATH");
        const std::string test_path = (data / "bin").string() + ":" + (old_path ? old_path : "");
        setenv("PATH", test_path.c_str(), 1);
        check("sleep_device succeeds when suspend finishes past the timeout", rk::sleep_device(data / "stats", 0.01));
        if (old_path) setenv("PATH", old_path, 1);
    }

    std::printf(failures ? "%d checks failed\n" : "All checks passed\n", failures);
    return failures != 0;
}
CPP

read -ra flags < <(pkg-config --cflags --libs sdl2 freetype2 libwebp libpng libjpeg sndfile libcrypto)
jobs=()
for src in "$TMP/test.cpp" "$APP"/{audio,community,config,configgen,font,gl_api,gl_renderer,image,launcher,library,net_bt,power_button,process,qr,system_update,ui,ui_community,ui_home,ui_menu,ui_profiles,volume_osd,webdrop_auth}.cpp; do
  "${CXX:-g++}" -std=c++20 -O1 -Wall -Wextra -Wno-unused-parameter -I"$APP" "${flags[@]}" -c -o "$TMP/$(basename "$src" .cpp).o" "$src" &
  jobs+=($!)
done
for job in "${jobs[@]}"; do wait "$job"; done
"${CXX:-g++}" -o "$TMP/test" "$TMP"/*.o "${flags[@]}" -ldl -pthread

# wpctl reports the volume of this computer, and the row of the volume then moves the others.
mkdir "$TMP/bin"
printf '#!/bin/sh\nexit 1\n' >"$TMP/bin/wpctl"
cp "$TMP/bin/wpctl" "$TMP/bin/sudo" # the settings of this computer stay as they are
chmod +x "$TMP/bin/"*
PATH="$TMP/bin:$PATH" ROMAKASE_DEFAULTS="$ROOT/config/defaults.yml" "$TMP/test" "$TMP/data" "$ROOT/site/src/data/schemes.ts"
