#pragma once

#include "gl_api.hpp"

#include <atomic>
#include <condition_variable>
#include <cstddef>
#include <cstdint>
#include <deque>
#include <mutex>
#include <string>
#include <thread>
#include <unordered_map>
#include <unordered_set>
#include <vector>

namespace rk {

struct DecodedImage {
    int width = 0;
    int height = 0;
    std::vector<uint8_t> rgba;
};

struct Texture {
    GLuint id = 0;
    int width = 0;
    int height = 0;
};

bool decode_image_file(const std::string& path, DecodedImage& out, int max_dim = 0);
bool write_png_rgba(const std::string& path, int width, int height, const uint8_t* rgba, bool flip_y);

class TextureCache {
public:
    explicit TextureCache(size_t max_bytes = 96 * 1024 * 1024);
    ~TextureCache();

    TextureCache(const TextureCache&) = delete;
    TextureCache& operator=(const TextureCache&) = delete;

    // Returns ready texture or {0,0,0} while queuing async decode.
    // When priority is true, queues at the front so the focused item decodes first.
    Texture get_async(const std::string& path, bool nearest, bool pin = false, bool priority = false);

    // Synchronous load for critical startup assets or screenshots.
    Texture get_sync(const std::string& path, bool nearest, bool pin = false);

    // Viewport tracking: call begin_frame() before render and end_frame() after render
    // to cancel off-screen decode requests and discard off-viewport unpinned textures.
    void begin_frame();
    void end_frame(size_t max_unpinned = 12);

    // Uploads up to max_uploads decoded images to GL on the main thread. Returns count uploaded.
    int pump_uploads(int max_uploads = 2);

    // Cap pinned scene decode size on low-res screens (0 = full resolution).
    void set_max_scene_dim(int max_dim) { max_scene_dim_.store(max_dim, std::memory_order_relaxed); }

    bool has_pending() const;
    void clear();

private:
    struct Entry {
        Texture tex;
        bool nearest = false;
        bool pinned = false;
        size_t bytes = 0;
        uint64_t last_used = 0;
    };

    struct Request {
        std::string path;
        bool nearest = false;
        bool pinned = false;
    };

    struct ReadyItem {
        std::string path;
        bool nearest = false;
        bool pinned = false;
        DecodedImage img;
        bool ok = false;
    };

    void worker_loop();
    Texture upload(const std::string& path, const DecodedImage& img, bool nearest, bool pinned);
    void evict_if_needed();

    size_t max_bytes_;
    size_t current_bytes_ = 0;
    uint64_t tick_ = 0;
    uint64_t frame_id_ = 0;

    std::unordered_map<std::string, Entry> cache_;
    std::unordered_set<std::string> failed_;
    std::unordered_set<std::string> frame_requested_;

    mutable std::mutex mutex_;
    std::condition_variable cv_;
    std::deque<Request> queue_;
    std::unordered_set<std::string> inflight_;
    std::deque<ReadyItem> ready_;
    std::atomic<bool> stop_{false};
    std::atomic<int> max_scene_dim_{0};
    std::vector<std::thread> workers_;
};

} // namespace rk
