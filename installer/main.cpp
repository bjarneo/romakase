// The RomakaseOS installer. It runs from the initramfs of the ISO file, before
// any other program, and draws on the framebuffer of the firmware.
//
// Usage: romakase-installer
//        romakase-installer --render <screen> <width>x<height> <progress> <out.ppm>
//
// --render writes one screen to a file. It does not read or write a drive.

#include "engine.hpp"
#include "view.hpp"

#include <algorithm>
#include <array>
#include <cerrno>
#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <fcntl.h>
#include <linux/fb.h>
#include <linux/input.h>
#include <linux/kd.h>
#include <map>
#include <poll.h>
#include <sys/ioctl.h>
#include <sys/reboot.h>
#include <unistd.h>

namespace {

using Clock = std::chrono::steady_clock;

constexpr const char* kPicture = "/usr/share/romakase/sushi-bar.webp";
constexpr float kHoldSeconds = 1.2f;
constexpr int kRestartSeconds = 10;
constexpr const char* kScreens[] = {"search", "choose", "confirm", "install", "done", "failed"};

float seconds_since(Clock::time_point t) { return std::chrono::duration<float>(Clock::now() - t).count(); }

// --- Display ---------------------------------------------------------------------

class Display {
public:
    // Opens the first framebuffer. udev can replace it later.
    bool open_fb() {
        const int fd = open("/dev/fb0", O_RDWR | O_CLOEXEC);
        if (fd < 0) return false;
        fb_fix_screeninfo fix{};
        fb_var_screeninfo var{};
        if (ioctl(fd, FBIOGET_VSCREENINFO, &var) != 0 || ioctl(fd, FBIOGET_FSCREENINFO, &fix) != 0 || !var.xres ||
            !var.yres || var.bits_per_pixel < 16 || var.bits_per_pixel > 32) {
            close(fd);
            return false;
        }
        fd_ = fd;
        var_ = var;
        stride_ = fix.line_length;
        if (FILE* f = std::fopen("/sys/class/graphics/fbcon/rotate", "re")) { // panels that stand on their side
            if (std::fscanf(f, "%d", &rotate_) != 1) rotate_ = 0;
            std::fclose(f);
        }
        rotate_ &= 3;
        const int w = static_cast<int>(rotate_ & 1 ? var.yres : var.xres), h = static_cast<int>(rotate_ & 1 ? var.xres : var.yres);
        zoom_ = std::max(1, h / 1000); // a 4K panel shows a picture of 1080 lines
        width = w / zoom_;
        height = h / zoom_;
        memory_.assign(static_cast<std::size_t>(stride_) * var.yres, 0);
        var_.xoffset = var_.yoffset = 0;
        ioctl(fd_, FBIOPAN_DISPLAY, &var_);
        return true;
    }

