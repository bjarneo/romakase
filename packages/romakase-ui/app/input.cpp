#include "input.hpp"

#include <algorithm>
#include <cstdlib>
#include <cstring>

namespace rk {

InputManager::InputManager() {
    if (const char* v = std::getenv("ROMAKASE_SWAP_AB")) {
        swap_ab_ = (std::strcmp(v, "1") == 0 || std::strcmp(v, "true") == 0 ||
                    std::strcmp(v, "yes") == 0 || std::strcmp(v, "on") == 0);
    }
}

InputManager::~InputManager() {
    close_controllers();
}

void InputManager::open_controllers() {
    int n = SDL_NumJoysticks();
    for (int i = 0; i < n; ++i) {
        if (!SDL_IsGameController(i)) continue;
        SDL_GameController* gc = SDL_GameControllerOpen(i);
        if (!gc) continue;
        SDL_Joystick* joy = SDL_GameControllerGetJoystick(gc);
        SDL_JoystickID id = SDL_JoystickInstanceID(joy);
        if (controllers_.count(id)) {
            SDL_GameControllerClose(gc);
        } else {
            controllers_[id] = gc;
        }
    }
}

bool InputManager::is_button_down() const {
    SDL_PumpEvents();
    int keys = 0;
    const Uint8* key = SDL_GetKeyboardState(&keys);
    if (std::any_of(key, key + keys, [](Uint8 down) { return down != 0; })) return true;
    for (const auto& [id, gc] : controllers_) {
        for (int b = 0; b < SDL_CONTROLLER_BUTTON_MAX; ++b) {
            if (SDL_GameControllerGetButton(gc, static_cast<SDL_GameControllerButton>(b))) return true;
        }
    }
    return false;
}

void InputManager::close_controllers() {
    for (auto& [id, gc] : controllers_) {
        if (gc) SDL_GameControllerClose(gc);
    }
    controllers_.clear();
    for (bool& b : dir_held_) b = false;
    active_dir_ = Dir::None;
    axis_left_ = axis_right_ = axis_up_ = axis_down_ = false;
}

void InputManager::flush() {
    SDL_PumpEvents();
    SDL_FlushEvents(SDL_FIRSTEVENT, SDL_LASTEVENT);
    for (bool& b : dir_held_) b = false;
    active_dir_ = Dir::None;
    axis_left_ = axis_right_ = axis_up_ = axis_down_ = false;
}

Action InputManager::dir_to_action(Dir d) {
    switch (d) {
        case Dir::Left:  return Action::Left;
        case Dir::Right: return Action::Right;
        case Dir::Up:    return Action::Up;
        case Dir::Down:  return Action::Down;
        default:         return Action::None;
    }
}

void InputManager::set_dir_held(Dir dir, bool held, double now, std::vector<Action>& out) {
    int idx = static_cast<int>(dir);
    if (held == dir_held_[idx]) return;
    dir_held_[idx] = held;
    if (held) {
        active_dir_ = dir;
        hold_start_ = now;
        next_repeat_ = now + 0.28;
        repeat_count_ = 0;
        out.push_back(dir_to_action(dir));
    } else if (active_dir_ == dir) {
        active_dir_ = Dir::None;
        for (int i = 1; i <= 4; ++i) {
            if (dir_held_[i]) {
                active_dir_ = static_cast<Dir>(i);
                hold_start_ = now;
                next_repeat_ = now + 0.28;
                repeat_count_ = 0;
                break;
            }
        }
    }
}

void InputManager::set_text_mode(bool on) {
    if (on == text_mode_) return;
    text_mode_ = on;
    if (on) SDL_StartTextInput();
    else SDL_StopTextInput();
}

// Handles a key press in text mode. Returns false for keys that keep their normal action.
bool InputManager::type_key(const SDL_KeyboardEvent& key, std::vector<Action>& out) {
    switch (key.keysym.sym) {
        case SDLK_LEFT:
        case SDLK_RIGHT:
        case SDLK_UP:
        case SDLK_DOWN:
        case SDLK_ESCAPE:
            return false;
        case SDLK_BACKSPACE:
            typed_ += '\b';
            return true;
        case SDLK_RETURN:
        case SDLK_KP_ENTER:
            if (!key.repeat) typed_ += '\n';
            return true;
        case SDLK_TAB:
            if (!key.repeat) out.push_back(Action::Filter);
            return true;
        default:
            return true; // SDL_TEXTINPUT brings the character.
    }
}

bool InputManager::poll(double now_seconds, std::vector<Action>& out_actions) {
    out_actions.clear();
    typed_.clear();
    bool activity = false;
    SDL_Event ev;
    constexpr int kDeadzone = 15000;

    while (SDL_PollEvent(&ev)) {
        switch (ev.type) {
            case SDL_QUIT:
                out_actions.push_back(Action::Quit);
                return true;

            case SDL_CONTROLLERDEVICEADDED: {
                int idx = ev.cdevice.which;
                if (SDL_IsGameController(idx)) {
                    SDL_GameController* gc = SDL_GameControllerOpen(idx);
                    if (gc) {
                        SDL_JoystickID id = SDL_JoystickInstanceID(SDL_GameControllerGetJoystick(gc));
                        controllers_[id] = gc;
                    }
                }
                break;
            }
            case SDL_CONTROLLERDEVICEREMOVED: {
                auto it = controllers_.find(ev.cdevice.which);
                if (it != controllers_.end()) {
                    if (it->second) SDL_GameControllerClose(it->second);
                    controllers_.erase(it);
                }
                break;
            }

            case SDL_CONTROLLERBUTTONDOWN:
                activity = true;
                switch (ev.cbutton.button) {
                    case SDL_CONTROLLER_BUTTON_DPAD_LEFT:  set_dir_held(Dir::Left, true, now_seconds, out_actions); break;
                    case SDL_CONTROLLER_BUTTON_DPAD_RIGHT: set_dir_held(Dir::Right, true, now_seconds, out_actions); break;
                    case SDL_CONTROLLER_BUTTON_DPAD_UP:    set_dir_held(Dir::Up, true, now_seconds, out_actions); break;
                    case SDL_CONTROLLER_BUTTON_DPAD_DOWN:  set_dir_held(Dir::Down, true, now_seconds, out_actions); break;
                    case SDL_CONTROLLER_BUTTON_A:          out_actions.push_back(swap_ab_ ? Action::Back : Action::Accept); break;
                    case SDL_CONTROLLER_BUTTON_B:          out_actions.push_back(swap_ab_ ? Action::Accept : Action::Back); break;
                    case SDL_CONTROLLER_BUTTON_X:          out_actions.push_back(swap_ab_ ? Action::ActionY : Action::ActionX); break;
                    case SDL_CONTROLLER_BUTTON_Y:          out_actions.push_back(swap_ab_ ? Action::ActionX : Action::ActionY); break;
                    case SDL_CONTROLLER_BUTTON_LEFTSHOULDER:  out_actions.push_back(Action::PagePrev); break;
                    case SDL_CONTROLLER_BUTTON_RIGHTSHOULDER: out_actions.push_back(Action::PageNext); break;
                    case SDL_CONTROLLER_BUTTON_START:
                    case SDL_CONTROLLER_BUTTON_GUIDE:      out_actions.push_back(Action::Menu); break;
                    case SDL_CONTROLLER_BUTTON_BACK:       out_actions.push_back(Action::Filter); break;
                    default: break;
                }
                break;

            case SDL_CONTROLLERBUTTONUP:
                switch (ev.cbutton.button) {
                    case SDL_CONTROLLER_BUTTON_DPAD_LEFT:  set_dir_held(Dir::Left, false, now_seconds, out_actions); break;
                    case SDL_CONTROLLER_BUTTON_DPAD_RIGHT: set_dir_held(Dir::Right, false, now_seconds, out_actions); break;
                    case SDL_CONTROLLER_BUTTON_DPAD_UP:    set_dir_held(Dir::Up, false, now_seconds, out_actions); break;
                    case SDL_CONTROLLER_BUTTON_DPAD_DOWN:  set_dir_held(Dir::Down, false, now_seconds, out_actions); break;
                    default: break;
                }
                break;

            case SDL_CONTROLLERAXISMOTION:
                if (ev.caxis.axis == SDL_CONTROLLER_AXIS_LEFTX) {
                    bool nl = ev.caxis.value < -kDeadzone;
                    bool nr = ev.caxis.value > kDeadzone;
                    if (nl || nr) activity = true;
                    if (nl != axis_left_) { axis_left_ = nl; set_dir_held(Dir::Left, nl, now_seconds, out_actions); }
                    if (nr != axis_right_) { axis_right_ = nr; set_dir_held(Dir::Right, nr, now_seconds, out_actions); }
                } else if (ev.caxis.axis == SDL_CONTROLLER_AXIS_LEFTY) {
                    bool nu = ev.caxis.value < -kDeadzone;
                    bool nd = ev.caxis.value > kDeadzone;
                    if (nu || nd) activity = true;
                    if (nu != axis_up_) { axis_up_ = nu; set_dir_held(Dir::Up, nu, now_seconds, out_actions); }
                    if (nd != axis_down_) { axis_down_ = nd; set_dir_held(Dir::Down, nd, now_seconds, out_actions); }
                }
                break;

            case SDL_TEXTINPUT:
                if (text_mode_) typed_ += ev.text.text;
                break;

            case SDL_KEYDOWN:
                if (text_mode_ && type_key(ev.key, out_actions)) {
                    activity = true;
                    break;
                }
                if (ev.key.repeat) break;
                activity = true;
                switch (ev.key.keysym.sym) {
                    case SDLK_LEFT:   set_dir_held(Dir::Left, true, now_seconds, out_actions); break;
                    case SDLK_RIGHT:  set_dir_held(Dir::Right, true, now_seconds, out_actions); break;
                    case SDLK_UP:     set_dir_held(Dir::Up, true, now_seconds, out_actions); break;
                    case SDLK_DOWN:   set_dir_held(Dir::Down, true, now_seconds, out_actions); break;
                    case SDLK_RETURN:
                    case SDLK_KP_ENTER:
                    case SDLK_z:      out_actions.push_back(Action::Accept); break;
                    case SDLK_BACKSPACE:
                    case SDLK_x:      out_actions.push_back(Action::Back); break;
                    case SDLK_a:      out_actions.push_back(Action::ActionX); break;
                    case SDLK_s:      out_actions.push_back(Action::ActionY); break;
                    case SDLK_q:      out_actions.push_back(Action::PagePrev); break;
                    case SDLK_w:      out_actions.push_back(Action::PageNext); break;
                    case SDLK_ESCAPE:
                    case SDLK_m:
                    case SDLK_TAB:    out_actions.push_back(Action::Menu); break;
                    case SDLK_RSHIFT: out_actions.push_back(Action::Filter); break;
                    case SDLK_F5:     out_actions.push_back(Action::Rescan); break;
                    default: break;
                }
                break;

            case SDL_KEYUP:
                switch (ev.key.keysym.sym) {
                    case SDLK_LEFT:  set_dir_held(Dir::Left, false, now_seconds, out_actions); break;
                    case SDLK_RIGHT: set_dir_held(Dir::Right, false, now_seconds, out_actions); break;
                    case SDLK_UP:    set_dir_held(Dir::Up, false, now_seconds, out_actions); break;
                    case SDLK_DOWN:  set_dir_held(Dir::Down, false, now_seconds, out_actions); break;
                    default: break;
                }
                break;

            default:
                break;
        }
    }

    if (active_dir_ != Dir::None && now_seconds >= next_repeat_) {
        activity = true;
        out_actions.push_back(dir_to_action(active_dir_));
        ++repeat_count_;
        double interval = std::max(0.055, 0.12 - repeat_count_ * 0.008);
        next_repeat_ = now_seconds + interval;
    }

    return activity;
}

Action action_named(const std::string& name) {
    static const std::pair<const char*, Action> kNames[] = {
        {"left", Action::Left}, {"right", Action::Right}, {"up", Action::Up}, {"down", Action::Down},
        {"a", Action::Accept}, {"b", Action::Back}, {"x", Action::ActionX}, {"y", Action::ActionY},
        {"l1", Action::PagePrev}, {"r1", Action::PageNext}, {"start", Action::Menu}, {"select", Action::Filter},
    };
    for (const auto& [key, action] : kNames) {
        if (name == key) return action;
    }
    std::fprintf(stderr, "romakase-ui: unknown button '%s'\n", name.c_str());
    std::exit(2);
}

} // namespace rk
