#include "image.hpp"

#include <algorithm>
#include <cctype>
#include <csetjmp>
#include <cstdio>
#include <cstring>
#include <fstream>
#include <jpeglib.h>
#include <png.h>
#include <webp/decode.h>

namespace rk {

static bool read_file_bytes(const std::string& path, std::vector<uint8_t>& out) {
    std::ifstream in(path, std::ios::binary | std::ios::ate);
    if (!in) return false;
    auto size = in.tellg();
    if (size <= 0 || size > 64 * 1024 * 1024) return false;
    out.resize(static_cast<size_t>(size));
    in.seekg(0, std::ios::beg);
    return static_cast<bool>(in.read(reinterpret_cast<char*>(out.data()), size));
}

static bool decode_webp(const std::vector<uint8_t>& bytes, DecodedImage& out, int max_dim) {
    int w = 0, h = 0;
    if (!WebPGetInfo(bytes.data(), bytes.size(), &w, &h) || w <= 0 || h <= 0) return false;

    if (max_dim > 0 && (w > max_dim || h > max_dim)) {
        float scale = std::min(static_cast<float>(max_dim) / static_cast<float>(w),
                               static_cast<float>(max_dim) / static_cast<float>(h));
        int tw = std::max(1, static_cast<int>(w * scale));
        int th = std::max(1, static_cast<int>(h * scale));
        WebPDecoderConfig config;
        if (!WebPInitDecoderConfig(&config)) return false;
        config.output.colorspace = MODE_RGBA;
        config.options.use_scaling = 1;
        config.options.scaled_width = tw;
        config.options.scaled_height = th;
        out.width = tw;
        out.height = th;
        out.rgba.resize(static_cast<size_t>(tw) * static_cast<size_t>(th) * 4);
        config.output.u.RGBA.rgba = out.rgba.data();
        config.output.u.RGBA.stride = tw * 4;
        config.output.u.RGBA.size = out.rgba.size();
        config.output.is_external_memory = 1;
        VP8StatusCode st = WebPDecode(bytes.data(), bytes.size(), &config);
        WebPFreeDecBuffer(&config.output);
        return st == VP8_STATUS_OK;
    }

    out.width = w;
    out.height = h;
    out.rgba.resize(static_cast<size_t>(w) * static_cast<size_t>(h) * 4);
    uint8_t* ptr = WebPDecodeRGBAInto(
        bytes.data(), bytes.size(), out.rgba.data(), out.rgba.size(), w * 4);
    return ptr != nullptr;
}

static bool decode_png(const std::vector<uint8_t>& bytes, DecodedImage& out) {
    png_image img{};
    img.version = PNG_IMAGE_VERSION;
    if (!png_image_begin_read_from_memory(&img, bytes.data(), bytes.size())) return false;
    img.format = PNG_FORMAT_RGBA;
    out.width = static_cast<int>(img.width);
    out.height = static_cast<int>(img.height);
    out.rgba.resize(PNG_IMAGE_SIZE(img));
    int ok = png_image_finish_read(&img, nullptr, out.rgba.data(), 0, nullptr);
    png_image_free(&img);
    return ok != 0;
}

struct JpegErrMgr {
    jpeg_error_mgr pub;
    jmp_buf env;
};

static void jpeg_error_exit(j_common_ptr cinfo) {
    auto* err = reinterpret_cast<JpegErrMgr*>(cinfo->err);
    longjmp(err->env, 1);
}

static bool decode_jpeg(const std::vector<uint8_t>& bytes, DecodedImage& out, int max_dim) {
    jpeg_decompress_struct cinfo{};
    JpegErrMgr jerr{};
    cinfo.err = jpeg_std_error(&jerr.pub);
    jerr.pub.error_exit = jpeg_error_exit;
    if (setjmp(jerr.env)) {
        jpeg_destroy_decompress(&cinfo);
        return false;
    }
    jpeg_create_decompress(&cinfo);
    jpeg_mem_src(&cinfo, bytes.data(), static_cast<unsigned long>(bytes.size()));
    if (jpeg_read_header(&cinfo, TRUE) != JPEG_HEADER_OK) {
        jpeg_destroy_decompress(&cinfo);
        return false;
    }

    // Use hardware-fast DCT downscaling when decoding oversized user cover art.
    if (max_dim > 0) {
        int biggest = static_cast<int>(std::max(cinfo.image_width, cinfo.image_height));
        if (biggest > max_dim * 4) {
            cinfo.scale_num = 1;
            cinfo.scale_denom = 4;
        } else if (biggest > max_dim * 2) {
            cinfo.scale_num = 1;
            cinfo.scale_denom = 2;
        }
    }

#ifdef JCS_EXT_RGBA
    cinfo.out_color_space = JCS_EXT_RGBA;
#else
    cinfo.out_color_space = JCS_RGB;
#endif
    jpeg_start_decompress(&cinfo);

    int w = static_cast<int>(cinfo.output_width);
    int h = static_cast<int>(cinfo.output_height);
    if (w <= 0 || h <= 0) {
        jpeg_destroy_decompress(&cinfo);
        return false;
    }
    out.width = w;
    out.height = h;
    out.rgba.resize(static_cast<size_t>(w) * static_cast<size_t>(h) * 4);

#ifdef JCS_EXT_RGBA
    // Direct SIMD RGBA output from libjpeg-turbo with zero RGB->RGBA copy loop.
    std::vector<JSAMPROW> rows(static_cast<size_t>(h));
    for (int y = 0; y < h; ++y) {
        rows[static_cast<size_t>(y)] = out.rgba.data() + static_cast<size_t>(y) * static_cast<size_t>(w) * 4;
    }
    while (cinfo.output_scanline < cinfo.output_height) {
        int rem = static_cast<int>(cinfo.output_height - cinfo.output_scanline);
        jpeg_read_scanlines(&cinfo, &rows[cinfo.output_scanline], static_cast<JDIMENSION>(rem));
    }
#else
    std::vector<uint8_t> row(static_cast<size_t>(w) * 3);
    while (cinfo.output_scanline < cinfo.output_height) {
        JSAMPROW row_ptr = row.data();
        int y = static_cast<int>(cinfo.output_scanline);
        jpeg_read_scanlines(&cinfo, &row_ptr, 1);
        uint8_t* dst = out.rgba.data() + static_cast<size_t>(y) * static_cast<size_t>(w) * 4;
        for (int x = 0; x < w; ++x) {
            dst[x * 4 + 0] = row[x * 3 + 0];
            dst[x * 4 + 1] = row[x * 3 + 1];
            dst[x * 4 + 2] = row[x * 3 + 2];
            dst[x * 4 + 3] = 255;
        }
    }
#endif
    jpeg_finish_decompress(&cinfo);
    jpeg_destroy_decompress(&cinfo);
    return true;
}

bool decode_image_file(const std::string& path, DecodedImage& out, int max_dim) {
    std::vector<uint8_t> bytes;
    if (!read_file_bytes(path, bytes) || bytes.size() < 12) return false;

    if (std::memcmp(bytes.data(), "RIFF", 4) == 0 && std::memcmp(bytes.data() + 8, "WEBP", 4) == 0) {
        return decode_webp(bytes, out, max_dim);
    }
    if (bytes[0] == 0x89 && bytes[1] == 'P' && bytes[2] == 'N' && bytes[3] == 'G') {
        return decode_png(bytes, out);
    }
    if (bytes[0] == 0xFF && bytes[1] == 0xD8) {
        return decode_jpeg(bytes, out, max_dim);
    }
    return false;
}

bool write_png_rgba(const std::string& path, int width, int height, const uint8_t* rgba, bool flip_y) {
    FILE* fp = std::fopen(path.c_str(), "wb");
    if (!fp) return false;
    png_structp png = png_create_write_struct(PNG_LIBPNG_VER_STRING, nullptr, nullptr, nullptr);
    if (!png) { std::fclose(fp); return false; }
    png_infop info = png_create_info_struct(png);
    if (!info) { png_destroy_write_struct(&png, nullptr); std::fclose(fp); return false; }
    if (setjmp(png_jmpbuf(png))) {
        png_destroy_write_struct(&png, &info);
        std::fclose(fp);
        return false;
    }
    png_init_io(png, fp);
    png_set_compression_level(png, 3);
    png_set_IHDR(png, info, static_cast<png_uint_32>(width), static_cast<png_uint_32>(height),
                 8, PNG_COLOR_TYPE_RGB, PNG_INTERLACE_NONE, PNG_COMPRESSION_TYPE_DEFAULT,
                 PNG_FILTER_TYPE_DEFAULT);
    png_write_info(png, info);
    png_set_filler(png, 0, PNG_FILLER_AFTER);

    std::vector<png_const_bytep> rows(static_cast<size_t>(height));
    for (int y = 0; y < height; ++y) {
        int src_y = flip_y ? (height - 1 - y) : y;
        rows[static_cast<size_t>(y)] = rgba + static_cast<size_t>(src_y) * static_cast<size_t>(width) * 4;
    }
    png_write_image(png, const_cast<png_bytepp>(rows.data()));
    png_write_end(png, nullptr);
    png_destroy_write_struct(&png, &info);
    std::fclose(fp);
    return true;
}

// --- TextureCache ---

TextureCache::TextureCache(size_t max_bytes) : max_bytes_(max_bytes) {
    unsigned hw = std::thread::hardware_concurrency();
    size_t n_workers = (hw >= 2) ? 2 : 1;
    workers_.reserve(n_workers);
    for (size_t i = 0; i < n_workers; ++i) {
        workers_.emplace_back(&TextureCache::worker_loop, this);
    }
}

TextureCache::~TextureCache() {
    stop_ = true;
    cv_.notify_all();
    for (auto& w : workers_) {
        if (w.joinable()) w.join();
    }
    clear();
}

void TextureCache::clear() {
    for (auto& [k, e] : cache_) {
        if (e.tex.id) glDeleteTextures(1, &e.tex.id);
    }
    cache_.clear();
    failed_.clear();
    current_bytes_ = 0;
}

void TextureCache::worker_loop() {
    while (true) {
        Request req;
        {
            std::unique_lock<std::mutex> lock(mutex_);
            cv_.wait(lock, [&] { return stop_.load() || !queue_.empty(); });
            if (stop_.load()) break;
            req = std::move(queue_.front());
            queue_.pop_front();
        }
        ReadyItem item;
        item.path = req.path;
        item.nearest = req.nearest;
        item.pinned = req.pinned;
        int cap = req.pinned ? max_scene_dim_.load(std::memory_order_relaxed) : 1024;
        item.ok = decode_image_file(req.path, item.img, cap);
        {
            std::lock_guard<std::mutex> lock(mutex_);
            ready_.push_back(std::move(item));
        }
    }
}

Texture TextureCache::upload(const std::string& path, const DecodedImage& img, bool nearest, bool pinned) {
    GLuint id = 0;
    glGenTextures(1, &id);
    glBindTexture(GL_TEXTURE_2D, id);
    glPixelStorei(GL_UNPACK_ALIGNMENT, 4);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, nearest ? GL_NEAREST : GL_LINEAR);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, nearest ? GL_NEAREST : GL_LINEAR);
    glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA8, img.width, img.height, 0, GL_RGBA, GL_UNSIGNED_BYTE, img.rgba.data());
    glBindTexture(GL_TEXTURE_2D, 0);

    size_t bytes = static_cast<size_t>(img.width) * static_cast<size_t>(img.height) * 4;
    Entry e;
    e.tex = {id, img.width, img.height};
    e.nearest = nearest;
    e.pinned = pinned;
    e.bytes = bytes;
    e.last_used = ++tick_;
    cache_[path] = e;
    current_bytes_ += bytes;
    evict_if_needed();
    return e.tex;
}