    // Writes only the lines that changed.
    void show(const rk::Frame& frame) {
        const int w = width * zoom_, h = height * zoom_;
        const int xres = static_cast<int>(var_.xres), yres = static_cast<int>(var_.yres);
        const std::size_t bytes = var_.bits_per_pixel / 8;
        const bool plain = rotate_ == 0 && bytes == 4 && var_.red.offset == 16 && var_.green.offset == 8 && var_.blue.offset == 0;
        int first = yres, last = -1;
        line_.resize(stride_);
        for (int py = 0; py < yres; ++py) {
            if (plain) {
                if (py >= h) break;
                if (py % zoom_ == 0) {
                    const std::uint32_t* in = frame.pixels.data() + static_cast<std::size_t>(py / zoom_) * width;
                    auto* out = reinterpret_cast<std::uint32_t*>(line_.data());
                    for (int x = 0; x < width; ++x)
                        for (int k = 0; k < zoom_; ++k) *out++ = in[x];
                }
            } else {
                for (int px = 0; px < xres; ++px) {
                    int x = px, y = py;
                    if (rotate_ == 1) { x = py; y = xres - 1 - px; }
                    if (rotate_ == 2) { x = xres - 1 - px; y = yres - 1 - py; }
                    if (rotate_ == 3) { x = yres - 1 - py; y = px; }
                    const std::uint32_t value =
                        x < w && y < h ? pack(frame.pixels[static_cast<std::size_t>(y / zoom_) * width + x / zoom_]) : 0;
                    std::memcpy(line_.data() + px * bytes, &value, bytes);
                }
            }
            char* old = memory_.data() + static_cast<std::size_t>(py) * stride_;
            if (std::memcmp(old, line_.data(), stride_) == 0) continue;
            std::memcpy(old, line_.data(), stride_);
            first = std::min(first, py);
            last = py;
        }
        if (last < first) return;
        const off_t at = static_cast<off_t>(first) * stride_;
        const std::size_t size = static_cast<std::size_t>(last - first + 1) * stride_;
        for (std::size_t done = 0; done < size;) {
            const ssize_t n = pwrite(fd_, memory_.data() + at + done, size - done, at + static_cast<off_t>(done));
            if (n <= 0) break;
            done += static_cast<std::size_t>(n);
        }
    }

    int width = 0, height = 0;

private:
    std::uint32_t pack(std::uint32_t rgb) const {
        const auto part = [](std::uint32_t c, const fb_bitfield& f) {
            return (f.length < 8 ? c >> (8 - f.length) : c << (f.length - 8)) << f.offset;
        };
        return part(rgb >> 16 & 255, var_.red) | part(rgb >> 8 & 255, var_.green) | part(rgb & 255, var_.blue);
    }

    int fd_ = -1, rotate_ = 0, zoom_ = 1;
    int stride_ = 0;
    fb_var_screeninfo var_{};
    std::vector<char> memory_, line_;
};

// Stops the text console, so kernel messages do not cover the picture.
class Console {
public:
    void hide() {
        fd_ = open("/dev/tty0", O_RDWR | O_NOCTTY | O_CLOEXEC);
        if (fd_ < 0) return;
        ioctl(fd_, KDSETMODE, KD_GRAPHICS);
        ioctl(fd_, KDSKBMODE, K_OFF);
    }
    ~Console() {
        if (fd_ < 0) return;
        ioctl(fd_, KDSKBMODE, K_UNICODE);
        ioctl(fd_, KDSETMODE, KD_TEXT);
        close(fd_);
    }

private:
    int fd_ = -1;
};

// --- Input -----------------------------------------------------------------------

enum class Key { Up, Down, Ok, Back, Power };

class Input {
public:
    // Opens new devices. A keyboard or a gamepad can arrive at any time.
    void scan() {
        for (int i = 0; i < 64; ++i) {
            if (devices_.contains(i)) continue;
            const int fd = open(("/dev/input/event" + std::to_string(i)).c_str(), O_RDONLY | O_NONBLOCK | O_CLOEXEC);
            if (fd >= 0) devices_[i] = fd;
        }
    }

    // Waits until the time of the next frame and returns the keys that went down.
    std::vector<Key> wait(int timeout_ms) {
        std::vector<pollfd> polls;
        std::vector<int> ids;
        for (const auto& [id, fd] : devices_) {
            polls.push_back({fd, POLLIN, 0});
            ids.push_back(id);
        }
        std::vector<Key> pressed;
        if (poll(polls.data(), polls.size(), timeout_ms) <= 0) return pressed;
        for (std::size_t i = 0; i < polls.size(); ++i) {
            if (!polls[i].revents) continue;
            input_event e{};
            ssize_t n;
            while ((n = read(polls[i].fd, &e, sizeof e)) == sizeof e) handle(e, pressed);
            if (n < 0 && errno == ENODEV) {
                close(polls[i].fd);
                devices_.erase(ids[i]);
                ok_held = false;
            }
        }
        return pressed;
    }

