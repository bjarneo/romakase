#include "pad_device.hpp"

#include <cstdio>
#include <cstring>
#include <fcntl.h>
#include <iterator>
#include <linux/uinput.h>
#include <sys/ioctl.h>
#include <unistd.h>

namespace rk {

namespace {

constexpr struct { std::uint16_t bit; int code; } kKeys[] = {
    {kPadA, BTN_SOUTH},   {kPadB, BTN_EAST},        {kPadX, BTN_NORTH}, // the kernel swaps the names of X and Y
    {kPadY, BTN_WEST},    {kPadL1, BTN_TL},         {kPadR1, BTN_TR},
    {kPadSelect, BTN_SELECT}, {kPadStart, BTN_START}, {kPadGuide, BTN_MODE},
};

constexpr struct { int code, min, max; } kAxes[] = {
    {ABS_X, -32768, 32767},  {ABS_Y, -32768, 32767},  {ABS_Z, 0, 255},     {ABS_RX, -32768, 32767},
    {ABS_RY, -32768, 32767}, {ABS_RZ, 0, 255},        {ABS_HAT0X, -1, 1},  {ABS_HAT0Y, -1, 1},
};

} // namespace

PadDevice::PadDevice() {
    const int fd = open("/dev/uinput", O_WRONLY | O_NONBLOCK | O_CLOEXEC);
    if (fd < 0) {
        std::perror("romakase-webdrop: /dev/uinput");
        return;
    }
    bool ok = ioctl(fd, UI_SET_EVBIT, EV_KEY) == 0 && ioctl(fd, UI_SET_EVBIT, EV_ABS) == 0;
    for (const auto& key : kKeys) ok = ok && ioctl(fd, UI_SET_KEYBIT, key.code) == 0;
    // Nobody presses the sticks, but the layout of the pad in SDL counts these buttons.
    for (const int code : {BTN_THUMBL, BTN_THUMBR}) ok = ok && ioctl(fd, UI_SET_KEYBIT, code) == 0;
    for (const auto& axis : kAxes) {
        uinput_abs_setup setup{};
        setup.code = static_cast<__u16>(axis.code);
        setup.absinfo.minimum = axis.min;
        setup.absinfo.maximum = axis.max;
        ok = ok && ioctl(fd, UI_ABS_SETUP, &setup) == 0;
    }
    uinput_setup setup{};
    setup.id = {BUS_USB, 0x045e, 0x028e, 0x0114};
    std::strncpy(setup.name, "Romakase phone gamepad", sizeof(setup.name) - 1);
    ok = ok && ioctl(fd, UI_DEV_SETUP, &setup) == 0 && ioctl(fd, UI_DEV_CREATE) == 0;
    if (!ok) {
        std::perror("romakase-webdrop: uinput");
        close(fd);
        return;
    }
    fd_ = fd;
}

PadDevice::~PadDevice() {
    if (fd_ < 0) return;
    ioctl(fd_, UI_DEV_DESTROY);
    close(fd_);
}

void PadDevice::set(const PadState& state) {
    if (fd_ < 0 || state == now_) return;
    input_event events[std::size(kKeys) + std::size(kAxes) + 1]{};
    size_t count = 0;
    const auto add = [&](int type, int code, int value) {
        events[count].type = static_cast<__u16>(type);
        events[count].code = static_cast<__u16>(code);
        events[count++].value = value;
    };
    const auto on = [](const PadState& s, int bit) { return (s.buttons & bit) != 0; };
    for (const auto& key : kKeys) {
        if (on(state, key.bit) != on(now_, key.bit)) add(EV_KEY, key.code, on(state, key.bit));
    }
    // The kernel drops an axis that did not change.
    add(EV_ABS, ABS_X, state.x * 32767 / 127);
    add(EV_ABS, ABS_Y, state.y * 32767 / 127);
    add(EV_ABS, ABS_Z, on(state, kPadL2) ? 255 : 0);
    add(EV_ABS, ABS_RZ, on(state, kPadR2) ? 255 : 0);
    add(EV_ABS, ABS_HAT0X, on(state, kPadRight) - on(state, kPadLeft));
    add(EV_ABS, ABS_HAT0Y, on(state, kPadDown) - on(state, kPadUp));
    add(EV_SYN, SYN_REPORT, 0);
    if (write(fd_, events, count * sizeof(events[0])) > 0) now_ = state;
}

} // namespace rk
