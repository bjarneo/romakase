#include "qr.hpp"

#include <algorithm>
#include <array>

namespace rk {

namespace {

// Version 1..4 parameters for Error Correction Level L (all single-block!).
struct VersionSpec {
    int version;
    int size;
    int data_codewords;
    int ec_codewords;
    int align_pos; // 0 for Version 1 (no alignment pattern)
};

constexpr VersionSpec kSpecs[] = {
    {1, 21, 19,  7,  0},
    {2, 25, 34, 10, 18},
    {3, 29, 55, 15, 22},
    {4, 33, 80, 20, 26},
};

uint8_t gf_mul(uint8_t a, uint8_t b) {
    uint8_t r = 0;
    for (int i = 0; i < 8; ++i) {
        if (b & 1) r ^= a;
        bool hi = (a & 0x80) != 0;
        a = static_cast<uint8_t>(a << 1);
        if (hi) a ^= 0x1D; // primitive poly x^8 + x^4 + x^3 + x^2 + 1
        b >>= 1;
    }
    return r;
}

std::vector<uint8_t> rs_generator(int degree) {
    std::vector<uint8_t> poly(static_cast<size_t>(degree), 0);
    poly.back() = 1;
    uint8_t root = 1;
    for (int i = 0; i < degree; ++i) {
        for (int j = 0; j < degree; ++j) {
            poly[static_cast<size_t>(j)] = gf_mul(poly[static_cast<size_t>(j)], root);
            if (j + 1 < degree) {
                poly[static_cast<size_t>(j)] ^= poly[static_cast<size_t>(j + 1)];
            }
        }
        root = gf_mul(root, 0x02);
    }
    return poly;
}

std::vector<uint8_t> rs_remainder(const std::vector<uint8_t>& data, int ec_len) {
    auto gen = rs_generator(ec_len);
    std::vector<uint8_t> rem(static_cast<size_t>(ec_len), 0);
    for (uint8_t b : data) {
        uint8_t factor = b ^ rem[0];
        std::rotate(rem.begin(), rem.begin() + 1, rem.end());
        rem.back() = 0;
        for (int i = 0; i < ec_len; ++i) {
            rem[static_cast<size_t>(i)] ^= gf_mul(gen[static_cast<size_t>(i)], factor);
        }
    }
    return rem;
}

void append_bits(std::vector<uint8_t>& bits, uint32_t val, int count) {
    for (int i = count - 1; i >= 0; --i) {
        bits.push_back(static_cast<uint8_t>((val >> i) & 1u));
    }
}

uint32_t format_bits_ecc_l(int mask) {
    // ECC Level L = 01 (2 bits), mask = 3 bits
    uint32_t data = (0x01u << 3) | static_cast<uint32_t>(mask & 7);
    uint32_t rem = data;
    for (int i = 0; i < 10; ++i) {
        rem = (rem << 1) ^ ((rem >> 9) * 0x537u);
    }
    return ((data << 10) | rem) ^ 0x5412u;
}

} // namespace

bool encode_qr_code(const std::string& text, QrCode& out) {
    // Byte mode overhead: 4 mode bits + 8 length bits + 4 terminator bits = 2 bytes.
    const VersionSpec* spec = nullptr;
    for (const auto& s : kSpecs) {
        if (static_cast<int>(text.size()) + 2 <= s.data_codewords) {
            spec = &s;
            break;
        }
    }
    if (!spec) return false;

    // 1. Build data bit stream.
    std::vector<uint8_t> bits;
    bits.reserve(static_cast<size_t>(spec->data_codewords) * 8);
    append_bits(bits, 0x4u, 4); // Byte mode
    append_bits(bits, static_cast<uint32_t>(text.size()), 8);
    for (unsigned char c : text) append_bits(bits, c, 8);

    const size_t cap_bits = static_cast<size_t>(spec->data_codewords) * 8;
    int term = static_cast<int>(std::min<size_t>(4, cap_bits - bits.size()));
    append_bits(bits, 0, term);
    while (bits.size() % 8 != 0) bits.push_back(0);

    std::vector<uint8_t> data_cw;
    data_cw.reserve(static_cast<size_t>(spec->data_codewords));
    for (size_t i = 0; i < bits.size(); i += 8) {
        uint8_t b = 0;
        for (int k = 0; k < 8; ++k) b = static_cast<uint8_t>((b << 1) | bits[i + k]);
        data_cw.push_back(b);
    }
    static constexpr uint8_t kPad[2] = {0xEC, 0x11};
    int pad_i = 0;
    while (static_cast<int>(data_cw.size()) < spec->data_codewords) {
        data_cw.push_back(kPad[pad_i++ & 1]);
    }

    // 2. Append Reed-Solomon EC codewords.
    auto ec_cw = rs_remainder(data_cw, spec->ec_codewords);
    std::vector<uint8_t> all_cw = data_cw;
    all_cw.insert(all_cw.end(), ec_cw.begin(), ec_cw.end());

    // 3. Place function patterns.
    const int n = spec->size;
    std::vector<uint8_t> mod(static_cast<size_t>(n * n), 0);
    std::vector<uint8_t> is_fn(static_cast<size_t>(n * n), 0);

    auto set_fn = [&](int x, int y, bool dark) {
        if (x < 0 || y < 0 || x >= n || y >= n) return;
        size_t idx = static_cast<size_t>(y) * static_cast<size_t>(n) + static_cast<size_t>(x);
        if (idx >= mod.size()) return;
        mod[idx] = dark ? 1 : 0;
        is_fn[idx] = 1;
    };

    auto draw_finder = [&](int cx, int cy) {
        for (int dy = -4; dy <= 4; ++dy) {
            for (int dx = -4; dx <= 4; ++dx) {
                int x = cx + dx, y = cy + dy;
                if (x < 0 || y < 0 || x >= n || y >= n) continue;
                int d = std::max(std::abs(dx), std::abs(dy));
                bool dark = (d != 2 && d != 4);
                set_fn(x, y, dark);
            }
        }
    };
    draw_finder(3, 3);
    draw_finder(n - 4, 3);
    draw_finder(3, n - 4);

    // Timing patterns
    for (int i = 0; i < n; ++i) {
        if (!is_fn[static_cast<size_t>(6 * n + i)]) set_fn(i, 6, (i % 2) == 0);
        if (!is_fn[static_cast<size_t>(i * n + 6)]) set_fn(6, i, (i % 2) == 0);
    }

    // Alignment pattern (Versions 2..4)
    if (spec->align_pos > 0) {
        int a = spec->align_pos;
        for (int dy = -2; dy <= 2; ++dy) {
            for (int dx = -2; dx <= 2; ++dx) {
                int d = std::max(std::abs(dx), std::abs(dy));
                set_fn(a + dx, a + dy, d != 1);
            }
        }
    }

    // Reserve format info cells + dark module
    for (int i = 0; i <= 8; ++i) {
        if (i != 6) {
            set_fn(8, i, false);
            set_fn(i, 8, false);
        }
    }
    for (int i = 0; i < 8; ++i) set_fn(n - 1 - i, 8, false);
    for (int i = 0; i < 7; ++i) set_fn(8, n - 1 - i, false);
    set_fn(8, n - 8, true); // dark module

    // 4. Zigzag data placement.
    size_t bit_idx = 0;
    size_t total_bits = all_cw.size() * 8;
    for (int right = n - 1; right >= 1; right -= 2) {
        if (right == 6) right = 5;
        bool upward = (((right + 1) & 2) == 0);
        for (int vert = 0; vert < n; ++vert) {
            int y = upward ? (n - 1 - vert) : vert;
            for (int j = 0; j < 2; ++j) {
                int x = right - j;
                if (is_fn[static_cast<size_t>(y * n + x)]) continue;
                bool dark = false;
                if (bit_idx < total_bits) {
                    dark = ((all_cw[bit_idx >> 3] >> (7 - (bit_idx & 7))) & 1u) != 0;
                }
                mod[static_cast<size_t>(y * n + x)] = dark ? 1 : 0;
                ++bit_idx;
            }
        }
    }

    // 5. Apply mask 0 ((x + y) % 2 == 0) and write format info.
    constexpr int kMask = 0;
    for (int y = 0; y < n; ++y) {
        for (int x = 0; x < n; ++x) {
            if (!is_fn[static_cast<size_t>(y * n + x)] && ((x + y) % 2 == 0)) {
                mod[static_cast<size_t>(y * n + x)] ^= 1;
            }
        }
    }

    uint32_t fmt = format_bits_ecc_l(kMask);
    auto fb = [&](int i) -> bool { return ((fmt >> i) & 1u) != 0; };
    for (int i = 0; i <= 5; ++i) set_fn(8, i, fb(i));
    set_fn(8, 7, fb(6));
    set_fn(8, 8, fb(7));
    set_fn(7, 8, fb(8));
    for (int i = 9; i < 15; ++i) set_fn(14 - i, 8, fb(i));

    for (int i = 0; i < 8; ++i) set_fn(n - 1 - i, 8, fb(i));
    for (int i = 8; i < 15; ++i) set_fn(8, n - 15 + i, fb(i));
    set_fn(8, n - 8, true);

    out.size = n;
    out.modules = std::move(mod);
    return true;
}

} // namespace rk
