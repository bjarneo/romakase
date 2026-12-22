// LÖVE opens its window before the game loads. X11 shows the empty window at once, as a black screen.
// configgen.cpp preloads this library under gamescope, which uses X11 windows. The window stays
// transparent until its first picture. gamescope shows no transparent window, so the loading screen
// of the launcher stays visible.

#include <SDL.h>
#include <dlfcn.h>

static bool has_picture = false;

SDL_Window* SDL_CreateWindow(const char* title, int x, int y, int w, int h, Uint32 flags) {
    static const auto next = reinterpret_cast<decltype(&SDL_CreateWindow)>(dlsym(RTLD_NEXT, "SDL_CreateWindow"));
    if (has_picture || flags & SDL_WINDOW_HIDDEN) return next(title, x, y, w, h, flags);
    SDL_Window* window = next(title, x, y, w, h, flags | SDL_WINDOW_HIDDEN);
    if (window) {
        SDL_SetWindowOpacity(window, 0);
        SDL_ShowWindow(window);
    }
    return window;
}

void SDL_GL_SwapWindow(SDL_Window* window) {
    static const auto next = reinterpret_cast<decltype(&SDL_GL_SwapWindow)>(dlsym(RTLD_NEXT, "SDL_GL_SwapWindow"));
    next(window);
    if (!has_picture) SDL_SetWindowOpacity(window, 1);
    has_picture = true;
}
