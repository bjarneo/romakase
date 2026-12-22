#include "view.hpp"

#include "font.hpp"
#include "sprites.hpp"
#include "wordmark.hpp"

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <iterator>
#include <webp/decode.h>

namespace rk {
namespace {

// The night colours of DESIGN.md.
constexpr std::uint32_t kNight = 0x05182e;
constexpr std::uint32_t kCream = 0xf6dcac;
constexpr std::uint32_t kLamp = 0xfaa968;
constexpr std::uint32_t kLabel = 0x134e5a;
constexpr std::uint32_t kNeck = 0x0b3440;
constexpr std::uint32_t kGrip = 0xd9b97f;
constexpr std::uint32_t kInks[kLogoInks] = {kCream, kGrip, kLabel, kNeck, kLamp};

constexpr int kLit = 256;
constexpr int kTiles = 15;

// The lights of the bar from left to right, in pixels of sushi-bar.webp. A
// light and its reflection on the street are in the same columns.
constexpr int kZoneEdges[] = {0, 240, 332, 592, 652, 985, 1100, 1536};
constexpr float kZoneAt[] = {0.04f, 0.16f, 0.32f, 0.48f, 0.64f, 0.82f, 0.97f};
constexpr int kLanterns = 0b0001010; // zones with a red lantern alone

std::uint32_t mix(std::uint32_t a, std::uint32_t b, int t) { // t from 0 (a) to 256 (b)
    const std::uint32_t rb = ((a & 0xff00ff) * (256 - t) + (b & 0xff00ff) * t) >> 8 & 0xff00ff;
    const std::uint32_t g = ((a & 0x00ff00) * (256 - t) + (b & 0x00ff00) * t) >> 8 & 0x00ff00;
    return rb | g;
}

// The same pixel when the lights are off.
std::uint32_t switch_off(std::uint32_t rgb) {
    const float r = rgb >> 16 & 255, g = rgb >> 8 & 255, b = rgb & 255;
    const float luma = 0.30f * r + 0.59f * g + 0.11f * b;
    const float glow = std::clamp(std::max((r - b + 8) / 40, (luma - 90) / 70), 0.0f, 1.0f);
    const float dim = 14 + luma * 0.24f;
    const auto part = [glow](float off, float on) {
        return static_cast<std::uint32_t>(std::clamp(off * glow + on * 0.9f * (1 - glow), 0.0f, 255.0f));
    };
    return part(dim * 0.42f, r) << 16 | part(dim * 0.72f, g) << 8 | part(dim * 1.35f, b);
}

} // namespace

void Frame::rect(int x, int y, int w, int h, std::uint32_t rgb) {
    const int x0 = std::max(0, x), x1 = std::min(width, x + w);
    if (x0 >= x1) return;
    for (int ly = std::max(0, y); ly < std::min(height, y + h); ++ly) std::fill(row(ly) + x0, row(ly) + x1, rgb);
}

// --- The picture -----------------------------------------------------------------

bool View::load(const char* path) {
    std::vector<std::uint8_t> data;
    if (FILE* f = std::fopen(path, "rbe")) {
        std::uint8_t buf[65536];
        for (std::size_t n; (n = std::fread(buf, 1, sizeof buf, f)) > 0;) data.insert(data.end(), buf, buf + n);
        std::fclose(f);
    }
    int w = 0, h = 0;
    std::uint8_t* bgra = data.empty() ? nullptr : WebPDecodeBGRA(data.data(), data.size(), &w, &h);
    if (!bgra) return false;
    picture_.resize(static_cast<std::size_t>(w) * h);
    for (std::size_t i = 0; i < picture_.size(); ++i)
        picture_[i] = static_cast<std::uint32_t>(bgra[i * 4 + 2]) << 16 | bgra[i * 4 + 1] << 8 | bgra[i * 4];
    WebPFree(bgra);
    picture_w_ = w;
    picture_h_ = h;
    return true;
}

void View::resize(int width, int height) {
    for (Frame* f : {&lit_, &dark_, &base_, &frame_}) f->resize(width, height);
    cell_ = std::max(1, static_cast<int>(std::lround(height / 360.0)));
    text_ = std::max(1, height / 500);
    panel_ = width * 42 / 100;
    fade_ = 28 * cell_;
    drops_.clear();
    splashes_.clear();
    zones_.clear();

    if (picture_.empty()) {
        for (Frame* f : {&lit_, &dark_, &base_}) std::fill(f->pixels.begin(), f->pixels.end(), kNight);
        return;
    }

    // The picture covers the space beside the panel, with the bar in the middle.
    const int space = width - panel_;
    const double scale = std::max(static_cast<double>(height) / picture_h_, static_cast<double>(space) / picture_w_);
    const double view_w = space / scale, view_h = height / scale;
    const double left = std::clamp(700.0 - view_w * 0.5, 0.0, picture_w_ - view_w);
    const double top = (picture_h_ - view_h) * 0.5;
    const auto column = [&](int x) { return std::clamp(left + (x - panel_) / scale, 0.0, picture_w_ - 1.0); };
    for (int y = 0; y < height; ++y) {
        const int sy0 = std::clamp(static_cast<int>(top + y / scale), 0, picture_h_ - 1);
        const int sy1 = std::clamp(static_cast<int>(top + (y + 1) / scale), sy0 + 1, picture_h_);
        for (int x = panel_; x < width; ++x) {
            const int sx0 = static_cast<int>(column(x));
            const int sx1 = std::clamp(static_cast<int>(left + (x + 1 - panel_) / scale), sx0 + 1, picture_w_);
            unsigned r = 0, g = 0, b = 0, n = 0;
            for (int sy = sy0; sy < sy1; ++sy) {
                for (int sx = sx0; sx < sx1; ++sx, ++n) {
                    const std::uint32_t p = picture_[static_cast<std::size_t>(sy) * picture_w_ + sx];
                    r += p >> 16 & 255;
                    g += p >> 8 & 255;
                    b += p & 255;
                }
            }
            lit_.row(y)[x] = (r / n) << 16 | (g / n) << 8 | (b / n);
            dark_.row(y)[x] = switch_off(lit_.row(y)[x]);
        }
    }

    // An ordered dither joins the panel and the picture, as in the game list.
    static constexpr int kBayer[4][4] = {{0, 8, 2, 10}, {12, 4, 14, 6}, {3, 11, 1, 9}, {15, 7, 13, 5}};
    for (int y = 0; y < height; ++y) {
        for (int x = 0; x < panel_ + fade_; ++x) {
            const int cx = x / cell_, cy = y / cell_;
            const bool covered = x < panel_ || (x - panel_) * 17 < (16 - kBayer[cy & 3][cx & 3]) * fade_;
            if (covered) lit_.row(y)[x] = dark_.row(y)[x] = kNight;
        }
    }

    for (std::size_t i = 0; i + 1 < std::size(kZoneEdges); ++i) {
        const auto edge = [&](int px) { return std::clamp(panel_ + static_cast<int>((px - left) * scale), panel_, width); };
        zones_.push_back({edge(kZoneEdges[i]), edge(kZoneEdges[i + 1])});
    }
    zones_.front().x0 = panel_;
    zones_.back().x1 = width;
    compose(0, width);

    const int cw = space / cell_, ch = height / cell_;
    for (int i = 0; i < cw * ch / 1100; ++i) drops_.push_back(new_drop(true));
}

void View::compose(int x0, int x1) {
    constexpr int kSoft = 10; // cells, the overlap of two lights
    std::vector<int> light(base_.width, 0);
    for (int x = x0; x < x1; ++x) {
        float sum = 0, weight = 0;
        for (const Zone& z : zones_) {
            const float inside = std::min(x - z.x0, z.x1 - x) / static_cast<float>(kSoft * cell_) + 0.5f;
            const float w = std::clamp(inside, 0.0f, 1.0f);
            sum += w * z.light;
            weight += w;
        }
        light[x] = weight > 0 ? static_cast<int>(sum / weight) : 0;
    }
    for (int y = 0; y < base_.height; ++y) {
        const std::uint32_t *on = lit_.row(y), *off = dark_.row(y);
        std::uint32_t* out = base_.row(y);
        for (int x = x0; x < x1; ++x) out[x] = mix(off[x], on[x], light[x]);
    }
}

void View::light_bar(const Model& model) {
    for (std::size_t i = 0; i < zones_.size(); ++i) {
        Zone& z = zones_[i];
        const bool on = model.progress >= kZoneAt[i];
        int light = 0;
        if (on) {
            if (z.age >= 1000) z.age = 0;
            // A lamp flashes twice before it stays on. A lantern flickers.
            static constexpr int kStart[] = {200, 200, 40, 40, 150, 150, 70, 256, 256, 230};
            light = z.age < static_cast<int>(std::size(kStart)) ? kStart[z.age] : kLit;
            if (light == kLit && (kLanterns >> i & 1)) light -= static_cast<int>((tick_ / 3 * 2654435761u + i * 97) >> 28) * 3;
            z.age = std::min(z.age + 1, 999);
        } else {
            z.age = 1000;
        }
        if (light != z.light) {
            z.light = light;
            const int soft = 10 * cell_;
            compose(std::max(panel_, z.x0 - soft), std::min(base_.width, z.x1 + soft));
        }
    }
}

View::Drop View::new_drop(bool anywhere) {
    const float w = static_cast<float>(base_.width - panel_) / cell_, h = static_cast<float>(base_.height) / cell_;
    return {random(0, w + h * 0.4f), anywhere ? random(0, h) : -12, random(9, 16), static_cast<int>(random(5, 14)),
            static_cast<int>(random(40, 128)), static_cast<int>(h * random(0.76f, 0.98f))};
}

// The rain of the website: one step is one frame at 25 frames per second.
void View::draw_rain() {
    if (zones_.empty()) return;
    const auto cell = [&](int cx, int cy, std::uint32_t rgb, int alpha) {
        const int x0 = panel_ + cx * cell_, y0 = cy * cell_;
        if (x0 < panel_ + fade_) return; // the panel stays dry
        for (int y = std::max(0, y0); y < std::min(frame_.height, y0 + cell_); ++y)
            for (int x = x0; x < std::min(frame_.width, x0 + cell_); ++x)
                frame_.row(y)[x] = mix(frame_.row(y)[x], rgb, alpha);
    };
    for (Drop& d : drops_) {
        for (int k = 0; k < d.length; ++k)
            cell(static_cast<int>(d.x + k * 0.4f), static_cast<int>(d.y) - k, 0xb0cdff, d.alpha);
        d.y += d.speed;
        d.x -= d.speed * 0.4f;
        if (d.y > d.end) {
            splashes_.push_back({static_cast<int>(d.x), d.end, 0});
            d = new_drop(false);
        }
    }
    for (Splash& s : splashes_) {
        const int r = 1 + s.age, alpha = 128 - s.age * 23;
        cell(s.x - r, s.y, 0xc8dcff, alpha);
        cell(s.x + r, s.y, 0xc8dcff, alpha);
        if (s.age > 1)
            for (int k = 0; k < std::max(1, r * 2 - 3); ++k) cell(s.x - r + 2 + k, s.y + 1, 0xc8dcff, alpha);
        ++s.age;
    }
    std::erase_if(splashes_, [](const Splash& s) { return s.age >= 5; });
}

// --- Parts -----------------------------------------------------------------------

int text_width(const std::string& text, int scale) {
    int w = 0;
    for (const char c : text) w += kFont[c >= kFontFirst && c <= kFontLast ? c - kFontFirst : '?' - kFontFirst].advance;
    return w * scale;
}

// Returns the x position after the text. y is the top of the capital letters.
int View::draw_text(int x, int y, int scale, std::uint32_t rgb, const std::string& text, int clip) {
    constexpr int kCapTop = 6;
    for (const char c : text) {
        const FontGlyph& g = kFont[c >= kFontFirst && c <= kFontLast ? c - kFontFirst : '?' - kFontFirst];
        for (int gy = 0; gy < kFontHeight; ++gy)
            for (int gx = 0; g.rows[gy] >> gx; ++gx)
                if (g.rows[gy] >> gx & 1) {
                    const int px = x + gx * scale;
                    frame_.rect(px, y + (gy - kCapTop) * scale, std::min(scale, clip - px), scale, rgb);
                }
        x += g.advance * scale;
    }
    return x;
}

// Returns the y position after the last line.
int View::draw_wrapped(int x, int y, int w, int scale, std::uint32_t rgb, const std::string& text) {
    std::string line;
    const auto flush = [&] {
        draw_text(x, y, scale, rgb, line);
        y += 23 * scale;
        line.clear();
    };
    for (std::size_t at = 0; at < text.size();) {
        const std::size_t end = std::min(text.find_first_of(" \n", at), text.size());
        const std::string word = text.substr(at, end - at);
        if (!line.empty() && text_width(line + " " + word, scale) > w) flush();
        line += (line.empty() ? "" : " ") + word;
        if (end < text.size() && text[end] == '\n') flush();
        at = end + 1;
    }
    if (!line.empty()) flush();
    return y;
}

void View::draw_logo(int x, int y, int cell) {
    for (std::size_t row = 0; row < std::size(kWordmark); ++row)
        for (int col = 0; kWordmark[row][col]; ++col)
            if (const char ink = kWordmark[row][col]; ink != '.')
                frame_.rect(x + col * cell, y + static_cast<int>(row) * cell, cell, cell, kInks[ink - '0']);
}

// The spinner: a conveyor belt with a plate of sushi every 40 cells.
void View::draw_belt(int x, int y, int w, int cell) {
    constexpr int kPitch = 40, kTop = 15;
    const int cells = w / cell, shift = static_cast<int>(tick_);
    static constexpr int kBayer[4] = {0, 2, 3, 1};
    const auto put = [&](int cx, int cy, std::uint32_t rgb) {
        if (cx < 0 || cx >= cells) return;
        const int edge = std::min(cx, cells - 1 - cx); // the ends of the belt fade out
        if (edge < 8 && edge / 2 <= kBayer[(cx + cy * 2) & 3]) return;
        frame_.rect(x + cx * cell, y + cy * cell, cell, cell, rgb);
    };
    for (int cx = 0; cx < cells; ++cx) {
        const int seam = ((cx - shift) % 10 + 10) % 10;
        put(cx, kTop, kGrip);
        for (int cy = 1; cy <= 5; ++cy) put(cx, kTop + cy, (seam + cy / 2) % 10 == 0 ? kNight : kLabel);
        put(cx, kTop + 6, kNeck);
    }
    const auto sprite = [&](const Sprite& s, int sx, int sy, const PlateInk& plate) {
        for (int row = 0; row < s.height; ++row)
            for (int col = 0; col < s.width; ++col)
                if (const char c = s.rows[row][col]; c != '.')
                    put(sx + col, sy + row, c == 'p' ? plate.rim : c == 'q' ? plate.body : sushi_ink(c));
    };
    for (int slot = shift / kPitch - cells / kPitch - 2; slot <= shift / kPitch + 1; ++slot) {
        const int left = shift - slot * kPitch - kPlateSprite.width;
        const auto id = static_cast<unsigned>(slot + 4000);
        const PlateInk& plate = kPlates[id % std::size(kPlates)];
        sprite(kPlateSprite, left, kTop - kPlateSprite.height, plate);
        sprite(kSushi[id % std::size(kSushi)], left + 4, kTop - 14, plate);
    }
}

// The slanted tiles of the boot picture, as a progress bar.
void View::draw_tiles(int x, int y, int w, float progress) {
    const int unit = std::max(1, w / (6 * kTiles));
    const int filled = static_cast<int>(progress * kTiles + 0.001f);
    for (int i = 0; i < kTiles; ++i) {
        const bool next = i == filled && progress > 0 && (tick_ / 6 & 1);
        const std::uint32_t rgb = i < filled || next ? kLamp : kLabel;
        for (int row = 0; row < 3; ++row) frame_.rect(x + (6 * i + 2 - row) * unit, y + row * 2 * unit, 4 * unit, 2 * unit, rgb);
    }
}

// Returns the x position after the label. A fill shows how long the player holds the key.
int View::draw_key(int x, int y, const std::string& key, const std::string& label, bool primary, float fill) {
    const int pad = 8 * text_, h = 30 * text_, w = std::max(h, text_width(key, text_) + pad * 2);
    const int ty = y + (h - 15 * text_) / 2, tx = x + (w - text_width(key, text_) + text_) / 2;
    const bool solid = primary && fill < 0;
    frame_.rect(x, y, w, h, solid ? kLamp : kLabel);
    draw_text(tx, ty, text_, solid ? kNight : kCream, key);
    if (fill > 0) {
        const int edge = x + static_cast<int>(w * std::min(fill, 1.0f));
        frame_.rect(x, y, edge - x, h, kLamp);
        draw_text(tx, ty, text_, kNight, key, edge);
    }
    return draw_text(x + w + pad, ty, text_, kCream, label);
}

void View::draw_drives(const Model& model, int x, int y, int w, int bottom) {
    const int pad = 9 * text_, row_h = 58 * text_;
    const int count = static_cast<int>(model.drives.size()), rows = std::clamp((bottom - y) / row_h, 1, std::max(1, count));
    const int first = std::clamp(model.selected - rows / 2, 0, std::max(0, count - rows));
    const auto fit = [&](std::string text, int space) {
        if (text_width(text, text_) <= space) return text;
        while (!text.empty() && text_width(text + "..", text_) > space) text.pop_back();
        return text + "..";
    };
    for (int i = 0; i < rows && first + i < count; ++i) {
        const DriveRow& d = model.drives[first + i];
        const bool selected = first + i == model.selected;
        const int top = y + i * row_h;
        // A selected row swaps the ground and the ink and has an arrow.
        if (selected) frame_.rect(x, top, w, row_h - 4 * text_, kCream);
        const int tx = x + pad + 12 * text_, space = w - pad * 2 - 12 * text_;
        if (selected)
            for (int k = 0; k < 7; ++k) frame_.rect(x + pad + k * text_, top + pad + (k + 1) * text_, text_, (14 - k * 2) * text_, kNight);
        draw_text(tx, top + pad, text_, selected ? kNight : kCream, fit(d.name, space));
        draw_text(tx, top + pad + 21 * text_, text_, selected ? kLabel : kGrip, fit(d.detail, space));
    }
}

// --- Screens ---------------------------------------------------------------------

const Frame& View::draw(const Model& model) {
    ++tick_;
    light_bar(model);
    frame_.pixels = base_.pixels;
    draw_rain();

    const int margin = std::max(8, frame_.width / 30), w = panel_ - margin - 6 * cell_;
    const int x = margin, key_h = 30 * text_, keys = frame_.height - margin - key_h;
    const int logo = std::max(1, cell_);
    draw_logo(x, margin, logo);

    int title = std::max(2, text_ * 2);
    static constexpr const char* kTitles[] = {"Looking for drives", "Choose a drive", "Erase this drive?",
                                              "Installing",         "Ready to play",  "Not installed"};
    const char* heading = kTitles[static_cast<int>(model.screen)];
    while (title > 1 && text_width(heading, title) > w) --title;
    int y = margin + 29 * logo + 30 * text_;
    draw_text(x, y, title, kCream, heading);
    if (model.screen == Screen::Install) {
        const std::string percent = std::to_string(static_cast<int>(model.progress * 100)) + "%";
        draw_text(x + w - text_width(percent, title), y, title, kLamp, percent);
    }
    y += 15 * title + 16 * text_;

    const auto key = [&](const char* keyboard, const char* pad) { return std::string(model.gamepad ? pad : keyboard); };
    const auto drive = [&] {
        if (model.selected >= static_cast<int>(model.drives.size())) return;
        const DriveRow& d = model.drives[model.selected];
        y = draw_wrapped(x, y, w, text_, kLamp, d.name) + 8 * text_;
    };
    const int gap = 14 * text_, belt = std::max(1, cell_ * 5 / 3);
    const int tiles = frame_.height - margin - w / 15; // the tiles are 6 of 90 units high
    switch (model.screen) {
        case Screen::Search:
            draw_wrapped(x, y, w, text_, kGrip, model.note);
            draw_belt(x, keys - gap - 22 * belt, w, belt);
            draw_key(x, keys, key("ESC", "B"), "Restart", false);
            break;
        case Screen::Choose: {
            y = draw_wrapped(x, y, w, text_, kGrip, model.note) + 8 * text_;
            draw_drives(model, x, y, w, keys - gap);
            const int next = draw_key(x, keys, key("ENTER", "A"), "Choose", true);
            draw_key(next + gap, keys, key("ESC", "B"), "Restart", false);
            break;
        }
        case Screen::Confirm: {
            drive();
            draw_wrapped(x, y, w, text_, kCream, model.note);
            const int next = draw_key(x, keys, key("ENTER", "A"), "Hold to install", true, model.hold);
            draw_key(next + gap, keys, key("ESC", "B"), "Back", false);
            break;
        }
        case Screen::Install:
            draw_wrapped(x, y, w, text_, kGrip, model.note);
            draw_belt(x, tiles - gap - 22 * belt, w, belt);
            draw_tiles(x, tiles, w, model.progress);
            break;
        case Screen::Done:
            draw_wrapped(x, y, w, text_, kCream, model.note);
            draw_key(x, keys, key("ENTER", "A"), "Restart now" + model.countdown, true);
            break;
        case Screen::Failed: {
            draw_wrapped(x, y, w, text_, kCream, model.note);
            const int next = draw_key(x, keys, key("ENTER", "A"), "Try again", true);
            draw_key(next + gap, keys, key("ESC", "B"), "Restart", false);
            break;
        }
    }
    return frame_;
}

} // namespace rk