    bool ok_held = false;
    bool gamepad = false;

private:
    void handle(const input_event& e, std::vector<Key>& pressed) {
        if (e.type == EV_ABS && e.code == ABS_HAT0Y && e.value != 0) {
            pressed.push_back(e.value < 0 ? Key::Up : Key::Down);
            gamepad = true;
        }
        if (e.type != EV_KEY || e.value == 2) return;
        const bool pad = e.code >= BTN_GAMEPAD && e.code <= BTN_THUMBR;
        const bool dpad = e.code >= BTN_DPAD_UP && e.code <= BTN_DPAD_RIGHT;
        if (e.value == 1 && (pad || dpad || e.code < BTN_MISC)) gamepad = pad || dpad;
        const auto press = [&](Key key) {
            if (e.value == 1) pressed.push_back(key);
        };
        switch (e.code) {
            case KEY_UP: case BTN_DPAD_UP: press(Key::Up); break;
            case KEY_DOWN: case BTN_DPAD_DOWN: press(Key::Down); break;
            case KEY_ENTER: case KEY_KPENTER: case KEY_SPACE: case BTN_SOUTH:
                ok_held = e.value == 1;
                press(Key::Ok);
                break;
            case KEY_ESC: case KEY_BACKSPACE: case BTN_EAST: press(Key::Back); break;
            case KEY_POWER: press(Key::Power); break;
            default: break;
        }
    }

