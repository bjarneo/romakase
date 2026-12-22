/* Hardware volume button daemon for Anbernic Allwinner H700 handhelds.
 *
 * Reads KEY_VOLUMEUP (115) and KEY_VOLUMEDOWN (114) from gpio-keys-volume (or
 * any input device whose name contains "volume" or "gpio-keys") and adjusts
 * the PipeWire default sink volume for the romakase user directly via wpctl.
 *
 * After each change it writes the new level to VOLUME_FILE. romakase-ui and
 * romakase-play read that file to show the level on screen (volume_osd.cpp).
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
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <unistd.h>

#define MAX_DEVS 16
#define VOLUME_STEP 5
#define VOLUME_FILE "/run/romakase-volume"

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

/* Run wpctl as the romakase user and store the start of its output in out. */
static bool run_wpctl(char *const argv[], char *out, size_t size) {
    struct passwd *pw = getpwnam("romakase");
    if (!pw) return false;

    char runtime[64];
    snprintf(runtime, sizeof(runtime), "/run/user/%u", (unsigned)pw->pw_uid);
    struct stat st;
    if (stat(runtime, &st) != 0 || !S_ISDIR(st.st_mode)) return false;

    int fds[2];
    if (pipe2(fds, O_CLOEXEC) != 0) return false;

    pid_t pid = fork();
    if (pid < 0) {
        close(fds[0]);
        close(fds[1]);
        return false;
    }
    if (pid == 0) {
        char bus[96];
        snprintf(bus, sizeof(bus), "unix:path=%s/bus", runtime);
        if (setgid(pw->pw_gid) != 0 || setuid(pw->pw_uid) != 0) _exit(126);
        setenv("XDG_RUNTIME_DIR", runtime, 1);
        setenv("DBUS_SESSION_BUS_ADDRESS", bus, 1);
        dup2(fds[1], STDOUT_FILENO);
        int devnull = open("/dev/null", O_WRONLY | O_CLOEXEC);
        if (devnull >= 0) dup2(devnull, STDERR_FILENO);
        execvp("wpctl", argv);
        _exit(127);
    }
    close(fds[1]);

    size_t len = 0;
    while (len + 1 < size) {
        ssize_t n = read(fds[0], out + len, size - 1 - len);
        if (n < 0 && errno == EINTR) continue;
        if (n <= 0) break;
        len += (size_t)n;
    }
    out[len] = '\0';
    close(fds[0]);

    int status = 0;
    while (waitpid(pid, &status, 0) < 0) {
        if (errno != EINTR) return false;
    }
    return WIFEXITED(status) && WEXITSTATUS(status) == 0;
}

/* Replace the file in one step. A reader never sees a partial value, and each
 * key press gives a new file, even when the level stays at 0% or 100%. */
static void publish_volume(int percent) {
    FILE *fp = fopen(VOLUME_FILE ".tmp", "we");
    if (!fp) return;
    fprintf(fp, "%d\n", percent);
    if (fclose(fp) == 0) rename(VOLUME_FILE ".tmp", VOLUME_FILE);
}

static void adjust_volume(int steps) {
    char delta[16];
    snprintf(delta, sizeof(delta), "%d%%%c", abs(steps) * VOLUME_STEP, steps > 0 ? '+' : '-');
    char *set[] = {"wpctl", "set-volume", "-l", "1.0", "@DEFAULT_AUDIO_SINK@", delta, NULL};
    char *get[] = {"wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@", NULL};

    char line[64];
    float volume = 0.0f;
    if (!run_wpctl(set, line, sizeof(line)) || !run_wpctl(get, line, sizeof(line))) return;
    if (sscanf(line, "Volume: %f", &volume) == 1) publish_volume((int)(volume * 100.0f + 0.5f));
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
        /* Read all queued events before wpctl runs. Each press counts. The repeats
         * of a held key count as one step, so the volume stops at key release. */
        int presses = 0;
        int repeat = 0;
        for (int i = 0; i < nfds; ++i) {
            if (!(pfds[i].revents & POLLIN)) continue;
            ssize_t n;
            while ((n = read(pfds[i].fd, evs, sizeof(evs))) > 0) {
                size_t count = (size_t)n / sizeof(struct input_event);
                for (size_t k = 0; k < count; ++k) {
                    if (evs[k].type != EV_KEY) continue;
                    int step = evs[k].code == KEY_VOLUMEUP ? 1 : evs[k].code == KEY_VOLUMEDOWN ? -1 : 0;
                    if (evs[k].value == 1) presses += step;
                    else if (evs[k].value == 2 && step) repeat = step;
                }
            }
        }
        int steps = presses ? presses : repeat;
        if (steps) adjust_volume(steps);
    }
    return 0;
}
