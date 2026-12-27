// The page "Community": the games, the colour schemes and the shaders of the website, with an install and a
// removal for each one.
#include "ui.hpp"

#include <algorithm>
#include <cctype>
#include <filesystem>
#include <system_error>

namespace fs = std::filesystem;

namespace rk {

namespace {

// GitHub tags usually start with a v. The text says "version" already.
std::string version_name(const std::string& tag) {
    return tag.size() > 1 && tag[0] == 'v' && std::isdigit(static_cast<unsigned char>(tag[1])) ? tag.substr(1) : tag;
}

std::string megabytes(std::int64_t bytes) { return std::to_string((bytes + 999999) / 1000000) + " MB"; }

constexpr const char* kSections[] = {"Games", "Colours", "Shaders"};

} // namespace

const CommunityGame* RomakaseUi::selected_community_game() const {
    const auto& games = community_.list.games;
    if (community_.section != Community::Section::Games || games.empty()) return nullptr;
    return &games[static_cast<size_t>(community_.selected)];
}

const CommunityLook* RomakaseUi::selected_community_look() const {
    if (community_.section == Community::Section::Games) return nullptr;
    const auto& looks = community_.section == Community::Section::Schemes ? community_.list.schemes : community_.list.shaders;
    return looks.empty() ? nullptr : &looks[static_cast<size_t>(community_.selected)];
}

void RomakaseUi::change_community_section(int delta) {
    community_.section = static_cast<Community::Section>((static_cast<int>(community_.section) + delta + 3) % 3);
    community_.selected = 0;
    community_.shown_cover.clear();
    game_anim_ = 0.0f;
    meta_alpha_ = 0.0f;
    audio_.play_sfx(SfxKind::Move);
}

// The number of a colour scheme changes with the files, so the active one is found again by its id.
void RomakaseUi::reload_schemes(const std::string& active) {
    load_user_schemes(paths_.schemes_dir);
    scheme_idx_ = find_scheme_index(active);
}

void RomakaseUi::handle_look_action(Action act, double now_sec) {
    using State = CommunityGame::State;
    const CommunityLook* look = selected_community_look();
    if (!look) return;
    const bool colours = look->kind == CommunityLook::Kind::Scheme;
    const std::string active = all_schemes()[static_cast<size_t>(scheme_idx_)].id;
    const std::string id = look->id, name = look->name;
    std::string text;
    if (act == Action::Accept) {
        if (look->state == State::Installed && (!colours || active == id)) return;
        text = look->state == State::Installed ? "" : install_community_look(paths_, *look);
        if (text.empty()) {
            text = colours ? name + " is your colour scheme now." : "Select " + id + " under Shader in the settings.";
            if (colours) {
                reload_schemes(id);
                save_profile_setting("ui", "scheme", id);
            }
        }
    } else {
        if (look->state == State::New) return;
        text = remove_community_look(paths_, *look);
        if (text.empty()) {
            text = name + " is removed.";
            if (colours && active == id) save_profile_setting("ui", "scheme", "");
            if (colours) reload_schemes(active == id ? saved_scheme() : active);
        }
    }
    mark_community_looks(paths_, community_.list);
    toast_text_ = text;
    toast_until_ = now_sec + 4.0;
    audio_.play_sfx(act == Action::Accept ? SfxKind::Accept : SfxKind::Back);
}

void RomakaseUi::open_community() {
    community_worker_ = {}; // ends an earlier download
    {
        std::lock_guard lock(async_mutex_);
        pending_community_.reset();
    }
    menu_open_ = false;
    community_ = {};
    community_.open = community_.loading = true;
    game_anim_ = 0.0f;
    meta_alpha_ = 0.0f;
    audio_.play_sfx(SfxKind::Accept);
    community_worker_ = std::jthread([this](std::stop_token stop) {
        const CommunityList list = fetch_community_games(paths_, stop);
        {
            std::lock_guard lock(async_mutex_);
            pending_community_ = list;
        }
        fetch_community_covers(paths_, list, stop); // the page shows each cover when it arrives
    });
}

void RomakaseUi::open_community_for_screenshot() {
    community_ = {};
    community_.open = true;
    community_.list = fetch_community_games(paths_, {});
    fetch_community_covers(paths_, community_.list, {});
    if (const auto* game = selected_community_game()) textures_.get_sync(game->cover_path, false);
    for (const auto& shader : community_.list.shaders) textures_.get_sync(shader.cover_path, false);
    textures_.get_sync(scene_path("sushi-bar"), true, true);
}

void RomakaseUi::close_community() {
    community_worker_.request_stop();
    community_ = {};
    game_anim_ = 0.0f;
    meta_alpha_ = 0.0f;
}

void RomakaseUi::start_community_install(const CommunityGame& game) {
    installing_ = game;
    install_worker_ = std::jthread([this, game](std::stop_token stop) {
        std::string error = install_community_game(paths_, game, stop);
        std::lock_guard lock(async_mutex_);
        pending_install_ = std::move(error);
    });
}

void RomakaseUi::poll_community(double now_sec) {
    std::optional<CommunityList> list;
    std::optional<std::string> result;
    {
        std::lock_guard lock(async_mutex_);
        list.swap(pending_community_);
        result.swap(pending_install_);
    }
    if (list && community_.open) {
        community_.list = std::move(*list);
        community_.loading = false;
        meta_alpha_ = 0.0f;
    }
    if (!result) return;
    toast_text_ = result->empty() ? installing_->name + " is in the Romakase section now." : *result;
    toast_until_ = now_sec + 5.0;
    if (result->empty()) library_note_ = toast_text_; // the library sees the new file a moment later
    installing_.reset();
    mark_community_games(paths_, community_.list.games);
}

bool RomakaseUi::handle_community_action(Action act, double now_sec, LaunchRequest* out_launch) {
    using Confirm = Community::Confirm;
    using State = CommunityGame::State;
    const CommunityGame* game = selected_community_game();

    if (community_.confirm != Confirm::None) {
        if (act != Action::Accept && act != Action::Back) return false;
        const Confirm question = community_.confirm;
        community_.confirm = Confirm::None;
        audio_.play_sfx(act == Action::Accept ? SfxKind::Accept : SfxKind::Back);
        if (act == Action::Back) return false;
        if (question == Confirm::Install) {
            start_community_install(*game);
            return false;
        }
        const std::string error = remove_community_game(paths_, game->id);
        toast_text_ = error.empty() ? game->name + " is removed." : error;
        toast_until_ = now_sec + 3.0;
        if (error.empty()) library_note_ = toast_text_;
        mark_community_games(paths_, community_.list.games);
        return false;
    }

    const int count = static_cast<int>(community_.section == Community::Section::Games     ? community_.list.games.size()
                                       : community_.section == Community::Section::Schemes ? community_.list.schemes.size()
                                                                                           : community_.list.shaders.size());
    const auto select = [&](int index, float slide) {
        if (index == community_.selected) return;
        community_.selected = index;
        game_anim_ = std::clamp(game_anim_ + slide, -2.5f, 2.5f);
        meta_alpha_ = 0.0f;
        audio_.play_sfx(SfxKind::Move);
    };
    switch (act) {
        case Action::Back:
            close_community();
            audio_.play_sfx(SfxKind::Back);
            break;
        case Action::Menu:
            close_community();
            open_menu();
            break;
        case Action::Up:
            if (count > 0) select((community_.selected + count - 1) % count, -1.0f);
            break;
        case Action::Down:
            if (count > 0) select((community_.selected + 1) % count, 1.0f);
            break;
        case Action::PagePrev:
        case Action::PageNext:
            if (count > 0) select(std::clamp(community_.selected + (act == Action::PagePrev ? -kListRows : kListRows), 0, count - 1), 0.0f);
            break;
        case Action::Left:
        case Action::Right:
            if (!community_.loading && community_.list.error.empty()) change_community_section(act == Action::Left ? -1 : 1);
            break;
        case Action::Accept:
            if (!community_.list.error.empty()) {
                open_community();
            } else if (selected_community_look()) {
                handle_look_action(act, now_sec);
            } else if (game && installing_) {
                toast_text_ = "Wait until " + installing_->name + " is installed.";
                toast_until_ = now_sec + 2.5;
                audio_.play_sfx(SfxKind::Back);
            } else if (game && game->state == State::Installed) {
                for (size_t s = 0; s < systems_.size(); ++s) {
                    if (systems_[s].def.id != "romakase") continue;
                    const auto& games = systems_[s].games;
                    const auto it = std::find_if(games.begin(), games.end(),
                                                 [&](const GameEntry& g) { return g.filename == game->id + ".love"; });
                    if (it == games.end() || !out_launch) break;
                    close_community();
                    launch_game(static_cast<int>(s), static_cast<int>(it - games.begin()), *out_launch);
                    return true;
                }
            } else if (game) {
                community_.confirm = Confirm::Install;
                toast_until_ = 0.0; // a toast covers the question
                if (!encode_qr_code(game->repo, community_.qr)) community_.qr = {};
                audio_.play_sfx(SfxKind::Accept);
            }
            break;
        case Action::ActionX:
            if (selected_community_look()) handle_look_action(act, now_sec);
            if (!game || game->state == State::New || installing_) break;
            community_.confirm = Confirm::Remove;
            toast_until_ = 0.0;
            audio_.play_sfx(SfxKind::Accept);
            break;
        default:
            break;
    }
    return false;
}

void RomakaseUi::render_community_view() {
    using State = CommunityGame::State;
    const auto& games = community_.list.games;
    const CommunityGame* game = selected_community_game();
    const CommunityLook* look = selected_community_look();
    const auto& looks = community_.section == Community::Section::Schemes ? community_.list.schemes : community_.list.shaders;

    Texture shot;
    if (game || (look && look->kind == CommunityLook::Kind::Shader)) {
        // A cover can still be on its way. The cache of textures does not try a file two times.
        const auto cover = [&](const std::string& path, bool first) {
            std::error_code ec;
            return !path.empty() && fs::exists(path, ec) ? textures_.get_async(path, false, false, first) : Texture{};
        };
        const std::string& path = game ? game->cover_path : look->cover_path;
        const size_t n = game ? games.size() : looks.size(), at = static_cast<size_t>(community_.selected);
        shot = cover(path, true);
        for (const size_t near : {(at + 1) % n, (at + n - 1) % n}) cover(game ? games[near].cover_path : looks[near].cover_path, false);
        if (shot.id) community_.shown_cover = path;
        else if (textures_.has_pending() && !community_.shown_cover.empty()) shot = textures_.get_async(community_.shown_cover, false);
    }
    // The row of systems has no place here, so the list runs to the edge of the screen.
    render_art(shot, "sushi-bar", 0.49f, renderer_.vw() >= kWideMin ? 656.0f : 837.0f);

    ListPanels panels;
    const auto section = static_cast<size_t>(community_.section);
    const bool list_of_games = community_.section == Community::Section::Games;
    panels.header = community_.loading || !community_.list.error.empty() ? "Community" : kSections[section];
    panels.selected = community_.selected;
    panels.count = static_cast<int>(list_of_games ? games.size() : looks.size());
    panels.row = [&](int i) {
        const auto at = static_cast<size_t>(i);
        const State state = list_of_games ? games[at].state : looks[at].state;
        return ListRow{list_of_games ? games[at].name : looks[at].name,
                       state == State::Installed ? RowMark::Check : state == State::Update ? RowMark::Down : RowMark::None, {}};
    };
    float progress = -1.0f;
    if (game) {
        panels.title = game->name;
        panels.facts = game->genre + ", " + game->players + (game->players == "1" ? " player" : " players");
        panels.desc = game->desc;
        const std::string version = version_name(game->version);
        if (installing_ && installing_->id == game->id) {
            progress = static_cast<float>(community_download_size(paths_)) / static_cast<float>(game->size);
            panels.note = "Installing, " + std::to_string(static_cast<int>(std::min(progress, 1.0f) * 100.0f)) + "%";
        } else if (renderer_.vw() < kWideMin && game->state != State::Update) {
            // A compact screen needs this line for the description. The question before an install has the version.
        } else if (game->state == State::Installed) {
            panels.note = "Installed, version " + version + ", by " + game->author;
        } else {
            panels.note = (game->state == State::Update ? "New version " : "Version ") + version + ", " + megabytes(game->size) +
                          ", by " + game->author;
        }
    } else if (look) {
        const bool colours = look->kind == CommunityLook::Kind::Scheme;
        panels.title = look->name;
        panels.facts = "by " + look->author;
        panels.desc = look->desc;
        if (look->state == State::Update) panels.note = "A new version is here.";
        else if (colours && all_schemes()[static_cast<size_t>(scheme_idx_)].id == look->id) panels.note = "Your colour scheme";
        else if (look->state == State::Installed) panels.note = colours ? "Installed" : "Installed as " + look->id;
    } else if (community_.loading) {
        panels.title = "Loading";
        panels.desc = "The list comes from the website.";
    } else if (!community_.list.error.empty()) {
        panels.title = "No list";
        panels.desc = community_.list.error;
    } else {
        panels.title = list_of_games ? "No games yet" : community_.section == Community::Section::Schemes ? "No colours yet" : "No shaders yet";
        panels.desc = "Nobody has shared one yet. The website shows how to share yours.";
    }
    draw_list_panels(panels);
    if (progress >= 0.0f) draw_list_progress(progress);
}

void RomakaseUi::render_community_confirm() {
    using Confirm = Community::Confirm;
    const CommunityGame* game = selected_community_game();
    if (community_.confirm == Confirm::None || !game) return;
    const Scheme& sc = scheme();
    const float vw = renderer_.vw();
    const bool install = community_.confirm == Confirm::Install;
    const bool code = install && community_.qr.size > 0;

    constexpr float pad = 44.0f, qr = 320.0f;
    const float box_w = std::min(1240.0f, vw - 60.0f), box_h = install ? 580.0f : 250.0f;
    const float x = (vw - box_w) * 0.5f, y0 = (GlRenderer::VH - box_h) * 0.5f - 30.0f;
    const float text_w = box_w - 2 * pad - (code ? qr + pad : 0.0f);
    renderer_.draw_rect(0, 0, vw, GlRenderer::VH, sc.bg.with_alpha(0.78f));
    renderer_.draw_rect(x, y0, box_w, box_h, sc.bg);
    renderer_.draw_rect_outline(x, y0, box_w, box_h, 3.0f, sc.accent);

    float y = y0 + 64.0f;
    const bool update = game->state == CommunityGame::State::Update;
    const std::string title = (!install ? "Remove " : update ? "Update " : "Install ") + game->name + "?";
    fonts_.draw_text(renderer_, FontWeight::Display, fonts_.fit_display(81, 54, title, box_w - 2 * pad), title, x + pad, y,
                     sc.bright_fg, TextAlign::Left, box_w - 2 * pad);
    y += 28.0f;
    const auto text = [&](const std::string& s, FontWeight weight, const Color& ink) {
        y += 14.0f;
        const float line_h = 34.0f + 8.0f * fonts_.readability_boost();
        for (const auto& line : fonts_.wrap(weight, 25, s, text_w, 5)) {
            y += line_h;
            fonts_.draw_text(renderer_, weight, 25, line, x + pad, y, ink, TextAlign::Left, text_w);
        }
    };
    if (!install) {
        text("The game leaves this device. Its saves stay.", FontWeight::Regular, sc.fg);
        return;
    }
    text("Install it at your own risk.", FontWeight::Bold, sc.bright_fg);
    text("A player made this game. RomakaseOS does not check it. The game can read, change and delete your games, saves and settings.",
         FontWeight::Regular, sc.fg);
    // A long address continues on a second line, because the player must see all of it.
    std::string page = game->repo.substr(game->repo.find("//") + 2);
    if (fonts_.measure_width(FontWeight::Bold, 25, page) > text_w) page.insert(page.rfind('/') + 1, " ");
    text(page, FontWeight::Bold, sc.accent);
    text("Version " + version_name(game->version) + ", " + game->date + ", " + megabytes(game->size), FontWeight::Regular, sc.fg);
    if (!code) return;
    const float qr_x = x + box_w - pad - qr * 0.5f;
    render_qr_box(community_.qr, qr_x, y0 + 140.0f + qr * 0.5f, qr);
    fonts_.draw_text(renderer_, FontWeight::Regular, 24, "Read more on GitHub", qr_x, y0 + 500.0f, sc.fg, TextAlign::Center, qr + pad);
}

void RomakaseUi::render_community_hints() {
    using Confirm = Community::Confirm;
    using State = CommunityGame::State;
    const CommunityGame* game = selected_community_game();
    const CommunityLook* look = selected_community_look();
    const Hint back{"B", "Back"}, remove{"X", "Remove"}, next{"→", kSections[(static_cast<size_t>(community_.section) + 1) % 3]};
    if (community_.confirm != Confirm::None) {
        const bool update = game && game->state == State::Update;
        draw_list_hints({{"A", community_.confirm == Confirm::Remove ? "Remove" : update ? "Update" : "Install"}, {"B", "Cancel"}});
    } else if (!community_.list.error.empty()) {
        draw_list_hints({{"A", "Try again"}, back});
    } else if (community_.loading) {
        draw_list_hints({back});
    } else if (look) {
        const bool colours = look->kind == CommunityLook::Kind::Scheme;
        const bool used = colours && all_schemes()[static_cast<size_t>(scheme_idx_)].id == look->id;
        if (look->state == State::New) draw_list_hints({{"A", colours ? "Use" : "Install"}, back, next});
        else if (look->state == State::Update) draw_list_hints({{"A", "Update"}, remove, next, back});
        else if (colours && !used) draw_list_hints({{"A", "Use"}, remove, next, back});
        else draw_list_hints({remove, next, back});
    } else if (!game || installing_) {
        draw_list_hints({back, next});
    } else if (game->state == State::New) {
        draw_list_hints({{"A", "Install"}, back, next});
    } else {
        draw_list_hints({{"A", game->state == State::Update ? "Update" : "Play"}, remove, next, back});
    }
}

} // namespace rk
