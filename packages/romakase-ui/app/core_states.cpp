#include "core_states.hpp"

#include <algorithm>
#include <chrono>
#include <cstdio>
#include <cstring>
#include <filesystem>
#include <fstream>
#include <sys/stat.h>
#include <zlib.h>

namespace fs = std::filesystem;

namespace rk {

namespace {
constexpr size_t kMaxRewindStateBytes = 8 * 1024 * 1024;
constexpr size_t kMaxRunaheadStateBytes = 4 * 1024 * 1024;
constexpr size_t kMaxStateFileBytes = 64 * 1024 * 1024;

uint32_t read_le32(const uint8_t* p) {
    return static_cast<uint32_t>(p[0]) |
           (static_cast<uint32_t>(p[1]) << 8) |
           (static_cast<uint32_t>(p[2]) << 16) |
           (static_cast<uint32_t>(p[3]) << 24);
}

uint64_t read_le64(const uint8_t* p) {
    return static_cast<uint64_t>(read_le32(p)) |
           (static_cast<uint64_t>(read_le32(p + 4)) << 32);
}

// Transparently decompress RetroArch #RZIPv1# chunked zlib savestates so users
// migrating an existing /userdata/states directory keep their save states.
bool try_decompress_rzip(std::vector<uint8_t>& bytes, std::string& reason) {
    if (bytes.size() < 20 || std::memcmp(bytes.data(), "#RZIPv\x01#", 8) != 0) {
        return true; // Not an RZIP file.
    }
    const uint32_t chunk_sz = read_le32(bytes.data() + 8);
    const uint64_t total_sz = read_le64(bytes.data() + 12);
    if (chunk_sz == 0 || chunk_sz > 4u * 1024u * 1024u ||
        total_sz == 0 || total_sz > kMaxStateFileBytes) {
        reason = "invalid RZIP savestate header";
        return false;
    }

    std::vector<uint8_t> out;
    out.resize(static_cast<size_t>(total_sz));
    size_t in_pos = 20;
    size_t out_pos = 0;

    while (out_pos < out.size()) {
        if (in_pos + 4 > bytes.size()) {
            reason = "truncated RZIP savestate";
            return false;
        }
        const uint32_t comp_len = read_le32(bytes.data() + in_pos);
        in_pos += 4;
        if (comp_len == 0 || in_pos + comp_len > bytes.size()) {
            reason = "corrupt RZIP savestate chunk";
            return false;
        }
        uLongf dst_len = static_cast<uLongf>(std::min<size_t>(chunk_sz, out.size() - out_pos));
        if (uncompress(out.data() + out_pos, &dst_len, bytes.data() + in_pos, comp_len) != Z_OK || dst_len == 0) {
            reason = "failed decompressing RZIP savestate";
            return false;
        }
        in_pos += comp_len;
        out_pos += static_cast<size_t>(dst_len);
    }

    bytes = std::move(out);
    return true;
}

bool prepare_state_bytes(const PlayerConfig& cfg, std::vector<uint8_t>& bytes, std::string& reason) {
    if (bytes.empty()) {
        reason = "state file is empty";
        return false;
    }
    if (!try_decompress_rzip(bytes, reason)) {
        return false;
    }
    // Reject unknown compressed formats (e.g. gzip, zstd, newer RZIP versions) so
    // cores expecting raw retro_unserialize buffers never hang or corrupt memory.
    if (bytes.size() >= 6 && std::memcmp(bytes.data(), "#RZIPv", 6) == 0) {
        reason = "unsupported RZIP savestate version";
        return false;
    }
    if (bytes.size() >= 2 && bytes[0] == 0x1fu && bytes[1] == 0x8bu) {
        reason = "gzip-compressed savestate is incompatible";
        return false;
    }
    if (bytes.size() >= 4 &&
        bytes[0] == 0x28u && bytes[1] == 0xb5u && bytes[2] == 0x2fu && bytes[3] == 0xfdu) {
        reason = "zstd-compressed savestate is incompatible";
        return false;
    }
    // mupen64plus_next blocks indefinitely inside retro_unserialize() if passed data
    // without a valid raw "M64+SAVE" header.
    if (cfg.core_name == "mupen64plus_next") {
        if (bytes.size() < 44 || std::memcmp(bytes.data(), "M64+SAVE", 8) != 0) {
            reason = "invalid or incompatible Mupen64Plus savestate";
            return false;
        }
    }
    return true;
}
} // namespace

uint64_t CoreStates::fnv1a_64(const void* data, size_t size) {
    const auto* p = static_cast<const uint8_t*>(data);
    uint64_t h = 14695981039346656037ULL;
    size_t i = 0;
    for (; i + 8 <= size; i += 8) {
        uint64_t w = 0;
        std::memcpy(&w, p + i, 8);
        h ^= w;
        h *= 1099511628211ULL;
    }
    for (; i < size; ++i) {
        h ^= static_cast<uint64_t>(p[i]);
        h *= 1099511628211ULL;
    }
    return h;
}

bool CoreStates::read_file(const std::string& path, std::vector<uint8_t>& out) {
    std::ifstream in(path, std::ios::binary | std::ios::ate);
    if (!in) return false;
    auto sz = in.tellg();
    if (sz <= 0 || sz > 64LL * 1024 * 1024) return false;
    out.resize(static_cast<size_t>(sz));
    in.seekg(0, std::ios::beg);
    return static_cast<bool>(in.read(reinterpret_cast<char*>(out.data()), sz));
}

bool CoreStates::write_file_atomic(const std::string& path, const void* data, size_t size) {
    std::error_code ec;
    fs::path p(path);
    if (p.has_parent_path()) fs::create_directories(p.parent_path(), ec);
    std::string tmp = path + ".tmp";
    {
        std::ofstream out(tmp, std::ios::binary | std::ios::trunc);
        if (!out) return false;
        if (size > 0) out.write(static_cast<const char*>(data), static_cast<std::streamsize>(size));
        if (!out.good()) return false;
    }
    fs::rename(tmp, path, ec);
    return !ec;
}

void CoreStates::init(const PlayerConfig& cfg, LibretroCore& core) {
    cfg_ = cfg;
    core_ = &core;
    last_sram_hash_ = 0;
    last_rtc_hash_ = 0;
    last_flush_check_ = 0.0;
    rewind_clear();

    if (cfg_.rewind) {
        rewind_init(static_cast<size_t>(cfg_.rewind_buffer_mb));
    }
}

void CoreStates::load_battery_saves() {
    if (!core_) return;
    std::string srm_path = (fs::path(cfg_.saves_dir) / (cfg_.rom_stem + ".srm")).string();
    void* sram = core_->memory_data(RETRO_MEMORY_SAVE_RAM);
    size_t sram_sz = core_->memory_size(RETRO_MEMORY_SAVE_RAM);
    if (sram && sram_sz > 0) {
        std::vector<uint8_t> bytes;
        if (read_file(srm_path, bytes)) {
            size_t copy_n = std::min(sram_sz, bytes.size());
            std::memcpy(sram, bytes.data(), copy_n);
        }
        last_sram_hash_ = fnv1a_64(sram, sram_sz);
    }

    std::string rtc_path = (fs::path(cfg_.saves_dir) / (cfg_.rom_stem + ".rtc")).string();
    void* rtc = core_->memory_data(RETRO_MEMORY_RTC);
    size_t rtc_sz = core_->memory_size(RETRO_MEMORY_RTC);
    if (rtc && rtc_sz > 0) {
        std::vector<uint8_t> bytes;
        if (read_file(rtc_path, bytes)) {
            size_t copy_n = std::min(rtc_sz, bytes.size());
            std::memcpy(rtc, bytes.data(), copy_n);
        }
        last_rtc_hash_ = fnv1a_64(rtc, rtc_sz);
    }
}

void CoreStates::save_battery_saves(bool force) {
    if (!core_) return;
    void* sram = core_->memory_data(RETRO_MEMORY_SAVE_RAM);
    size_t sram_sz = core_->memory_size(RETRO_MEMORY_SAVE_RAM);
    if (sram && sram_sz > 0) {
        uint64_t h = fnv1a_64(sram, sram_sz);
        if (force || h != last_sram_hash_) {
            std::string srm_path = (fs::path(cfg_.saves_dir) / (cfg_.rom_stem + ".srm")).string();
            if (write_file_atomic(srm_path, sram, sram_sz)) {
                last_sram_hash_ = h;
            }
        }
    }

    void* rtc = core_->memory_data(RETRO_MEMORY_RTC);
    size_t rtc_sz = core_->memory_size(RETRO_MEMORY_RTC);
    if (rtc && rtc_sz > 0) {
        uint64_t h = fnv1a_64(rtc, rtc_sz);
        if (force || h != last_rtc_hash_) {
            std::string rtc_path = (fs::path(cfg_.saves_dir) / (cfg_.rom_stem + ".rtc")).string();
            if (write_file_atomic(rtc_path, rtc, rtc_sz)) {
                last_rtc_hash_ = h;
            }
        }
    }
}

void CoreStates::tick_periodic_save(double now_sec) {
    if (now_sec - last_flush_check_ < 10.0) return;
    last_flush_check_ = now_sec;
    save_battery_saves(false);
}

std::string CoreStates::slot_state_path(int slot) const {
    if (slot <= 0) {
        return (fs::path(cfg_.states_dir) / (cfg_.rom_stem + ".state")).string();
    }
    return (fs::path(cfg_.states_dir) / (cfg_.rom_stem + ".state" + std::to_string(slot))).string();
}

std::string CoreStates::slot_thumb_path(int slot) const {
    return slot_state_path(slot) + ".png";
}

std::string CoreStates::auto_state_path() const {
    return (fs::path(cfg_.states_dir) / (cfg_.rom_stem + ".state.auto")).string();
}

SlotInfo CoreStates::inspect_slot(int slot) const {
    SlotInfo info;
    info.state_path = slot_state_path(slot);
    info.thumb_path = slot_thumb_path(slot);
    struct stat st{};
    if (stat(info.state_path.c_str(), &st) == 0 && S_ISREG(st.st_mode)) {
        info.exists = true;
        info.mtime = static_cast<std::int64_t>(st.st_mtime);
    }
    return info;
}

bool CoreStates::save_slot(int slot, std::string& err) {
    if (!core_) { err = "no active core"; return false; }
    size_t sz = core_->serialize_size();
    if (sz == 0) { err = "save states not supported by this core"; return false; }
    state_buf_.resize(sz);
    if (!core_->serialize(state_buf_.data(), sz)) {
        err = "core failed to serialize state";
        return false;
    }
    if (!write_file_atomic(slot_state_path(slot), state_buf_.data(), sz)) {
        err = "failed writing state file";
        return false;
    }
    return true;
}

bool CoreStates::load_slot(int slot, std::string& err) {
    if (!core_) { err = "no active core"; return false; }
    std::string path = slot_state_path(slot);
    std::vector<uint8_t> bytes;
    if (!read_file(path, bytes)) {
        err = "slot " + std::to_string(slot) + " is empty";
        return false;
    }
    if (!prepare_state_bytes(cfg_, bytes, err)) {
        std::fprintf(stderr, "romakase-play: skipping %s: %s\n", path.c_str(), err.c_str());
        return false;
    }
    if (!core_->unserialize(bytes.data(), bytes.size())) {
        err = "state incompatible with core";
        return false;
    }
    // Reset rewind baseline after jumping to a loaded state.
    if (rewind_enabled_) {
        rewind_deltas_.clear();
        rewind_used_bytes_ = 0;
        rewind_head_.clear();
    }
    return true;
}

bool CoreStates::save_auto() {
    if (!core_ || !cfg_.autosave) return false;
    size_t sz = core_->serialize_size();
    if (sz == 0) return false;
    state_buf_.resize(sz);
    if (!core_->serialize(state_buf_.data(), sz)) return false;
    return write_file_atomic(auto_state_path(), state_buf_.data(), sz);
}

bool CoreStates::has_auto() const {
    std::error_code ec;
    return cfg_.autosave && fs::exists(auto_state_path(), ec);
}

void CoreStates::remove_auto() const {
    std::error_code ec;
    fs::remove(auto_state_path(), ec);
}

bool CoreStates::load_auto() {
    if (!core_ || !cfg_.autosave) return false;
    std::string path = auto_state_path();
    std::vector<uint8_t> bytes;
    if (!read_file(path, bytes)) return false;
    std::string reason;
    if (!prepare_state_bytes(cfg_, bytes, reason)) {
        std::fprintf(stderr, "romakase-play: skipping auto-state %s: %s\n", path.c_str(), reason.c_str());
        return false;
    }
    return core_->unserialize(bytes.data(), bytes.size());
}

// --- Ultra-fast 32-bit word XOR-delta + zero-run RLE rewind ---
// Format of encoded delta stream (uint32_t words):
//   [0] = prev_size_bytes
//   Followed by runs:
//     if word == 0: next word is count of unchanged uint32_t words
//     else:         top bit 0 -> count of non-zero XOR words, followed by those XOR words.
//                   Actually simpler & branch-free:
//                   Header: [prev_size_bytes].
//                   Packet: [skip_zero_words, changed_words, xor_word_0, ..., xor_word_{k-1}]
//   Plus any trailing bytes (if prev_size != cur_size, stored raw).

void CoreStates::encode_xor_rle(const std::vector<uint8_t>& prev,
                                const std::vector<uint8_t>& cur,
                                std::vector<uint32_t>& out) {
    out.clear();
    const size_t min_bytes = std::min(prev.size(), cur.size());
    const size_t words = min_bytes / 4;
    const auto* a = reinterpret_cast<const uint32_t*>(prev.data());
    const auto* b = reinterpret_cast<const uint32_t*>(cur.data());

    out.push_back(static_cast<uint32_t>(prev.size()));
    size_t i = 0;
    while (i < words) {
        size_t skip = 0;
        // Fast-skip unchanged 64-bit word pairs (8 bytes per iteration).
        while (i + 1 < words) {
            uint64_t wa = 0, wb = 0;
            std::memcpy(&wa, a + i, 8);
            std::memcpy(&wb, b + i, 8);
            if (wa != wb) break;
            skip += 2;
            i += 2;
        }
        while (i < words && (a[i] ^ b[i]) == 0) {
            ++skip;
            ++i;
        }
        if (i >= words) break;
        size_t start = i;
        while (i < words && (a[i] ^ b[i]) != 0) {
            ++i;
        }
        size_t changed = i - start;
        out.push_back(static_cast<uint32_t>(skip));
        out.push_back(static_cast<uint32_t>(changed));
        for (size_t k = start; k < i; ++k) {
            out.push_back(a[k] ^ b[k]);
        }
    }
    // Tail bytes (0..3 bytes if state size isn't a multiple of 4)
    uint32_t tail_xor = 0;
    for (size_t t = words * 4; t < min_bytes; ++t) {
        tail_xor |= static_cast<uint32_t>(prev[t] ^ cur[t]) << ((t - words * 4) * 8);
    }
    out.push_back(0xFFFFFFFFu); // sentinel for tail
    out.push_back(tail_xor);
}

bool CoreStates::decode_xor_rle(std::vector<uint8_t>& state, const std::vector<uint32_t>& delta) {
    if (delta.size() < 3) return false;
    const uint32_t prev_size = delta[0];
    if (state.size() != prev_size) {
        state.resize(prev_size, 0);
    }
    auto* dst = reinterpret_cast<uint32_t*>(state.data());
    const size_t words = prev_size / 4;

    size_t pos = 1;
    size_t w_idx = 0;
    while (pos < delta.size()) {
        uint32_t tag = delta[pos++];
        if (tag == 0xFFFFFFFFu) {
            if (pos >= delta.size()) return false;
            uint32_t tail_xor = delta[pos++];
            for (size_t t = words * 4; t < prev_size; ++t) {
                state[t] ^= static_cast<uint8_t>((tail_xor >> ((t - words * 4) * 8)) & 0xFFu);
            }
            return true;
        }
        if (pos >= delta.size()) return false;
        uint32_t changed = delta[pos++];
        w_idx += tag;
        if (w_idx + changed > words || pos + changed > delta.size()) return false;
        for (uint32_t k = 0; k < changed; ++k) {
            dst[w_idx + k] ^= delta[pos + k];
        }
        w_idx += changed;
        pos += changed;
    }
    return true;
}

bool CoreStates::can_rewind() const {
    const size_t sz = core_ ? core_->serialize_size() : 0;
    return sz > 0 && sz <= kMaxRewindStateBytes;
}

bool CoreStates::can_runahead() const {
    const size_t sz = core_ && !core_->hw_render_enabled() ? core_->serialize_size() : 0;
    return sz > 0 && sz <= kMaxRunaheadStateBytes;
}

void CoreStates::rewind_init(size_t budget_mb) {
    rewind_clear();
    if (!can_rewind()) return;
    rewind_budget_bytes_ = std::max<size_t>(8, budget_mb) * 1024 * 1024;
    rewind_enabled_ = true;
}

void CoreStates::rewind_clear() {
    rewind_deltas_.clear();
    rewind_head_.clear();
    rewind_tmp_.clear();
    rewind_scratch_.clear();
    rewind_used_bytes_ = 0;
    rewind_frame_counter_ = 0;
    rewind_enabled_ = false;
}

void CoreStates::rewind_capture() {
    if (!rewind_enabled_ || !core_) return;
    // Capture every 2nd frame (~30 snapshots/sec) to double rewind horizon while staying smooth.
    if ((rewind_frame_counter_++ & 1u) != 0) return;

    size_t sz = core_->serialize_size();
    if (sz == 0 || sz > kMaxRewindStateBytes) return;

    rewind_tmp_.resize(sz);
    if (!core_->serialize(rewind_tmp_.data(), sz)) return;

    if (rewind_head_.empty() || rewind_head_.size() != sz) {
        rewind_deltas_.clear();
        rewind_used_bytes_ = 0;
        rewind_head_ = rewind_tmp_;
        return;
    }

    // Encode into reusable scratch buffer, then copy once with exact capacity (no shrink_to_fit copy).
    encode_xor_rle(rewind_head_, rewind_tmp_, rewind_scratch_);
    std::vector<uint32_t> delta(rewind_scratch_.begin(), rewind_scratch_.end());

    size_t delta_bytes = delta.size() * sizeof(uint32_t) + sizeof(std::vector<uint32_t>);
    rewind_deltas_.push_back(std::move(delta));
    rewind_used_bytes_ += delta_bytes;
    rewind_head_.swap(rewind_tmp_);

    while (rewind_used_bytes_ > rewind_budget_bytes_ && !rewind_deltas_.empty()) {
        rewind_used_bytes_ -= rewind_deltas_.front().size() * sizeof(uint32_t) + sizeof(std::vector<uint32_t>);
        rewind_deltas_.pop_front();
    }
}

bool CoreStates::rewind_pop() {
    if (!rewind_enabled_ || !core_ || rewind_deltas_.empty() || rewind_head_.empty()) return false;

    auto delta = std::move(rewind_deltas_.back());
    rewind_deltas_.pop_back();
    rewind_used_bytes_ -= delta.size() * sizeof(uint32_t) + sizeof(std::vector<uint32_t>);

    if (!decode_xor_rle(rewind_head_, delta)) {
        rewind_deltas_.clear();
        rewind_used_bytes_ = 0;
        return false;
    }
    return core_->unserialize(rewind_head_.data(), rewind_head_.size());
}

bool CoreStates::runahead_begin_frame(int frames) {
    runahead_saved_size_ = 0;
    if (!core_ || frames <= 0 || core_->hw_render_enabled()) return false;

    size_t sz = core_->serialize_size();
    if (sz == 0 || sz > kMaxRunaheadStateBytes) return false;

    if (runahead_buf_.size() < sz) runahead_buf_.resize(sz);

    // Step 1: Advance real frame with audio ON, video OFF, fast-savestate hint ON.
    core_->set_av_enable_mask(2 | 4);
    core_->run_frame();

    // Step 2: Snapshot authoritative state.
    if (!core_->serialize(runahead_buf_.data(), sz)) {
        core_->set_av_enable_mask(1 | 2);
        return false;
    }
    runahead_saved_size_ = sz;

    // Step 3: Speculatively advance N-1 frames with audio OFF, video OFF.
    core_->set_av_enable_mask(4);
    for (int i = 0; i < frames - 1; ++i) {
        core_->run_frame();
    }

    // Step 4: Final speculative displayed frame with video ON, audio OFF.
    core_->set_av_enable_mask(1 | 4);
    core_->run_frame();

    core_->set_av_enable_mask(1 | 2);
    return true;
}

void CoreStates::runahead_end_frame() {
    if (core_ && runahead_saved_size_ > 0) {
        core_->unserialize(runahead_buf_.data(), runahead_saved_size_);
        runahead_saved_size_ = 0;
    }
}

} // namespace rk
