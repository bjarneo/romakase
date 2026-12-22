#pragma once

#include "configgen.hpp"
#include "input.hpp"
#include "libretro.h"

#include <SDL2/SDL.h>
#include <array>
#include <cstdint>
#include <functional>
#include <vector>

namespace rk {

struct HotkeyState {
    bool quit = false;
    bool menu_toggle = false;
    bool save_state = false;
    bool load_state = false;
    bool slot_up = false;
    bool slot_down = false;
    bool fast_forward_toggle = false;
    bool rewind_held = false;
    bool screenshot = false;
    bool pause_toggle = false;
    bool window_resized = false;
    int new_w = 0;
    int new_h = 0;
};

class CoreInput {
public:
    CoreInput() = default;
    ~CoreInput();

    CoreInput(const CoreInput&) = delete;
    CoreInput& operator=(const CoreInput&) = delete;

    void init(const PlayerConfig& cfg, bool analog_to_dpad);
    void shutdown();

    void set_analog_to_dpad(bool enabled) { analog_to_dpad_ = enabled; }
    void set_menu_open(bool open);

    // A computer takes the keys and the mouse of the player, so only F12 and the gamepad have hotkeys.
    // With `cursor_joystick`, the cursor keys and right Alt also move the joystick of the computer.
    void set_computer(bool cursor_joystick, std::function<void(bool down, unsigned key, uint16_t modifiers)> on_key);
    // Gives the core the mouse movement since the last frame.
    void latch_mouse();
    // Presses a RetroPad button for the player when the player holds no button.
    void tap_button(unsigned retropad_id) { tap_button_ = static_cast<int>(retropad_id); tap_frames_ = 0; }

    // Polls SDL events, updates 4-player RetroPad + analog state, emits hotkey and menu actions.
    void poll(double now_sec, HotkeyState& out_hotkeys, std::vector<Action>& out_menu_actions);

    // O(1) libretro input_state handler (zero allocations, zero locks).
    int16_t query_state(unsigned port, unsigned device, unsigned index, unsigned id) const;

    // libretro rumble callback -> SDL_GameControllerRumble.
    bool set_rumble(unsigned port, retro_rumble_effect effect, uint16_t strength);

    int controller_count() const;
    bool p1_nintendo_layout() const;

private:
    enum class PadBtn : uint8_t {
        None = 0,
        South, East, West, North,
        Select, Start, Guide,
        L1, R1, L2, R2, L3, R3,
        DpadUp, DpadDown, DpadLeft, DpadRight,
        Count
    };

    enum class MenuDir : uint8_t { None = 0, Left, Right, Up, Down };

    static PadBtn parse_btn(const std::string& name);
    void open_initial_controllers();
    void add_controller(int device_idx);
    void remove_controller(SDL_JoystickID inst_id);
    bool is_p1_btn_held(PadBtn btn) const;
    void send_key(SDL_Scancode code, bool down);
    void release_keys();
    void set_menu_dir(MenuDir dir, bool held, double now_sec, std::vector<Action>& out);

    struct ControllerSlot {
        SDL_GameController* gc = nullptr;
        SDL_JoystickID inst_id = -1;
        bool nintendo_layout = false;
        uint16_t rumble_strong = 0;
        uint16_t rumble_weak = 0;
    };

    std::array<ControllerSlot, 4> slots_{};
    bool analog_to_dpad_ = true;
    bool swap_ab_menu_ = false;
    bool menu_open_ = false;

    // Precomputed per-frame libretro state
    std::array<uint16_t, 4> pad_bits_{};
    std::array<std::array<std::array<int16_t, 2>, 2>, 4> analog_{};

    // Player 1 physical button mask (indexed by PadBtn) for hotkey evaluation
    uint32_t p1_raw_mask_ = 0;
    uint32_t p1_prev_mask_ = 0;

    // Keyboard and mouse of a computer
    bool computer_ = false;
    bool cursor_joystick_ = false;
    std::function<void(bool, unsigned, uint16_t)> on_key_;
    std::array<bool, RETROK_LAST> keys_{};
    int mouse_dx_ = 0, mouse_dy_ = 0, mouse_wheel_ = 0;
    int16_t mouse_x_ = 0, mouse_y_ = 0;
    int mouse_wheel_now_ = 0;
    uint32_t mouse_buttons_ = 0;
    int tap_button_ = -1;
    int tap_frames_ = 0;

    // Configured hotkey bindings
    PadBtn hk_enable_ = PadBtn::Select;
    PadBtn hk_exit_ = PadBtn::Start;
    PadBtn hk_menu_ = PadBtn::South;
    PadBtn hk_save_ = PadBtn::R1;
    PadBtn hk_load_ = PadBtn::L1;
    PadBtn hk_slot_up_ = PadBtn::DpadUp;
    PadBtn hk_slot_down_ = PadBtn::DpadDown;
    PadBtn hk_ff_ = PadBtn::DpadRight;
    PadBtn hk_rewind_ = PadBtn::DpadLeft;
    PadBtn hk_shot_ = PadBtn::North;
    PadBtn hk_pause_ = PadBtn::West;

    // Smart SELECT hotkey gating (lets quick SELECT taps work cleanly in NES/SNES/GBA games)
    bool enable_was_held_ = false;
    bool hotkey_combo_fired_ = false;
    double enable_press_time_ = 0.0;
    int select_pulse_frames_ = 0;

    // Menu navigation repeat state
    bool menu_dir_held_[5] = {};
    MenuDir menu_active_dir_ = MenuDir::None;
    double menu_next_repeat_ = 0.0;
    int menu_repeat_count_ = 0;
    bool menu_axis_l_ = false, menu_axis_r_ = false, menu_axis_u_ = false, menu_axis_d_ = false;
};

} // namespace rk
