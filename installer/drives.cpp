#include "drives.hpp"

#include <algorithm>
#include <cctype>
#include <cstdio>
#include <cstdlib>
#include <filesystem>
#include <fstream>
#include <map>

namespace fs = std::filesystem;

namespace rk {
namespace {

// The size of the smallest disk image: ROMAKASE, SHARE and the partition table.
constexpr std::uint64_t kSmallest = 1794ull << 20;

std::string read_line(const fs::path& path) {
    std::ifstream in(path);
    std::string line;
    std::getline(in, line);
    const auto last = line.find_last_not_of(" \t\r\n");
    line.erase(last == std::string::npos ? 0 : last + 1);
    return line.substr(std::min(line.find_first_not_of(' '), line.size()));
}

// The E: lines that udev keeps for a block device. Empty before udev reads the device.
std::map<std::string, std::string> udev_properties(const fs::path& sys) {
    std::map<std::string, std::string> found;
    std::ifstream in("/run/udev/data/b" + read_line(sys / "dev"));
    for (std::string line; std::getline(in, line);) {
        const auto eq = line.find('=');
        if (line.starts_with("E:") && eq != std::string::npos) found[line.substr(2, eq - 2)] = line.substr(eq + 1);
    }
    return found;
}

// Names the system on a drive, so the player knows what the installer deletes.
std::string describe_content(const std::vector<fs::path>& volumes, std::size_t partitions) {
    bool windows = false, linux_fs = false, mac = false, files = partitions > 0;
    for (const fs::path& sys : volumes) {
        auto udev = udev_properties(sys);
        const std::string type = udev["ID_FS_TYPE"], label = udev["ID_FS_LABEL"];
        if (label == "ROMAKASE") return "RomakaseOS";
        windows |= type == "ntfs" || type == "BitLocker";
        mac |= type == "apfs" || type == "hfsplus";
        linux_fs |= type == "ext4" || type == "btrfs" || type == "xfs" || type == "f2fs" || type == "crypto_LUKS" ||
                    type == "LVM2_member";
        files |= !type.empty();
    }
    if (windows && linux_fs) return "Windows and Linux";
    return windows ? "Windows" : linux_fs ? "Linux" : mac ? "macOS" : files ? "Other files" : "";
}

} // namespace

std::string Drive::partition(int number) const {
    const bool digit = std::isdigit(static_cast<unsigned char>(node.back()));
    return path() + (digit ? "p" : "") + std::to_string(number);
}

std::string Drive::size_text() const {
    char text[32];
    const double gb = static_cast<double>(bytes) / 1e9;
    if (gb >= 1000) std::snprintf(text, sizeof text, "%.1f TB", gb / 1000);
    else std::snprintf(text, sizeof text, "%.0f GB", gb);
    return text;
}

std::string parent_drive(const std::string& device) {
    std::error_code error;
    const std::string name = fs::canonical(device, error).filename();
    if (name.empty()) return {};
    const fs::path sys = fs::canonical("/sys/class/block/" + name, error);
    if (error) return {};
    return fs::exists(sys / "partition") ? sys.parent_path().filename().string() : name;
}

std::vector<Drive> find_drives(const std::string& skip) {
    std::vector<Drive> drives;
    std::error_code error;
    for (const auto& entry : fs::directory_iterator("/sys/block", error)) {
        Drive d;
        d.node = entry.path().filename();
        const fs::path sys = fs::canonical(entry.path(), error);
        if (error || d.node == skip) continue;
        const bool disk = d.node.starts_with("nvme") || d.node.starts_with("sd") || d.node.starts_with("vd") ||
                          d.node.starts_with("mmcblk");
        if (!disk || d.node.find("boot") != std::string::npos || d.node.find("rpmb") != std::string::npos) continue;
        d.bytes = std::strtoull(read_line(sys / "size").c_str(), nullptr, 10) * 512;
        if (d.bytes < kSmallest || read_line(sys / "ro") == "1") continue;
        if (!fs::exists("/run/udev/data/b" + read_line(sys / "dev"))) continue; // udev did not read it yet

        const bool card = d.node.starts_with("mmcblk");
        const bool sd = card && read_line(sys / "device/type") == "SD";
        const bool usb = sys.string().find("/usb") != std::string::npos;
        d.bus = usb ? "USB" : sd ? "SD card" : card ? "eMMC" : d.node.starts_with("nvme") ? "NVMe"
              : d.node.starts_with("vd") ? "Virtual" : "SATA";
        d.external = usb || sd;
        d.model = read_line(sys / (card ? "device/name" : "device/model"));
        if (d.model.empty()) d.model = d.bus + " drive";

        std::vector<fs::path> volumes{sys};
        for (const auto& child : fs::directory_iterator(sys, error))
            if (fs::exists(child.path() / "partition")) volumes.push_back(child.path());
        d.content = describe_content(volumes, volumes.size() - 1);
        drives.push_back(d);
    }
    std::sort(drives.begin(), drives.end(), [](const Drive& a, const Drive& b) {
        return a.external != b.external ? b.external : a.node < b.node;
    });
    return drives;
}

} // namespace rk
