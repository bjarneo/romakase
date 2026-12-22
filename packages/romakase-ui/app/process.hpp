#pragma once

#include <functional>
#include <stop_token>
#include <string>
#include <string_view>
#include <vector>

namespace rk {

// Run a program without a shell and wait for it. `input` goes to its stdin.
// `on_output` gets the text of stdout and stderr while the program runs.
// `stop` can end the program and its children early.
// Returns the exit status, or -1 when the program did not start.
int run_program(const std::vector<std::string>& args, const std::string& input,
                const std::function<void(std::string_view)>& on_output, std::stop_token stop = {});

// The same, but keep all of the output in `out`.
int run_capture(const std::vector<std::string>& args, std::string& out, const std::string& input = {});

} // namespace rk
