#pragma once

// Shapes that the launcher and the Game Menu share: the slanted bars, the pixel icons and the button hints.
#include "font.hpp"
#include "gl_renderer.hpp"

#include <algorithm>
#include <cmath>
#include <string>
#include <string_view>
#include <vector>

namespace rk {

inline int wrap_index(int i, int n) {
    const int r = n > 0 ? i % n : 0;
    return r < 0 ? r + n : r;
}

inline float mix_to(float from, float to, float t) { return from + (to - from) * t; }

inline constexpr const char* kPlayIcon[] = {
    "#......", "###....", "#####..", "#####..", "#######", "#####..", "#####..", "###....", "#......"
};
inline constexpr const char* kHeartIcon[] = {
    ".##...##.", "####.####", "#########", "#########", ".#######.", "..#####..", "...###...", "....#...."
};

// A small pixel icon uses the same whole-pixel grid as the wordmark.
template<size_t N>
void draw_icon(GlRenderer& renderer, const char* const (&rows)[N], float x, float y, float size, Color ink) {
    const float pitch = std::max(1.0f, std::round(size * renderer.dpi_scale() / N)) / renderer.dpi_scale();
    const float top = y - N * pitch / 2;
    for (size_t row = 0; row < N; ++row) {
        const char* line = rows[row];
        for (int i = 0; line[i];) {
            if (line[i] != '#') { ++i; continue; }
            const int start = i;
            while (line[i] == '#') ++i;
            renderer.draw_rect(x + start * pitch, top + row * pitch, (i - start) * pitch, pitch, ink);
        }
    }
}

// A bar with the slant of the launcher. x is its top left corner, and w is its width at each height.
inline void draw_slab(GlRenderer& renderer, float x, float y, float w, float h, Color color, float opacity = 1.0f) {
    if (w <= 0.0f || h <= 0.0f || opacity <= 0.0f) return;
    renderer.draw_parallelogram(0, 0, 0, x + (w - h * GlRenderer::SLOPE) * 0.5f, y + h * 0.5f, w, h, 0, 0, 1, 1, opacity,
                                0, color, color);
}

struct Hint {
    const char* cap;
    const char* label;
};

// Draw the hints that fit in the width. Return the x position after the last one.
inline float draw_hint_row(GlRenderer& renderer, FontManager& fonts, const Scheme& sc, const std::vector<Hint>& hints,
                           float x, float y, float size, float width, float alpha = 1.0f) {
    const float text = fonts.actual_size(FontWeight::Display, size);
    const float cap_h = text * 1.4f;
    const float end = x + width;
    const auto cap_width = [&](const Hint& hint) {
        return std::max(cap_h, fonts.measure_width(FontWeight::Display, size, hint.cap) + text * 0.66f);
    };
    float label_gap = text * 0.33f, hint_gap = text * 0.6f;
    float total = -hint_gap;
    for (const auto& hint : hints) {
        total += cap_width(hint) + label_gap + fonts.measure_width(FontWeight::Display, size, hint.label) + hint_gap;
    }
    if (total > width) {
        // Close the gaps before a hint drops out.
        label_gap = text * 0.25f;
        hint_gap = text * 0.4f;
    }
    for (const auto& hint : hints) {
        const float cap_w = cap_width(hint);
        const float label_x = x + cap_w + label_gap;
        const float label_end = label_x + fonts.measure_width(FontWeight::Display, size, hint.label);
        if (label_end > end) continue;
        // The first hint is the main action. SELECT and START are never the main action.
        const std::string_view cap = hint.cap;
        const bool primary = &hint == &hints.front() && (cap == "A" || cap == "B" || cap == "ENTER");
        renderer.draw_rect(x, y - cap_h * 0.5f, cap_w, cap_h, (primary ? sc.accent : sc.selection).with_alpha(alpha));
        fonts.draw_text(renderer, FontWeight::Display, size, hint.cap, x + cap_w * 0.5f, y,
                        (primary ? sc.bg : sc.bright_fg).with_alpha(alpha), TextAlign::Center);
        fonts.draw_text(renderer, FontWeight::Display, size, hint.label, label_x, y, sc.fg.with_alpha(alpha));
        x = label_end + hint_gap;
    }
    return x;
}

} // namespace rk
