#pragma once

#include "configgen.hpp"
#include "libretro_core.hpp"

#include <cstddef>
#include <cstdint>
#include <deque>
#include <string>
#include <vector>

namespace rk {

struct SlotInfo {
    bool exists = false;
    std::string state_path;
    std::string thumb_path;
    std::int64_t mtime = 0;
};

class CoreStates {
public:
    CoreStates() = default;

    void init(const PlayerConfig& cfg, LibretroCore& core);

    // Battery saves (SRAM + RTC)
    void load_battery_saves();
    void save_battery_saves(bool force);
    void tick_periodic_save(double now_sec);

    // Save states (slot 0..9 or auto)
    SlotInfo inspect_slot(int slot) const;
    std::string slot_state_path(int slot) const;
    std::string slot_thumb_path(int slot) const;
    std::string auto_state_path() const;

    bool save_slot(int slot, std::string& err);
    bool load_slot(int slot, std::string& err);
    bool save_auto();
    bool load_auto();
    bool has_auto() const;
    void remove_auto() const;

    // Fast 64-bit XOR-delta + zero-run RLE rewind ring buffer
    void rewind_init(size_t budget_mb);
    void rewind_clear();
    void rewind_capture();
    bool rewind_pop();
    bool rewind_enabled() const { return rewind_enabled_; }
    bool can_rewind() const;   // The state of the core is small enough for the buffer.
    bool can_runahead() const; // The same for run-ahead, which needs a software core.
    size_t rewind_depth() const { return rewind_deltas_.size(); }

    // Single-instance run-ahead (zero per-frame heap allocation)
    bool runahead_begin_frame(int frames);
    void runahead_end_frame();

private:
    static uint64_t fnv1a_64(const void* data, size_t size);
    static bool read_file(const std::string& path, std::vector<uint8_t>& out);
    static bool write_file_atomic(const std::string& path, const void* data, size_t size);
    static void encode_xor_rle(const std::vector<uint8_t>& prev,
                               const std::vector<uint8_t>& cur,
                               std::vector<uint32_t>& out);
    static bool decode_xor_rle(std::vector<uint8_t>& state, const std::vector<uint32_t>& delta);

    PlayerConfig cfg_;
    LibretroCore* core_ = nullptr;

    // Periodic SRAM dirty tracking
    uint64_t last_sram_hash_ = 0;
    uint64_t last_rtc_hash_ = 0;
    double last_flush_check_ = 0.0;

    // Reusable serialization buffers
    std::vector<uint8_t> state_buf_;
    std::vector<uint8_t> runahead_buf_;
    size_t runahead_saved_size_ = 0;

    // Rewind ring buffer (bounded by budget_bytes_)
    bool rewind_enabled_ = false;
    size_t rewind_budget_bytes_ = 64 * 1024 * 1024;
    size_t rewind_used_bytes_ = 0;
    uint32_t rewind_frame_counter_ = 0;
    std::vector<uint8_t> rewind_head_;  // latest full uncompressed state
    std::vector<uint8_t> rewind_tmp_;   // pre-allocated capture scratch
    std::vector<uint32_t> rewind_scratch_; // reusable RLE encoding scratch
    std::deque<std::vector<uint32_t>> rewind_deltas_;
};

} // namespace rk
