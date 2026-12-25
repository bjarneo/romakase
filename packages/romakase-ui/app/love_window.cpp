// configgen.cpp preloads this library into LÖVE. It adds three things around a game.
//
// Loading screen: LÖVE opens its window before the game loads. X11 shows the empty window at once, as a
// black screen. Under gamescope, which uses X11 windows, the window stays transparent until its first
// picture. gamescope shows no transparent window, so the loading screen of the launcher stays visible.
//
// Frame rate and countdown: with ROMAKASE_LOVE_FPS, the library draws the frame rate over each picture. In kids
// mode, it draws the countdown of play_time.hpp. ROMAKASE_LOVE_COLORS holds three colours, for the box, its edge
// and the text. The library fills rectangles with glClear and no shader, so it changes only four values of the
// GL state. LÖVE keeps its own copy of that state, so the values go back after it.
//
// Power button: the launcher stops the process while it asks to turn off the device. The buttons that answer the
// question also reach the game when it continues. The library removes these presses.

#include "play_time.hpp"

#include <SDL.h>
#include <SDL_opengles2.h>
#include <csignal>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <dlfcn.h>

namespace {

struct Gl {
    decltype(&glGetIntegerv) get_int;
    decltype(&glGetFloatv) get_float;
    decltype(&glGetBooleanv) get_bool;
    decltype(&glIsEnabled) is_enabled;
    decltype(&glEnable) enable;
    decltype(&glDisable) disable;
    decltype(&glScissor) scissor;
    decltype(&glColorMask) color_mask;
    decltype(&glClearColor) clear_color;
    decltype(&glClear) clear;
};

template <typename Fn>
bool load(Fn& fn, const char* name) {
    fn = reinterpret_cast<Fn>(SDL_GL_GetProcAddress(name));
    return fn != nullptr;
}

const Gl* gl() {
    static Gl f;
    static const bool ok = load(f.get_int, "glGetIntegerv") && load(f.get_float, "glGetFloatv") &&
        load(f.get_bool, "glGetBooleanv") && load(f.is_enabled, "glIsEnabled") && load(f.enable, "glEnable") &&
        load(f.disable, "glDisable") && load(f.scissor, "glScissor") && load(f.color_mask, "glColorMask") &&
        load(f.clear_color, "glClearColor") && load(f.clear, "glClear");
    return ok ? &f : nullptr;
}

// Each character is 3 by 5 tiles, made of a few rectangles: x, y, width, height from the top left.
struct Rect { signed char x, y, w, h; };
struct Glyph { char c; Rect parts[5]; };
constexpr Glyph kGlyphs[] = {
    {'0', {{0, 0, 1, 5}, {2, 0, 1, 5}, {1, 0, 1, 1}, {1, 4, 1, 1}}},
    {'1', {{1, 0, 1, 5}, {0, 1, 1, 1}, {0, 4, 3, 1}}},
    {'2', {{0, 0, 3, 1}, {2, 1, 1, 1}, {0, 2, 3, 1}, {0, 3, 1, 1}, {0, 4, 3, 1}}},
    {'3', {{0, 0, 2, 1}, {0, 2, 2, 1}, {0, 4, 2, 1}, {2, 0, 1, 5}}},
    {'4', {{0, 0, 1, 3}, {1, 2, 1, 1}, {2, 0, 1, 5}}},
    {'5', {{0, 0, 3, 1}, {0, 1, 1, 1}, {0, 2, 3, 1}, {2, 3, 1, 1}, {0, 4, 3, 1}}},
    {'6', {{0, 0, 1, 5}, {1, 0, 2, 1}, {1, 2, 1, 1}, {1, 4, 1, 1}, {2, 2, 1, 3}}},
    {'7', {{0, 0, 3, 1}, {2, 1, 1, 4}}},
    {'8', {{0, 0, 1, 5}, {2, 0, 1, 5}, {1, 0, 1, 1}, {1, 2, 1, 1}, {1, 4, 1, 1}}},
    {'9', {{0, 0, 1, 3}, {1, 0, 1, 1}, {1, 2, 1, 1}, {2, 0, 1, 5}, {0, 4, 2, 1}}},
    {'.', {{0, 4, 1, 1}}},
    {':', {{0, 1, 1, 1}, {0, 3, 1, 1}}},
    {'F', {{0, 0, 1, 5}, {1, 0, 2, 1}, {1, 2, 1, 1}}},
    {'P', {{0, 0, 1, 5}, {1, 0, 1, 1}, {1, 2, 1, 1}, {2, 0, 1, 3}}},
    {'S', {{0, 0, 3, 1}, {0, 1, 1, 1}, {0, 2, 3, 1}, {2, 3, 1, 1}, {0, 4, 3, 1}}},
};

int advance(char c) { return c == ' ' || c == '.' || c == ':' ? 2 : 4; }

unsigned colors[3]; // box, edge, text as 0xrrggbb

bool read_colors() {
    const char* text = std::getenv("ROMAKASE_LOVE_COLORS");
    return text && std::sscanf(text, "%6x,%6x,%6x", &colors[0], &colors[1], &colors[2]) == 3;
}

// The number of pictures in the last half second, the same rule as in player.cpp.
double measure_rate() {
    static const double freq = static_cast<double>(SDL_GetPerformanceFrequency());
    static Uint64 since = SDL_GetPerformanceCounter();
    static int frames = 0;
    static double rate = 0;
    ++frames;
    const Uint64 now = SDL_GetPerformanceCounter();
    const double elapsed = static_cast<double>(now - since) / freq;
    if (elapsed >= 0.5) {
        rate = frames / elapsed;
        frames = 0;
        since = now;
    }
    return rate;
}

// Draw a box at the top right. Row 1 is under row 0.
void draw_box(SDL_Window* window, const char* text, int row, unsigned edge_color) {
    const Gl* f = gl();
    int width = 0, height = 0;
    SDL_GL_GetDrawableSize(window, &width, &height);
    if (!f || width <= 0 || height <= 0) return;

    GLint old_box[4];
    GLfloat old_clear[4];
    GLboolean old_mask[4];
    const GLboolean old_scissor = f->is_enabled(GL_SCISSOR_TEST);
    f->get_int(GL_SCISSOR_BOX, old_box);
    f->get_float(GL_COLOR_CLEAR_VALUE, old_clear);
    f->get_bool(GL_COLOR_WRITEMASK, old_mask);
    f->enable(GL_SCISSOR_TEST);
    f->color_mask(GL_TRUE, GL_TRUE, GL_TRUE, GL_TRUE);

    const auto color = [&](unsigned rgb) {
        f->clear_color(((rgb >> 16) & 255) / 255.0f, ((rgb >> 8) & 255) / 255.0f, (rgb & 255) / 255.0f, 1.0f);
    };
    const auto fill = [&](int x, int y, int w, int h) { // from the top left
        f->scissor(x, height - y - h, w, h);
        f->clear(GL_COLOR_BUFFER_BIT);
    };

    // One tile is 2 pixels on a 480-line display and 4 pixels on a 1080-line display.
    const int tile = SDL_max(2, (height + 135) / 270);
    int columns = -1;
    for (const char* c = text; *c; ++c) columns += advance(*c);
    const int box_w = (columns + 6) * tile, box_h = 9 * tile, edge = SDL_max(1, tile / 2);
    const int left = width - box_w - 5 * tile, top = 5 * tile + row * (box_h + 2 * tile);
    color(edge_color);
    fill(left, top, box_w, box_h);
    color(colors[0]);
    fill(left + edge, top + edge, box_w - 2 * edge, box_h - 2 * edge);

    color(colors[2]);
    int x = left + 3 * tile;
    for (const char* c = text; *c; ++c) {
        for (const Glyph& glyph : kGlyphs) {
            if (glyph.c != *c) continue;
            for (const Rect& part : glyph.parts) {
                if (part.w) fill(x + part.x * tile, top + (2 + part.y) * tile, part.w * tile, part.h * tile);
            }
        }
        x += advance(*c) * tile;
    }

    if (!old_scissor) f->disable(GL_SCISSOR_TEST);
    f->scissor(old_box[0], old_box[1], old_box[2], old_box[3]);
    f->clear_color(old_clear[0], old_clear[1], old_clear[2], old_clear[3]);
    f->color_mask(old_mask[0], old_mask[1], old_mask[2], old_mask[3]);
}

bool under_gamescope() {
    const char* display = std::getenv("ROMAKASE_DISPLAY");
    return display && !std::strcmp(display, "gamescope");
}

bool transparent = false;
bool has_picture = false;

volatile std::sig_atomic_t continued = 0;

[[gnu::constructor]] void watch_pause() {
    struct sigaction action{};
    action.sa_handler = [](int) { continued = 1; };
    action.sa_flags = SA_RESTART;
    sigaction(SIGCONT, &action, nullptr);
}

bool is_press(const SDL_Event& event) {
    return event.type == SDL_JOYBUTTONDOWN || event.type == SDL_CONTROLLERBUTTONDOWN || event.type == SDL_KEYDOWN ||
        (event.type == SDL_JOYHATMOTION && event.jhat.value != SDL_HAT_CENTERED);
}

} // namespace

