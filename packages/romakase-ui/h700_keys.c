/* Hardware volume button daemon for Anbernic Allwinner H700 handhelds.
 *
 * Reads KEY_VOLUMEUP (115) and KEY_VOLUMEDOWN (114) from gpio-keys-volume (or
 * any input device whose name contains "volume" or "gpio-keys") and adjusts
 * the PipeWire default sink volume for the romakase user directly via wpctl.
 */

#define _GNU_SOURCE
#include <ctype.h>
#include <errno.h>
#include <fcntl.h>
#include <glob.h>
#include <linux/input.h>
#include <poll.h>
#include <pwd.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <unistd.h>

#define MAX_DEVS 16

static void str_tolower(char *s) {
    for (; *s; ++s) *s = (char)tolower((unsigned char)*s);
}

static int find_volume_fds(int fds[MAX_DEVS]) {
    glob_t g;
    int count = 0;
    if (glob("/sys/class/input/event*/device/name", 0, NULL, &g) != 0) {
        return 0;
    }
    for (size_t i = 0; i < g.gl_pathc && count < MAX_DEVS; ++i) {
        FILE *fp = fopen(g.gl_pathv[i], "r");
        if (!fp) continue;
        char name[256] = {0};
        if (fgets(name, sizeof(name), fp)) {
            str_tolower(name);
            if (strstr(name, "volume") || strstr(name, "gpio-keys")) {
                /* Extract eventN from /sys/class/input/eventN/device/name */
                const char *ev = strstr(g.gl_pathv[i], "event");
                if (ev) {
                    const char *slash = strchr(ev, '/');
                    size_t len = slash ? (size_t)(slash - ev) : strlen(ev);
                    char dev[64];
                    if (len < 32) {
                        snprintf(dev, sizeof(dev), "/dev/input/%.*s", (int)len, ev);
                        int fd = open(dev, O_RDONLY | O_NONBLOCK | O_CLOEXEC);
                        if (fd >= 0) fds[count++] = fd;
                    }
                }
            }
        }
        fclose(fp);
    }
    globfree(&g);
    return count;
}

static void adjust_volume(const char *delta) {
    struct passwd *pw = getpwnam("romakase");
    if (!pw) return;

    char runtime[64];
    snprintf(runtime, sizeof(runtime), "/run/user/%u", (unsigned)pw->pw_uid);
    struct stat st;
    if (stat(runtime, &st) != 0 || !S_ISDIR(st.st_mode)) return;

    pid_t pid = fork();
    if (pid < 0) return;
    if (pid == 0) {
        char bus[96];
        snprintf(bus, sizeof(bus), "unix:path=%s/bus", runtime);
        if (setgid(pw->pw_gid) != 0 || setuid(pw->pw_uid) != 0) _exit(126);
        setenv("XDG_RUNTIME_DIR", runtime, 1);
        setenv("DBUS_SESSION_BUS_ADDRESS", bus, 1);
        int devnull = open("/dev/null", O_WRONLY);
        if (devnull >= 0) {
            dup2(devnull, STDOUT_FILENO);
            dup2(devnull, STDERR_FILENO);
            close(devnull);
        }
        execlp("wpctl", "wpctl", "set-volume", "-l", "1.0", "@DEFAULT_AUDIO_SINK@", delta, (char *)NULL);
        _exit(127);
    }
    while (waitpid(pid, NULL, 0) < 0 && errno == EINTR) {}
}

int main(void) {
    signal(SIGPIPE, SIG_IGN);

    int fds[MAX_DEVS];
    int nfds = 0;
    for (int attempt = 0; attempt < 30; ++attempt) {
        nfds = find_volume_fds(fds);
        if (nfds > 0) break;
        sleep(1);
    }
    if (nfds == 0) return 0;

    struct pollfd pfds[MAX_DEVS];
    for (int i = 0; i < nfds; ++i) {
        pfds[i].fd = fds[i];
        pfds[i].events = POLLIN;
    }

    struct input_event evs[16];
    for (;;) {
        int r = poll(pfds, (nfds_t)nfds, -1);
        if (r < 0) {
            if (errno == EINTR) continue;
            break;
        }
        for (int i = 0; i < nfds; ++i) {
            if (!(pfds[i].revents & POLLIN)) continue;
            ssize_t n = read(pfds[i].fd, evs, sizeof(evs));
            if (n <= 0) continue;
            size_t count = (size_t)n / sizeof(struct input_event);
            for (size_t k = 0; k < count; ++k) {
                if (evs[k].type != EV_KEY || (evs[k].value != 1 && evs[k].value != 2)) continue;
                if (evs[k].code == KEY_VOLUMEUP) adjust_volume("5%+");
                else if (evs[k].code == KEY_VOLUMEDOWN) adjust_volume("5%-");
            }
        }
    }
    return 0;
}
