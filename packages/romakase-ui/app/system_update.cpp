#include "system_update.hpp"
#include "process.hpp"

#include <algorithm>
#include <cctype>
#include <cstdlib>
#include <filesystem>
#include <fstream>

namespace rk {

namespace {

// romakase-update prints short messages. Make a sentence of them.
std::string sentence(std::string text) {
    while (!text.empty() && std::isspace(static_cast<unsigned char>(text.back()))) text.pop_back();
    if (text.empty()) return text;
    text[0] = static_cast<char>(std::toupper(static_cast<unsigned char>(text[0])));
    if (text.back() != '.') text += '.';
    return text;
}

// The last line of a program without its name in front.
std::string last_message(const std::string& output, std::string_view program) {
    std::string text = output;
    while (!text.empty() && text.back() == '\n') text.pop_back();
    if (const auto line = text.rfind('\n'); line != std::string::npos) text.erase(0, line + 1);
    if (text.starts_with(program)) text.erase(0, program.size());
    return sentence(text);
}

std::string release_value(const std::string& path, std::string_view key) {
    std::ifstream in(path);
    std::string line;
    while (std::getline(in, line)) {
        if (line.size() > key.size() && line.starts_with(key) && line[key.size()] == '=') return line.substr(key.size() + 1);
    }
    return {};
}

} // namespace

void parse_update_line(std::string_view line, SystemUpdate& update) {
    using State = SystemUpdate::State;
    const auto space = line.find(' ');
    if (space == std::string_view::npos) return;
    const std::string_view key = line.substr(0, space);
    const std::string value(line.substr(space + 1));
    if (key == "state") {
        update.state = value == "available" ? State::Available : value == "restart" ? State::Restart : State::Current;
    } else if (key == "version") {
        update.version = value;
    } else if (key == "date") {
        update.date = value;
    } else if (key == "size") {
        update.size = std::strtoll(value.c_str(), nullptr, 10);
    } else if (key == "progress") {
        const auto split = value.find(' ');
        if (split == std::string::npos) return;
        update.state = State::Installing;
        update.step = value.substr(0, split);
        update.percent = std::clamp(std::atoi(value.c_str() + split + 1), 0, 100);
    } else if (key == "done") {
        update.state = State::Restart;
        update.version = value;
    } else if (key == "error") {
        update.state = State::Failed;
        update.error = sentence(value);
    }
}

SystemUpdate check_system_update(const Paths& paths, std::stop_token stop) {
    SystemUpdate update;
    std::string pending;
    run_program({paths.update_bin, "--check", "--porcelain"}, {}, [&](std::string_view text) {
        pending += text;
        for (std::size_t end; (end = pending.find('\n')) != std::string::npos; pending.erase(0, end + 1)) {
            parse_update_line(std::string_view(pending).substr(0, end), update);
        }
    }, stop);
    if (update.state == SystemUpdate::State::Unknown) {
        update.state = SystemUpdate::State::Failed;
        update.error = "The check for updates did not finish.";
    }
    return update;
}

std::string start_system_update() {
    std::string out;
    if (run_capture({"sudo", "-n", "/usr/bin/systemctl", "start", "romakase-update.service"}, out) == 0) return {};
    return out.empty() ? "The update did not start." : last_message(out, "sudo: ");
}

std::string roll_back_system(const Paths& paths) {
    std::string out;
    if (run_capture({"sudo", "-n", paths.update_bin, "--rollback"}, out) == 0) return {};
    return out.empty() ? "The previous system is not available." : last_message(out, "romakase-update: ");
}

SystemUpdate read_update_state(const Paths& paths) {
    using State = SystemUpdate::State;
    SystemUpdate update;
    std::ifstream in(paths.update_progress);
    std::string line;
    while (std::getline(in, line)) parse_update_line(line, update);

    std::error_code ec;
    const bool running = std::filesystem::exists(paths.update_group, ec);
    if (running && update.state != State::Restart && update.state != State::Failed) {
        update.state = State::Installing;
    } else if (update.state == State::Installing) {
        update.state = State::Failed;
        update.error = "The update stopped. Install it again to continue.";
    }

    // Another install or a rollback can also wait for the restart.
    if (update.state == State::Unknown || update.state == State::Restart) {
        const std::string installed = paths.boot_dir + "/romakase-release";
        const std::string date = release_value(installed, "ROMAKASE_BUILD_DATE");
        const bool other = !date.empty() && date != release_value(paths.release_file, "ROMAKASE_BUILD_DATE");
        update.state = other ? State::Restart : State::Unknown;
        if (other) update.version = release_value(installed, "ROMAKASE_VERSION");
    }
    return update;
}

std::string running_version(const Paths& paths) { return release_value(paths.release_file, "ROMAKASE_VERSION"); }

std::string previous_version(const Paths& paths) {
    return release_value(paths.boot_dir + "/romakase-release.prev", "ROMAKASE_VERSION");
}

} // namespace rk
