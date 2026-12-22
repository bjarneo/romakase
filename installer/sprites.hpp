// The sushi on the conveyor belt. Each character is one cell, '.' is empty.
#pragma once

#include <cstdint>

namespace rk {

struct Sprite {
    const char* const* rows;
    int width, height;
};

inline constexpr const char* kSalmon[] = {
    "....oooooooooooooo....",
    "..ooOooooOooooOooooo..",
    ".ooOooooOooooOooooOoo.",
    ".oOooooOooooOooooOood.",
    "ooooooOooooOooooOooodd",
    "dddwwwwwwwwwwwwwwwwddd",
    ".wwwwwWwwwwWwwwwWwwww.",
    ".wwWwwwwwWwwwwWwwwwWw.",
    ".WwwwwwWwwwwwwwwWwwWW.",
    "..WWWWWWWWWWWWWWWWWW..",
};
inline constexpr const char* kTuna[] = {
    "....rrrrrrrrrrrrrr....",
    "..rrRrrrrrRrrrrrrrrr..",
    ".rrrrrrRrrrrrrRrrrrrr.",
    ".rrRrrrrrrRrrrrrrRrrD.",
    "rrrrrrRrrrrrrRrrrrrrDD",
    "DDDwwwwwwwwwwwwwwwwDDD",
    ".wwwwwWwwwwWwwwwWwwww.",
    ".wwWwwwwwWwwwwWwwwwWw.",
    ".WwwwwwWwwwwwwwwWwwWW.",
    "..WWWWWWWWWWWWWWWWWW..",
};
inline constexpr const char* kTamago[] = {
    "..yyyyyyynnnnyyyyyyy..",
    ".yyyyyyyynnnnyyyyyyyy.",
    ".yyyyyyyynnnnyyyyyyyy.",
    ".YYYYYYYYnnnnYYYYYYYY.",
    ".yyyyyyyynnnnyyyyyyyy.",
    ".YYYYYYYYnnnnYYYYYYYY.",
    ".wwwwwWwwnnnnwwwWwwww.",
    ".wwWwwwwwnnnnwWwwwwWw.",
    ".WwwwwwWwnnnnwwwWwwWW.",
    "..WWWWWWWnnnnWWWWWWW..",
};
inline constexpr const char* kMaki[] = {
    "...nnnnn......nnnnn...",
    "..nwwwwwn....nwwwwwn..",
    ".nwwwwwwwn..nwwwwwwwn.",
    ".nwwoogwwn..nwwoogwwn.",
    ".nwwooggwn..nwwooggwn.",
    ".nwwryygwn..nwwryygwn.",
    ".nwwrryywn..nwwrryywn.",
    ".nWwwwwwWn..nWwwwwwWn.",
    "..nWWWWWn....nWWWWWn..",
    "...nnnnn......nnnnn...",
};
// Ink p and q take the colour of the plate.
inline constexpr const char* kPlate[] = {
    "pppppppppppppppppppppppppppppp",
    ".qqqqqqqqqqqqqqqqqqqqqqqqqqqq.",
    "...qqqqqqqqqqqqqqqqqqqqqqqq...",
    "........qqqqqqqqqqqqqq........",
};

inline constexpr Sprite kSushi[] = {
    {kSalmon, 22, 10}, {kMaki, 22, 10}, {kTuna, 22, 10}, {kTamago, 22, 10}};
inline constexpr Sprite kPlateSprite = {kPlate, 30, 4};

struct PlateInk {
    std::uint32_t rim, body;
};
inline constexpr PlateInk kPlates[] = {
    {0xfaa968, 0xc9702b}, {0x3f8f8a, 0x2a6b78}, {0xf6dcac, 0xd9b97f}, {0xe2574c, 0x9f3235}, {0x3f8f8a, 0x2a6b78}};

inline constexpr std::uint32_t sushi_ink(char c) {
    switch (c) {
        case 'o': return 0xf58a5b;
        case 'O': return 0xffc9a0;
        case 'd': return 0xc9603a;
        case 'r': return 0xd8433f;
        case 'R': return 0xf07a68;
        case 'D': return 0x9c2a30;
        case 'y': return 0xf9c74f;
        case 'Y': return 0xdb9c2f;
        case 'g': return 0x6fae5a;
        case 'n': return 0x16352f;
        case 'w': return 0xfdf3dc;
        default: return 0xdcc9a3; // W, the shade of the rice
    }
}

} // namespace rk