void TextureCache::evict_if_needed() {
    while (current_bytes_ > max_bytes_) {
        std::string victim;
        uint64_t oldest = UINT64_MAX;
        for (const auto& [k, e] : cache_) {
            if (e.pinned) continue;
            if (e.last_used < oldest) {
                oldest = e.last_used;
                victim = k;
            }
        }
        if (victim.empty()) break;
        auto it = cache_.find(victim);
        if (it != cache_.end()) {
            if (it->second.tex.id) glDeleteTextures(1, &it->second.tex.id);
            current_bytes_ -= it->second.bytes;
            cache_.erase(it);
        }
    }
}

void TextureCache::begin_frame() {
    ++frame_id_;
    frame_requested_.clear();
}

void TextureCache::end_frame(size_t max_unpinned) {
    {
        std::lock_guard<std::mutex> lock(mutex_);
        // Drop queued decode requests that left the viewport before decoding started.
        std::deque<Request> kept_q;
        for (auto& req : queue_) {
            if (req.pinned || frame_requested_.count(req.path)) {
                kept_q.push_back(std::move(req));
            } else {
                inflight_.erase(req.path);
            }
        }
        queue_ = std::move(kept_q);

        // Drop decoded items that left the viewport before GL upload.
        std::deque<ReadyItem> kept_r;
        for (auto& item : ready_) {
            if (item.pinned || frame_requested_.count(item.path)) {
                kept_r.push_back(std::move(item));
            } else {
                inflight_.erase(item.path);
            }
        }
        ready_ = std::move(kept_r);
    }

    // Discard oldest off-viewport unpinned textures so VRAM stays small and bounded.
    size_t unpinned = 0;
    for (const auto& [k, e] : cache_) {
        if (!e.pinned) ++unpinned;
    }
    while (unpinned > max_unpinned) {
        std::string victim;
        uint64_t oldest = UINT64_MAX;
        for (const auto& [k, e] : cache_) {
            if (e.pinned || frame_requested_.count(k)) continue;
            if (e.last_used < oldest) {
                oldest = e.last_used;
                victim = k;
            }
        }
        if (victim.empty()) break;
        auto it = cache_.find(victim);
        if (it != cache_.end()) {
            if (it->second.tex.id) glDeleteTextures(1, &it->second.tex.id);
            current_bytes_ -= it->second.bytes;
            cache_.erase(it);
            --unpinned;
        }
    }
}

