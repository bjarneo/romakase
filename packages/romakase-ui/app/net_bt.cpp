#include "net_bt.hpp"

#include <algorithm>
#include <arpa/inet.h>
#include <cstdio>
#include <cstring>
#include <filesystem>
#include <fstream>
#include <ifaddrs.h>
#include <net/if.h>
#include <netinet/in.h>
#include <sstream>
#include <sys/wait.h>
#include <unistd.h>
#include <unordered_map>

namespace rk {

namespace {

int run_capture(const std::vector<std::string>& args, std::string& out) {
    out.clear();
    int pipefd[2];
    if (pipe(pipefd) != 0) return -1;

    pid_t pid = fork();
    if (pid < 0) {
        close(pipefd[0]);
        close(pipefd[1]);
        return -1;
    }
    if (pid == 0) {
        close(pipefd[0]);
        dup2(pipefd[1], STDOUT_FILENO);
        dup2(pipefd[1], STDERR_FILENO);
        close(pipefd[1]);
        std::vector<char*> argv;
        argv.reserve(args.size() + 1);
        for (const auto& s : args) argv.push_back(const_cast<char*>(s.c_str()));
        argv.push_back(nullptr);
        execvp(argv[0], argv.data());
        _exit(127);
    }

    close(pipefd[1]);
    char buf[1024];
    while (true) {
        ssize_t n = read(pipefd[0], buf, sizeof(buf));
        if (n <= 0) break;
        out.append(buf, static_cast<size_t>(n));
    }
    close(pipefd[0]);

    int status = 0;
    while (waitpid(pid, &status, 0) < 0) {
        if (errno != EINTR) return -1;
    }
    return WIFEXITED(status) ? WEXITSTATUS(status) : -1;
}

} // namespace

std::string get_lan_ip() {
    struct ifaddrs* ifa = nullptr;
    if (getifaddrs(&ifa) != 0 || !ifa) return {};
    std::string best;
    for (struct ifaddrs* p = ifa; p; p = p->ifa_next) {
        if (!p->ifa_addr || p->ifa_addr->sa_family != AF_INET) continue;
        if ((p->ifa_flags & IFF_UP) == 0 || (p->ifa_flags & IFF_LOOPBACK) != 0) continue;
        if (std::strncmp(p->ifa_name, "docker", 6) == 0 ||
            std::strncmp(p->ifa_name, "br-", 3) == 0 ||
            std::strncmp(p->ifa_name, "virbr", 5) == 0) {
            continue;
        }
        char buf[INET_ADDRSTRLEN] = {};
        auto* sin = reinterpret_cast<struct sockaddr_in*>(p->ifa_addr);
        if (inet_ntop(AF_INET, &sin->sin_addr, buf, sizeof(buf))) {
            best = buf;
            break;
        }
    }
    freeifaddrs(ifa);
    return best;
}

std::string get_mdns_host() {
    char buf[128] = {};
    if (gethostname(buf, sizeof(buf) - 1) != 0) return "romakase.local";
    buf[sizeof(buf) - 1] = '\0';
    std::string host(buf);
    while (!host.empty() && (host.back() == '\n' || host.back() == '\r' || host.back() == ' ' || host.back() == '.')) {
        host.pop_back();
    }
    if (host.empty() || host == "localhost" || host == "localhost.localdomain") {
        return "romakase.local";
    }
    constexpr const char* kSuffix = ".local";
    if (host.size() > 6 && host.compare(host.size() - 6, 6, kSuffix) == 0) {
        return host;
    }
    if (size_t dot = host.find('.'); dot != std::string::npos) {
        host.resize(dot);
    }
    if (host.empty() || host == "localhost") return "romakase.local";
    return host + kSuffix;
}

int read_battery_percent(bool& out_charging) {
    out_charging = false;
    namespace fs = std::filesystem;
    std::error_code ec;
    const fs::path base("/sys/class/power_supply");
    if (!fs::is_directory(base, ec)) return -1;

    for (const auto& entry : fs::directory_iterator(base, ec)) {
        fs::path dir = entry.path();
        std::ifstream tf(dir / "type");
        std::string type;
        if (!tf || !std::getline(tf, type)) continue;
        if (type != "Battery") continue;

        std::ifstream cf(dir / "capacity");
        int cap = -1;
        if (!cf || !(cf >> cap)) continue;

        std::ifstream sf(dir / "status");
        std::string st;
        if (sf && std::getline(sf, st)) {
            out_charging = (st == "Charging" || st == "Full");
        }
        return std::clamp(cap, 0, 100);
    }
    return -1;
}

std::vector<WifiNetwork> wifi_scan_networks() {
    std::string raw;
    run_capture({"nmcli", "-t", "-f", "ACTIVE,SIGNAL,SECURITY,SSID", "dev", "wifi", "list", "--rescan", "yes"}, raw);

    std::unordered_map<std::string, WifiNetwork> dedup;
    std::istringstream ss(raw);
    std::string line;
    while (std::getline(ss, line)) {
        if (line.empty()) continue;
        // Format: yes:84:WPA2:MyNetwork (SSID may contain colons escaped as \:)
        std::vector<std::string> fields;
        std::string cur;
        for (size_t i = 0; i < line.size(); ++i) {
            if (line[i] == '\\' && i + 1 < line.size() && line[i + 1] == ':') {
                cur.push_back(':');
                ++i;
            } else if (line[i] == ':' && fields.size() < 3) {
                fields.push_back(cur);
                cur.clear();
            } else {
                cur.push_back(line[i]);
            }
        }
        fields.push_back(cur);
        if (fields.size() < 4 || fields[3].empty()) continue;

        WifiNetwork net;
        net.active = (fields[0] == "yes");
        try { net.signal = std::stoi(fields[1]); } catch (...) { net.signal = 0; }
        net.secured = !fields[2].empty() && fields[2] != "--";
        net.ssid = fields[3];

        auto it = dedup.find(net.ssid);
        if (it == dedup.end() || net.active || (!it->second.active && net.signal > it->second.signal)) {
            dedup[net.ssid] = std::move(net);
        }
    }

    std::vector<WifiNetwork> out;
    out.reserve(dedup.size());
    for (auto& [k, v] : dedup) out.push_back(std::move(v));
    std::sort(out.begin(), out.end(), [](const WifiNetwork& a, const WifiNetwork& b) {
        if (a.active != b.active) return a.active > b.active;
        return a.signal > b.signal;
    });
    return out;
}

bool wifi_connect_network(const std::string& ssid, const std::string& password, std::string& out_msg) {
    std::vector<std::string> args = {"nmcli", "dev", "wifi", "connect", ssid};
    if (!password.empty()) {
        args.push_back("password");
        args.push_back(password);
    }
    std::string out;
    int rc = run_capture(args, out);
    if (rc == 0) {
        out_msg = "connected to " + ssid;
        return true;
    }
    out_msg = "failed to connect";
    return false;
}

static void parse_bt_list(const std::string& raw, bool mark_paired, bool mark_connected,
                          std::unordered_map<std::string, BtDevice>& devices) {
    std::istringstream ss(raw);
    std::string line;
    while (std::getline(ss, line)) {
        // Format: Device AA:BB:CC:DD:EE:FF Controller Name
        if (line.rfind("Device ", 0) != 0 || line.size() < 25) continue;
        std::string mac = line.substr(7, 17);
        std::string name = line.size() > 25 ? line.substr(25) : mac;
        auto& d = devices[mac];
        d.mac = mac;
        if (d.name.empty() || d.name == mac) d.name = name;
        if (mark_paired) d.paired = true;
        if (mark_connected) d.connected = true;
    }
}

std::vector<BtDevice> bt_list_devices() {
    std::unordered_map<std::string, BtDevice> map;
    std::string raw;
    if (run_capture({"bluetoothctl", "devices"}, raw) == 0) {
        parse_bt_list(raw, false, false, map);
    }
    if (run_capture({"bluetoothctl", "devices", "Paired"}, raw) == 0) {
        parse_bt_list(raw, true, false, map);
    }
    if (run_capture({"bluetoothctl", "devices", "Connected"}, raw) == 0) {
        parse_bt_list(raw, true, true, map);
    }

    std::vector<BtDevice> out;
    out.reserve(map.size());
    for (auto& [k, v] : map) out.push_back(std::move(v));
    std::sort(out.begin(), out.end(), [](const BtDevice& a, const BtDevice& b) {
        if (a.connected != b.connected) return a.connected > b.connected;
        if (a.paired != b.paired) return a.paired > b.paired;
        return a.name < b.name;
    });
    return out;
}

void bt_scan_brief(int seconds) {
    std::string out;
    run_capture({"bluetoothctl", "power", "on"}, out);
    run_capture({"bluetoothctl", "--timeout", std::to_string(std::clamp(seconds, 2, 12)), "scan", "on"}, out);
}

bool bt_toggle_device(const BtDevice& dev, std::string& out_msg) {
    std::string out;
    if (dev.connected) {
        int rc = run_capture({"bluetoothctl", "disconnect", dev.mac}, out);
        out_msg = (rc == 0) ? ("disconnected " + dev.name) : "disconnect failed";
        return rc == 0;
    }
    if (!dev.paired) {
        run_capture({"bluetoothctl", "pair", dev.mac}, out);
        run_capture({"bluetoothctl", "trust", dev.mac}, out);
    }
    int rc = run_capture({"bluetoothctl", "connect", dev.mac}, out);
    out_msg = (rc == 0) ? ("connected " + dev.name) : "pairing failed";
    return rc == 0;
}

} // namespace rk
