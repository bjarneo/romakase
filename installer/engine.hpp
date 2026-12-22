// Reads the system from the installer medium and writes it to a drive.
#pragma once

#include "drives.hpp"

#include <atomic>
#include <chrono>
#include <cstdint>
#include <mutex>
#include <string>
#include <thread>
#include <vector>

namespace rk {

enum class Stage { FindMedium, ReadMedium, Prepare, Write, Verify, Finish };

class Engine {
public:
    // Finds the medium, reads the system into memory and checks it. The player
    // can choose a drive while this runs.
    void start();
    // Clears the error. Reads the medium again if that failed.
    void retry();
    // Erases `drive` and installs. Waits for the check of the medium first.
    void install(const Drive& drive);

    Stage stage() const { return stage_; }
    float progress() const; // of the installation, 0 to 1
    bool finished() const { return finished_; }
    bool medium_ready() const { return medium_ready_; }
    // True when the firmware starts the new system without help from the player.
    bool boot_entry() const { return boot_entry_; }
    std::string medium_drive() const;
    std::string error() const; // empty when all is well

private:
    struct File {
        std::string name, hash;
        std::uint64_t bytes = 0;
    };

    void read_medium();
    void write_drive(Drive drive);
    void prepare(const Drive& drive);
    void copy(const File& file);
    void verify(const File& file);
    void add_boot_entry(const Drive& drive);
    void set_error(const std::string& text);
    void enter(Stage stage);

    std::thread reader_, writer_;
    mutable std::mutex mutex_;
    std::string error_, medium_drive_;
    std::vector<File> files_;
    std::chrono::steady_clock::time_point started_ = std::chrono::steady_clock::now();
    std::atomic<Stage> stage_{Stage::FindMedium};
    std::atomic<std::uint64_t> total_{0}, read_{0}, written_{0}, verified_{0};
    std::atomic<bool> medium_ready_{false}, finished_{false}, boot_entry_{false};
};

} // namespace rk
