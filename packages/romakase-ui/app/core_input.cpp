#include "core_input.hpp"

#include <algorithm>
#include <cmath>
#include <cstdlib>
#include <cstring>

namespace rk {

namespace {

bool detect_nintendo_layout(SDL_GameController* gc) {
    if (!gc) return false;
    const SDL_GameControllerType type = SDL_GameControllerGetType(gc);
    if (type == SDL_CONTROLLER_TYPE_NINTENDO_SWITCH_PRO ||
        type == SDL_CONTROLLER_TYPE_NINTENDO_SWITCH_JOYCON_LEFT ||
        type == SDL_CONTROLLER_TYPE_NINTENDO_SWITCH_JOYCON_RIGHT ||
        type == SDL_CONTROLLER_TYPE_NINTENDO_SWITCH_JOYCON_PAIR) {
        return true;
    }
    const Uint16 vid = SDL_GameControllerGetVendor(gc);
    const Uint16 pid = SDL_GameControllerGetProduct(gc);
    // Anbernic H700 rocknix-singleadc-joypad ("H700 Gamepad")
    if (vid == 0x484bu && pid == 0x14dfu) {
        return true;
    }
    if (const char* name = SDL_GameControllerName(gc)) {
        if (std::strstr(name, "H700") || std::strstr(name, "Nintendo") ||
            std::strstr(name, "Switch") || std::strstr(name, "Joy-Con") ||
            std::strstr(name, "SNES") || std::strstr(name, "Anbernic")) {
            return true;
        }
    }
    return false;
}

constexpr int16_t kAnalogDeadzone = 2600;   // ~8% deadzone for smooth N64/PSX sticks
constexpr int16_t kDpadThreshold = 15000;   // ~46% stick throw for digital D-pad emulation
constexpr int16_t kTriggerThreshold = 5000; // ~15% analog trigger press for L2/R2

inline int16_t apply_deadzone(int16_t v) {
    int av = std::abs(static_cast<int>(v));
    if (av < kAnalogDeadzone) return 0;
    float norm = static_cast<float>(av - kAnalogDeadzone) / static_cast<float>(32767 - kAnalogDeadzone);
    int scaled = std::clamp(static_cast<int>(std::lround(norm * 32767.0f)), 0, 32767);
    return static_cast<int16_t>(v < 0 ? -scaled : scaled);
}

inline Action menu_dir_action(int d) {
    switch (d) {
        case 1: return Action::Left;
        case 2: return Action::Right;
        case 3: return Action::Up;
        case 4: return Action::Down;
        default: return Action::None;
    }
}

// The place of a key decides its code, not the layout of the player. The computer has its own layout.
unsigned retro_key(SDL_Scancode c) {
    if (c >= SDL_SCANCODE_A && c <= SDL_SCANCODE_Z) return RETROK_a + (c - SDL_SCANCODE_A);
    if (c >= SDL_SCANCODE_1 && c <= SDL_SCANCODE_9) return RETROK_1 + (c - SDL_SCANCODE_1);
    if (c >= SDL_SCANCODE_KP_1 && c <= SDL_SCANCODE_KP_9) return RETROK_KP1 + (c - SDL_SCANCODE_KP_1);
    if (c >= SDL_SCANCODE_F1 && c <= SDL_SCANCODE_F12) return RETROK_F1 + (c - SDL_SCANCODE_F1);
    switch (c) {
        case SDL_SCANCODE_0:              return RETROK_0;
        case SDL_SCANCODE_RETURN:         return RETROK_RETURN;
        case SDL_SCANCODE_ESCAPE:         return RETROK_ESCAPE;
        case SDL_SCANCODE_BACKSPACE:      return RETROK_BACKSPACE;
        case SDL_SCANCODE_TAB:            return RETROK_TAB;
        case SDL_SCANCODE_SPACE:          return RETROK_SPACE;
        case SDL_SCANCODE_MINUS:          return RETROK_MINUS;
        case SDL_SCANCODE_EQUALS:         return RETROK_EQUALS;
        case SDL_SCANCODE_LEFTBRACKET:    return RETROK_LEFTBRACKET;
        case SDL_SCANCODE_RIGHTBRACKET:   return RETROK_RIGHTBRACKET;
        case SDL_SCANCODE_BACKSLASH:
        case SDL_SCANCODE_NONUSHASH:      return RETROK_BACKSLASH;
        case SDL_SCANCODE_NONUSBACKSLASH: return RETROK_OEM_102;
        case SDL_SCANCODE_SEMICOLON:      return RETROK_SEMICOLON;
        case SDL_SCANCODE_APOSTROPHE:     return RETROK_QUOTE;
        case SDL_SCANCODE_GRAVE:          return RETROK_BACKQUOTE;
        case SDL_SCANCODE_COMMA:          return RETROK_COMMA;
        case SDL_SCANCODE_PERIOD:         return RETROK_PERIOD;
        case SDL_SCANCODE_SLASH:          return RETROK_SLASH;
        case SDL_SCANCODE_CAPSLOCK:       return RETROK_CAPSLOCK;
        case SDL_SCANCODE_NUMLOCKCLEAR:   return RETROK_NUMLOCK;
        case SDL_SCANCODE_SCROLLLOCK:     return RETROK_SCROLLOCK;
        case SDL_SCANCODE_PRINTSCREEN:    return RETROK_PRINT;
        case SDL_SCANCODE_PAUSE:          return RETROK_PAUSE;
        case SDL_SCANCODE_INSERT:         return RETROK_INSERT;
        case SDL_SCANCODE_DELETE:         return RETROK_DELETE;
        case SDL_SCANCODE_HOME:           return RETROK_HOME;
        case SDL_SCANCODE_END:            return RETROK_END;
        case SDL_SCANCODE_PAGEUP:         return RETROK_PAGEUP;
        case SDL_SCANCODE_PAGEDOWN:       return RETROK_PAGEDOWN;
        case SDL_SCANCODE_UP:             return RETROK_UP;
        case SDL_SCANCODE_DOWN:           return RETROK_DOWN;
        case SDL_SCANCODE_LEFT:           return RETROK_LEFT;
        case SDL_SCANCODE_RIGHT:          return RETROK_RIGHT;
        case SDL_SCANCODE_KP_0:           return RETROK_KP0;
        case SDL_SCANCODE_KP_PERIOD:      return RETROK_KP_PERIOD;
        case SDL_SCANCODE_KP_DIVIDE:      return RETROK_KP_DIVIDE;
        case SDL_SCANCODE_KP_MULTIPLY:    return RETROK_KP_MULTIPLY;
        case SDL_SCANCODE_KP_MINUS:       return RETROK_KP_MINUS;
        case SDL_SCANCODE_KP_PLUS:        return RETROK_KP_PLUS;
        case SDL_SCANCODE_KP_ENTER:       return RETROK_KP_ENTER;
        case SDL_SCANCODE_LSHIFT:         return RETROK_LSHIFT;
        case SDL_SCANCODE_RSHIFT:         return RETROK_RSHIFT;
        case SDL_SCANCODE_LCTRL:          return RETROK_LCTRL;
        case SDL_SCANCODE_RCTRL:          return RETROK_RCTRL;
        case SDL_SCANCODE_LALT:           return RETROK_LALT;
        case SDL_SCANCODE_RALT:           return RETROK_RALT;
        case SDL_SCANCODE_LGUI:           return RETROK_LSUPER;
        case SDL_SCANCODE_RGUI:           return RETROK_RSUPER;
        case SDL_SCANCODE_APPLICATION:    return RETROK_MENU;
        default:                          return RETROK_UNKNOWN;
    }
}

uint16_t retro_modifiers() {
    const int m = SDL_GetModState();
    uint16_t out = RETROKMOD_NONE;
    if (m & KMOD_SHIFT) out |= RETROKMOD_SHIFT;
    if (m & KMOD_CTRL) out |= RETROKMOD_CTRL;
    if (m & KMOD_ALT) out |= RETROKMOD_ALT;
    if (m & KMOD_GUI) out |= RETROKMOD_META;
    if (m & KMOD_NUM) out |= RETROKMOD_NUMLOCK;
    if (m & KMOD_CAPS) out |= RETROKMOD_CAPSLOCK;
    return out;
}

} // namespace

CoreInput::~CoreInput() {
    shutdown();
}

CoreInput::PadBtn CoreInput::parse_btn(const std::string& name) {
    if (name == "south" || name == "a") return PadBtn::South;
    if (name == "east" || name == "b") return PadBtn::East;
    if (name == "west" || name == "x") return PadBtn::West;
    if (name == "north" || name == "y") return PadBtn::North;
    if (name == "select" || name == "back") return PadBtn::Select;
    if (name == "start") return PadBtn::Start;
    if (name == "guide" || name == "home") return PadBtn::Guide;
    if (name == "l1") return PadBtn::L1;
    if (name == "r1") return PadBtn::R1;
    if (name == "l2") return PadBtn::L2;
    if (name == "r2") return PadBtn::R2;
    if (name == "l3") return PadBtn::L3;
    if (name == "r3") return PadBtn::R3;
    if (name == "dpad_up") return PadBtn::DpadUp;
    if (name == "dpad_down") return PadBtn::DpadDown;
    if (name == "dpad_left") return PadBtn::DpadLeft;
    if (name == "dpad_right") return PadBtn::DpadRight;
    return PadBtn::None;
}

void CoreInput::init(const PlayerConfig& cfg, bool analog_to_dpad) {
    shutdown();
    analog_to_dpad_ = analog_to_dpad;
    swap_ab_menu_ = cfg.swap_ab_menu;
    menu_open_ = false;

    auto bind = [&](const char* key, PadBtn def) -> PadBtn {
        auto it = cfg.hotkeys.find(key);
        return (it != cfg.hotkeys.end()) ? parse_btn(it->second) : def;
    };

    hk_enable_    = bind("enable",          PadBtn::Select);
    hk_exit_      = bind("exit",            PadBtn::Start);
    hk_menu_      = bind("menu",            PadBtn::South);
    hk_save_      = bind("save_state",      PadBtn::R1);
    hk_load_      = bind("load_state",      PadBtn::L1);
    hk_slot_up_   = bind("state_slot_up",   PadBtn::DpadUp);
    hk_slot_down_ = bind("state_slot_down", PadBtn::DpadDown);
    hk_ff_        = bind("fast_forward",    PadBtn::DpadRight);
    hk_rewind_    = bind("rewind",          PadBtn::DpadLeft);
    hk_shot_      = bind("screenshot",      PadBtn::North);
    hk_pause_     = bind("pause",           PadBtn::West);

    open_initial_controllers();
}

void CoreInput::shutdown() {
    for (auto& s : slots_) {
        if (s.gc) {
            SDL_GameControllerRumble(s.gc, 0, 0, 0);
            SDL_GameControllerClose(s.gc);
            s.gc = nullptr;
            s.inst_id = -1;
        }
    }
    pad_bits_.fill(0);
    for (auto& p : analog_) for (auto& st : p) st.fill(0);
    p1_raw_mask_ = 0;
    p1_prev_mask_ = 0;
    enable_was_held_ = false;
    hotkey_combo_fired_ = false;
    select_pulse_frames_ = 0;
    if (computer_) SDL_SetRelativeMouseMode(SDL_FALSE);
    computer_ = false;
    on_key_ = nullptr;
    keys_.fill(false);
    tap_button_ = -1;
}

void CoreInput::set_computer(bool cursor_joystick, std::function<void(bool, unsigned, uint16_t)> on_key) {
    computer_ = true;
    cursor_joystick_ = cursor_joystick;
    on_key_ = std::move(on_key);
    if (!menu_open_) SDL_SetRelativeMouseMode(SDL_TRUE);
}

void CoreInput::send_key(SDL_Scancode code, bool down) {
    const unsigned key = retro_key(code);
    // A key that the player pressed in the Game Menu has no press in the computer.
    if (key == RETROK_UNKNOWN || keys_[key] == down) return;
    keys_[key] = down;
    if (on_key_) on_key_(down, key, retro_modifiers());
}

void CoreInput::release_keys() {
    for (unsigned key = 0; key < keys_.size(); ++key) {
        if (!keys_[key]) continue;
        keys_[key] = false;
        if (on_key_) on_key_(false, key, RETROKMOD_NONE);
    }
    mouse_buttons_ = 0;
    mouse_dx_ = mouse_dy_ = mouse_wheel_ = 0;
}

void CoreInput::latch_mouse() {
    mouse_x_ = static_cast<int16_t>(std::clamp(mouse_dx_, -32767, 32767));
    mouse_y_ = static_cast<int16_t>(std::clamp(mouse_dy_, -32767, 32767));
    mouse_dx_ = mouse_dy_ = 0;
    // One notch of the wheel is one press, so the core needs a frame without a press between two notches.
    mouse_wheel_now_ = mouse_wheel_now_ ? 0 : (mouse_wheel_ > 0) - (mouse_wheel_ < 0);
    mouse_wheel_ -= mouse_wheel_now_;
}

void CoreInput::set_menu_open(bool open) {
    if (menu_open_ == open) return;
    menu_open_ = open;
    for (bool& b : menu_dir_held_) b = false;
    menu_active_dir_ = MenuDir::None;
    menu_axis_l_ = menu_axis_r_ = menu_axis_u_ = menu_axis_d_ = false;
    if (open) {
        pad_bits_.fill(0);
        for (auto& p : analog_) for (auto& st : p) st.fill(0);
        release_keys();
    }
    if (computer_) SDL_SetRelativeMouseMode(open ? SDL_FALSE : SDL_TRUE);
}

void CoreInput::open_initial_controllers() {
    int n = SDL_NumJoysticks();
    for (int i = 0; i < n; ++i) {
        add_controller(i);
    }
}

void CoreInput::add_controller(int device_idx) {
    if (!SDL_IsGameController(device_idx)) return;
    SDL_GameController* gc = SDL_GameControllerOpen(device_idx);
    if (!gc) return;
    SDL_JoystickID id = SDL_JoystickInstanceID(SDL_GameControllerGetJoystick(gc));

    for (const auto& s : slots_) {
        if (s.gc && s.inst_id == id) {
            SDL_GameControllerClose(gc);
            return;
        }
    }
    for (auto& s : slots_) {
        if (!s.gc) {
            s.gc = gc;
            s.inst_id = id;
            s.nintendo_layout = detect_nintendo_layout(gc);
            s.rumble_strong = 0;
            s.rumble_weak = 0;
            return;
        }
    }
    SDL_GameControllerClose(gc);
}

void CoreInput::remove_controller(SDL_JoystickID inst_id) {
    for (auto& s : slots_) {
        if (s.gc && s.inst_id == inst_id) {
            SDL_GameControllerClose(s.gc);
            s.gc = nullptr;
            s.inst_id = -1;
            s.nintendo_layout = false;
            return;
        }
    }
}

int CoreInput::controller_count() const {
    int c = 0;
    for (const auto& s : slots_) if (s.gc) ++c;
    return c;
}

bool CoreInput::p1_nintendo_layout() const {
    return slots_[0].gc != nullptr && slots_[0].nintendo_layout;
}

bool CoreInput::is_p1_btn_held(PadBtn btn) const {
    if (btn == PadBtn::None) return false;
    return (p1_raw_mask_ & (1u << static_cast<uint8_t>(btn))) != 0;
}

void CoreInput::set_menu_dir(MenuDir dir, bool held, double now_sec, std::vector<Action>& out) {
    int idx = static_cast<int>(dir);
    if (held == menu_dir_held_[idx]) return;
    menu_dir_held_[idx] = held;
    if (held) {
        menu_active_dir_ = dir;
        menu_next_repeat_ = now_sec + 0.28;
        menu_repeat_count_ = 0;
        out.push_back(menu_dir_action(idx));
    } else if (menu_active_dir_ == dir) {
        menu_active_dir_ = MenuDir::None;
        for (int i = 1; i <= 4; ++i) {
            if (menu_dir_held_[i]) {
                menu_active_dir_ = static_cast<MenuDir>(i);
                menu_next_repeat_ = now_sec + 0.28;
                menu_repeat_count_ = 0;
                break;
            }
        }
    }
}

void CoreInput::poll(double now_sec, HotkeyState& out_hk, std::vector<Action>& out_menu) {
    out_hk = HotkeyState{};
    out_menu.clear();

    SDL_Event ev;
    while (SDL_PollEvent(&ev)) {
        switch (ev.type) {
            case SDL_QUIT:
                out_hk.quit = true;
                break;

            case SDL_WINDOWEVENT:
                if (ev.window.event == SDL_WINDOWEVENT_SIZE_CHANGED ||
                    ev.window.event == SDL_WINDOWEVENT_RESIZED) {
                    out_hk.window_resized = true;
                    out_hk.new_w = ev.window.data1;
                    out_hk.new_h = ev.window.data2;
                }
                break;

            case SDL_CONTROLLERDEVICEADDED:
                add_controller(ev.cdevice.which);
                break;

            case SDL_CONTROLLERDEVICEREMOVED:
                remove_controller(ev.cdevice.which);
                break;

            case SDL_CONTROLLERBUTTONDOWN: {
                // Dedicated Guide / M button (e.g. Anbernic H700 M button) directly toggles pause menu.
                if (ev.cbutton.button == SDL_CONTROLLER_BUTTON_GUIDE) {
                    out_hk.menu_toggle = true;
                    break;
                }
                if (menu_open_) {
                    switch (ev.cbutton.button) {
                        case SDL_CONTROLLER_BUTTON_DPAD_LEFT:  set_menu_dir(MenuDir::Left, true, now_sec, out_menu); break;
                        case SDL_CONTROLLER_BUTTON_DPAD_RIGHT: set_menu_dir(MenuDir::Right, true, now_sec, out_menu); break;
                        case SDL_CONTROLLER_BUTTON_DPAD_UP:    set_menu_dir(MenuDir::Up, true, now_sec, out_menu); break;
                        case SDL_CONTROLLER_BUTTON_DPAD_DOWN:  set_menu_dir(MenuDir::Down, true, now_sec, out_menu); break;
                        case SDL_CONTROLLER_BUTTON_A:          out_menu.push_back(swap_ab_menu_ ? Action::Back : Action::Accept); break;
                        case SDL_CONTROLLER_BUTTON_B:          out_menu.push_back(swap_ab_menu_ ? Action::Accept : Action::Back); break;
                        case SDL_CONTROLLER_BUTTON_X:          out_menu.push_back(swap_ab_menu_ ? Action::ActionY : Action::ActionX); break;
                        case SDL_CONTROLLER_BUTTON_Y:          out_menu.push_back(swap_ab_menu_ ? Action::ActionX : Action::ActionY); break;
                        case SDL_CONTROLLER_BUTTON_LEFTSHOULDER:  out_menu.push_back(Action::PagePrev); break;
                        case SDL_CONTROLLER_BUTTON_RIGHTSHOULDER: out_menu.push_back(Action::PageNext); break;
                        case SDL_CONTROLLER_BUTTON_START:      out_menu.push_back(Action::Menu); break;
                        default: break;
                    }
                }
                break;
            }

            case SDL_CONTROLLERBUTTONUP:
                if (menu_open_) {
                    switch (ev.cbutton.button) {
                        case SDL_CONTROLLER_BUTTON_DPAD_LEFT:  set_menu_dir(MenuDir::Left, false, now_sec, out_menu); break;
                        case SDL_CONTROLLER_BUTTON_DPAD_RIGHT: set_menu_dir(MenuDir::Right, false, now_sec, out_menu); break;
                        case SDL_CONTROLLER_BUTTON_DPAD_UP:    set_menu_dir(MenuDir::Up, false, now_sec, out_menu); break;
                        case SDL_CONTROLLER_BUTTON_DPAD_DOWN:  set_menu_dir(MenuDir::Down, false, now_sec, out_menu); break;
                        default: break;
                    }
                }
                break;

            case SDL_CONTROLLERAXISMOTION:
                if (menu_open_) {
                    if (ev.caxis.axis == SDL_CONTROLLER_AXIS_LEFTX) {
                        bool nl = ev.caxis.value < -kDpadThreshold;
                        bool nr = ev.caxis.value > kDpadThreshold;
                        if (nl != menu_axis_l_) { menu_axis_l_ = nl; set_menu_dir(MenuDir::Left, nl, now_sec, out_menu); }
                        if (nr != menu_axis_r_) { menu_axis_r_ = nr; set_menu_dir(MenuDir::Right, nr, now_sec, out_menu); }
                    } else if (ev.caxis.axis == SDL_CONTROLLER_AXIS_LEFTY) {
                        bool nu = ev.caxis.value < -kDpadThreshold;
                        bool nd = ev.caxis.value > kDpadThreshold;
                        if (nu != menu_axis_u_) { menu_axis_u_ = nu; set_menu_dir(MenuDir::Up, nu, now_sec, out_menu); }
                        if (nd != menu_axis_d_) { menu_axis_d_ = nd; set_menu_dir(MenuDir::Down, nd, now_sec, out_menu); }
                    }
                }
                break;

            case SDL_MOUSEMOTION:
                if (computer_ && !menu_open_) {
                    mouse_dx_ += ev.motion.xrel;
                    mouse_dy_ += ev.motion.yrel;
                }
                break;

            case SDL_MOUSEBUTTONDOWN:
                if (computer_ && !menu_open_) mouse_buttons_ |= SDL_BUTTON(ev.button.button);
                break;

            case SDL_MOUSEBUTTONUP:
                mouse_buttons_ &= ~static_cast<uint32_t>(SDL_BUTTON(ev.button.button));
                break;

            case SDL_MOUSEWHEEL:
                if (computer_ && !menu_open_) mouse_wheel_ += ev.wheel.y;
                break;

            case SDL_KEYDOWN:
                if (ev.key.repeat) break;
                if (computer_ && ev.key.keysym.sym == SDLK_F12) {
                    out_hk.menu_toggle = true;
                    break;
                }
                if (computer_ && !menu_open_) {
                    send_key(ev.key.keysym.scancode, true);
                    break;
                }
                if (ev.key.keysym.sym == SDLK_F1 || ev.key.keysym.sym == SDLK_ESCAPE) {
                    out_hk.menu_toggle = true;
                } else if (!menu_open_) {
                    switch (ev.key.keysym.sym) {
                        case SDLK_F2:    out_hk.save_state = true; break;
                        case SDLK_F4:    out_hk.load_state = true; break;
                        case SDLK_F8:    out_hk.screenshot = true; break;
                        case SDLK_SPACE: out_hk.fast_forward_toggle = true; break;
                        default: break;
                    }
                } else {
                    switch (ev.key.keysym.sym) {
                        case SDLK_LEFT:   set_menu_dir(MenuDir::Left, true, now_sec, out_menu); break;
                        case SDLK_RIGHT:  set_menu_dir(MenuDir::Right, true, now_sec, out_menu); break;
                        case SDLK_UP:     set_menu_dir(MenuDir::Up, true, now_sec, out_menu); break;
                        case SDLK_DOWN:   set_menu_dir(MenuDir::Down, true, now_sec, out_menu); break;
                        case SDLK_RETURN:
                        case SDLK_KP_ENTER:
                        case SDLK_z:      out_menu.push_back(Action::Accept); break;
                        case SDLK_BACKSPACE:
                        case SDLK_x:      out_menu.push_back(Action::Back); break;
                        case SDLK_a:      out_menu.push_back(Action::ActionX); break;
                        case SDLK_s:      out_menu.push_back(Action::ActionY); break;
                        case SDLK_q:      out_menu.push_back(Action::PagePrev); break;
                        case SDLK_w:      out_menu.push_back(Action::PageNext); break;
                        default: break;
                    }
                }
                break;

            case SDL_KEYUP:
                if (computer_) send_key(ev.key.keysym.scancode, false);
                if (menu_open_) {
                    switch (ev.key.keysym.sym) {
                        case SDLK_LEFT:  set_menu_dir(MenuDir::Left, false, now_sec, out_menu); break;
                        case SDLK_RIGHT: set_menu_dir(MenuDir::Right, false, now_sec, out_menu); break;
                        case SDLK_UP:    set_menu_dir(MenuDir::Up, false, now_sec, out_menu); break;
                        case SDLK_DOWN:  set_menu_dir(MenuDir::Down, false, now_sec, out_menu); break;
                        default: break;
                    }
                }
                break;

            default:
                break;
        }
    }

    if (menu_open_) {
        if (menu_active_dir_ != MenuDir::None && now_sec >= menu_next_repeat_) {
            out_menu.push_back(menu_dir_action(static_cast<int>(menu_active_dir_)));
            ++menu_repeat_count_;
            double interval = std::max(0.055, 0.12 - menu_repeat_count_ * 0.008);
            menu_next_repeat_ = now_sec + interval;
        }
        pad_bits_.fill(0);
        for (auto& p : analog_) for (auto& st : p) st.fill(0);
        return;
    }

    // Build all 4 players' RetroPad bitmasks and analog axes directly from SDL GameController state.
    const Uint8* kb = SDL_GetKeyboardState(nullptr);
    p1_raw_mask_ = 0;

    auto set_p1_raw = [&](PadBtn b) {
        p1_raw_mask_ |= (1u << static_cast<uint8_t>(b));
    };

    for (size_t p = 0; p < 4; ++p) {
        uint16_t bits = 0;
        int16_t lx = 0, ly = 0, rx = 0, ry = 0;
        SDL_GameController* gc = slots_[p].gc;
        if (gc) {
            auto btn = [&](SDL_GameControllerButton b) -> bool {
                return SDL_GameControllerGetButton(gc, b) != 0;
            };
            // SDL reports face buttons by physical printed label (USE_BUTTON_LABELS=1).
            // Convert Nintendo-labeled pads (East=A, South=B, North=X, West=Y) and
            // Xbox/PS pads (South=A, East=B, West=X, North=Y) to physical diamond positions
            // so RetroPad matches both labels and positions on Nintendo pads and positions on Xbox/PS.
            const bool nintendo = slots_[p].nintendo_layout;
            bool b_south = btn(nintendo ? SDL_CONTROLLER_BUTTON_B : SDL_CONTROLLER_BUTTON_A);
            bool b_east  = btn(nintendo ? SDL_CONTROLLER_BUTTON_A : SDL_CONTROLLER_BUTTON_B);
            bool b_west  = btn(nintendo ? SDL_CONTROLLER_BUTTON_Y : SDL_CONTROLLER_BUTTON_X);
            bool b_north = btn(nintendo ? SDL_CONTROLLER_BUTTON_X : SDL_CONTROLLER_BUTTON_Y);
            bool b_sel   = btn(SDL_CONTROLLER_BUTTON_BACK);
            bool b_start = btn(SDL_CONTROLLER_BUTTON_START);
            bool b_guide = btn(SDL_CONTROLLER_BUTTON_GUIDE);
            bool b_l1    = btn(SDL_CONTROLLER_BUTTON_LEFTSHOULDER);
            bool b_r1    = btn(SDL_CONTROLLER_BUTTON_RIGHTSHOULDER);
            bool b_l3    = btn(SDL_CONTROLLER_BUTTON_LEFTSTICK);
            bool b_r3    = btn(SDL_CONTROLLER_BUTTON_RIGHTSTICK);
            bool b_up    = btn(SDL_CONTROLLER_BUTTON_DPAD_UP);
            bool b_down  = btn(SDL_CONTROLLER_BUTTON_DPAD_DOWN);
            bool b_left  = btn(SDL_CONTROLLER_BUTTON_DPAD_LEFT);
            bool b_right = btn(SDL_CONTROLLER_BUTTON_DPAD_RIGHT);

            bool b_l2 = SDL_GameControllerGetAxis(gc, SDL_CONTROLLER_AXIS_TRIGGERLEFT) > kTriggerThreshold;
            bool b_r2 = SDL_GameControllerGetAxis(gc, SDL_CONTROLLER_AXIS_TRIGGERRIGHT) > kTriggerThreshold;

            lx = apply_deadzone(SDL_GameControllerGetAxis(gc, SDL_CONTROLLER_AXIS_LEFTX));
            ly = apply_deadzone(SDL_GameControllerGetAxis(gc, SDL_CONTROLLER_AXIS_LEFTY));
            rx = apply_deadzone(SDL_GameControllerGetAxis(gc, SDL_CONTROLLER_AXIS_RIGHTX));
            ry = apply_deadzone(SDL_GameControllerGetAxis(gc, SDL_CONTROLLER_AXIS_RIGHTY));

            if (b_south) bits |= (1u << RETRO_DEVICE_ID_JOYPAD_B);
            if (b_east)  bits |= (1u << RETRO_DEVICE_ID_JOYPAD_A);
            if (b_west)  bits |= (1u << RETRO_DEVICE_ID_JOYPAD_Y);
            if (b_north) bits |= (1u << RETRO_DEVICE_ID_JOYPAD_X);
            if (b_sel)   bits |= (1u << RETRO_DEVICE_ID_JOYPAD_SELECT);
            if (b_start) bits |= (1u << RETRO_DEVICE_ID_JOYPAD_START);
            if (b_l1)    bits |= (1u << RETRO_DEVICE_ID_JOYPAD_L);
            if (b_r1)    bits |= (1u << RETRO_DEVICE_ID_JOYPAD_R);
            if (b_l2)    bits |= (1u << RETRO_DEVICE_ID_JOYPAD_L2);
            if (b_r2)    bits |= (1u << RETRO_DEVICE_ID_JOYPAD_R2);
            if (b_l3)    bits |= (1u << RETRO_DEVICE_ID_JOYPAD_L3);
            if (b_r3)    bits |= (1u << RETRO_DEVICE_ID_JOYPAD_R3);
            if (b_up)    bits |= (1u << RETRO_DEVICE_ID_JOYPAD_UP);
            if (b_down)  bits |= (1u << RETRO_DEVICE_ID_JOYPAD_DOWN);
            if (b_left)  bits |= (1u << RETRO_DEVICE_ID_JOYPAD_LEFT);
            if (b_right) bits |= (1u << RETRO_DEVICE_ID_JOYPAD_RIGHT);

            if (analog_to_dpad_) {
                if (lx < -kDpadThreshold) bits |= (1u << RETRO_DEVICE_ID_JOYPAD_LEFT);
                if (lx >  kDpadThreshold) bits |= (1u << RETRO_DEVICE_ID_JOYPAD_RIGHT);
                if (ly < -kDpadThreshold) bits |= (1u << RETRO_DEVICE_ID_JOYPAD_UP);
                if (ly >  kDpadThreshold) bits |= (1u << RETRO_DEVICE_ID_JOYPAD_DOWN);
            }

            if (p == 0) {
                if (b_south) set_p1_raw(PadBtn::South);
                if (b_east)  set_p1_raw(PadBtn::East);
                if (b_west)  set_p1_raw(PadBtn::West);
                if (b_north) set_p1_raw(PadBtn::North);
                if (b_sel)   set_p1_raw(PadBtn::Select);
                if (b_start) set_p1_raw(PadBtn::Start);
                if (b_guide) set_p1_raw(PadBtn::Guide);
                if (b_l1)    set_p1_raw(PadBtn::L1);
                if (b_r1)    set_p1_raw(PadBtn::R1);
                if (b_l2)    set_p1_raw(PadBtn::L2);
                if (b_r2)    set_p1_raw(PadBtn::R2);
                if (b_l3)    set_p1_raw(PadBtn::L3);
                if (b_r3)    set_p1_raw(PadBtn::R3);
                if (b_up)    set_p1_raw(PadBtn::DpadUp);
                if (b_down)  set_p1_raw(PadBtn::DpadDown);
                if (b_left)  set_p1_raw(PadBtn::DpadLeft);
                if (b_right) set_p1_raw(PadBtn::DpadRight);
            }
        }

        // Player 1 keyboard mirror (matches README.md / defaults.yml)
        if (p == 0 && kb && computer_) {
            if (cursor_joystick_) {
                if (kb[SDL_SCANCODE_RALT])  bits |= (1u << RETRO_DEVICE_ID_JOYPAD_B);
                if (kb[SDL_SCANCODE_UP])    bits |= (1u << RETRO_DEVICE_ID_JOYPAD_UP);
                if (kb[SDL_SCANCODE_DOWN])  bits |= (1u << RETRO_DEVICE_ID_JOYPAD_DOWN);
                if (kb[SDL_SCANCODE_LEFT])  bits |= (1u << RETRO_DEVICE_ID_JOYPAD_LEFT);
                if (kb[SDL_SCANCODE_RIGHT]) bits |= (1u << RETRO_DEVICE_ID_JOYPAD_RIGHT);
            }
        } else if (p == 0 && kb) {
            if (kb[SDL_SCANCODE_Z])      { bits |= (1u << RETRO_DEVICE_ID_JOYPAD_B);      set_p1_raw(PadBtn::South); }
            if (kb[SDL_SCANCODE_X])      { bits |= (1u << RETRO_DEVICE_ID_JOYPAD_A);      set_p1_raw(PadBtn::East); }
            if (kb[SDL_SCANCODE_A])      { bits |= (1u << RETRO_DEVICE_ID_JOYPAD_Y);      set_p1_raw(PadBtn::West); }
            if (kb[SDL_SCANCODE_S])      { bits |= (1u << RETRO_DEVICE_ID_JOYPAD_X);      set_p1_raw(PadBtn::North); }
            if (kb[SDL_SCANCODE_RSHIFT]) { bits |= (1u << RETRO_DEVICE_ID_JOYPAD_SELECT); set_p1_raw(PadBtn::Select); }
            if (kb[SDL_SCANCODE_RETURN] || kb[SDL_SCANCODE_KP_ENTER]) {
                bits |= (1u << RETRO_DEVICE_ID_JOYPAD_START); set_p1_raw(PadBtn::Start);
            }
            if (kb[SDL_SCANCODE_Q])      { bits |= (1u << RETRO_DEVICE_ID_JOYPAD_L);      set_p1_raw(PadBtn::L1); }
            if (kb[SDL_SCANCODE_W])      { bits |= (1u << RETRO_DEVICE_ID_JOYPAD_R);      set_p1_raw(PadBtn::R1); }
            if (kb[SDL_SCANCODE_E])      { bits |= (1u << RETRO_DEVICE_ID_JOYPAD_L2);     set_p1_raw(PadBtn::L2); }
            if (kb[SDL_SCANCODE_R])      { bits |= (1u << RETRO_DEVICE_ID_JOYPAD_R2);     set_p1_raw(PadBtn::R2); }
            if (kb[SDL_SCANCODE_UP])     { bits |= (1u << RETRO_DEVICE_ID_JOYPAD_UP);     set_p1_raw(PadBtn::DpadUp); }
            if (kb[SDL_SCANCODE_DOWN])   { bits |= (1u << RETRO_DEVICE_ID_JOYPAD_DOWN);   set_p1_raw(PadBtn::DpadDown); }
            if (kb[SDL_SCANCODE_LEFT])   { bits |= (1u << RETRO_DEVICE_ID_JOYPAD_LEFT);   set_p1_raw(PadBtn::DpadLeft); }
            if (kb[SDL_SCANCODE_RIGHT])  { bits |= (1u << RETRO_DEVICE_ID_JOYPAD_RIGHT);  set_p1_raw(PadBtn::DpadRight); }
        }

        pad_bits_[p] = bits;
        analog_[p][0][0] = lx;
        analog_[p][0][1] = ly;
        analog_[p][1][0] = rx;
        analog_[p][1][1] = ry;
    }

    // Evaluate hotkey combinations on Player 1.
    const uint32_t newly_pressed = p1_raw_mask_ & ~p1_prev_mask_;
    auto edge = [&](PadBtn b) -> bool {
        return b != PadBtn::None && (newly_pressed & (1u << static_cast<uint8_t>(b))) != 0;
    };

    const bool enable_held = (hk_enable_ != PadBtn::None) && is_p1_btn_held(hk_enable_);
    if (enable_held) {
        if (!enable_was_held_) {
            enable_press_time_ = now_sec;
            hotkey_combo_fired_ = false;
        }
        bool fired_now = false;
        if (edge(hk_exit_))      { out_hk.quit = true;                fired_now = true; }
        if (edge(hk_menu_))      { out_hk.menu_toggle = true;         fired_now = true; }
        if (edge(hk_save_))      { out_hk.save_state = true;          fired_now = true; }
        if (edge(hk_load_))      { out_hk.load_state = true;          fired_now = true; }
        if (edge(hk_slot_up_))   { out_hk.slot_up = true;             fired_now = true; }
        if (edge(hk_slot_down_)) { out_hk.slot_down = true;           fired_now = true; }
        if (edge(hk_ff_))        { out_hk.fast_forward_toggle = true; fired_now = true; }
        if (edge(hk_shot_))      { out_hk.screenshot = true;          fired_now = true; }
        if (edge(hk_pause_))     { out_hk.pause_toggle = true;        fired_now = true; }
        if (is_p1_btn_held(hk_rewind_)) {
            out_hk.rewind_held = true;
            fired_now = true;
        }
        if (fired_now) hotkey_combo_fired_ = true;

        // Suppress hotkey buttons from reaching the game core while enable is held.
        if (hotkey_combo_fired_ || (now_sec - enable_press_time_) < 0.22) {
            pad_bits_[0] = 0;
        }
    } else {
        // Quick tap on SELECT without pressing a hotkey -> inject clean 2-frame SELECT tap to the game.
        if (enable_was_held_ && !hotkey_combo_fired_ &&
            (now_sec - enable_press_time_) < 0.22 && hk_enable_ == PadBtn::Select) {
            select_pulse_frames_ = 2;
        }
        hotkey_combo_fired_ = false;
    }

    if (select_pulse_frames_ > 0) {
        pad_bits_[0] |= (1u << RETRO_DEVICE_ID_JOYPAD_SELECT);
        --select_pulse_frames_;
    }

    if (tap_button_ >= 0) {
        // The player still holds the button that selected the row in the Game Menu.
        if (tap_frames_ == 0 && p1_raw_mask_ != 0) {
            pad_bits_[0] = 0;
        } else {
            pad_bits_[0] = static_cast<uint16_t>(1u << tap_button_);
            if (++tap_frames_ > 3) tap_button_ = -1;
        }
    }

    enable_was_held_ = enable_held;
    p1_prev_mask_ = p1_raw_mask_;
}

int16_t CoreInput::query_state(unsigned port, unsigned device, unsigned index, unsigned id) const {
    if (port >= 4) return 0;
    const unsigned base_dev = device & RETRO_DEVICE_MASK;
    if (base_dev == RETRO_DEVICE_JOYPAD) {
        if (id == RETRO_DEVICE_ID_JOYPAD_MASK) {
            return static_cast<int16_t>(pad_bits_[port]);
        }
        if (id < 16) {
            return (pad_bits_[port] & (1u << id)) ? 1 : 0;
        }
        return 0;
    }
    if (base_dev == RETRO_DEVICE_ANALOG) {
        if (index < 2 && id < 2) {
            return analog_[port][index][id];
        }
        return 0;
    }
    if (base_dev == RETRO_DEVICE_KEYBOARD) {
        return id < keys_.size() && keys_[id] ? 1 : 0;
    }
    if (base_dev == RETRO_DEVICE_MOUSE && port == 0) {
        switch (id) {
            case RETRO_DEVICE_ID_MOUSE_X:         return mouse_x_;
            case RETRO_DEVICE_ID_MOUSE_Y:         return mouse_y_;
            case RETRO_DEVICE_ID_MOUSE_LEFT:      return (mouse_buttons_ & SDL_BUTTON_LMASK) != 0;
            case RETRO_DEVICE_ID_MOUSE_RIGHT:     return (mouse_buttons_ & SDL_BUTTON_RMASK) != 0;
            case RETRO_DEVICE_ID_MOUSE_MIDDLE:    return (mouse_buttons_ & SDL_BUTTON_MMASK) != 0;
            case RETRO_DEVICE_ID_MOUSE_BUTTON_4:  return (mouse_buttons_ & SDL_BUTTON_X1MASK) != 0;
            case RETRO_DEVICE_ID_MOUSE_BUTTON_5:  return (mouse_buttons_ & SDL_BUTTON_X2MASK) != 0;
            case RETRO_DEVICE_ID_MOUSE_WHEELUP:   return mouse_wheel_now_ > 0;
            case RETRO_DEVICE_ID_MOUSE_WHEELDOWN: return mouse_wheel_now_ < 0;
            default: return 0;
        }
    }
    return 0;
}

bool CoreInput::set_rumble(unsigned port, retro_rumble_effect effect, uint16_t strength) {
    if (port >= 4 || !slots_[port].gc) return false;
    if (effect == RETRO_RUMBLE_STRONG) slots_[port].rumble_strong = strength;
    else if (effect == RETRO_RUMBLE_WEAK) slots_[port].rumble_weak = strength;
    SDL_GameControllerRumble(slots_[port].gc, slots_[port].rumble_strong, slots_[port].rumble_weak, 5000);
    return true;
}

} // namespace rk
