#pragma once

#include <cstdint>

namespace rk {

// The buttons that a phone sends, one bit each. The order is a part of the protocol, see phone_pad.cpp.
enum PadButton : std::uint16_t {
    kPadA = 1 << 0,
    kPadB = 1 << 1,
    kPadX = 1 << 2,
    kPadY = 1 << 3,
    kPadL1 = 1 << 4,
    kPadR1 = 1 << 5,
    kPadSelect = 1 << 6,
    kPadStart = 1 << 7,
    kPadGuide = 1 << 8,
    kPadL2 = 1 << 9,
    kPadR2 = 1 << 10,
    kPadUp = 1 << 11,
    kPadDown = 1 << 12,
    kPadLeft = 1 << 13,
    kPadRight = 1 << 14,
};

struct PadState {
    std::uint16_t buttons = 0;
    std::int8_t x = 0; // the left stick, -127 to 127
    std::int8_t y = 0;
    bool operator==(const PadState&) const = default;
};

// A gamepad in the kernel, through /dev/uinput. It has the buttons and the numbers of an Xbox 360 pad,
// so SDL, LÖVE and the games know its layout.
class PadDevice {
public:
    PadDevice();
    ~PadDevice(); // the gamepad goes away
    PadDevice(const PadDevice&) = delete;
    PadDevice& operator=(const PadDevice&) = delete;

    bool ready() const { return fd_ >= 0; }
    void set(const PadState& state);

private:
    int fd_ = -1;
    PadState now_;
};

} // namespace rk
