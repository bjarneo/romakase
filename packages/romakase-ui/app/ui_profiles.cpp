// The page "Profiles": one profile for each person, with own saves, play history, favorites and colours.
// The picker asks at each start which person plays.
#include "ui.hpp"
#include "avatars.hpp"

#include <algorithm>
#include <cmath>
#include <filesystem>
#include <system_error>

namespace fs = std::filesystem;

namespace rk {

namespace {
constexpr float kPickerHintY = 1012.0f;
bool is_on(const std::string& value) { return value == "1" || value == "true" || value == "yes" || value == "on"; }
} // namespace

std::string RomakaseUi::profile_setting(const std::string& scope, const std::string& key) const {
    if (profile_ == kMainProfile) return conf_.get(scope, "", key);
    return conf_.get("profile", "", profile_ + "." + scope + "." + key);
}

void RomakaseUi::save_profile_setting(const std::string& scope, const std::string& key, const std::string& value) {
    if (profile_ == kMainProfile) save_setting(scope, "", key, value);
    else save_setting("profile", "", profile_ + "." + scope + "." + key, value);
}

std::string RomakaseUi::profile_folder(const std::string& id) const { return (fs::path(paths_.profiles_dir) / id).string(); }

std::string RomakaseUi::profile_name() const {
    for (const auto& p : profiles_) {
        if (p.id == profile_) return p.name;
    }
    return {};
}

std::string RomakaseUi::state_path() const {
    return profile_ == kMainProfile ? paths_.state_path : profile_folder(profile_) + "/state.json";
}

// A child cannot leave its profile without the PIN, because the other profiles show all games.
void RomakaseUi::open_profiles() {
    profile_delete_ = false;
    profile_cursor_ = 0;
    for (size_t i = 0; i < profiles_.size(); ++i) {
        if (profiles_[i].id == profile_) profile_cursor_ = static_cast<int>(i);
    }
    if (kids_mode_ && !conf_.get("kids", "", "pin").empty()) open_pin(PinPurpose::Profiles);
    else menu_page_ = MenuPage::Profiles;
}

void RomakaseUi::switch_profile(const std::string& id, double now_sec) {
    flush_state();
    // The profile must be in the file first. A game that starts later reads it there.
    if (!save_setting("profile", "", "active", id == kMainProfile ? "" : id)) return;
    load_settings("");
    close_menu();
    sys_anim_ = 0.0f;
    meta_alpha_ = 0.0f;
    load_state();
    deselect_game();
    toast_text_ = "Profile: " + profile_name();
    toast_until_ = now_sec + 2.5;
}

void RomakaseUi::save_profile_name(std::string name, double now_sec) {
    name.erase(0, name.find_first_not_of(' '));
    name.erase(name.find_last_not_of(' ') + 1);
    if (!profile_renamed_.empty()) {
        if (!name.empty()) save_setting("profile", "", profile_renamed_ + ".name", name);
        profiles_ = load_profiles(conf_);
        return;
    }

    conf_.load(paths_.conf_path);
    std::string list, id;
    for (const auto& p : load_profiles(conf_)) {
        if (p.id != kMainProfile) list += p.id + ",";
    }
    // A folder without a profile can have the saves of a person, so its id stays free.
    std::error_code ec;
    for (int n = 2; id.empty() && n < 1000; ++n) {
        const std::string next = "p" + std::to_string(n);
        if (("," + list).find("," + next + ",") == std::string::npos && !fs::exists(profile_folder(next), ec)) id = next;
    }
    if (id.empty()) return;
    conf_.set("profile", "", "list", list + id);
    if (!name.empty()) conf_.set("profile", "", id + ".name", name);
    if (!save_conf()) return;
    switch_profile(id, now_sec);
    picker_ = Picker::None;
    if (profile_ == id) open_avatars(id, Picker::None);
}

void RomakaseUi::delete_profile(const std::string& id, double now_sec) {
    if (id == kMainProfile || id == profile_ || !valid_profile(id)) return;
    conf_.load(paths_.conf_path);
    std::string list;
    for (const auto& p : load_profiles(conf_)) {
        if (p.id != kMainProfile && p.id != id) list += (list.empty() ? "" : ",") + p.id;
    }
    if (list.empty()) conf_.remove("profile", "", "list");
    else conf_.set("profile", "", "list", list);
    for (const char* key : {".name", ".avatar", ".ui.scheme", ".kids.enabled", ".kids.minutes"}) conf_.remove("profile", "", id + key);
    if (!save_conf()) return;
    profiles_ = load_profiles(conf_);
    profile_cursor_ = std::min(profile_cursor_, static_cast<int>(profiles_.size()) - 1);
    std::error_code ec;
    fs::remove_all(profile_folder(id), ec);
    toast_text_ = ec ? "The saves of the profile are still there." : "The profile is deleted.";
    toast_until_ = now_sec + 2.5;
}

void RomakaseUi::handle_profiles_action(Action act, double now_sec) {
    const auto count = static_cast<int>(profiles_.size());
    const int add_row = profiles_.size() < kMaxProfiles ? count : -1, ask_row = count + (add_row < 0 ? 0 : 1);
    const bool add = profile_cursor_ == add_row, ask = profile_cursor_ == ask_row;
    const Profile current = add || ask ? Profile{} : profiles_[static_cast<size_t>(profile_cursor_)];
    const auto refuse = [&](const char* why) {
        toast_text_ = why;
        toast_until_ = now_sec + 2.5;
        audio_.play_sfx(SfxKind::Back);
    };
    if (profile_delete_) {
        if (act != Action::Accept && act != Action::Back && act != Action::Menu) return;
        profile_delete_ = false;
        audio_.play_sfx(act == Action::Accept ? SfxKind::Accept : SfxKind::Back);
        if (act == Action::Accept) delete_profile(current.id, now_sec);
        return;
    }
    switch (act) {
        case Action::Back: leave_page(); break;
        case Action::Menu: close_menu(); break;
        case Action::Up:
        case Action::Down: {
            const int rows = ask_row + 1;
            profile_cursor_ = (profile_cursor_ + (act == Action::Up ? rows - 1 : 1)) % rows;
            audio_.play_sfx(SfxKind::Move);
            break;
        }
        case Action::Left:
        case Action::Right:
        case Action::Accept:
            if (ask) {
                save_setting("ui", "", "pick_profile", asks_at_start() ? "0" : "");
                audio_.play_sfx(SfxKind::Move);
                break;
            }
            if (act != Action::Accept) break;
            if (!add && current.id == profile_) {
                close_menu();
                break;
            }
            audio_.play_sfx(SfxKind::Accept);
            if (!add) {
                switch_profile(current.id, now_sec);
                break;
            }
            profile_renamed_.clear();
            open_osk(OskPurpose::ProfileName);
            osk_shift_ = true;
            break;
        case Action::ActionY:
            if (add || ask) break;
            audio_.play_sfx(SfxKind::Accept);
            profile_renamed_ = current.id;
            open_osk(OskPurpose::ProfileName);
            osk_text_ = current.name;
            break;
        case Action::Filter:
            if (add || ask) break;
            audio_.play_sfx(SfxKind::Accept);
            open_avatars(current.id, Picker::None);
            break;
        case Action::ActionX:
            if (add || ask) break;
            if (current.id == kMainProfile) refuse("The first profile stays.");
            else if (current.id == profile_) refuse("Open another profile first.");
            else {
                profile_delete_ = true;
                audio_.play_sfx(SfxKind::Move);
            }
            break;
        default:
            break;
    }
}

void RomakaseUi::render_profiles_page(const MenuGeom& g) {
    draw_page_title(g, "Profiles");
    float y = 164.0f;
    const auto row = [&](int index, const std::string& label, const std::string& value) {
        y = draw_page_row(g, y, 66.0f, index == profile_cursor_, label, value) + 8.0f;
    };
    for (size_t i = 0; i < profiles_.size(); ++i) {
        const auto& p = profiles_[i];
        const std::string mode = profile_in_kids_mode(p.id) ? "kids mode" : "";
        const std::string active = p.id == profile_ ? "active" : "";
        draw_avatar(p.avatar, g.text_x(y) - 66.0f, y + 33.0f, 72.0f);
        row(static_cast<int>(i), p.name, mode + (mode.empty() || active.empty() ? "" : ", ") + active);
    }
    int next = static_cast<int>(profiles_.size());
    if (profiles_.size() < kMaxProfiles) row(next++, "Add a profile", ">");
    row(next, "Ask at each start", asks_at_start() ? "On" : "Off");

    y += 16.0f;
    if (profile_delete_) {
        y = draw_page_note(g, y, "Delete " + profiles_[static_cast<size_t>(profile_cursor_)].name +
                                 "? This deletes all saves, save states and favorites of this profile. You cannot get them back.", true);
        return;
    }
    y = draw_page_note(g, y, "Each person has own saves, favorites, play history, colours and kids mode. All profiles have the same games.");
}

std::vector<Hint> RomakaseUi::profiles_hints() const {
    if (profile_delete_) return {{"A", "Delete"}, {"B", "Keep"}};
    const int count = static_cast<int>(profiles_.size());
    if (profile_cursor_ >= count) {
        const bool add = profile_cursor_ == count && profiles_.size() < kMaxProfiles;
        return {{"A", add ? "Add" : "Change"}, {"B", "Back"}};
    }
    const std::string& id = profiles_[static_cast<size_t>(profile_cursor_)].id;
    if (id == kMainProfile || id == profile_) return {{"A", "Play"}, {"Y", "Rename"}, {"SELECT", "Avatar"}, {"B", "Back"}};
    return {{"A", "Play"}, {"Y", "Rename"}, {"X", "Delete"}, {"SELECT", "Avatar"}, {"B", "Back"}};
}

// --- The picker ---

bool RomakaseUi::profile_in_kids_mode(const std::string& id) const {
    return is_on(id == kMainProfile ? conf_.get("kids", "", "enabled") : conf_.get("profile", "", id + ".kids.enabled"));
}

bool RomakaseUi::asks_at_start() const { return conf_.get("ui", "", "pick_profile") != "0"; }

bool RomakaseUi::profile_needs_pin(const std::string& id) const {
    return kids_mode_ && !conf_.get("kids", "", "pin").empty() && id != profile_ && (id.empty() || !profile_in_kids_mode(id));
}

void RomakaseUi::open_picker(bool always) {
    if (welcome_open_ || (!always && !asks_at_start())) return;
    picker_ = Picker::Profile;
    profile_cursor_ = 0;
    for (size_t i = 0; i < profiles_.size(); ++i) {
        if (profiles_[i].id == profile_) profile_cursor_ = static_cast<int>(i);
    }
}

void RomakaseUi::choose_profile(double now_sec, bool pin_ok) {
    const bool add = profile_cursor_ >= static_cast<int>(profiles_.size());
    const std::string id = add ? "" : profiles_[static_cast<size_t>(profile_cursor_)].id;
    if (!pin_ok && profile_needs_pin(id)) {
        open_menu();
        open_pin(PinPurpose::Picker);
        return;
    }
    if (add) {
        open_menu();
        profile_renamed_.clear();
        open_osk(OskPurpose::ProfileName);
        osk_shift_ = true;
        return;
    }
    if (id == profile_) audio_.play_sfx(SfxKind::Accept);
    else switch_profile(id, now_sec);
    if (id != profile_) return; // romakase.conf did not save
    picker_ = Picker::None;
    menu_anim_ = 0.0f;
}

void RomakaseUi::handle_picker_action(Action act, double now_sec) {
    const int count = static_cast<int>(profiles_.size());
    const int tiles = count + (profiles_.size() < kMaxProfiles ? 1 : 0);
    const int columns = tiles <= 4 ? tiles : (tiles + 1) / 2;
    int next = profile_cursor_;
    switch (act) {
        case Action::Left: next = wrap_index(next - 1, tiles); break;
        case Action::Right: next = wrap_index(next + 1, tiles); break;
        case Action::Up:
        case Action::Down:
            if (tiles > columns) next = std::min(next < columns ? next + columns : next - columns, tiles - 1);
            break;
        case Action::Accept:
            choose_profile(now_sec, false);
            return;
        case Action::ActionY: {
            if (next >= count) return;
            const std::string id = profiles_[static_cast<size_t>(next)].id;
            if (profile_needs_pin(id)) {
                toast_text_ = "Only a parent changes this profile.";
                toast_until_ = now_sec + 2.5;
                audio_.play_sfx(SfxKind::Back);
                return;
            }
            audio_.play_sfx(SfxKind::Accept);
            open_avatars(id, Picker::Profile);
            return;
        }
        default: return;
    }
    if (next == profile_cursor_) return;
    profile_cursor_ = next;
    audio_.play_sfx(SfxKind::Move);
}

void RomakaseUi::open_avatars(const std::string& id, Picker back) {
    avatar_profile_ = id;
    avatar_back_ = back;
    avatar_cursor_ = 0;
    for (const auto& p : profiles_) {
        if (p.id == id) avatar_cursor_ = p.avatar;
    }
    picker_ = Picker::Avatar;
}

void RomakaseUi::handle_avatar_action(Action act) {
    int next = avatar_cursor_;
    switch (act) {
        case Action::Left: next = wrap_index(next - 1, kAvatarCount); break;
        case Action::Right: next = wrap_index(next + 1, kAvatarCount); break;
        case Action::Up: next = wrap_index(next - kAvatarColumns, kAvatarCount); break;
        case Action::Down: next = wrap_index(next + kAvatarColumns, kAvatarCount); break;
        case Action::Accept:
        case Action::Back:
        case Action::Menu:
            if (act == Action::Accept) {
                save_setting("profile", "", avatar_profile_ + ".avatar", std::string(kAvatars[avatar_cursor_]));
                profiles_ = load_profiles(conf_);
            }
            picker_ = avatar_back_;
            if (!menu_open_) menu_anim_ = 0.0f;
            audio_.play_sfx(act == Action::Accept ? SfxKind::Accept : SfxKind::Back);
            return;
        default: return;
    }
    avatar_cursor_ = next;
    audio_.play_sfx(SfxKind::Move);
}

// Each pixel of an avatar covers the same number of whole display pixels.
void RomakaseUi::draw_avatar(int avatar, float cx, float cy, float size) {
    const Texture sheet = textures_.get_async(scene_path("avatars"), true, true);
    if (!sheet.id) return;
    const float scale = renderer_.dpi_scale();
    const float px = std::max(1.0f, std::floor(size * scale / kAvatarPixels)) * kAvatarPixels / scale;
    const float x = std::round((cx - px * 0.5f) * scale) / scale, y = std::round((cy - px * 0.5f) * scale) / scale;
    const float w = static_cast<float>(kAvatarPixels) / sheet.width, h = static_cast<float>(kAvatarPixels) / sheet.height;
    const float u = static_cast<float>(avatar % kAvatarColumns) * w, v = static_cast<float>(avatar / kAvatarColumns) * h;
    renderer_.draw_texture(sheet.id, x, y, px, px, {1, 1, 1, 1}, u, v, u + w, v + h);
}

void RomakaseUi::render_picker() {
    const Scheme& sc = scheme();
    const float vw = renderer_.vw();
    const int count = static_cast<int>(profiles_.size());
    const int tiles = count + (profiles_.size() < kMaxProfiles ? 1 : 0);
    const int rows = tiles <= 4 ? 1 : 2, columns = rows == 1 ? tiles : (tiles + 1) / 2;
    fonts_.draw_text(renderer_, FontWeight::Display, 135, "Who plays?", vw * 0.5f, 118.0f, sc.bright_fg, TextAlign::Center);

    const float card_h = rows == 1 ? 390.0f : 236.0f, row_pitch = rows == 1 ? 0.0f : 370.0f;
    const float pitch = std::min(rows == 1 ? 430.0f : 380.0f, (vw - 170.0f) / columns);
    const float card_w = std::min(card_h * 0.92f, pitch - 34.0f);
    const float top = rows == 1 ? 500.0f : 336.0f;
    for (int i = 0; i < tiles; ++i) {
        const int row = i / columns, in_row = std::min(columns, tiles - row * columns);
        const float cx = vw * 0.5f + (static_cast<float>(i - row * columns) - (in_row - 1) * 0.5f) * pitch;
        const float cy = top + row * row_pitch;
        const bool on = i == profile_cursor_, add = i >= count;
        const float grow = on ? 24.0f : 0.0f;
        const Color fill = on ? sc.accent : sc.selection;
        renderer_.draw_parallelogram(0, 0, 0, cx, cy, card_w + grow, card_h + grow, 0, 0, 1, 1, 1, 0, fill, fill);
        const float name_y = cy + card_h * 0.5f + (rows == 1 ? 72.0f : 52.0f);
        const float size = rows == 1 ? 66.0f : 54.0f;
        if (add) {
            const float arm = card_h * 0.36f, line = arm * 0.2f;
            const Color ink = on ? sc.bg : sc.fg;
            renderer_.draw_rect(cx - arm * 0.5f, cy - line * 0.5f, arm, line, ink);
            renderer_.draw_rect(cx - line * 0.5f, cy - arm * 0.5f, line, arm, ink);
        } else {
            draw_avatar(profiles_[static_cast<size_t>(i)].avatar, cx, cy, std::min(card_h, card_w * 1.05f) * (on ? 0.92f : 0.78f));
        }
        const std::string name = add ? "New" : profiles_[static_cast<size_t>(i)].name;
        fonts_.draw_text(renderer_, FontWeight::Display, fonts_.fit_display(size, 30, name, pitch - 20.0f), name, cx, name_y,
                         on ? sc.bright_fg : sc.fg, TextAlign::Center, pitch - 20.0f);
        if (rows == 1 && profile_needs_pin(add ? "" : profiles_[static_cast<size_t>(i)].id)) {
            fonts_.draw_text(renderer_, FontWeight::Display, 45, "PIN", cx, name_y + 62.0f, sc.accent, TextAlign::Center);
        }
    }
}

void RomakaseUi::render_avatars() {
    const Scheme& sc = scheme();
    const float vw = renderer_.vw();
    constexpr int rows = kAvatarCount / kAvatarColumns;
    std::string name;
    for (const auto& p : profiles_) {
        if (p.id == avatar_profile_) name = p.name;
    }
    fonts_.draw_text(renderer_, FontWeight::Display, 81, "Avatar for " + name, vw * 0.5f, 74.0f, sc.bright_fg, TextAlign::Center, vw - 80.0f);

    const float pitch_x = std::min(178.0f, (vw - 40.0f) / kAvatarColumns), pitch_y = 162.0f;
    const float left = vw * 0.5f - (kAvatarColumns - 1) * 0.5f * pitch_x, top = 212.0f;
    static_assert(rows == 5);
    const auto place = [&](int i, float size) {
        draw_avatar(i, left + (i % kAvatarColumns) * pitch_x, top + (i / kAvatarColumns) * pitch_y, size);
    };
    const float sx = left + (avatar_cursor_ % kAvatarColumns) * pitch_x, sy = top + (avatar_cursor_ / kAvatarColumns) * pitch_y;
    renderer_.draw_parallelogram(0, 0, 0, sx, sy, pitch_x - 8.0f, 168.0f, 0, 0, 1, 1, 1, 0, sc.accent, sc.accent);
    for (int i = 0; i < kAvatarCount; ++i) place(i, 146.0f);
}

void RomakaseUi::render_picker_hints() {
    const float vw = renderer_.vw(), x = vw < kWideMin ? 54.0f : 64.0f;
    const bool pad = controller_count_ > 0;
    std::vector<Hint> hints;
    if (picker_ == Picker::Avatar) hints = {{pad ? "A" : "ENTER", "Use"}, {pad ? "B" : "BACKSPACE", "Keep the old one"}};
    else if (profile_cursor_ >= static_cast<int>(profiles_.size())) hints = {{pad ? "A" : "ENTER", "Add a profile"}};
    else hints = {{pad ? "A" : "ENTER", "Play"}, {pad ? "Y" : "S", "Avatar"}};
    draw_hint_row(renderer_, fonts_, scheme(), hints, x, kPickerHintY, 40, vw - 2 * x);
}

} // namespace rk
