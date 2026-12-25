#pragma once

// The pictures of the profiles. scripts/make-avatars.py draws the sheet in the same order.
#include <cstddef>
#include <string_view>

namespace rk {

inline constexpr int kAvatarColumns = 10;
inline constexpr int kAvatarPixels = 32;
inline constexpr std::string_view kAvatars[] = {
    // for adults, then for children
    "chef", "samurai", "ninja", "maiko", "oni", "kitsune", "daruma", "sumo", "astronaut", "pirate",
    "viking", "wizard", "knight", "detective", "punk", "skull", "wolf", "lion", "owl", "raven",
    "racer", "curly", "hijab", "beard", "granny", "cat", "dog", "panda", "fox", "frog",
    "bunny", "bear", "penguin", "koala", "tiger", "monkey", "chick", "octopus", "unicorn", "dragon",
    "dino", "robot", "ghost", "alien", "onigiri", "maki", "nigiri", "hero", "mermaid", "snowman",
};
inline constexpr int kAvatarCount = static_cast<int>(std::size(kAvatars));
static_assert(kAvatarCount % kAvatarColumns == 0);

} // namespace rk