int SDL_PollEvent(SDL_Event* event) {
    static const auto next = reinterpret_cast<decltype(&SDL_PollEvent)>(dlsym(RTLD_NEXT, "SDL_PollEvent"));
    while (next(event)) {
        if (!continued || !event || !is_press(*event)) return 1;
    }
    continued = 0;
    return 0;
}

SDL_Window* SDL_CreateWindow(const char* title, int x, int y, int w, int h, Uint32 flags) {
    static const auto next = reinterpret_cast<decltype(&SDL_CreateWindow)>(dlsym(RTLD_NEXT, "SDL_CreateWindow"));
    if (has_picture || flags & SDL_WINDOW_HIDDEN || !under_gamescope()) return next(title, x, y, w, h, flags);
    SDL_Window* window = next(title, x, y, w, h, flags | SDL_WINDOW_HIDDEN);
    if (window) {
        SDL_SetWindowOpacity(window, 0);
        SDL_ShowWindow(window);
        transparent = true;
    }
    return window;
}

void SDL_GL_SwapWindow(SDL_Window* window) {
    static const auto next = reinterpret_cast<decltype(&SDL_GL_SwapWindow)>(dlsym(RTLD_NEXT, "SDL_GL_SwapWindow"));
    static const bool has_colors = read_colors();
    static const bool show_rate = has_colors && std::getenv("ROMAKASE_LOVE_FPS");
    if (show_rate) {
        const double rate = measure_rate();
        char text[24];
        std::snprintf(text, sizeof(text), "%.1f FPS", rate);
        if (rate > 0) draw_box(window, text, 0, colors[1]);
    }
    char left[8];
    if (has_colors && rk::play_time_notice(left)) draw_box(window, left, show_rate, colors[2]);
    next(window);
    if (transparent) SDL_SetWindowOpacity(window, 1);
    transparent = false;
    has_picture = true;
}