    std::map<int, int> devices_;
};

// --- Screens ---------------------------------------------------------------------

std::string what_is_deleted(const rk::Drive& d) {
    if (d.content.empty()) return "This drive is empty.";
    if (d.content == "RomakaseOS") return "The installer deletes RomakaseOS, the games and the saves on this drive.";
    if (d.content == "Other files") return "The installer deletes all files on this drive.";
    return "The installer deletes " + d.content + " and all files on this drive.";
}

rk::DriveRow row_of(const rk::Drive& d) {
    return {d.model, d.size_text() + " " + d.bus + ", " + (d.content.empty() ? "empty" : d.content)};
}

const char* stage_text(rk::Stage stage) {
    switch (stage) {
        case rk::Stage::FindMedium: return "Looking for the installer stick";
        case rk::Stage::ReadMedium: return "Reading the installer stick";
        case rk::Stage::Prepare: return "Preparing the drive";
        case rk::Stage::Write: return "Copying the system";
        case rk::Stage::Verify: return "Checking the copy";
        default: return "Finishing";
    }
}

[[noreturn]] void leave(int how) {
    sync();
    reboot(how);
    std::exit(1);
}

int run_installer() {
    rk::Engine engine;
    engine.start();

    Console console;
    Display display;
    rk::View view;
    Input input;
    const Clock::time_point started = Clock::now();
    while (!display.open_fb()) {
        if (seconds_since(started) > 15) {
            std::fprintf(stderr, "installer: no display\n");
            std::_Exit(1); // the engine still runs
        }
        std::this_thread::sleep_for(std::chrono::milliseconds(20));
    }
    console.hide();
    view.load(kPicture);
    view.resize(display.width, display.height);
    std::fprintf(stderr, "installer: display %dx%d\n", display.width, display.height);

    rk::Model model;
    std::vector<rk::Drive> drives;
    rk::Drive target;
    Clock::time_point entered = started, scanned{}, hold_start{};
    bool holding = false;
    bool chosen = false; // the player moved the selection
    const auto go = [&](rk::Screen screen) {
        std::fprintf(stderr, "installer: screen %s\n", kScreens[static_cast<int>(screen)]);
        model.screen = screen;
        entered = Clock::now();
        holding = false;
        model.hold = 0;
    };

    for (Clock::time_point next = Clock::now();;) {
        // Look for new drives until the installation starts.
        const bool picking = model.screen == rk::Screen::Search || model.screen == rk::Screen::Choose ||
                             model.screen == rk::Screen::Confirm;
        if (seconds_since(scanned) > 0.25f) {
            scanned = Clock::now();
            input.scan();
            const std::string medium = engine.medium_drive();
            if (picking && !medium.empty()) {
                auto found = rk::find_drives(medium);
                if (found != drives) {
                    const rk::Drive old = drives.empty() ? rk::Drive{} : drives[model.selected];
                    drives = found;
                    // Another drive can get the name of a drive that the player removed.
                    const auto same = std::find_if(drives.begin(), drives.end(), [&](const auto& d) {
                        return d.node == old.node && d.model == old.model && d.bytes == old.bytes;
                    });
                    const bool kept = same != drives.end();
                    // An internal drive can appear after a USB drive. It is the better default.
                    model.selected = kept && (chosen || model.screen == rk::Screen::Confirm) ? static_cast<int>(same - drives.begin()) : 0;
                    model.drives.clear();
                    for (const auto& d : drives) {
                        model.drives.push_back(row_of(d));
                        std::fprintf(stderr, "installer: drive %s: %s, %s\n", d.node.c_str(), model.drives.back().name.c_str(),
                                     model.drives.back().detail.c_str());
                    }
                    // Never confirm a drive that is not there.
                    if (model.screen != rk::Screen::Confirm || !kept) go(drives.empty() ? rk::Screen::Search : rk::Screen::Choose);
                }
            }
        }

        const int left = static_cast<int>(std::chrono::duration_cast<std::chrono::milliseconds>(next - Clock::now()).count());
        for (const Key key : input.wait(std::max(0, left))) {
            if (key == Key::Power && model.screen != rk::Screen::Install) leave(RB_POWER_OFF);
            switch (model.screen) {
                case rk::Screen::Search:
                    if (key == Key::Back) leave(RB_AUTOBOOT);
                    break;
                case rk::Screen::Choose: {
                    const int count = static_cast<int>(drives.size());
                    if (key == Key::Up) model.selected = (model.selected + count - 1) % count;
                    if (key == Key::Down) model.selected = (model.selected + 1) % count;
                    if (key != Key::Back) chosen = true;
                    if (key == Key::Ok) go(rk::Screen::Confirm);
                    if (key == Key::Back) leave(RB_AUTOBOOT);
                    break;
                }
                case rk::Screen::Confirm:
                    if (key == Key::Back) go(rk::Screen::Choose);
                    if (key == Key::Ok) {
                        holding = true;
                        hold_start = Clock::now();
                    }
                    break;
                case rk::Screen::Install: break;
                case rk::Screen::Done:
                    if (key == Key::Ok) leave(RB_AUTOBOOT);
                    break;
                case rk::Screen::Failed:
                    if (key == Key::Back) leave(RB_AUTOBOOT);
                    if (key == Key::Ok) {
                        drives.clear();
                        model.drives.clear();
                        model.selected = 0;
                        model.progress = 0;
                        engine.retry();
                        chosen = false;
                        go(rk::Screen::Search);
                    }
                    break;
            }
        }
        if (Clock::now() < next) continue;
        next = std::max(next + std::chrono::milliseconds(rk::View::kFrameMs), Clock::now());

        model.gamepad = input.gamepad;
        model.countdown.clear();
        const std::string error = engine.error();
        if (!error.empty() && model.screen != rk::Screen::Failed && model.screen != rk::Screen::Done) {
            go(rk::Screen::Failed);
            model.note = error;
        }
        switch (model.screen) {
            case rk::Screen::Search:
                model.note = "Please wait";
                if (engine.medium_drive().empty() && seconds_since(entered) > 8)
                    model.note = "The installer stick does not answer. Connect it to another USB port.";
                else if (seconds_since(entered) > 8)
                    model.note = "No drive found. Set the storage mode to AHCI in the firmware settings, then try again.";
                break;
            case rk::Screen::Choose:
                model.note = "RomakaseOS uses the full drive.";
                break;
            case rk::Screen::Confirm:
                model.note = what_is_deleted(drives[model.selected]);
                if (holding && !input.ok_held) holding = false;
                model.hold = holding ? seconds_since(hold_start) / kHoldSeconds : 0;
                if (model.hold >= 1) {
                    target = drives[model.selected];
                    go(rk::Screen::Install);
                    engine.install(target);
                }
                break;
            case rk::Screen::Install:
                model.note = stage_text(engine.stage());
                // A fast drive finishes in about a second. The lights need time to come on.
                model.progress = std::min(engine.progress(), model.progress + 0.02f);
                if (engine.finished() && model.progress >= 1) go(rk::Screen::Done);
                break;
            case rk::Screen::Done: {
                const int rest = kRestartSeconds - static_cast<int>(seconds_since(entered));
                model.note = engine.boot_entry()
                                 ? "RomakaseOS is on " + target.model + ". You can remove the stick."
                                 : "RomakaseOS is on " + target.model + ". Remove the stick before the computer restarts.";
                // Without a boot entry, a restart can open this installer again.
                if (engine.boot_entry()) {
                    model.countdown = " (" + std::to_string(std::max(0, rest)) + ")";
                    if (rest <= 0) leave(RB_AUTOBOOT);
                }
                break;
            }
            case rk::Screen::Failed: break;
        }
        display.show(view.draw(model));
    }
}

int render(char** argv) {
    const auto name = std::find_if(std::begin(kScreens), std::end(kScreens), [&](const char* n) { return !std::strcmp(n, argv[0]); });
    int w = 0, h = 0;
    if (name == std::end(kScreens) || std::sscanf(argv[1], "%dx%d", &w, &h) != 2) return 1;
    const char* picture = std::getenv("PICTURE");
    rk::View view;
    view.load(picture ? picture : kPicture);
    view.resize(w, h);

    rk::Drive disk{"nvme0n1", "Samsung SSD 980 PRO 1TB", "NVMe", "Windows", 1000204886016, false};
    rk::Drive other{"sda", "CT500MX500SSD1", "SATA", "", 500107862016, false};
    rk::Model model;
    model.screen = static_cast<rk::Screen>(name - std::begin(kScreens));
    model.progress = std::strtof(argv[2], nullptr);
    model.drives = {row_of(disk), row_of(other)};
    model.hold = model.screen == rk::Screen::Confirm ? 0.6f : 0;
    model.countdown = " (8)";
    model.note = std::array<std::string, 6>{"Please wait", "RomakaseOS uses the full drive.", what_is_deleted(disk),
                                            stage_text(rk::Stage::Write),
                                            "RomakaseOS is on " + disk.model + ". You can remove the stick.",
                                            "The installer stick is damaged. Write the ISO file to it again."}[name - std::begin(kScreens)];
    const Clock::time_point begin = Clock::now();
    for (int i = 0; i < 40; ++i) view.draw(model);
    std::fprintf(stderr, "%.1f ms per frame\n", seconds_since(begin) * 1000 / 40);
    const rk::Frame& frame = view.draw(model);
    FILE* out = std::fopen(argv[3], "wb");
    if (!out) return 1;
    std::fprintf(out, "P6\n%d %d\n255\n", w, h);
    for (const std::uint32_t p : frame.pixels) {
        const unsigned char rgb[] = {static_cast<unsigned char>(p >> 16), static_cast<unsigned char>(p >> 8), static_cast<unsigned char>(p)};
        std::fwrite(rgb, 1, 3, out);
    }
    return std::fclose(out);
}

} // namespace

int main(int argc, char** argv) {
    if (argc == 6 && !std::strcmp(argv[1], "--render")) return render(argv + 2);
    if (argc != 1 || getpid() == 1) {
        std::fprintf(stderr, "usage: romakase-installer [--render <screen> <width>x<height> <progress> <out.ppm>]\n");
        return 2;
    }
    return run_installer();
}
