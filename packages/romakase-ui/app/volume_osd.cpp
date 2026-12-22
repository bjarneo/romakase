#include "volume_osd.hpp"

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <string>
#include <sys/stat.h>

namespace rk {

namespace {

constexpr const char* kVolumeFile = "/run/romakase-volume"; // VOLUME_FILE in h700_keys.c
constexpr double kShowSeconds = 1.8;

std::timespec file_stamp() {
    struct stat st{};
    return stat(kVolumeFile, &st) == 0 ? st.st_mtim : std::timespec{};
}

} // namespace

void VolumeOsd::sync() {
    stamp_ = file_stamp();
}

bool VolumeOsd::poll(double now_sec) {
    const std::timespec stamp = file_stamp();
    if (stamp.tv_sec == stamp_.tv_sec && stamp.tv_nsec == stamp_.tv_nsec) return false;
    stamp_ = stamp;

    std::FILE* file = std::fopen(kVolumeFile, "re");
    if (!file) return false;
    int percent = 0;
    const bool ok = std::fscanf(file, "%d", &percent) == 1;
    std::fclose(file);
    if (!ok) return false;

    percent_ = std::clamp(percent, 0, 100);
    until_ = now_sec + kShowSeconds;
    return true;
}

void VolumeOsd::render(GlRenderer& renderer, FontManager& fonts, const Scheme& scheme, double now_sec,
                       float y) const {
    if (!visible(now_sec)) return;
    const float alpha = static_cast<float>(std::min(1.0, (until_ - now_sec) * 2.5));

    // One cell is one press of a volume button. Whole pixels keep the cells and the border even on small screens.
    constexpr int kCells = 20;
    const float scale = renderer.dpi_scale();
    const auto snap = [scale](float v) { return std::max(1.0f, std::round(v * scale)) / scale; };
    const float cell = snap(10.0f), gap = snap(4.0f), cell_h = snap(22.0f);
    const float bar_w = kCells * (cell + gap) - gap;

    constexpr float kSize = 24.0f, kPad = 22.0f, kSpace = 18.0f;
    const float label_w = fonts.measure_width(FontWeight::Medium, kSize, "Volume");
    // The width of the longest value stops the box from moving as the level changes.
    const float value_w = fonts.measure_width(FontWeight::Bold, kSize, "100%");
    const float box_w = snap(kPad + label_w + kSpace + bar_w + kSpace + value_w + kPad);
    const float box_x = snap((renderer.vw() - box_w) * 0.5f);
    const float box_y = snap(y), box_h = snap(56.0f);
    const float mid_y = box_y + box_h * 0.5f;

    renderer.draw_rect(box_x, box_y, box_w, box_h, scheme.selection.with_alpha(alpha));
    renderer.draw_rect_outline(box_x, box_y, box_w, box_h, snap(2.0f), scheme.accent.with_alpha(alpha));
    fonts.draw_text(renderer, FontWeight::Medium, kSize, "Volume", box_x + kPad, mid_y,
                    scheme.bright_fg.with_alpha(alpha));

    const int filled = static_cast<int>(std::ceil(percent_ * kCells / 100.0f));
    const float bar_x = snap(box_x + kPad + label_w + kSpace);
    const float bar_y = snap(mid_y - cell_h * 0.5f);
    for (int i = 0; i < kCells; ++i) {
        const Color ink = i < filled ? scheme.accent : scheme.muted;
        renderer.draw_rect(bar_x + i * (cell + gap), bar_y, cell, cell_h, ink.with_alpha(alpha));
    }

    fonts.draw_text(renderer, FontWeight::Bold, kSize, std::to_string(percent_) + "%",
                    box_x + box_w - kPad, mid_y, scheme.bright_fg.with_alpha(alpha), TextAlign::Right);
}

} // namespace rk
