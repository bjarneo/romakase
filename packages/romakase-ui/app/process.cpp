#include "process.hpp"

#include <cerrno>
#include <csignal>
#include <sys/mman.h>
#include <sys/wait.h>
#include <unistd.h>

namespace rk {

int run_program(const std::vector<std::string>& args, const std::string& input,
                const std::function<void(std::string_view)>& on_output, std::stop_token stop) {
    const bool group = stop.stop_possible();
    std::vector<char*> argv;
    argv.reserve(args.size() + 1);
    for (const auto& s : args) argv.push_back(const_cast<char*>(s.c_str()));
    argv.push_back(nullptr);

    // A memory file instead of a pipe: a program that stops early cannot raise SIGPIPE here.
    int infd = -1;
    if (!input.empty()) {
        infd = memfd_create("stdin", MFD_CLOEXEC);
        if (infd < 0 || write(infd, input.data(), input.size()) != static_cast<ssize_t>(input.size()) ||
            lseek(infd, 0, SEEK_SET) != 0) {
            if (infd >= 0) close(infd);
            return -1;
        }
    }

    int pipefd[2];
    if (pipe(pipefd) != 0) {
        if (infd >= 0) close(infd);
        return -1;
    }
    const pid_t pid = fork();
    if (pid == 0) {
        if (group) setpgid(0, 0);
        if (infd >= 0) dup2(infd, STDIN_FILENO);
        close(pipefd[0]);
        dup2(pipefd[1], STDOUT_FILENO);
        dup2(pipefd[1], STDERR_FILENO);
        close(pipefd[1]);
        execvp(argv[0], argv.data());
        _exit(127);
    }
    if (infd >= 0) close(infd);
    close(pipefd[1]);
    if (pid < 0) {
        close(pipefd[0]);
        return -1;
    }

    // Both processes set the group, so it exists before the first signal.
    if (group) setpgid(pid, pid);
    const std::stop_callback on_stop(stop, [pid] { kill(-pid, SIGTERM); });

    char buf[1024];
    for (;;) {
        const ssize_t n = read(pipefd[0], buf, sizeof(buf));
        if (n < 0 && errno == EINTR) continue;
        if (n <= 0) break;
        on_output(std::string_view(buf, static_cast<size_t>(n)));
    }
    close(pipefd[0]);

    int status = 0;
    while (waitpid(pid, &status, 0) < 0) {
        if (errno != EINTR) return -1;
    }
    return WIFEXITED(status) ? WEXITSTATUS(status) : -1;
}

int run_capture(const std::vector<std::string>& args, std::string& out, const std::string& input) {
    out.clear();
    return run_program(args, input, [&](std::string_view text) { out += text; });
}

} // namespace rk
