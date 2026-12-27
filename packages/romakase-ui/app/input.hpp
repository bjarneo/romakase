#pragma once

#include <SDL2/SDL.h>
#include <string>
#include <unordered_map>
#include <vector>

namespace rk {

enum class Action {
    None,
    Left,
    Right,
    Up,
    Down,
    Accept,    // South / A / Enter / Z
    Back,      // East / B / Backspace / X
    ActionX,   // West / X / A (random)
    ActionY,   // North / Y / S (favorite)
    PagePrev,  // L1 / Q
    PageNext,  // R1 / W
    Menu,      // Start / Escape / M / Tab
    Filter,    // Select / Right Shift
    Rescan,    // F5
    Quit,      // Window close / Ctrl+C
};

class InputManager {
public:
    InputManager();
    ~InputManager();

    void open_controllers();
    void close_controllers();
    void flush();

    // Polls SDL events and fills out_actions; returns true if any user activity occurred.
    bool poll(double now_seconds, std::vector<Action>& out_actions);
    // True while a button of a controller or a key is down.
    bool is_button_down() const;
    int controller_count() const { return static_cast<int>(controllers_.size()); }

    // While a text field is open, the keyboard types instead of starting actions. The arrow keys,
    // Escape and Tab stay actions. typed() holds the text of the last poll, with '\b' for Backspace
    // and '\n' for Enter.
    void set_text_mode(bool on);
    const std::string& typed() const { return typed_; }

private:
    enum class Dir { None, Left, Right, Up, Down };

    void set_dir_held(Dir dir, bool held, double now, std::vector<Action>& out);
    bool type_key(const SDL_KeyboardEvent& key, std::vector<Action>& out);
    static Action dir_to_action(Dir d);

    std::unordered_map<SDL_JoystickID, SDL_GameController*> controllers_;
    bool dir_held_[5] = {false, false, false, false, false};
    Dir active_dir_ = Dir::None;
    double hold_start_ = 0.0;
    double next_repeat_ = 0.0;
    int repeat_count_ = 0;

    bool axis_left_ = false;
    bool axis_right_ = false;
    bool axis_up_ = false;
    bool axis_down_ = false;
    bool swap_ab_ = false;
    bool text_mode_ = false;
    std::string typed_;
};

// The button with this name on the pad, for the options that press buttons before a screenshot.
Action action_named(const std::string& name);

} // namespace rk
