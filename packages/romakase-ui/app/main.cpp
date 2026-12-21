#include "audio.hpp"
#include "config.hpp"
#include "configgen.hpp"
#include "font.hpp"
#include "gl_api.hpp"
#include "gl_renderer.hpp"
#include "image.hpp"
#include "input.hpp"
#include "launcher.hpp"
#include "ui.hpp"
#include "webdrop.hpp"

#include <SDL2/SDL.h>
#include <cstdio>
#include <cstdlib>
#include <ctime>
#include <filesystem>
#include <future>
#include <string>
#include <vector>

namespace {

void draw_splash(rk::GlRenderer& r, const rk::Scheme& sc, float seconds, float opacity) {
    const float cx = r.vw() * 0.5f;
    r.draw_rect(0, 0, r.vw(), r.vh(), sc.bg.with_alpha(opacity));
    r.draw_pixel_field(seconds, sc.accent, 0.14f * opacity);
    r.draw_wordmark(cx, 482, std::min(136.f, r.vw() * 0.078f),
                    sc.bright_fg.with_alpha(opacity), sc.accent.with_alpha(opacity),
                    sc.muted.with_alpha(opacity), true);

    // A bright pixel sweeps across the slanted tiles with a short, fading trail.
    const float unit = std::max(1.f, std::round(5 * r.dpi_scale())) / r.dpi_scale();
    const float head = std::fmod(seconds * 18, 20.f);
    for (int i = 0; i < 15; ++i) {
        const float d = head - i;
        const float light = std::clamp(1.f - std::max(-d, d / 5), 0.f, 1.f);
        auto ink = rk::mix(sc.muted, sc.accent, light);
        ink = rk::mix(ink, sc.bright_fg, std::max(0.f, 4 * light - 3));
        const float x = cx + (6 * (i - 7) - 2) * unit;
        for (int row = -1; row <= 1; ++row) {
            r.draw_rect(x - row * unit, 647 + row * 2 * unit, 4 * unit, 2 * unit,
                        ink.with_alpha(opacity));
        }
    }
}

void print_usage() {
    std::printf(
        "Usage: romakase-ui [options]\n"
        "  --roms <dir>         ROM directory (default: /userdata/roms)\n"
        "  --media <dir>        Media directory (default: /userdata/media)\n"
        "  --scenes <dir>       Scene masters directory (default: /usr/share/romakase/scenes)\n"
        "  --logos <dir>        System logos directory (default: /usr/share/romakase/logos)\n"
        "  --bgm <path>         Background music file (default: /usr/share/romakase/audio/bgm.opus)\n"
        "  --fonts <dir>        Fonts directory (default: /usr/share/fonts/TTF)\n"
        "  --conf <path>        romakase.conf path (default: /userdata/system/romakase.conf)\n"
        "  --state <path>       state.json path (default: /userdata/system/state.json)\n"
        "  --configgen <path>   romakase-configgen path (default: /usr/local/bin/romakase-configgen)\n"
        "  --scheme <id>        Initial colour scheme override\n"
        "  --view <name>        Initial view: system | gamelist | menu | splash (screenshot only)\n"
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
    bool bgm_override = false;
    bool windowed = false;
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
        else if (a == "--media") paths.media_dir = next("--media");
        else if (a == "--scenes") paths.scenes_dir = next("--scenes");
        else if (a == "--logos") paths.logos_dir = next("--logos");
        else if (a == "--bgm") { paths.bgm_path = next("--bgm"); bgm_override = true; }
        else if (a == "--fonts") paths.fonts_dir = next("--fonts");
        else if (a == "--conf") paths.conf_path = next("--conf");
        else if (a == "--state") paths.state_path = next("--state");
        else if (a == "--configgen") paths.configgen_bin = next("--configgen");
        else if (a == "--scheme") scheme_override = next("--scheme");
        else if (a == "--view") view_arg = next("--view");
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

        rk::ViewMode initial_view = (view_arg == "gamelist") ? rk::ViewMode::Gamelist : rk::ViewMode::System;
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
        }

        // Offscreen/hidden single-frame screenshot mode for verification.
        if (!screenshot_path.empty()) {
            int dw = req_w, dh = req_h;
            SDL_GL_GetDrawableSize(window, &dw, &dh);
            if (view_arg != "splash") {
                ui.preload_visible_sync();
                // Settle initial animations.
                std::vector<rk::Action> none;
                for (int i = 0; i < 60; ++i) {
                    ui.update(1.4, 0.05, none, false, 1, nullptr);
                }
            }
            renderer.begin_frame(dw, dh, ui.active_scheme().bg);
            fonts.set_dpi_scale(renderer.dpi_scale());
            if (view_arg == "splash") draw_splash(renderer, ui.active_scheme(), 0.55f, 1);
            else ui.render(1.4);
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
        audio.init(active_bgm, ui.is_music_enabled());

        uint64_t freq = SDL_GetPerformanceFrequency();
        uint64_t start_ticks = SDL_GetPerformanceCounter();
        uint64_t prev_ticks = start_ticks;

        std::vector<rk::Action> actions;
        bool running = true;
        bool splash = true;
        const float startup = (SDL_GetTicks64() - splash_start) * 0.001f;

        while (running) {
            uint64_t now_ticks = SDL_GetPerformanceCounter();
            double now_sec = static_cast<double>(now_ticks - start_ticks) / static_cast<double>(freq);
            double dt_sec = std::min(0.05, static_cast<double>(now_ticks - prev_ticks) / static_cast<double>(freq));
            prev_ticks = now_ticks;

            bool had_activity = input.poll(now_sec, actions);
            if (had_activity || !actions.empty()) splash = false;
            textures.pump_uploads(ui.is_animating() ? 1 : 2);

            rk::LaunchRequest launch_req;
            running = ui.update(now_sec, dt_sec, actions, had_activity, input.controller_count(), &launch_req);
            if (!running) break;

            if (!launch_req.rom_path.empty()) {
                // Flush any debounced state before handing control to the game process.
                ui.flush_state();
                // Release controllers and audio device while the game owns the display.
                audio.suspend();
                input.close_controllers();
                int dw = 0, dh = 0;
                SDL_GL_GetDrawableSize(window, &dw, &dh);
                renderer.begin_frame(dw, dh, rk::Color{0.0f, 0.0f, 0.0f, 1.0f});
                renderer.end_frame();
                SDL_GL_SwapWindow(window);

                rk::launch_game_blocking(paths.configgen_bin, launch_req.system_id, launch_req.rom_path);

                ui.on_game_returned(launch_req);
                input.open_controllers();
                input.flush();
                audio.resume();
                prev_ticks = SDL_GetPerformanceCounter();
                continue;
            }

            audio.set_ducked(ui.is_screensaver_active());

            int dw = 0, dh = 0;
            SDL_GL_GetDrawableSize(window, &dw, &dh);
            renderer.begin_frame(dw, dh, ui.active_scheme().bg);
            fonts.set_dpi_scale(renderer.dpi_scale());
            textures.begin_frame();
            ui.render(now_sec);
            if (splash) {
                const float elapsed = startup + now_sec;
                const float fade = std::clamp((elapsed - std::max(0.85f, startup)) / 0.2f, 0.f, 1.f);
                splash = fade < 1;
                if (splash) draw_splash(renderer, ui.active_scheme(), elapsed, 1 - fade);
            }
            textures.end_frame(12);
            renderer.end_frame();
            SDL_GL_SwapWindow(window);

            // Event-driven idle pacing: pass nullptr so SDL wakes immediately without
            // popping and re-pushing controller events (which drops gamepad presses under sdl2-compat).
            if (!splash && !ui.is_animating()) {
                int wait_ms = ui.is_screensaver_active() ? 150 : 32;
                SDL_WaitEventTimeout(nullptr, wait_ms);
            }
        }

        ui.flush_state();
        audio.shutdown();
        textures.clear();
    }

cleanup_sdl:
    SDL_GL_DeleteContext(gl_ctx);
    SDL_DestroyWindow(window);
    SDL_Quit();
    return exit_code;
}