Texture TextureCache::get_async(const std::string& path, bool nearest, bool pin, bool priority) {
    if (path.empty()) return {};
    frame_requested_.insert(path);
    auto it = cache_.find(path);
    if (it != cache_.end()) {
        it->second.last_used = ++tick_;
        if (pin) it->second.pinned = true;
        return it->second.tex;
    }
    if (failed_.count(path)) return {};

    std::lock_guard<std::mutex> lock(mutex_);
    if (!inflight_.count(path)) {
        inflight_.insert(path);
        // Keep queue bounded to the visible viewport when scrolling rapidly.
        if (queue_.size() >= 10) {
            inflight_.erase(queue_.back().path);
            queue_.pop_back();
        }
        if (priority) {
            queue_.push_front({path, nearest, pin});
        } else {
            queue_.push_back({path, nearest, pin});
        }
        cv_.notify_one();
    }
    return {};
}

Texture TextureCache::get_sync(const std::string& path, bool nearest, bool pin) {
    if (path.empty()) return {};
    auto it = cache_.find(path);
    if (it != cache_.end()) {
        it->second.last_used = ++tick_;
        if (pin) it->second.pinned = true;
        return it->second.tex;
    }
    if (failed_.count(path)) return {};

    DecodedImage img;
    int cap = pin ? max_scene_dim_.load(std::memory_order_relaxed) : 1024;
    if (!decode_image_file(path, img, cap)) {
        failed_.insert(path);
        return {};
    }
    return upload(path, img, nearest, pin);
}

int TextureCache::pump_uploads(int max_uploads) {
    int count = 0;
    while (count < max_uploads) {
        ReadyItem item;
        {
            std::lock_guard<std::mutex> lock(mutex_);
            if (ready_.empty()) break;
            item = std::move(ready_.front());
            ready_.pop_front();
            inflight_.erase(item.path);
        }
        if (cache_.count(item.path)) continue;
        if (item.ok) {
            upload(item.path, item.img, item.nearest, item.pinned);
            ++count;
        } else {
            failed_.insert(item.path);
        }
    }
    return count;
}

bool TextureCache::has_pending() const {
    std::lock_guard<std::mutex> lock(mutex_);
    return !inflight_.empty() || !ready_.empty();
}

} // namespace rk
