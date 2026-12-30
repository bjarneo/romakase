#include "audio.hpp"
#include "config.hpp"
#include "configgen.hpp"
#include "font.hpp"
#include "gl_api.hpp"
#include "gl_renderer.hpp"
#include "image.hpp"
#include "input.hpp"
#include "launcher.hpp"
#include "power_button.hpp"
#include "system_update.hpp"
#include "ui.hpp"
#include "webdrop.hpp"

#include <SDL2/SDL.h>
#include <algorithm>
#include <cmath>
#include <csignal>
#include <cstdio>
#include <cstdlib>
#include <ctime>
#include <filesystem>
#include <future>
#include <optional>
#include <sstream>
#include <string>
#include <string_view>
#include <utility>
#include <vector>

namespace {

// PipeWire can start after the launcher. Without it, SDL opens the sound card
// directly, and then PipeWire cannot use the card.
bool audio_server_ready() {
    const char* dir = std::getenv("PIPEWIRE_RUNTIME_DIR");
    if (!dir) dir = std::getenv("XDG_RUNTIME_DIR");
    std::error_code ec;
    return !dir || std::filesystem::exists(std::filesystem::path(dir) / "pipewire-0", ec);
}

// The menu is on the screen. romakase-boot-rest.service waits for this file,
// and the log of the session gets the time since the start of the kernel.
void report_menu() {
    timespec t{};
    clock_gettime(CLOCK_BOOTTIME, &t);
    std::fprintf(stderr, "romakase-ui: menu on the screen at %.2f s\n", t.tv_sec + t.tv_nsec / 1e9);
    if (const char* dir = std::getenv("XDG_RUNTIME_DIR")) {
        const auto path = std::filesystem::path(dir) / "romakase-menu";
        if (FILE* f = std::fopen(path.c_str(), "we")) std::fclose(f);
    }
}

void draw_splash(rk::GlRenderer& r, const rk::Scheme& sc, float seconds, float opacity) {
    const float cx = r.vw() * 0.5f;
    r.draw_rect(0, 0, r.vw(), r.vh(), sc.bg.with_alpha(opacity));
    r.draw_pixel_field(seconds, sc.accent, 0.14f * opacity);
    r.draw_logo(cx, 462, std::min(232.f, r.vw() * 0.145f), sc, opacity, true);

    const float unit = r.tile_unit(5);
    r.draw_tiles(cx - 44 * unit, 647, 15, unit, std::fmod(seconds * 18, 20.f), 5, sc, opacity);
}

void print_usage() {
    std::printf(
        "Usage: romakase-ui [options]\n"
        "  --roms <dir>         ROM directory (default: /userdata/roms)\n"
        "  --card-roms <dir>    ROM directory of the second card (default: /mnt/card/roms)\n"
        "  --media <dir>        Media directory (default: /userdata/media)\n"
        "  --scenes <dir>       Scene masters directory (default: /usr/share/romakase/scenes)\n"
        "  --bgm <path>         Background music file (default: /usr/share/romakase/audio/bgm.opus)\n"
        "  --fonts <dir>        Fonts directory (default: /usr/share/fonts/TTF)\n"
        "  --conf <path>        romakase.conf path (default: /userdata/system/romakase.conf)\n"
        "  --state <path>       state.json path (default: /userdata/system/state.json)\n"
        "  --configgen <path>   romakase-configgen path (default: /usr/local/bin/romakase-configgen)\n"
        "  --community <url>    List of the community (default: the website)\n"
        "  --schemes <dir>      More colour schemes (default: /userdata/system/schemes)\n"
        "  --shaders <dir>      More shaders (default: /userdata/system/shaders)\n"
        "  --community-dir <dir> Covers and installed games (default: /userdata/system/community)\n"
        "  --scheme <id>        Initial colour scheme override\n"
        "  --view <name>        Initial view: system | gamelist | menu | kids | community | welcome | profiles | splash | loading | power (screenshot only)\n"
        "  --press <list>       Buttons to press before the screenshot, for example a,down,start. =1234 types text\n"
        "  --at <seconds>       Time of the picture for --view loading (default: 0.9)\n"
        "  --windowed           Run in a 1280x720 window instead of fullscreen\n"
        "  --size <WxH>         Window size for --windowed or --screenshot\n"
        "  --screenshot <path>  Render one frame to a PNG file and exit\n"
    );
}

} // namespace

