#pragma once

#include <cstdint>
#include <string>
#include <vector>

namespace rk {

struct QrCode {
    int size = 0; // modules per side (21, 25, 29, or 33)
    std::vector<uint8_t> modules; // size * size, 1 = dark, 0 = light

    bool at(int x, int y) const {
        if (x < 0 || y < 0 || x >= size || y >= size) return false;
        return modules[static_cast<size_t>(y * size + x)] != 0;
    }
};

// Encodes short ASCII/UTF-8 text (up to 78 bytes, e.g. http://192.168.1.42)
// into a standards-compliant ISO/IEC 18004 QR Code (ECC Level L, Versions 1..4).
bool encode_qr_code(const std::string& text, QrCode& out);

} // namespace rk
