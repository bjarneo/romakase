#pragma once

#include <string>
#include <vector>

namespace rk {

struct WifiNetwork {
    std::string ssid;
    int signal = 0;
    bool secured = false;
    bool active = false;
};

struct BtDevice {
    std::string mac;
    std::string name;
    bool paired = false;
    bool connected = false;
};

// Returns first non-loopback IPv4 address (e.g. "192.168.1.42") or empty string.
std::string get_lan_ip();

// Returns the mDNS hostname (e.g. "romakase.local") derived from gethostname().
std::string get_mdns_host();

// Returns battery percentage (0..100) from /sys/class/power_supply, or -1 if no battery exists.
int read_battery_percent(bool& out_charging);

// Wi-Fi helpers via nmcli (safe fork/execvp, no shell interpolation).
std::vector<WifiNetwork> wifi_scan_networks();
bool wifi_connect_network(const std::string& ssid, const std::string& password, std::string& out_msg);

// Bluetooth helpers via bluetoothctl (safe fork/execvp).
std::vector<BtDevice> bt_list_devices();
void bt_scan_brief(int seconds = 5);
bool bt_toggle_device(const BtDevice& dev, std::string& out_msg);

} // namespace rk