int main(int argc, char** argv) {
    // Multi-call dispatch before SDL init for headless CLI, native game player, and web-drop daemon.
    if (argc > 0 && argv[0]) {
        std::string prog = std::filesystem::path(argv[0]).filename().string();
        if (prog == "romakase-configgen") {
            return rk::run_configgen_cli(argc, argv);
        }
        if (prog == "romakase-play") {
            return rk::run_player_cli(argc, argv);
        }
        if (prog == "romakase-webdrop") {
            return rk::run_webdrop_server(argc, argv);
        }
    }
    if (argc > 1) {
        std::string first = argv[1];
        if (first == "--configgen") return rk::run_configgen_cli(argc, argv);
        if (first == "--play") return rk::run_player_cli(argc, argv);
        if (first == "--webdrop") return rk::run_webdrop_server(argc, argv);
    }

    std::srand(static_cast<unsigned int>(std::time(nullptr)));

    rk::Paths paths;
    std::string scheme_override;
    std::string view_arg = "system";
    std::string screenshot_path;
    std::string press;
    bool bgm_override = false;
    bool windowed = false;
    float loading_at = 0.9f; // seconds, for --view loading
    int req_w = 1920;
    int req_h = 1080;

    for (int i = 1; i < argc; ++i) {
        std::string a = argv[i];
        auto next = [&](const char* flag) -> std::string {
            if (i + 1 >= argc) {
                std::fprintf(stderr, "romakase-ui: missing value for %s\n", flag);
                std::exit(2);
            }
            return argv[++i];
        };

        if (a == "--roms") paths.roms_dir = next("--roms");
        else if (a == "--card-roms") paths.card_roms_dir = next("--card-roms");
        else if (a == "--media") paths.media_dir = next("--media");
        else if (a == "--scenes") paths.scenes_dir = next("--scenes");
        else if (a == "--bgm") { paths.bgm_path = next("--bgm"); bgm_override = true; }
        else if (a == "--fonts") paths.fonts_dir = next("--fonts");
        else if (a == "--conf") paths.conf_path = next("--conf");
        else if (a == "--state") paths.state_path = next("--state");
        else if (a == "--profiles") paths.profiles_dir = next("--profiles");
        else if (a == "--configgen") paths.configgen_bin = next("--configgen");
        else if (a == "--schemes") paths.schemes_dir = next("--schemes");
        else if (a == "--shaders") paths.shaders_dir = next("--shaders");
        else if (a == "--community") paths.community_url = next("--community");
        else if (a == "--community-dir") paths.community_dir = next("--community-dir");
        else if (a == "--scheme") scheme_override = next("--scheme");
        else if (a == "--view") view_arg = next("--view");
        else if (a == "--press") press = next("--press");
        else if (a == "--at") loading_at = std::strtof(next("--at").c_str(), nullptr);
        else if (a == "--windowed") { windowed = true; req_w = 1280; req_h = 720; }
        else if (a == "--screenshot") screenshot_path = next("--screenshot");
        else if (a == "--size") {
            std::string sz = next("--size");
            if (std::sscanf(sz.c_str(), "%dx%d", &req_w, &req_h) != 2 || req_w <= 0 || req_h <= 0) {
                std::fprintf(stderr, "romakase-ui: invalid --size '%s'\n", sz.c_str());
                return 2;
            }
        } else if (a == "-h" || a == "--help") {
            print_usage();
            return 0;
        }
    }

    SDL_SetHint(SDL_HINT_VIDEO_ALLOW_SCREENSAVER, "0");
    SDL_SetHint(SDL_HINT_GAMECONTROLLER_USE_BUTTON_LABELS, "1");
    if (SDL_Init(SDL_INIT_VIDEO | SDL_INIT_GAMECONTROLLER) != 0) {
        std::fprintf(stderr, "romakase-ui: SDL_Init failed: %s\n", SDL_GetError());
        return 1;
    }

    SDL_GL_SetAttribute(SDL_GL_CONTEXT_PROFILE_MASK, SDL_GL_CONTEXT_PROFILE_ES);
    SDL_GL_SetAttribute(SDL_GL_CONTEXT_MAJOR_VERSION, 3);
    SDL_GL_SetAttribute(SDL_GL_CONTEXT_MINOR_VERSION, 0);
    SDL_GL_SetAttribute(SDL_GL_RED_SIZE, 8);
    SDL_GL_SetAttribute(SDL_GL_GREEN_SIZE, 8);
    SDL_GL_SetAttribute(SDL_GL_BLUE_SIZE, 8);
    SDL_GL_SetAttribute(SDL_GL_ALPHA_SIZE, 8);
    SDL_GL_SetAttribute(SDL_GL_DOUBLEBUFFER, 1);

    Uint32 win_flags = SDL_WINDOW_OPENGL | SDL_WINDOW_ALLOW_HIGHDPI;
    if (!screenshot_path.empty()) {
        win_flags |= SDL_WINDOW_HIDDEN;
    } else if (windowed) {
        win_flags |= SDL_WINDOW_RESIZABLE;
    } else {
        win_flags |= SDL_WINDOW_FULLSCREEN_DESKTOP;
    }

    SDL_Window* window = SDL_CreateWindow(
        "Romakase",
        SDL_WINDOWPOS_CENTERED, SDL_WINDOWPOS_CENTERED,
        req_w, req_h, win_flags);
    if (!window) {
        std::fprintf(stderr, "romakase-ui: SDL_CreateWindow failed: %s\n", SDL_GetError());
        SDL_Quit();
        return 1;
    }

    SDL_GLContext gl_ctx = SDL_GL_CreateContext(window);
    if (!gl_ctx) {
        std::fprintf(stderr, "romakase-ui: SDL_GL_CreateContext (GLES 3.0) failed: %s\n", SDL_GetError());
        SDL_DestroyWindow(window);
        SDL_Quit();
        return 1;
    }

    if (!rk::gl::load(true)) {
        std::fprintf(stderr, "romakase-ui: GLES 3.0 function loader failed\n");
        SDL_GL_DeleteContext(gl_ctx);
        SDL_DestroyWindow(window);
        SDL_Quit();
        return 1;
    }

    SDL_GL_SetSwapInterval(1);
    SDL_ShowCursor(SDL_DISABLE);

    int exit_code = 0;
    {
        rk::GlRenderer renderer;
        if (!renderer.init()) {
            std::fprintf(stderr, "romakase-ui: GlRenderer init failed\n");
            exit_code = 1;
            goto cleanup_sdl;
        }

        rk::FontManager fonts;
        if (!fonts.init(paths.fonts_dir)) {
            std::fprintf(stderr, "romakase-ui: FontManager init failed (missing JetBrains Mono in %s)\n",
                         paths.fonts_dir.c_str());
            exit_code = 1;
            goto cleanup_sdl;
        }

        rk::TextureCache textures(96 * 1024 * 1024);
        {
            int init_dw = req_w, init_dh = req_h;
            SDL_GL_GetDrawableSize(window, &init_dw, &init_dh);
            int max_dim = std::max(init_dw, init_dh);
            if (max_dim > 0 && max_dim < 1536) {
                textures.set_max_scene_dim(std::max(640, max_dim));
            }
        }
        rk::AudioPlayer audio;
        rk::InputManager input;
        input.open_controllers();

        const bool view_list = view_arg == "gamelist" || view_arg == "loading";
        rk::ViewMode initial_view = view_list ? rk::ViewMode::Gamelist : rk::ViewMode::System;
        rk::RomakaseUi ui(paths, renderer, fonts, textures, audio);
        ui.load_settings(scheme_override);
        const auto splash_start = SDL_GetTicks64();
        if (screenshot_path.empty()) {
            // Keep all SDL events and GL calls on the main thread during the scan.
            const auto scheme = ui.active_scheme();
            auto scan = std::async(std::launch::async, [&] { ui.init_library(initial_view); });
            do {
                SDL_PumpEvents();
                if (SDL_HasEvent(SDL_QUIT)) goto cleanup_sdl;
                int dw, dh;
                SDL_GL_GetDrawableSize(window, &dw, &dh);
                renderer.begin_frame(dw, dh, scheme.bg);
                draw_splash(renderer, scheme, (SDL_GetTicks64() - splash_start) * 0.001f, 1);
                renderer.end_frame();
                SDL_GL_SwapWindow(window);
            } while (scan.wait_for(std::chrono::milliseconds(12)) != std::future_status::ready);
            scan.get();
        } else if (view_arg != "splash") {
            ui.init_library(initial_view);
        }
        if (view_arg == "menu") {
            ui.open_menu_for_screenshot();
        } else if (view_arg == "kids") {
            ui.open_kids_for_screenshot();
        } else if (view_arg == "community" && !screenshot_path.empty()) {
            ui.open_community_for_screenshot();
        } else if (view_arg == "welcome" || screenshot_path.empty()) {
            ui.open_welcome(view_arg != "welcome");
        }
        if (view_arg == "profiles" || screenshot_path.empty()) ui.open_picker(view_arg == "profiles");

        // Offscreen/hidden single-frame screenshot mode for verification.
        if (!screenshot_path.empty()) {
            int dw = req_w, dh = req_h;
            SDL_GL_GetDrawableSize(window, &dw, &dh);
            if (view_arg != "splash") {
                ui.preload_visible_sync();
                // Settle initial animations.
                std::vector<rk::Action> none;
                std::istringstream buttons(press);
                for (std::string name; std::getline(buttons, name, ',');) {
                    rk::LaunchRequest req;
                    const bool text = name.starts_with('=');
                    ui.update(1.4, 0.05, text ? none : std::vector{rk::action_named(name)}, true, 1, &req, text ? name.substr(1) : "");
                    if (!req.rom_path.empty()) std::printf("play %s/%s\n", req.system_id.c_str(), req.rom_filename.c_str());
                }
                ui.flush_state();
                ui.preload_visible_sync();
                for (int i = 0; i < 60; ++i) {
                    ui.update(1.4, 0.05, none, false, 1, nullptr);
                }
            }
            if (view_arg == "loading") {
                rk::LaunchRequest req;
                ui.update(1.4, 0.05, {rk::Action::Accept}, false, 1, &req);
                ui.begin_loading(req);
            }
            renderer.begin_frame(dw, dh, ui.active_scheme().bg);
            fonts.set_dpi_scale(renderer.dpi_scale());
            if (view_arg == "splash") draw_splash(renderer, ui.active_scheme(), 0.55f, 1);
            else if (view_arg == "loading") ui.render_loading(loading_at);
            else ui.render(1.4);
            if (view_arg == "power") {
                rk::PowerPrompt prompt;
                prompt.open(true, false);
                prompt.render(renderer, fonts, ui.active_scheme());
            }
            renderer.end_frame();
            bool ok = renderer.save_screenshot(screenshot_path);
            textures.clear();
            exit_code = ok ? 0 : 1;
            goto cleanup_sdl;
        }

        // Allow a user override at /userdata/system/bgm.opus unless --bgm was passed.
        std::string active_bgm = paths.bgm_path;
        if (!bgm_override) {
            std::error_code ec;
            if (std::filesystem::is_regular_file("/userdata/system/bgm.opus", ec)) {
                active_bgm = "/userdata/system/bgm.opus";
            }
        }
        std::future<bool> audio_start;
        bool reported = false;

        uint64_t freq = SDL_GetPerformanceFrequency();
        uint64_t start_ticks = SDL_GetPerformanceCounter();
        uint64_t prev_ticks = start_ticks;

        std::vector<rk::Action> actions;
        bool running = true;
        bool splash = true;
        const float startup = (SDL_GetTicks64() - splash_start) * 0.001f;

        SDL_Window* target = window;
        const auto draw_frame = [&](const auto& paint) {
            int dw = 0, dh = 0;
            SDL_GL_GetDrawableSize(target, &dw, &dh);
            renderer.begin_frame(dw, dh, ui.active_scheme().bg);
            fonts.set_dpi_scale(renderer.dpi_scale());
            textures.begin_frame();
            paint();
            textures.end_frame(12);
            renderer.end_frame();
            SDL_GL_SwapWindow(target);
        };

        rk::PowerButton power;
        rk::PowerPrompt prompt;
        const auto wants_quit = [&] { return std::find(actions.begin(), actions.end(), rk::Action::Quit) != actions.end(); };
        const char* handheld_env = std::getenv("ROMAKASE_HANDHELD");
        const bool handheld = handheld_env && std::string_view(handheld_env) == "1";
        if (handheld) rk::set_backlight_power(true);
        // A press lets a handheld sleep, also during a game (`game` is 0 without one). The game stands still at
        // once, because the sleep starts a moment later. Returns false when the device has to stay awake.
        const auto sleep = [&](pid_t game) {
            if (!handheld || ui.no_sleep() || rk::read_update_state(paths).state == rk::SystemUpdate::State::Installing) {
                return false;
            }
            rk::set_backlight_power(false);
            if (game == 0) {
                if (audio_start.valid()) audio_start.wait();
                audio.suspend();
            }
            ui.flush_state(); // the battery can become empty during the sleep
            if (game > 0) kill(game, SIGSTOP);
            const bool slept = rk::sleep_device();
            if (slept) power.woke();
            power.take(); // a second press before the sleep
            if (game > 0) kill(game, SIGCONT);
            if (game == 0) audio.resume();
            rk::set_backlight_power(true);
            return slept;
        };
        const auto ask_power = [&](bool in_game) {
            prompt.open(in_game, rk::read_update_state(paths).state == rk::SystemUpdate::State::Installing);
        };
        // The game stands still while the question is in front of it. The launcher is behind the game, so the
        // question has a window of its own. Returns true when the player wants to turn off the device.
        const auto ask_in_game = [&](pid_t game) {
            SDL_Window* front = SDL_CreateWindow("Romakase", SDL_WINDOWPOS_CENTERED, SDL_WINDOWPOS_CENTERED,
                                                 req_w, req_h, win_flags);
            if (!front) return false;
            kill(game, SIGSTOP);
            bool turn_off = false;
            if (SDL_GL_MakeCurrent(front, gl_ctx) == 0) {
                SDL_GL_SetSwapInterval(1);
                target = front;
                input.open_controllers();
                input.flush();
                ask_power(true);
                while (prompt.is_open()) {
                    if (power.take()) prompt.close();
                    input.poll(static_cast<double>(SDL_GetPerformanceCounter() - start_ticks) / static_cast<double>(freq),
                               actions);
                    if (wants_quit()) {
                        // systemd stops all programs. The event goes back for the check after the game.
                        prompt.close();
                        SDL_Event quit{};
                        quit.type = SDL_QUIT;
                        SDL_PushEvent(&quit);
                    }
                    turn_off = prompt.update(actions) == rk::PowerPrompt::Answer::TurnOff;
                    draw_frame([&] { prompt.render(renderer, fonts, ui.active_scheme()); });
                    SDL_WaitEventTimeout(nullptr, 32);
                }
                // A button that is still down is also a press for the game.
                for (int i = 0; i < 100 && !wants_quit() && input.is_button_down(); ++i) SDL_Delay(10);
                input.close_controllers();
                target = window;
            }
            SDL_GL_MakeCurrent(window, gl_ctx);
            SDL_DestroyWindow(front);
            SDL_PumpEvents(); // the compositor shows the game again
            kill(game, SIGCONT);
            return turn_off;
        };

        while (running) {
            uint64_t now_ticks = SDL_GetPerformanceCounter();
            double now_sec = static_cast<double>(now_ticks - start_ticks) / static_cast<double>(freq);
            double dt_sec = std::min(0.05, static_cast<double>(now_ticks - prev_ticks) / static_cast<double>(freq));
            prev_ticks = now_ticks;

            // The menu does not wait for the audio.
            if (!audio_start.valid() && (audio_server_ready() || now_sec > 15)) {
                audio_start = std::async(std::launch::async, [&audio, &active_bgm, music = ui.is_music_enabled()] {
                    return audio.init(active_bgm, music);
                });
            }

            input.set_text_mode(ui.wants_text() && !prompt.is_open());
            bool had_activity = input.poll(now_sec, actions);
            if (power.take()) {
                had_activity = true;
                if (prompt.is_open()) prompt.close();
                else if (!sleep(0)) ask_power(false);
            }
            if (prompt.is_open() && !wants_quit()) {
                if (prompt.update(actions) == rk::PowerPrompt::Answer::TurnOff) {
                    rk::run_system_power_action("poweroff");
                    break;
                }
                actions.clear();
            }
            if (had_activity || !actions.empty()) splash = false;
            textures.pump_uploads(ui.is_animating() ? 1 : 2);

            rk::LaunchRequest launch_req;
            running = ui.update(now_sec, dt_sec, actions, had_activity, input.controller_count(), &launch_req,
                                input.typed());
            if (!running) break;

            if (!launch_req.rom_path.empty()) {
                // Flush any debounced state before handing control to the game process.
                ui.flush_state();
                input.close_controllers();
                if (audio_start.valid()) audio_start.wait();
                audio.fade_out();
                const std::optional<int> left = ui.kids_seconds_left();
                const pid_t game = rk::start_game(paths.configgen_bin, launch_req.system_id, launch_req.rom_path,
                                                  ui.profile(), left);
                ui.begin_loading(launch_req);

                // Draw the loading screen until the window of the game opens and takes the focus away.
                const uint64_t opened = SDL_GetTicks64();
                bool ended = false, covered = false, turn_off = false;
                int status = -1;
                while (!ended && !covered) {
                    const float seconds = (SDL_GetTicks64() - opened) * 0.001f;
                    textures.pump_uploads(1);
                    draw_frame([&] { ui.render_loading(seconds); });
                    if (seconds > rk::RomakaseUi::kLoadingOpen) {
                        audio.suspend();
                        SDL_Delay(16); // Half of the frames leave the processor to the game.
                    }
                    SDL_PumpEvents();
                    covered = !(SDL_GetWindowFlags(window) & SDL_WINDOW_INPUT_FOCUS);
                    ended = rk::game_ended(game, false, status);
                }
                audio.suspend();
                if (!ended) {
                    // Put the list behind the game, so that the player sees it at once after the game.
                    draw_frame([&] { ui.render(now_sec); });
                    rk::wait_with_limit(game, left ? *left : HUGE_VAL,
                                        [&](int s) { if (left) ui.add_kids_seconds(s); }, status, 10.0,
                                        [&] { return power.take() && !sleep(game) && (turn_off = ask_in_game(game)); });
                }

                ui.on_game_returned(launch_req, status != 0 && !covered);
                if (turn_off) {
                    rk::run_system_power_action("poweroff");
                    break;
                }
                // systemd stops the launcher together with the game. flush() below removes this event.
                SDL_PumpEvents();
                if (SDL_HasEvent(SDL_QUIT)) break;
                input.open_controllers();
                input.flush();
                audio.resume();
                prev_ticks = SDL_GetPerformanceCounter();
                continue;
            }

            audio.set_ducked(ui.is_screensaver_active());

            draw_frame([&] {
                ui.render(now_sec);
                prompt.render(renderer, fonts, ui.active_scheme());
                if (!splash) return;
                const float elapsed = startup + now_sec;
                const float fade = std::clamp((elapsed - std::max(0.85f, startup)) / 0.2f, 0.f, 1.f);
                splash = fade < 1;
                if (splash) draw_splash(renderer, ui.active_scheme(), elapsed, 1 - fade);
            });

            if (!reported) {
                report_menu();
                // romakase-session sets this variable. On another computer, the power button stays as it is.
                if (std::getenv("ROMAKASE_DISPLAY")) power.start(handheld);
            }
            reported = true;

            // Event-driven idle pacing: pass nullptr so SDL wakes immediately without
            // popping and re-pushing controller events (which drops gamepad presses under sdl2-compat).
            if (!splash && !ui.is_animating()) {
                int wait_ms = ui.is_screensaver_active() ? 150 : 32;
                SDL_WaitEventTimeout(nullptr, wait_ms);
            }
        }

        ui.flush_state();
        if (audio_start.valid()) audio_start.wait();
        audio.shutdown();
        textures.clear();
    }

cleanup_sdl:
    SDL_GL_DeleteContext(gl_ctx);
    SDL_DestroyWindow(window);
    SDL_Quit();
    return exit_code;
}
