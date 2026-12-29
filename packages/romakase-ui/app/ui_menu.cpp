// The menu: the groups on the left, their rows and pages on the right, and a slanted line between them.
#include "ui.hpp"

#include <algorithm>
#include <cmath>
#include <cstdlib>
#include <filesystem>

namespace fs = std::filesystem;

namespace rk {

namespace {

constexpr float kHintY = 1002.0f;
constexpr float kGroupTop = 180.0f, kGroupPitch = 94.0f, kGroupH = 76.0f;
constexpr float kRowTop = 180.0f;
constexpr float kPageTop = 164.0f, kDensePitch = 78.0f, kDenseH = 70.0f;
constexpr float kNoteX = 560.0f; // the notes start where the text of a row starts at this height

struct RowSize {
    float pitch, h, text;
};
RowSize row_size(bool wide) { return wide ? RowSize{104.0f, 88.0f, 45.0f} : RowSize{104.0f, 92.0f, 60.0f}; }

// The first row of a list that keeps the cursor in the middle.
int first_row(int cursor, int count, int visible) { return std::clamp(cursor - visible / 2, 0, std::max(0, count - visible)); }

int rows_between(float top, float bottom) { return static_cast<int>((bottom - top + kDensePitch - kDenseH) / kDensePitch); }

} // namespace

RomakaseUi::MenuGeom RomakaseUi::menu_geom() const {
    MenuGeom g{};
    g.vw = renderer_.vw();
    g.wide = g.vw >= kWideMin;
    const float closed = (1.0f - menu_anim_) * 1000.0f;
    // A narrow screen has no room for both sides. The groups then make room for the rows.
    g.right = g.wide ? 758.0f - closed : mix_to(std::min(758.0f, g.vw * 0.62f), 250.0f, menu_slide_) - closed;
    return g;
}

void RomakaseUi::render_menu_groups(const MenuGeom& g) {
    const Scheme& sc = scheme();
    const float x = 64.0f + g.right - (g.wide ? 758.0f : std::min(758.0f, g.vw * 0.62f));
    draw_slab(renderer_, g.right - 3000.0f, 0, 3000.0f, GlRenderer::VH, sc.bg);
    draw_slab(renderer_, g.right, 0, 14.0f, GlRenderer::VH, sc.accent);
    fonts_.draw_text(renderer_, FontWeight::Display, 81, "Menu", x, 81.0f, sc.bright_fg);

    if (!g.wide && menu_slide_ > 0.6f) return; // the names are outside of the screen

    const bool focused = !menu_in_rows_ && menu_page_ == MenuPage::Main;
    for (int i = 0; i < static_cast<int>(menu_groups_.size()); ++i) {
        const float y = kGroupTop + i * kGroupPitch, cy = y + kGroupH * 0.5f;
        const bool on = i == menu_group_;
        const Color ink = !on ? sc.fg : focused ? sc.bg : sc.bright_fg;
        if (on) {
            const float end = g.edge(y) + 78.0f * (1.0f - menu_slide_);
            draw_slab(renderer_, end - 3000.0f, y, 3000.0f, kGroupH, focused ? sc.accent : sc.selection);
            draw_icon(renderer_, kPlayIcon, x, cy, 36, ink);
        }
        fonts_.draw_text(renderer_, FontWeight::Display, g.wide ? (on ? 54.0f : 45.0f) : (on ? 72.0f : 60.0f),
                         menu_groups_[static_cast<size_t>(i)].name, on ? x + 46.0f : x, cy, ink);
    }
}

// Each scheme is a strip with its own colours. The active one is the wide strip at the line.
void RomakaseUi::render_scheme_strips(const MenuGeom& g) {
    constexpr float kStrip = 86.0f, kGap = 6.0f;
    const float active = g.wide ? 470.0f : 500.0f, pad = g.wide ? 60.0f : 40.0f;
    const auto& schemes = all_schemes();
    const int n = static_cast<int>(schemes.size());
    for (int i = -1; i < 40; ++i) {
        const float pos = i + scheme_anim_;
        if (pos <= -1.0f) continue;
        const float w = mix_to(active, kStrip, std::min(1.0f, std::abs(pos)));
        const float x = g.right + 14.0f + (pos <= 0 ? pos * (active + kGap)
                                          : pos < 1 ? pos * (active + kGap)
                                                    : active + kGap + (pos - 1.0f) * (kStrip + kGap));
        if (x - GlRenderer::VH * GlRenderer::SLOPE > g.vw) break;
        const Scheme& s = schemes[static_cast<size_t>(wrap_index(scheme_idx_ + i, n))];
        const struct { float y, h; Color color; } bands[] = {
            {0, 190, s.selection}, {190, 432, s.bg}, {622, 64, s.muted}, {686, 64, s.bright_fg}, {750, 330, s.accent}};
        for (const auto& band : bands) draw_slab(renderer_, x - band.y * GlRenderer::SLOPE, band.y, w, band.h, band.color);
    }
    const float y = 544.0f, x = g.edge(y) + 14.0f + pad;
    const float alpha = std::clamp(1.0f - std::abs(scheme_anim_) * 2.0f, 0.0f, 1.0f);
    const float room = g.edge(y) + 14.0f + active - x - 6.0f;
    fonts_.draw_text(renderer_, FontWeight::Display, fonts_.fit_display(64, 27, scheme().label, room), scheme().label, x, y,
                     scheme().bright_fg.with_alpha(alpha), TextAlign::Left, room);
}

void RomakaseUi::draw_page_title(const MenuGeom& g, const std::string& title, const std::string& info) {
    const float y = 81.0f, x = g.text_x(y), right = g.text_right(y);
    const float info_w = info.empty() ? 0.0f : fonts_.measure_width(FontWeight::Display, 45, info) + 30.0f;
    fonts_.draw_text(renderer_, FontWeight::Display, 81, title, x, y, scheme().bright_fg, TextAlign::Left, right - x - info_w);
    fonts_.draw_text(renderer_, FontWeight::Display, 45, info, right, y, scheme().fg, TextAlign::Right);
}

float RomakaseUi::draw_page_row(const MenuGeom& g, float y, float h, bool focused, const std::string& label,
                                const std::string& value, bool strong) {
    const Scheme& sc = scheme();
    const float size = row_size(g.wide).text, cy = y + h * 0.5f, x = g.text_x(cy), right = g.text_right(cy);
    const bool active = menu_in_rows_ || menu_page_ != MenuPage::Main;
    if (focused) {
        const float left = g.text_x(y) - 30.0f;
        draw_slab(renderer_, left, y, (g.wide ? g.text_right(y) + 47.0f : g.vw + 300.0f) - left, h, active ? sc.accent : sc.selection);
    }
    const Color ink = !focused ? (strong ? sc.bright_fg : sc.fg) : active ? sc.bg : sc.bright_fg;
    const float label_w = fonts_.measure_width(FontWeight::Display, size, label);
    // The values come when a narrow screen has room for them.
    const float room = !g.wide && menu_slide_ < 0.9f ? 0.0f : right - x - 30.0f;
    const float value_w = value.empty() || room <= 0.0f ? 0.0f
        : std::min(fonts_.measure_width(FontWeight::Display, size, value), std::max(room - label_w, room * 0.4f));
    fonts_.draw_text(renderer_, FontWeight::Display, size, label, x, cy, ink, TextAlign::Left,
                     value_w > 0.0f ? room - value_w : right - x);
    if (value_w > 0.0f) fonts_.draw_text(renderer_, FontWeight::Display, size, value, right, cy, ink, TextAlign::Right, value_w + 1.0f);
    return y + h;
}

float RomakaseUi::draw_page_note(const MenuGeom& g, float y, const std::string& text, bool strong, int max_lines) {
    const Scheme& sc = scheme();
    const FontWeight weight = strong ? FontWeight::Bold : FontWeight::Regular;
    const float line_h = 36.0f + 8.0f * fonts_.readability_boost();
    const float x = g.text_x(kNoteX), width = g.text_right(g.wide ? 900.0f : kNoteX) - x;
    for (const auto& line : fonts_.wrap(weight, 25, text, width, max_lines)) {
        fonts_.draw_text(renderer_, weight, 25, line, x, y + line_h * 0.5f, strong ? sc.bright_fg : sc.fg, TextAlign::Left, width);
        y += line_h;
    }
    return y + 12.0f;
}

void RomakaseUi::render_menu_rows(const MenuGeom& g) {
    const RowSize size = row_size(g.wide);
    const auto& rows = menu_rows();
    float y = kRowTop;
    for (int i = 0; i < static_cast<int>(rows.size()); ++i, y += size.pitch) {
        const MenuRowKind kind = rows[static_cast<size_t>(i)];
        const bool focused = i == menu_cursor_;
        std::string value = menu_row_value(kind);
        if (focused && menu_in_rows_ && kind < MenuRowKind::Wifi) value = "< " + value + " >";
        draw_page_row(g, y, size.h, focused, menu_row_label(kind), value);
    }
    // The rows of these groups can belong to one system or one game.
    const bool scoped = std::any_of(rows.begin(), rows.end(), [](MenuRowKind kind) {
        return kind >= MenuRowKind::Shader && kind <= MenuRowKind::ShowFps;
    });
    if (!scoped || menu_scope_ == MenuScope::Global || (!g.wide && menu_slide_ < 0.9f)) return;
    std::string name = current_scope_name();
    for (const auto& def : all_systems()) {
        if (def.id == name) name = def.name;
    }
    if (menu_scope_ == MenuScope::Game) name = systems_[selected_sys_].games[filtered_games_[selected_filtered_pos_]].title;
    draw_page_note(g, y + 16.0f, "These settings are for " + name + ". To change this, select Play.");
}

void RomakaseUi::render_wifi_page(const MenuGeom& g) {
    draw_page_title(g, "Wi-Fi");
    std::lock_guard<std::mutex> lock(async_mutex_);
    float y = kPageTop;
    if (!async_status_.empty()) y = draw_page_note(g, y, async_status_, true, 2);
    else if (wifi_nets_.empty()) draw_page_note(g, y, "No networks found. Press X to scan again.");

    const int n = static_cast<int>(wifi_nets_.size()), visible = std::min(n, rows_between(y, 950.0f));
    const int first = first_row(wifi_cursor_, n, visible);
    for (int i = first; i < first + visible; ++i, y += kDensePitch) {
        const auto& net = wifi_nets_[static_cast<size_t>(i)];
        const std::string state = net.active ? "connected  " : net.secured && g.wide ? "secured  " : "";
        draw_page_row(g, y, kDenseH, i == wifi_cursor_, net.ssid, state + std::to_string(net.signal) + "%", net.active);
    }
}

void RomakaseUi::render_bt_page(const MenuGeom& g) {
    draw_page_title(g, "Bluetooth");
    std::lock_guard<std::mutex> lock(async_mutex_);
    float y = kPageTop;
    if (!async_status_.empty()) y = draw_page_note(g, y, async_status_, true, 2);
    else if (bt_devs_.empty()) draw_page_note(g, y, "No devices found. Press X to scan again.");

    const int n = static_cast<int>(bt_devs_.size()), visible = std::min(n, rows_between(y, 950.0f));
    const int first = first_row(bt_cursor_, n, visible);
    for (int i = first; i < first + visible; ++i, y += kDensePitch) {
        const auto& dev = bt_devs_[static_cast<size_t>(i)];
        draw_page_row(g, y, kDenseH, i == bt_cursor_, dev.name, dev.connected ? "connected" : dev.paired ? "paired" : "pair",
                      dev.connected);
    }
}

void RomakaseUi::render_access_page(const MenuGeom& g) {
    draw_page_title(g, "Remote access");
    std::string status;
    {
        std::lock_guard<std::mutex> lock(async_mutex_);
        status = async_status_;
    }
    const bool ssh = system_enabled("ssh.enabled");
    const char* home = std::getenv("HOME");
    std::error_code ec;
    const auto keys = fs::file_size(fs::path(home ? home : "/") / ".ssh/authorized_keys", ec);
    const bool ssh_login = has_password_ || (!ec && keys > 0);
    const struct { const char* label; std::string value; } rows[] = {
        {"Password", has_password_ ? "set >" : "not set >"},
        {"SSH", !ssh ? "off" : ssh_login ? "on" : "needs a password"},
        {"Web Drop", system_enabled("webdrop.enabled") ? "on" : "off"},
    };
    const RowSize size = row_size(g.wide);
    float y = kRowTop;
    for (int i = 0; i < 3; ++i, y += size.pitch) draw_page_row(g, y, size.h, i == access_cursor_, rows[i].label, rows[i].value);
    y += 16.0f;
    if (!status.empty()) {
        draw_page_note(g, y, status, true);
        return;
    }
    if (!webdrop_code_.empty()) {
        y = draw_page_note(g, y, "Web Drop: copy games with a browser") - 12.0f;
        y = draw_page_note(g, y, webdrop_url(), true) - 12.0f;
        y = draw_page_note(g, y, "Login code " + webdrop_code_ + (has_password_ ? ", or the password" : ""), true) + 8.0f;
    }
    if (ssh && ssh_login) {
        y = draw_page_note(g, y, "SSH: use a terminal") - 12.0f;
        y = draw_page_note(g, y, "ssh romakase@" + (lan_ip_.empty() ? mdns_host_ : lan_ip_), true) + 8.0f;
    }
    if (!has_password_) draw_page_note(g, y, "One password opens SSH, sudo and Web Drop.");
}

void RomakaseUi::render_developer_page(const MenuGeom& g) {
    draw_page_title(g, "Developer mode");
    float y = draw_page_row(g, kRowTop, row_size(g.wide).h, true, "No sleep", no_sleep() ? "on" : "off") + 32.0f;
    y = draw_page_note(g, y, "Wi-Fi does not save power, so SSH answers faster. The picture does not become dark, and a closed lid "
                             "does not stop the device.");
    draw_page_note(g, y, "The battery is empty sooner.");
}

void RomakaseUi::render_timezone_page(const MenuGeom& g) {
    if (tz_region_ < 0) {
        draw_page_title(g, "Time zone", clock_text());
        const int n = static_cast<int>(tz_regions_.size());
        const int visible = std::min(n, rows_between(kPageTop, 950.0f));
        const int first = first_row(tz_region_cursor_, n, visible);
        float y = kPageTop;
        for (int i = first; i < first + visible; ++i, y += kDensePitch) {
            const auto& region = tz_regions_[static_cast<size_t>(i)];
            const bool direct = region.zones.size() == 1 && region.zones[0].id == region.name;
            const bool active = direct ? timezone_ == region.name : timezone_.starts_with(region.name + "/");
            std::string value;
            if (direct) value = active ? "active  UTC+0" : "UTC+0";
            else value = active ? format_timezone_label(timezone_) + " >" : ">";
            draw_page_row(g, y, kDenseH, i == tz_region_cursor_, region.name, value, active);
        }
        return;
    }

    const auto& region = tz_regions_[static_cast<size_t>(tz_region_)];
    draw_page_title(g, region.name, clock_text());
    const int n = static_cast<int>(region.zones.size());
    const int visible = std::min(n, rows_between(kPageTop, 950.0f));
    const int first = first_row(tz_city_cursor_, n, visible);
    float y = kPageTop;
    for (int i = first; i < first + visible; ++i, y += kDensePitch) {
        const auto& z = region.zones[static_cast<size_t>(i)];
        if (z.offset.empty()) {
            if (const auto secs = timezone_utc_offset(paths_.zoneinfo_dir, z.id, tz_offset_time_)) {
                z.offset = format_utc_offset(*secs);
            }
        }
        const bool active = z.id == timezone_;
        std::string value = z.offset;
        if (active) value = value.empty() ? "active" : "active  " + value;
        draw_page_row(g, y, kDenseH, i == tz_city_cursor_, z.label, value, active);
    }
}

void RomakaseUi::render_kids_page(const MenuGeom& g) {
    draw_page_title(g, "Kids mode");
    const int count = count_kids_games();
    const std::string time = kids_minutes_ == 0 ? "no limit" : std::to_string(kids_minutes_) + " min";
    const struct { const char* label; std::string value; } rows[] = {
        {"Kids mode", kids_mode_ ? "on" : "off"},
        {"Games for kids", std::to_string(count) + (count == 1 ? " game >" : " games >")},
        {"Time each day", kids_cursor_ == 2 ? "< " + time + " >" : time},
        {"PIN", conf_.get("kids", "", "pin").empty() ? "not set >" : "set >"},
    };
    const RowSize size = row_size(g.wide);
    float y = kRowTop;
    for (int i = 0; i < 4; ++i, y += size.pitch) draw_page_row(g, y, size.h, i == kids_cursor_, rows[i].label, rows[i].value);
    y += 16.0f;
    y = draw_page_note(g, y, "The launcher shows only the games that you pick. Wi-Fi, uploads, remote access and updates are not in "
                             "the menu. The PIN opens this page again.");
    if (kids_minutes_ == 0) return;
    const bool today = local_day() <= state_.kids_day;
    const auto played = today ? state_.kids_seconds / 60 : 0, limit = kids_minutes_ + (today ? state_.kids_extra / 60 : 0);
    draw_page_note(g, y, "Played today: " + std::to_string(played) + " of " + std::to_string(limit) +
                         " minutes. When the time is over, the game saves and closes. The PIN then adds " +
                         count_minutes(kMoreMinutes) + ".");
}

void RomakaseUi::render_kids_games_page(const MenuGeom& g) {
    const Scheme& sc = scheme();
    size_t total = 0;
    for (const auto& lib : kids_library_) total += lib.games.size();
    draw_page_title(g, "Games for kids", std::to_string(count_kids_games()) + " of " + std::to_string(total));
    if (kids_picks_.empty()) {
        draw_page_note(g, kPageTop, "No games yet");
        return;
    }
    constexpr float kBox = 32.0f;
    const int n = static_cast<int>(kids_picks_.size()), visible = std::min(n, rows_between(kPageTop, 950.0f));
    const int first = first_row(kids_pick_, n, visible);
    float y = kPageTop;
    for (int i = first; i < first + visible; ++i, y += kDensePitch) {
        const KidsPick pick = kids_picks_[static_cast<size_t>(i)];
        const auto& lib = kids_library_[static_cast<size_t>(pick.sys)];
        const bool focused = i == kids_pick_;
        if (pick.game < 0) {
            const auto picked = std::count_if(lib.games.begin(), lib.games.end(), [](const GameEntry& e) { return e.kids; });
            draw_page_row(g, y, kDenseH, focused, lib.def.name, std::to_string(picked) + " of " + std::to_string(lib.games.size()), true);
            continue;
        }
        const auto& game = lib.games[static_cast<size_t>(pick.game)];
        const float cy = y + kDenseH * 0.5f, x = g.text_x(cy) + 12.0f, size = row_size(g.wide).text;
        draw_page_row(g, y, kDenseH, focused, "");
        const Color ink = focused ? sc.bg : game.kids ? sc.bright_fg : sc.fg;
        renderer_.draw_rect_outline(x, cy - kBox * 0.5f, kBox, kBox, 4.0f, ink);
        if (game.kids) renderer_.draw_rect(x + 8.0f, cy - kBox * 0.5f + 8.0f, kBox - 16.0f, kBox - 16.0f, focused ? sc.bg : sc.accent);
        fonts_.draw_text(renderer_, FontWeight::Display, size, game.title, x + kBox + 22.0f, cy, ink, TextAlign::Left,
                         g.text_right(cy) - x - kBox - 22.0f);
    }
}

void RomakaseUi::render_update_page(const MenuGeom& g) {
    using State = SystemUpdate::State;
    const Scheme& sc = scheme();
    const SystemUpdate& up = system_update_;
    draw_page_title(g, "System update");

    std::string label = "Check for updates", value, text;
    switch (up.state) {
        case State::Unknown: break;
        case State::Checking:
            value = "please wait";
            break;
        case State::Current:
            value = "up to date";
            text = "This is the newest version.";
            break;
        case State::Available:
            label = "Install " + up.version;
            value = std::to_string((up.size + 999999) / 1000000) + " MB";
            text = "A new version is ready. Your games, saves and settings stay.";
            break;
        case State::Installing:
            label = "Install " + up.version;
            value = up.step == "copy" ? "copy" : up.step == "check" ? "check" : "download";
            text = "You can play while the update installs. Do not turn off the device.";
            break;
        case State::Restart:
            label = "Restart now";
            text = "Restart to use " + up.version + ".";
            break;
        case State::Failed:
            label = "Try again";
            text = up.error;
            break;
    }
    const RowSize size = row_size(g.wide);
    float y = kRowTop;
    draw_page_row(g, y, size.h, update_cursor_ == 0, label, value);
    y += size.pitch;
    if (!previous_version_.empty()) {
        draw_page_row(g, y, size.h, update_cursor_ == 1, "Go back to " + previous_version_,
                      confirm_armed_ && update_cursor_ == 1 ? "press A again" : "");
        y += size.pitch;
    }
    y = draw_page_note(g, y + 16.0f, "Current version: " + running_version_);
    if (up.state == State::Available) y = draw_page_note(g, y - 12.0f, "New version: " + up.version + ", " + up.date);
    y += 8.0f;
    if (up.state == State::Installing) {
        // Three steps of the same length make one bar.
        const int step = up.step == "copy" ? 1 : up.step == "check" ? 2 : 0;
        const float left = g.text_x(kNoteX), width = g.text_right(g.wide ? 900.0f : kNoteX) - left;
        draw_slab(renderer_, left, y, width, 20.0f, sc.selection);
        draw_slab(renderer_, left, y, width * (step + up.percent * 0.01f) / 3.0f, 20.0f, sc.accent);
        y = draw_page_note(g, y + 32.0f, "Step " + std::to_string(step + 1) + " of 3: " + std::to_string(up.percent) + "%", true);
    }
    draw_page_note(g, y, text, true);
}

void RomakaseUi::render_menu_overlay() {
    const Scheme& sc = scheme();
    const float vw = renderer_.vw();
    const MenuGeom g = menu_geom();
    renderer_.draw_rect(0, 0, vw, GlRenderer::VH, sc.bg.with_alpha(menu_anim_));

    // The rows and the pages leave to the right when the menu closes.
    const auto behind_osk = [&](OskPurpose purpose) { return menu_page_ == MenuPage::Osk && osk_purpose_ == purpose; };
    if (menu_anim_ > 0.6f) {
        if (menu_page_ == MenuPage::Wifi || behind_osk(OskPurpose::Wifi)) render_wifi_page(g);
        else if (menu_page_ == MenuPage::Profiles || behind_osk(OskPurpose::ProfileName)) render_profiles_page(g);
        else if (menu_page_ == MenuPage::Access || menu_page_ == MenuPage::Osk) render_access_page(g);
        else if (menu_page_ == MenuPage::Kids || (menu_page_ == MenuPage::Pin && pin_purpose_ == PinPurpose::Create)) render_kids_page(g);
        else if (menu_page_ == MenuPage::KidsGames) render_kids_games_page(g);
        else if (menu_page_ == MenuPage::Developer) render_developer_page(g);
        else if (menu_page_ == MenuPage::Timezone) render_timezone_page(g);
        else if (menu_page_ == MenuPage::Update) render_update_page(g);
        else if (menu_page_ == MenuPage::Bluetooth) render_bt_page(g);
        else if (on_schemes()) render_scheme_strips(g);
        else render_menu_rows(g);
    }
    render_menu_groups(g);

    if (menu_page_ == MenuPage::Osk || menu_page_ == MenuPage::WebDropQr || menu_page_ == MenuPage::PadQr ||
        menu_page_ == MenuPage::Pin)
        renderer_.draw_rect(0, 0, vw, GlRenderer::VH, sc.bg.with_alpha(0.78f));
}

void RomakaseUi::render_menu_hints() {
    const MenuGeom g = menu_geom();
    std::vector<Hint> hints;
    const Hint back{"B", "Back"};
    bool left = false; // under the groups
    switch (menu_page_) {
        case MenuPage::Main:
            left = !menu_in_rows_;
            if (!menu_in_rows_) hints = on_schemes() ? std::vector<Hint>{{"B", "Back to games"}, {"←→", "Change"}}
                                                     : std::vector<Hint>{{"B", "Back to games"}};
            else hints = {{"A", confirm_armed_ ? "Confirm" : menu_rows()[static_cast<size_t>(menu_cursor_)] < MenuRowKind::Wifi ? "Change" : "Select"}, back};
            break;
        case MenuPage::WebDropQr:
        case MenuPage::PadQr:
            hints = {{"B", "Close"}};
            break;
        case MenuPage::Access: {
            const bool password = static_cast<AccessRow>(access_cursor_) == AccessRow::Password;
            if (!async_busy_) hints.push_back({"A", !password ? "Change" : has_password_ ? "New password" : "Set password"});
            hints.push_back(back);
            break;
        }
        case MenuPage::Update: {
            using State = SystemUpdate::State;
            const State state = system_update_.state;
            if (!update_busy_ && state != State::Installing) {
                hints.push_back({"A", update_cursor_ == 1 ? (confirm_armed_ ? "Confirm" : "Go back")
                                      : state == State::Available ? "Install" : state == State::Restart ? "Restart" : "Check"});
            }
            hints.push_back(back);
            break;
        }
        case MenuPage::Developer:
            if (!async_busy_) hints.push_back({"A", no_sleep() ? "Turn off" : "Turn on"});
            hints.push_back(back);
            break;
        case MenuPage::Timezone:
            hints.push_back({"A", "Select"});
            if (tz_region_ >= 0) hints.push_back({"L1/R1", "Jump"});
            hints.push_back(back);
            break;
        case MenuPage::Profiles:
            hints = profiles_hints();
            break;
        case MenuPage::Kids: {
            const auto row = static_cast<KidsRow>(kids_cursor_);
            if (row == KidsRow::Time) hints.push_back({"←→", "Change"});
            else hints.push_back({"A", row == KidsRow::Games ? "Pick" : row == KidsRow::Pin ? "New PIN" : kids_mode_ ? "Turn off" : "Turn on"});
            hints.push_back(back);
            break;
        }
        case MenuPage::KidsGames:
            hints.push_back({"A", "Pick"});
            if (kids_setup_) hints.push_back({"START", "Next"});
            hints.push_back(back);
            break;
        case MenuPage::Pin:
            hints = {{"A", "Type"}, {"X", "Delete"}, {"B", "Cancel"}};
            break;
        case MenuPage::Osk:
            hints = {{"A", "Type"}, {"X", "Delete"}, {"Y", "Shift"}, {"B", "Cancel"}};
            break;
        case MenuPage::Wifi:
        case MenuPage::Bluetooth: {
            std::lock_guard lock(async_mutex_);
            const bool wifi = menu_page_ == MenuPage::Wifi;
            if (!async_busy_) {
                if (!(wifi ? wifi_nets_.empty() : bt_devs_.empty()))
                    hints.push_back({"A", !wifi && bt_devs_[static_cast<size_t>(bt_cursor_)].connected ? "Disconnect" : "Connect"});
                hints.push_back({"X", "Scan"});
            }
            hints.push_back(back);
            break;
        }
    }
    const float x = left ? 64.0f : g.text_x(kHintY) - 30.0f;
    draw_hint_row(renderer_, fonts_, scheme(), hints, x, kHintY, g.wide ? 36.0f : 40.0f,
                  (left ? g.edge(kHintY) - 10.0f : g.vw - 30.0f) - x, menu_anim_);
}

} // namespace rk
