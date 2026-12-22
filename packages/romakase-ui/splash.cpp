// Draws the boot picture on a framebuffer, then exits.
//
// Usage: romakase-splash [/dev/fb0]
//
// The picture is the first screen of the launcher: the logo and the tiles at
// the same place, in the colours of the default scheme. udev starts this
// program for each new framebuffer. Text that the console prints later covers
// the picture. When the console already shows text, for example an error, the
// program draws nothing.

#include "app/wordmark.hpp"

#include <algorithm>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <fcntl.h>
#include <iterator>
#include <linux/fb.h>
#include <sys/ioctl.h>
#include <unistd.h>

namespace {

// The scheme "tokyo-night" in app/config.cpp.
constexpr std::uint32_t kBackground = 0x1a1b26;
constexpr std::uint32_t kTiles = 0x414868;
constexpr std::uint32_t kInks[rk::kLogoInks] = {0xc0caf5, 0x565f89, 0x292e42, 0x414868, 0x7aa2f7};

int nearest(float v) { return static_cast<int>(v + 0.5f); }

struct Canvas {
    fb_var_screeninfo var{};
    std::size_t stride = 0;
    unsigned char* pixels = nullptr;
    int rotate = 0; // clockwise quarter turns, as in the fbcon driver
    int width = 0, height = 0;

    std::uint32_t pack(std::uint32_t rgb) const {
        const auto part = [](std::uint32_t c, const fb_bitfield& f) {
            return (f.length < 8 ? c >> (8 - f.length) : c << (f.length - 8)) << f.offset;
        };
        const std::uint32_t alpha = var.transp.length ? 255 : 0;
        return part(rgb >> 16 & 255, var.red) | part(rgb >> 8 & 255, var.green) | part(rgb & 255, var.blue) |
               part(alpha, var.transp);
    }

    void rect(int x, int y, int w, int h, std::uint32_t rgb) {
        const std::uint32_t value = pack(rgb);
        const std::size_t bytes = var.bits_per_pixel / 8;
        for (int ly = std::max(0, y); ly < std::min(height, y + h); ++ly) {
            for (int lx = std::max(0, x); lx < std::min(width, x + w); ++lx) {
                int px = lx, py = ly;
                if (rotate == 1) { px = height - 1 - ly; py = lx; }
                if (rotate == 2) { px = width - 1 - lx; py = height - 1 - ly; }
                if (rotate == 3) { px = ly; py = width - 1 - lx; }
                std::memcpy(pixels + py * stride + px * bytes, &value, bytes);
            }
        }
    }
};

// The geometry of draw_splash() and GlRenderer::draw_logo().
void draw(Canvas& c) {
    const float w = static_cast<float>(c.width), h = static_cast<float>(c.height);
    const float vw = std::clamp(1080.0f * w / h, 1080.0f, 2560.0f);
    const float scale = std::min(w / vw, h / 1080.0f);
    const float top = (h - 1080.0f * scale) * 0.5f, middle = w * 0.5f;

    c.rect(0, 0, c.width, c.height, kBackground);

    constexpr int cols = sizeof(rk::kWordmark[0]) - 1, rows = std::size(rk::kWordmark);
    const int cell = std::max(1, nearest(std::min(232.0f, vw * 0.145f) * scale / rows));
    const int x0 = nearest(middle - cols * cell * 0.5f), y0 = nearest(top + 462.0f * scale - rows * cell * 0.5f);
    for (int row = 0; row < rows; ++row) {
        for (int col = 0; col < cols; ++col) {
            const char ink = rk::kWordmark[row][col];
            if (ink != '.') c.rect(x0 + col * cell, y0 + row * cell, cell, cell, kInks[ink - '0']);
        }
    }

    const int unit = std::max(1, nearest(5.0f * scale)), y1 = nearest(top + 647.0f * scale);
    for (int i = 0; i < 15; ++i) {
        const int x = nearest(middle) + (6 * (i - 7) - 2) * unit;
        for (int row = -1; row <= 1; ++row) c.rect(x - row * unit, y1 + row * 2 * unit, 4 * unit, 2 * unit, kTiles);
    }
}

bool console_has_text() {
    const int fd = open("/dev/vcs", O_RDONLY | O_CLOEXEC); // the characters of the visible console
    if (fd < 0) return false;
    char buf[4096];
    bool text = false;
    for (ssize_t n; !text && (n = read(fd, buf, sizeof buf)) > 0;) {
        text = std::any_of(buf, buf + n, [](char ch) { return ch != ' ' && ch != '\0'; });
    }
    close(fd);
    return text;
}

int console_rotation() {
    int value = 0;
    if (FILE* f = std::fopen("/sys/class/graphics/fbcon/rotate", "re")) {
        if (std::fscanf(f, "%d", &value) != 1) value = 0;
        std::fclose(f);
    }
    return value & 3;
}

} // namespace

int main(int argc, char** argv) {
    if (console_has_text()) return 0;

    const int fd = open(argc > 1 ? argv[1] : "/dev/fb0", O_RDWR | O_CLOEXEC);
    if (fd < 0) return 0; // no framebuffer, no picture

    Canvas c;
    fb_fix_screeninfo fix{};
    if (ioctl(fd, FBIOGET_VSCREENINFO, &c.var) != 0 || ioctl(fd, FBIOGET_FSCREENINFO, &fix) != 0) return 1;
    if (c.var.bits_per_pixel < 16 || c.var.bits_per_pixel > 32 || !c.var.xres || !c.var.yres) return 1;
    c.stride = fix.line_length;
    c.rotate = console_rotation();
    c.width = static_cast<int>(c.rotate & 1 ? c.var.yres : c.var.xres);
    c.height = static_cast<int>(c.rotate & 1 ? c.var.xres : c.var.yres);
    const std::size_t size = c.stride * c.var.yres;
    c.pixels = static_cast<unsigned char*>(std::calloc(size, 1));
    if (!c.pixels) return 1;
    draw(c);

    if (const int tty = open("/dev/tty0", O_WRONLY | O_NOCTTY | O_CLOEXEC); tty >= 0) {
        if (write(tty, "\033[?25l", 6) != 6) {} // hide the cursor
        close(tty);
    }
    // Before the first console text, the screen can still show the picture of the firmware.
    // This call switches the display to the framebuffer. It fails when a compositor runs.
    c.var.xoffset = c.var.yoffset = 0;
    ioctl(fd, FBIOPAN_DISPLAY, &c.var);

    for (std::size_t done = 0; done < size;) {
        const ssize_t n = pwrite(fd, c.pixels + done, size - done, static_cast<off_t>(done));
        if (n <= 0) return 1;
        done += static_cast<std::size_t>(n);
    }
    return 0;
}
