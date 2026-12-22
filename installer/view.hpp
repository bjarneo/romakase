// The screens of the installer: the sushi bar at night, and a panel of text.
#pragma once

#include <cstdint>
#include <random>
#include <string>
#include <vector>

namespace rk {

struct Frame {
    int width = 0, height = 0;
    std::vector<std::uint32_t> pixels; // 0x00RRGGBB

    void resize(int w, int h) {
        width = w;
        height = h;
        pixels.assign(static_cast<std::size_t>(w) * h, 0);
    }
    std::uint32_t* row(int y) { return pixels.data() + static_cast<std::size_t>(y) * width; }
    void rect(int x, int y, int w, int h, std::uint32_t rgb);
};

enum class Screen { Search, Choose, Confirm, Install, Done, Failed };

struct DriveRow {
    std::string name, detail;
};

// Everything that a frame shows.
struct Model {
    Screen screen = Screen::Search;
    std::string note;            // the text below the heading
    std::vector<DriveRow> drives;
    int selected = 0;
    float hold = 0;              // 0 to 1, how long the player holds the button
    float progress = 0;          // 0 to 1, also turns on the lights of the bar
    std::string countdown;
    bool gamepad = false;        // the last input came from a gamepad
};

class View {
public:
    // Returns false when it cannot read the picture. The panel still works.
    bool load(const char* picture);
    void resize(int width, int height);
    const Frame& draw(const Model& model);
    static constexpr int kFrameMs = 40;

private:
    struct Drop { float x, y, speed; int length, alpha, end; };
    struct Splash { int x, y, age; };
    struct Zone { int x0, x1; int light = 0; int age = 1000; };

    void light_bar(const Model& model);
    void compose(int x0, int x1);
    void draw_rain();
    void draw_logo(int x, int y, int cell);
    void draw_belt(int x, int y, int w, int cell);
    void draw_tiles(int x, int y, int w, float progress);
    int draw_text(int x, int y, int scale, std::uint32_t rgb, const std::string& text, int clip = 1 << 30);
    int draw_wrapped(int x, int y, int w, int scale, std::uint32_t rgb, const std::string& text);
    int draw_key(int x, int y, const std::string& key, const std::string& label, bool primary, float fill = -1);
    void draw_drives(const Model& model, int x, int y, int w, int bottom);
    float random(float lo, float hi) { return std::uniform_real_distribution<float>(lo, hi)(rng_); }
    Drop new_drop(bool anywhere);

    std::vector<std::uint32_t> picture_;
    int picture_w_ = 0, picture_h_ = 0;

    Frame lit_, dark_, base_, frame_;
    std::vector<Zone> zones_;
    std::vector<Drop> drops_;
    std::vector<Splash> splashes_;
    std::minstd_rand rng_{7};
    int cell_ = 3;       // one pixel of the art
    int text_ = 2;       // one pixel of the font
    int panel_ = 0;      // width of the panel
    int fade_ = 0;       // width of the edge between the panel and the picture
    unsigned tick_ = 0;
};

int text_width(const std::string& text, int scale);

} // namespace rk
