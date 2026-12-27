#pragma once

#include <algorithm>
#include <cmath>
#include <cstdint>
#include <ctime>
#include <string>
#include <vector>

namespace rk {

struct Color {
    float r = 0.0f;
    float g = 0.0f;
    float b = 0.0f;
    float a = 1.0f;

    static constexpr Color from_hex(uint32_t hex, float alpha = 1.0f) {
        return {
            static_cast<float>((hex >> 16) & 0xFF) / 255.0f,
            static_cast<float>((hex >> 8) & 0xFF) / 255.0f,
            static_cast<float>(hex & 0xFF) / 255.0f,
            alpha,
        };
    }

    constexpr Color with_alpha(float alpha) const {
        return {r, g, b, alpha};
    }
};

inline constexpr Color mix(Color a, Color b, float t) {
    return {
        a.r + (b.r - a.r) * t,
        a.g + (b.g - a.g) * t,
        a.b + (b.b - a.b) * t,
        a.a + (b.a - a.a) * t,
    };
}

struct Scheme {
    std::string id;
    std::string label;
    Color bg;
    Color fg;
    Color bright_fg;
    Color dark_fg;
    Color muted;
    Color accent;
    Color selection;
};

struct SystemDef {
    std::string id;
    std::string name;
    std::string tag; // a short name for the lists and the neighbors
    std::string scene;
    float slice_focus_x = 0.50f;
    std::string default_core;
    std::string default_shader;
    bool is_cd = false;
    std::vector<std::string> extensions;
};

struct GameEntry {
    std::string system_id;
    std::string filename;
    std::string path;
    std::string title;
    std::string cover_path;
    std::string desc;
    std::string genre;
    std::string players;
    std::int64_t last_played = 0;
    int play_count = 0;
    bool favorite = false;
    bool kids = false; // kids mode shows this game
};

struct SystemLibrary {
    SystemDef def;
    std::vector<GameEntry> games;
    int selected_game = 0;
};

} // namespace rk
