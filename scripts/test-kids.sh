#!/usr/bin/env bash
#
# Test kids mode and the introduction. The script compiles the launcher without
# its window and presses the buttons of a gamepad.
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
#include "ui.hpp"

#include <cstdio>
#include <filesystem>
#include <fstream>
#include <iterator>
#include <sstream>

namespace fs = std::filesystem;
using rk::Action;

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
            else if (key == "r1") act = Action::PageNext;
            else if (key == "start") act = Action::Menu;
            rk::LaunchRequest req;
            now += 0.05;
            if (act == Action::None) ui.update(now, 0.05, {}, true, 1, &req, key);
            else ui.update(now, 0.05, {act}, true, 1, &req);
            if (!req.rom_path.empty()) started += req.system_id + "/" + req.rom_filename + " ";
        }
        return started;
    }
};

int main(int, char** argv) {
    const fs::path data = argv[1];
    rk::Paths paths;
    paths.roms_dir = data / "roms";
    paths.media_dir = data / "media";
    paths.esde_gamelists_dir = data / "gamelists";
    paths.conf_path = data / "romakase.conf";
    paths.state_path = data / "state.json";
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

    // The first list is Continue Playing with Wild, then Romakase and Super Nintendo.
    {
        Launcher l(paths);
        check("the introduction takes the buttons at the first start", l.press("a a").empty());
        check("the introduction is not complete yet", !has(read(paths.conf_path), "ui.welcome"));
        l.press("start");
        check("START ends the introduction", has(read(paths.conf_path), "ui.welcome=done"));
        check("the other settings stay", has(read(paths.conf_path), "# a comment\nui.scheme=nord\n"));
        check("a game starts after the introduction", l.press("a a") == "romakase/wild.love ");
    }
    {
        Launcher l(paths);
        check("the second start has no introduction", l.press("a a") == "romakase/wild.love ");
    }

    // Kids mode from the last screen of the introduction. The picks are Romakase, Calm, Wild, SNES, one, two.
    write(paths.conf_path, "ui.scheme=nord\n");
    {
        Launcher l(paths);
        l.press("a right a a down a");
        check("the introduction changes the colours", has(read(paths.conf_path), "ui.scheme=everforest"));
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
        check("Continue Playing hides the other games", l.press("a a") == "romakase/calm.love ");
        check("the list has 1 game", l.press("down a") == "romakase/calm.love ");
        check("the other systems have only the picks", l.press("r1 a down a r1 a") == "snes/one.sfc snes/one.sfc romakase/calm.love ");
        l.press("b x");
        check("the search does not find the other games", l.press("wild y a b").empty());
        check("the search finds the picks", l.press("x one y a") == "snes/one.sfc ");
    }
    {
        // The rows without a volume: scheme, music, kids mode, restart, power off.
        Launcher l(paths);
        const std::string before = read(paths.conf_path);
        l.press("start up up up a");
        l.press("0000 a a 9999 a b");
        check("a wrong PIN changes nothing", read(paths.conf_path) == before);
        l.press("a 1111 1111 1111 1234 a");
        check("5 wrong PINs block the page", has(read(paths.conf_path), "kids.enabled=1"));
        l.now += 31;
        l.press("1234 a");
        check("the PIN turns kids mode off after the wait", has(read(paths.conf_path), "kids.enabled=0"));
        check("all games are back", l.press("left a a") == "romakase/wild.love ");
        check("the PIN stays", has(read(paths.conf_path), "kids.pin="));
    }
    {
        write(paths.conf_path, "kids.enabled=1\n");
        Launcher l(paths);
        check("kids mode has no introduction, because it opens the Wi-Fi settings", l.press("a a") == "romakase/calm.love ");
        l.press("start up up up a a");
        check("kids mode without a PIN can end", has(read(paths.conf_path), "kids.enabled=0"));
    }
    std::printf(failures ? "%d checks failed\n" : "All checks passed\n", failures);
    return failures != 0;
}
CPP

read -ra flags < <(pkg-config --cflags --libs sdl2 freetype2 libwebp libpng libjpeg sndfile libcrypto)
jobs=()
for src in "$TMP/test.cpp" "$APP"/{audio,community,config,font,gl_api,gl_renderer,image,launcher,library,net_bt,process,qr,system_update,ui,ui_community,volume_osd,webdrop_auth}.cpp; do
  "${CXX:-g++}" -std=c++20 -O1 -Wall -Wextra -Wno-unused-parameter -I"$APP" "${flags[@]}" -c -o "$TMP/$(basename "$src" .cpp).o" "$src" &
  jobs+=($!)
done
for job in "${jobs[@]}"; do wait "$job"; done
"${CXX:-g++}" -o "$TMP/test" "$TMP"/*.o "${flags[@]}" -ldl -pthread

# wpctl reports the volume of this computer, and the row of the volume then moves the others.
mkdir "$TMP/bin"
printf '#!/bin/sh\nexit 1\n' >"$TMP/bin/wpctl"
chmod +x "$TMP/bin/wpctl"
PATH="$TMP/bin:$PATH" "$TMP/test" "$TMP/data"
