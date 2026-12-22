// The drives of this computer, from /sys and from the udev database.
#pragma once

#include <cstdint>
#include <string>
#include <vector>

namespace rk {

struct Drive {
    std::string node;     // nvme0n1
    std::string model;    // Samsung SSD 980
    std::string bus;      // NVMe, SATA, USB
    std::string content;  // Windows, Linux. Empty when the drive has no files.
    std::uint64_t bytes = 0;
    bool external = false;

    std::string path() const { return "/dev/" + node; }
    std::string partition(int number) const;
    std::string size_text() const;
    bool operator==(const Drive&) const = default;
};

// Internal drives come first. `skip` is the drive that holds the installer.
std::vector<Drive> find_drives(const std::string& skip);

// The drive of a block device: sda for sda1, and sda for sda.
std::string parent_drive(const std::string& device);

} // namespace rk
