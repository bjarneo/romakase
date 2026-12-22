#include "engine.hpp"

#define XXH_INLINE_ALL
#include <xxhash.h>

#include <algorithm>
#include <cerrno>
#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <fcntl.h>
#include <filesystem>
#include <fstream>
#include <memory>
#include <sstream>
#include <stdexcept>
#include <sys/mount.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <unistd.h>

namespace fs = std::filesystem;
using namespace std::chrono_literals;

namespace rk {
namespace {

// build-iso.sh writes these files.
constexpr const char* kLabel = "/dev/disk/by-label/ROMAKASE_INSTALL";
constexpr const char* kMedium = "/run/medium";
constexpr const char* kPayload = "/run/medium/romakase";
constexpr const char* kTarget = "/run/target";
constexpr std::size_t kBlock = 4u << 20;

[[noreturn]] void fail(const std::string& text) { throw std::runtime_error(text); }

struct Fd {
    int fd;
    Fd(const std::string& path, int flags, const char* error) : fd(open(path.c_str(), flags | O_CLOEXEC, 0755)) {
        if (fd < 0) fail(std::string(error) + ": " + std::strerror(errno));
    }
    ~Fd() { close(fd); }
    Fd(const Fd&) = delete;
    Fd& operator=(const Fd&) = delete;
};

struct Free { void operator()(void* p) const { std::free(p); } };
using Buffer = std::unique_ptr<char, Free>;
Buffer make_buffer() { return Buffer(static_cast<char*>(std::aligned_alloc(4096, kBlock))); }

std::size_t read_block(int fd, char* buffer, const char* error) {
    std::size_t have = 0;
    while (have < kBlock) {
        const ssize_t n = read(fd, buffer + have, kBlock - have);
        if (n < 0 && errno == EINTR) continue;
        if (n < 0) fail(std::string(error) + ": " + std::strerror(errno));
        if (n == 0) break;
        have += static_cast<std::size_t>(n);
    }
    return have;
}

struct Result {
    int status = -1;
    std::string output;
};

// Runs a program with an optional input file and collects its output.
Result run(const std::vector<std::string>& command, const char* input = "/dev/null") {
    int pipe_fd[2];
    if (pipe2(pipe_fd, O_CLOEXEC) != 0) return {};
    std::vector<char*> argv;
    for (const std::string& part : command) argv.push_back(const_cast<char*>(part.c_str()));
    argv.push_back(nullptr);
    const pid_t child = fork();
    if (child == 0) {
        const int in = open(input, O_RDONLY);
        dup2(in, 0);
        dup2(pipe_fd[1], 1);
        dup2(pipe_fd[1], 2);
        execvp(argv[0], argv.data());
        _exit(127);
    }
    close(pipe_fd[1]);
    Result result;
    char buffer[4096];
    for (ssize_t n; child > 0 && (n = read(pipe_fd[0], buffer, sizeof buffer)) > 0;) result.output.append(buffer, n);
    close(pipe_fd[0]);
    int status = 0;
    if (child > 0 && waitpid(child, &status, 0) == child) result.status = WIFEXITED(status) ? WEXITSTATUS(status) : 128;
    std::fprintf(stderr, "installer: %s: %d\n%s", command[0].c_str(), result.status, result.output.c_str());
    return result;
}

// The output of the program is in the log. The player gets the next step.
void need(const std::vector<std::string>& command, const char* error, const char* input = "/dev/null") {
    if (run(command, input).status != 0) fail(std::string(error) + ". The drive can be defective. Try another drive.");
}

std::string payload(const std::string& name) { return std::string(kPayload) + "/" + name; }

} // namespace

void Engine::set_error(const std::string& text) {
    if (!text.empty()) std::fprintf(stderr, "installer: %s\n", text.c_str());
    const std::lock_guard lock(mutex_);
    error_ = text;
}

std::string Engine::error() const {
    const std::lock_guard lock(mutex_);
    return error_;
}

std::string Engine::medium_drive() const {
    const std::lock_guard lock(mutex_);
    return medium_drive_;
}

void Engine::enter(Stage stage) {
    static constexpr const char* kNames[] = {"find-medium", "read-medium", "prepare", "write", "verify", "finish"};
    const std::chrono::duration<double> time = std::chrono::steady_clock::now() - started_;
    std::fprintf(stderr, "installer: %.2f %s\n", time.count(), kNames[static_cast<int>(stage)]);
    stage_ = stage;
}

float Engine::progress() const {
    if (finished_) return 1;
    if (!total_) return 0;
    // A drive writes and verifies faster than a USB stick reads.
    const double done = 0.4 * read_ + 0.4 * written_ + 0.2 * verified_;
    return static_cast<float>(std::min(0.99, done / static_cast<double>(total_)));
}

// --- The medium ------------------------------------------------------------------

void Engine::start() {
    if (reader_.joinable()) reader_.join();
    set_error("");
    read_ = 0;
    enter(Stage::FindMedium);
    reader_ = std::thread([this] {
        try {
            read_medium();
            medium_ready_ = true;
            std::fprintf(stderr, "installer: medium checked\n");
        } catch (const std::exception& e) {
            umount2(kMedium, MNT_DETACH);
            set_error(e.what());
        }
    });
}

void Engine::retry() {
    set_error("");
    if (!medium_ready_) start();
}

void Engine::read_medium() {
    fs::create_directories(kMedium);
    while (!fs::exists(kLabel) || mount(kLabel, kMedium, "iso9660", MS_RDONLY | MS_NOATIME, nullptr) != 0)
        std::this_thread::sleep_for(50ms);
    const std::string drive = parent_drive(kLabel);
    {
        const std::lock_guard lock(mutex_);
        medium_drive_ = drive;
    }
    // Large requests let a USB stick read at full speed.
    std::ofstream("/sys/block/" + drive + "/queue/read_ahead_kb") << 4096;

    std::vector<File> files;
    std::uint64_t total = 0;
    std::ifstream list(payload("files"));
    for (std::string hash, name; list >> hash >> name;) {
        struct stat info{};
        if (stat(payload(name).c_str(), &info) != 0) fail("The installer stick has no " + name);
        files.push_back({name, hash, static_cast<std::uint64_t>(info.st_size)});
        total += files.back().bytes;
    }
    if (files.empty()) fail("The installer stick has no system files");
    files_ = files;
    total_ = total;
    enter(Stage::ReadMedium);

    // The files stay in the page cache, so the installation does not wait for the stick.
    const Buffer buffer = make_buffer();
    const std::unique_ptr<XXH3_state_t, decltype(&XXH3_freeState)> state(XXH3_createState(), XXH3_freeState);
    for (const File& file : files_) {
        const Fd in(payload(file.name), O_RDONLY, "Could not read the installer stick");
        XXH3_128bits_reset(state.get());
        while (const std::size_t n = read_block(in.fd, buffer.get(), "Could not read the installer stick")) {
            XXH3_128bits_update(state.get(), buffer.get(), n);
            read_ += n;
        }
        const XXH128_hash_t hash = XXH3_128bits_digest(state.get());
        char text[33];
        std::snprintf(text, sizeof text, "%016llx%016llx", static_cast<unsigned long long>(hash.high64),
                      static_cast<unsigned long long>(hash.low64));
        if (file.hash != text) fail("The installer stick is damaged. Write the ISO file to it again.");
    }
}

// --- The drive -------------------------------------------------------------------

void Engine::install(const Drive& drive) {
    if (writer_.joinable()) writer_.join();
    written_ = verified_ = 0;
    writer_ = std::thread([this, drive] {
        while (!medium_ready_) {
            if (!error().empty()) return;
            std::this_thread::sleep_for(20ms);
        }
        try {
            write_drive(drive);
            finished_ = true;
        } catch (const std::exception& e) {
            umount2(kTarget, 0);
            set_error(e.what());
        }
    });
}

void Engine::write_drive(Drive drive) {
    enter(Stage::Prepare);
    prepare(drive);

    fs::create_directories(kTarget);
    if (mount(drive.partition(1).c_str(), kTarget, "vfat", MS_NOATIME, nullptr) != 0)
        fail(std::string("Could not open the new ROMAKASE partition: ") + std::strerror(errno));
    enter(Stage::Write);
    for (const File& file : files_) copy(file);
    enter(Stage::Verify);
    for (const File& file : files_) verify(file);

    enter(Stage::Finish);
    if (umount(kTarget) != 0) fail(std::string("Could not close the ROMAKASE partition: ") + std::strerror(errno));
    const Fd disk(drive.path(), O_RDONLY, "Could not open the drive");
    if (fsync(disk.fd) != 0) fail(std::string("Could not write to the drive: ") + std::strerror(errno));
    add_boot_entry(drive);
    sync();
    umount2(kMedium, MNT_DETACH); // the player can remove the stick now
}

// The same partitions as the disk image, but SHARE fills the drive at once.
void Engine::prepare(const Drive& drive) {
    run({"udevadm", "settle", "--timeout=5"});
    need({"sfdisk", "--quiet", "--wipe", "always", "--wipe-partitions", "always", drive.path()},
         "Could not write the partition table", payload("layout.sfdisk").c_str());
    run({"udevadm", "settle", "--timeout=5"});
    for (int i = 0; !fs::exists(drive.partition(2)); ++i) {
        if (i == 100) fail("The new partitions did not appear");
        std::this_thread::sleep_for(50ms);
    }
    need({"mkfs.fat", "-F", "32", "-n", "ROMAKASE", drive.partition(1)}, "Could not format the ROMAKASE partition");

    std::string owner;
    std::ifstream(payload("share-owner")) >> owner;
    const std::string folder = "/run/share";
    fs::remove_all(folder);
    fs::create_directories(folder);
    need({"tar", "-xpf", payload("share.tar"), "-C", folder}, "Could not prepare the SHARE partition");
    // The kernel finishes the inode tables later. A drive of 1 TB is ready in about a second.
    need({"mkfs.ext4", "-q", "-F", "-L", "SHARE", "-m", "0", "-T", "default", "-E",
          "nodiscard,lazy_itable_init=1,lazy_journal_init=1,root_owner=" + owner, "-d", folder, drive.partition(2)},
         "Could not format the SHARE partition");
}

void Engine::copy(const File& file) {
    static constexpr const char* kError = "Could not write to the drive";
    const std::string path = std::string(kTarget) + "/" + file.name.substr(file.name.find('/') + 1);
    fs::create_directories(fs::path(path).parent_path());
    const Fd in(payload(file.name), O_RDONLY, "Could not read the installer stick");
    const Fd out(path, O_WRONLY | O_CREAT | O_TRUNC, kError);
    const Buffer buffer = make_buffer();
    constexpr off_t kWindow = 16 * kBlock;
    off_t at = 0;
    while (const std::size_t n = read_block(in.fd, buffer.get(), "Could not read the installer stick")) {
        for (std::size_t done = 0; done < n;) {
            const ssize_t w = write(out.fd, buffer.get() + done, n - done);
            if (w < 0 && errno == EINTR) continue;
            if (w <= 0) fail(std::string(kError) + ": " + std::strerror(errno));
            done += static_cast<std::size_t>(w);
        }
        // Start the write now, and wait for older blocks, so the progress is real.
        sync_file_range(out.fd, at, static_cast<off_t>(n), SYNC_FILE_RANGE_WRITE);
        at += static_cast<off_t>(n);
        if (at > kWindow)
            sync_file_range(out.fd, at - kWindow - static_cast<off_t>(n), static_cast<off_t>(n),
                            SYNC_FILE_RANGE_WAIT_BEFORE | SYNC_FILE_RANGE_WRITE | SYNC_FILE_RANGE_WAIT_AFTER);
        written_ += n;
    }
    if (fsync(out.fd) != 0) fail(std::string(kError) + ": " + std::strerror(errno));
}

void Engine::verify(const File& file) {
    const std::string path = std::string(kTarget) + "/" + file.name.substr(file.name.find('/') + 1);
    const Fd source(payload(file.name), O_RDONLY, "Could not read the installer stick");
    const Fd copy(path, O_RDONLY, "Could not read the drive");
    posix_fadvise(copy.fd, 0, 0, POSIX_FADV_DONTNEED); // read from the drive, not from memory
    posix_fadvise(copy.fd, 0, 0, POSIX_FADV_SEQUENTIAL);
    const Buffer a = make_buffer(), b = make_buffer();
    while (const std::size_t n = read_block(source.fd, a.get(), "Could not read the installer stick")) {
        if (read_block(copy.fd, b.get(), "Could not read the drive") != n || std::memcmp(a.get(), b.get(), n) != 0)
            fail("The drive returned wrong data. It can be defective.");
        verified_ += n;
    }
}

// Without an entry, most computers still start \EFI\BOOT\BOOTX64.EFI.
void Engine::add_boot_entry(const Drive& drive) {
    constexpr const char* kEntry = "RomakaseOS";
    const auto each = [&](const std::string& text, auto&& action) {
        std::istringstream lines(text);
        for (std::string line; std::getline(lines, line);) // Boot0003* RomakaseOS<tab>HD(...)
            if (line.starts_with("Boot") && line.size() > 10 && line.compare(10, std::strlen(kEntry), kEntry) == 0)
                action(line.substr(4, 4));
    };
    each(run({"efibootmgr"}).output, [](const std::string& id) { run({"efibootmgr", "-q", "-b", id, "-B"}); });
    const Result made = run({"efibootmgr", "--create", "--disk", drive.path(), "--part", "1", "--label", kEntry,
                             "--loader", "\\EFI\\systemd\\systemd-bootx64.efi"});
    if (made.status != 0) return;
    // The next start uses this entry, also when the stick is still in the computer.
    each(made.output, [&](const std::string& id) { boot_entry_ = run({"efibootmgr", "-q", "-n", id}).status == 0; });
}

} // namespace rk
