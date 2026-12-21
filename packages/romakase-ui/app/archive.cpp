#include "archive.hpp"

#include <algorithm>
#include <archive.h>
#include <archive_entry.h>
#include <cctype>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <filesystem>
#include <fstream>
#include <unordered_set>

namespace fs = std::filesystem;

namespace rk {

namespace {

std::string lower_ascii(std::string s) {
    for (char& c : s) c = static_cast<char>(std::tolower(static_cast<unsigned char>(c)));
    return s;
}

std::unordered_set<std::string> parse_ext_list(const std::string& pipe_list) {
    std::unordered_set<std::string> exts;
    size_t pos = 0;
    while (pos < pipe_list.size()) {
        size_t sep = pipe_list.find('|', pos);
        std::string tok = (sep == std::string::npos) ? pipe_list.substr(pos) : pipe_list.substr(pos, sep - pos);
        tok = lower_ascii(tok);
        if (!tok.empty()) {
            if (tok[0] != '.') tok.insert(tok.begin(), '.');
            exts.insert(std::move(tok));
        }
        if (sep == std::string::npos) break;
        pos = sep + 1;
    }
    return exts;
}

std::string sanitize_entry_filename(const std::string& entry_name) {
    std::string base = fs::path(entry_name).filename().string();
    if (base.empty() || base == "." || base == "..") base = "rom.bin";
    for (char& c : base) {
        if (c == '/' || c == '\\' || c == '\0') c = '_';
    }
    return base;
}

bool read_whole_file(const std::string& path, std::vector<uint8_t>& out, std::string& err) {
    std::ifstream in(path, std::ios::binary | std::ios::ate);
    if (!in) {
        err = "cannot open ROM: " + path;
        return false;
    }
    auto sz = in.tellg();
    if (sz < 0) {
        err = "cannot stat ROM: " + path;
        return false;
    }
    // Cap in-memory ROM loads at 512 MiB (CD images use need_fullpath = true).
    if (sz > 512LL * 1024 * 1024) {
        err = "ROM too large to load into RAM: " + path;
        return false;
    }
    out.resize(static_cast<size_t>(sz));
    in.seekg(0, std::ios::beg);
    if (sz > 0 && !in.read(reinterpret_cast<char*>(out.data()), sz)) {
        err = "failed reading ROM: " + path;
        out.clear();
        return false;
    }
    return true;
}

bool extract_from_archive(const std::string& archive_path,
                          const std::string& valid_extensions_pipe,
                          bool need_fullpath,
                          LoadedRom& out,
                          std::string& err) {
    auto allowed = parse_ext_list(valid_extensions_pipe);

    struct archive* a = archive_read_new();
    if (!a) {
        err = "archive_read_new failed";
        return false;
    }
    archive_read_support_format_zip(a);
    archive_read_support_format_7zip(a);
    archive_read_support_filter_all(a);

    if (archive_read_open_filename(a, archive_path.c_str(), 65536) != ARCHIVE_OK) {
        err = std::string("failed to open archive '") + archive_path + "': " +
              (archive_error_string(a) ? archive_error_string(a) : "unknown error");
        archive_read_free(a);
        return false;
    }

    // Pass 1: find the best matching regular file entry.
    // Prefer an entry matching core valid_extensions; fall back to first non-doc/non-dir regular file.
    std::string chosen_name;
    int64_t chosen_size = -1;
    bool chosen_matched = false;

    struct archive_entry* entry = nullptr;
    while (archive_read_next_header(a, &entry) == ARCHIVE_OK) {
        if (archive_entry_filetype(entry) != AE_IFREG) {
            archive_read_data_skip(a);
            continue;
        }
        const char* raw_name = archive_entry_pathname(entry);
        if (!raw_name || !*raw_name) {
            archive_read_data_skip(a);
            continue;
        }
        std::string ename = raw_name;
        std::string ext = lower_ascii(fs::path(ename).extension().string());
        bool is_match = allowed.empty() ? (ext != ".txt" && ext != ".nfo" && ext != ".md" && ext != ".jpg" && ext != ".png")
                                        : (allowed.count(ext) > 0);
        if (is_match) {
            chosen_name = ename;
            chosen_size = archive_entry_size(entry);
            chosen_matched = true;
            break;
        }
        if (chosen_name.empty()) {
            chosen_name = ename;
            chosen_size = archive_entry_size(entry);
        }
        archive_read_data_skip(a);
    }

    if (chosen_name.empty()) {
        err = "archive contains no ROM files: " + archive_path;
        archive_read_free(a);
        return false;
    }

    // If we stopped right on the matched entry, we can stream it directly; otherwise reopen to seek to chosen_name.
    if (!chosen_matched) {
        archive_read_free(a);
        a = archive_read_new();
        archive_read_support_format_zip(a);
        archive_read_support_format_7zip(a);
        archive_read_support_filter_all(a);
        if (archive_read_open_filename(a, archive_path.c_str(), 65536) != ARCHIVE_OK) {
            err = "failed to reopen archive: " + archive_path;
            archive_read_free(a);
            return false;
        }
        bool found = false;
        while (archive_read_next_header(a, &entry) == ARCHIVE_OK) {
            const char* raw_name = archive_entry_pathname(entry);
            if (raw_name && chosen_name == raw_name) {
                found = true;
                break;
            }
            archive_read_data_skip(a);
        }
        if (!found) {
            err = "archive entry vanished: " + chosen_name;
            archive_read_free(a);
            return false;
        }
    }

    std::string clean_base = sanitize_entry_filename(chosen_name);

    if (need_fullpath) {
        char tmpl[] = "/tmp/romakase-rom-XXXXXX";
        char* dir = mkdtemp(tmpl);
        if (!dir) {
            err = "mkdtemp failed for archive extraction";
            archive_read_free(a);
            return false;
        }
        out.temp_dir = dir;
        std::string dst_path = (fs::path(out.temp_dir) / clean_base).string();
        std::ofstream dst(dst_path, std::ios::binary | std::ios::trunc);
        if (!dst) {
            err = "cannot create temp ROM file: " + dst_path;
            archive_read_free(a);
            out.cleanup();
            return false;
        }

        char buf[65536];
        while (true) {
            la_ssize_t n = archive_read_data(a, buf, sizeof(buf));
            if (n < 0) {
                err = std::string("archive read error: ") +
                      (archive_error_string(a) ? archive_error_string(a) : "unknown");
                archive_read_free(a);
                out.cleanup();
                return false;
            }
            if (n == 0) break;
            dst.write(buf, n);
            if (!dst.good()) {
                err = "disk write failed extracting archive to /tmp";
                archive_read_free(a);
                out.cleanup();
                return false;
            }
        }
        dst.close();
        archive_read_free(a);
        out.load_path = dst_path;
        return true;
    }

    // In-memory extraction (zero temp files).
    out.data.clear();
    if (chosen_size > 0 && chosen_size <= 256LL * 1024 * 1024) {
        out.data.reserve(static_cast<size_t>(chosen_size));
    }
    uint8_t buf[65536];
    while (true) {
        la_ssize_t n = archive_read_data(a, buf, sizeof(buf));
        if (n < 0) {
            err = std::string("archive read error: ") +
                  (archive_error_string(a) ? archive_error_string(a) : "unknown");
            archive_read_free(a);
            out.data.clear();
            return false;
        }
        if (n == 0) break;
        if (out.data.size() + static_cast<size_t>(n) > 512ULL * 1024 * 1024) {
            err = "extracted ROM exceeds 512 MiB limit";
            archive_read_free(a);
            out.data.clear();
            return false;
        }
        out.data.insert(out.data.end(), buf, buf + n);
    }
    archive_read_free(a);
    // Provide a virtual path with the real inner extension so cores inspecting extension work.
    out.load_path = (fs::path(archive_path).parent_path() / clean_base).string();
    return true;
}

} // namespace

LoadedRom::~LoadedRom() {
    cleanup();
}

LoadedRom::LoadedRom(LoadedRom&& other) noexcept
    : load_path(std::move(other.load_path)),
      data(std::move(other.data)),
      temp_dir(std::move(other.temp_dir)) {
    other.temp_dir.clear();
}

LoadedRom& LoadedRom::operator=(LoadedRom&& other) noexcept {
    if (this != &other) {
        cleanup();
        load_path = std::move(other.load_path);
        data = std::move(other.data);
        temp_dir = std::move(other.temp_dir);
        other.temp_dir.clear();
    }
    return *this;
}

void LoadedRom::cleanup() {
    if (!temp_dir.empty()) {
        std::error_code ec;
        fs::remove_all(temp_dir, ec);
        temp_dir.clear();
    }
}

bool is_archive_path(const std::string& path) {
    std::string ext = lower_ascii(fs::path(path).extension().string());
    return ext == ".zip" || ext == ".7z";
}

bool load_rom_file(const std::string& rom_path,
                   const std::string& valid_extensions_pipe,
                   bool need_fullpath,
                   bool block_extract,
                   LoadedRom& out,
                   std::string& err) {
    out.cleanup();
    out.data.clear();
    out.load_path.clear();

    if (!block_extract && is_archive_path(rom_path)) {
        return extract_from_archive(rom_path, valid_extensions_pipe, need_fullpath, out, err);
    }

    out.load_path = rom_path;
    if (need_fullpath) {
        return true;
    }
    return read_whole_file(rom_path, out.data, err);
}

} // namespace rk
