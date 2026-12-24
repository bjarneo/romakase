#!/usr/bin/env bash
#
# Draw a picture with a shader, in the same way as the player of RomakaseOS.
# The result has 960 by 544 pixels, the size of preview.png in community/shaders.
#
# The picture must have the original size of a game, for example 256 by 224.
#
# Needs a C++20 compiler, a desktop with OpenGL ES 3.0, pkg-config and the
# headers of SDL2, libwebp, libpng and libjpeg.
#
# Usage: ./scripts/preview-shader.sh <shader.glsl> <picture.png> <preview.png>
#
set -euo pipefail
if (($# != 3)); then sed -n '3,14s/^# \{0,1\}//p' "$0" >&2; exit 2; fi

APP="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/packages/romakase-ui/app"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

cat >"$TMP/main.cpp" <<'CPP'
#include "core_video.hpp"
#include "image.hpp"
#include <SDL2/SDL.h>
#include <cstdio>
#include <filesystem>
int main(int, char** argv) {
    constexpr int kW = 960, kH = 544;
    rk::DecodedImage image;
    if (!rk::decode_image_file(argv[2], image)) return std::fprintf(stderr, "Cannot read %s\n", argv[2]), 1;
    std::vector<uint32_t> pixels(static_cast<size_t>(image.width) * image.height);
    for (size_t i = 0; i < pixels.size(); ++i) {
        const uint8_t* p = &image.rgba[i * 4];
        pixels[i] = static_cast<uint32_t>(p[0] << 16 | p[1] << 8 | p[2]);
    }
    SDL_Init(SDL_INIT_VIDEO);
    SDL_GL_SetAttribute(SDL_GL_CONTEXT_PROFILE_MASK, SDL_GL_CONTEXT_PROFILE_ES);
    SDL_GL_SetAttribute(SDL_GL_CONTEXT_MAJOR_VERSION, 3);
    SDL_Window* window = SDL_CreateWindow("", 0, 0, kW, kH, SDL_WINDOW_OPENGL | SDL_WINDOW_HIDDEN);
    if (!window || !SDL_GL_CreateContext(window) || !rk::gl::load(true)) return std::fprintf(stderr, "%s\n", SDL_GetError()), 1;
    rk::CoreVideo video;
    if (!video.init("sharp", "stretch", "full", false, false, false, false, true, image.width, image.height)) return 1;
    if (!video.set_shader(std::filesystem::absolute(argv[1]).string())) return 1; // CoreVideo prints the reason
    video.set_pixel_format(RETRO_PIXEL_FORMAT_XRGB8888);
    video.set_geometry(image.width, image.height, 0.0f);
    video.submit_frame(pixels.data(), image.width, image.height, static_cast<size_t>(image.width) * 4);
    video.present(kW, kH, 170);
    return video.save_screenshot(argv[3], kW, kH) ? 0 : 1;
}
CPP
read -ra flags < <(pkg-config --cflags --libs sdl2 libwebp libpng libjpeg)
"${CXX:-g++}" -std=c++20 -O1 -I"$APP" -I"$APP/../third_party" -o "$TMP/preview" "$TMP/main.cpp" "$APP"/{core_video,image,gl_api}.cpp "${flags[@]}" -ldl -pthread
"$TMP/preview" "$1" "$2" "$3"
