// The page "Profiles": one profile for each person, with own saves, play history, favorites and colours.
#include "ui.hpp"

#include <algorithm>
#include <filesystem>
#include <system_error>

namespace fs = std::filesystem;

namespace rk {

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
    view_ = ViewMode::System;
    favorites_only_ = false;
    sys_anim_ = 0.0f;
    meta_alpha_ = 0.0f;
    load_state();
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
    if (save_conf()) switch_profile(id, now_sec);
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
    for (const char* key : {".name", ".ui.scheme", ".kids.enabled", ".kids.minutes"}) conf_.remove("profile", "", id + key);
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
    const bool add = profile_cursor_ >= count;
    const Profile current = add ? Profile{} : profiles_[static_cast<size_t>(profile_cursor_)];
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
            const int rows = count + (profiles_.size() < kMaxProfiles ? 1 : 0);
            profile_cursor_ = (profile_cursor_ + (act == Action::Up ? rows - 1 : 1)) % rows;
            audio_.play_sfx(SfxKind::Move);
            break;
        }
        case Action::Accept:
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
            if (add) break;
            audio_.play_sfx(SfxKind::Accept);
            profile_renamed_ = current.id;
            open_osk(OskPurpose::ProfileName);
            osk_text_ = current.name;
            break;
        case Action::ActionX:
            if (add) break;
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

void RomakaseUi::render_profiles_page(float panel_x, float panel_w) {
    const Scheme& sc = scheme();
    const float left = panel_x + 36.0f, width = panel_w - 72.0f;
    fonts_.draw_text(renderer_, FontWeight::Bold, 32, "Profiles", left, 44.0f, sc.bright_fg);
    renderer_.draw_rect(panel_x + 2, 88.0f, panel_w - 2, 2, sc.muted);

    constexpr float kRowH = 54.0f;
    float y = 104.0f;
    const auto row = [&](int index, const std::string& label, const std::string& value) {
        const bool focused = index == profile_cursor_;
        if (focused) draw_menu_focus(panel_x, y, panel_w, kRowH);
        const Color ink = focused ? sc.bright_fg : sc.fg;
        fonts_.draw_text(renderer_, focused ? FontWeight::Bold : FontWeight::Regular, 25, label, left, y + kRowH / 2, ink);
        fonts_.draw_text(renderer_, FontWeight::Medium, 24, value, left + width, y + kRowH / 2, ink, TextAlign::Right);
        y += kRowH;
    };
    for (size_t i = 0; i < profiles_.size(); ++i) {
        const auto& p = profiles_[i];
        const std::string kids = conf_.get(p.id == kMainProfile ? "kids" : "profile", "",
                                           p.id == kMainProfile ? "enabled" : p.id + ".kids.enabled");
        const std::string mode = kids == "1" || kids == "true" || kids == "yes" || kids == "on" ? "kids mode" : "";
        const std::string active = p.id == profile_ ? "active" : "";
        row(static_cast<int>(i), p.name, mode + (mode.empty() || active.empty() ? "" : ", ") + active);
    }
    if (profiles_.size() < kMaxProfiles) row(static_cast<int>(profiles_.size()), "Add a profile", ">");

    y += 20.0f;
    renderer_.draw_rect(left, y, width, 2, sc.muted);
    y += 4.0f;
    std::vector<std::string> texts = {"Each person has own saves, favorites, play history and colours.",
                                      "Kids mode and its play time are also different for each profile.",
                                      "All profiles have the same games and settings."};
    if (profile_delete_) {
        texts = {"Delete " + profiles_[static_cast<size_t>(profile_cursor_)].name + "?",
                 "This deletes all saves, save states and favorites of this profile. You cannot get them back."};
    }
    for (const auto& text : texts) {
        const bool question = profile_delete_ && &text == &texts.front();
        for (const auto& line : fonts_.wrap(question ? FontWeight::Bold : FontWeight::Regular, 24, text, width, 5)) {
            y += 40.0f;
            fonts_.draw_text(renderer_, question ? FontWeight::Bold : FontWeight::Regular, 24, line, left, y,
                             profile_delete_ ? sc.bright_fg : sc.fg);
        }
        y += 14.0f;
    }
}

void RomakaseUi::render_profiles_hints(float x, float y) {
    if (profile_delete_) {
        x = draw_hint_pill(x, y, "A", "Delete");
        draw_hint_pill(x, y, "B", "Keep");
        return;
    }
    x = draw_hint_pill(x, y, "↑↓", "Move");
    if (profile_cursor_ >= static_cast<int>(profiles_.size())) {
        x = draw_hint_pill(x, y, "A", "Add");
    } else {
        const std::string& id = profiles_[static_cast<size_t>(profile_cursor_)].id;
        x = draw_hint_pill(x, y, "A", "Play");
        x = draw_hint_pill(x, y, "Y", "Rename");
        if (id != kMainProfile && id != profile_) x = draw_hint_pill(x, y, "X", "Delete");
    }
    draw_hint_pill(x, y, "B", "Back");
}

} // namespace rk
