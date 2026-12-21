#pragma once

#include <cstdint>
#include <string>
#include <vector>

namespace rk {

struct LoadedRom {
    // Path passed to retro_load_game (either original ROM, extracted temp file, or virtual path).
    std::string load_path;
    // Populated when the ROM was loaded into memory (need_fullpath == false).
    std::vector<uint8_t> data;
    // Temp directory created for need_fullpath archive extraction (cleaned up by destructor).
    std::string temp_dir;

    ~LoadedRom();
    LoadedRom() = default;
    LoadedRom(LoadedRom&& other) noexcept;
    LoadedRom& operator=(LoadedRom&& other) noexcept;
    LoadedRom(const LoadedRom&) = delete;
    LoadedRom& operator=(const LoadedRom&) = delete;

    void cleanup();
};

// Returns true if path has a supported archive extension (.zip, .7z).
bool is_archive_path(const std::string& path);

// Loads a ROM file (or extracts the first matching entry from a .zip/.7z archive).
// - valid_extensions_pipe: core's pipe-separated valid extensions (e.g. "sfc|smc|fig"), may be empty.
// - need_fullpath: if true, extracts archives to a temp file and skips reading uncompressed files into RAM.
// - block_extract: if true, never extracts archives (passes archive file as-is).
bool load_rom_file(const std::string& rom_path,
                   const std::string& valid_extensions_pipe,
                   bool need_fullpath,
                   bool block_extract,
                   LoadedRom& out,
                   std::string& err);

} // namespace rk
