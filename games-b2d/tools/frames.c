// Measure the frame times of a b2d game, without a change of the game. tools/device.py loads it with LD_PRELOAD.
//
// FRAMES_SKIP      seconds at the start that do not count (default 3)
// FRAMES_SECONDS   seconds to measure (default 8). The game then stops.
// FRAMES_OUT       file for the result, one line: frames, seconds, late, then the middle, the 95 % and the longest
//                  time of a frame, and the same three numbers for the work before the picture is ready, all in ms
#define _GNU_SOURCE
#include <dlfcn.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include <unistd.h>

#define MOST 20000
static float whole[MOST], work[MOST];

static double now(void) {
	struct timespec t;
	clock_gettime(CLOCK_MONOTONIC, &t);
	return t.tv_sec * 1e3 + t.tv_nsec / 1e6;
}

static double number(const char *name, double other) {
	const char *s = getenv(name);
	return s && *s ? atof(s) : other;
}

static int order(const void *a, const void *b) {
	float x = *(const float *)a, y = *(const float *)b;
	return (x > y) - (x < y);
}

static void result(int n) {
	const char *name = getenv("FRAMES_OUT");
	FILE *f = name ? fopen(name, "w") : stderr;
	if (!f || !n) _exit(1);
	double sum = 0;
	int late = 0;
	for (int i = 0; i < n; i++) sum += whole[i], late += whole[i] > 1.25 * 1000 / 60;
	qsort(whole, n, sizeof *whole, order);
	qsort(work, n, sizeof *work, order);
	fprintf(f, "%d %.2f %d %.1f %.1f %.1f %.1f %.1f %.1f\n", n, sum / 1000, late, whole[n / 2], whole[n * 95 / 100], whole[n - 1],
		work[n / 2], work[n * 95 / 100], work[n - 1]);
	fclose(f);
	_exit(0);
}

bool SDL_GL_SwapWindow(void *window) {
	static bool (*next)(void *);
	static double first, last;
	static int n;
	if (!next) next = (bool (*)(void *))dlsym(RTLD_NEXT, "SDL_GL_SwapWindow");
	double ready = now();
	bool ok = next(window);
	double shown = now(), skip = number("FRAMES_SKIP", 3) * 1000;
	if (!first) first = shown;
	if (shown - first > skip && last && n < MOST) whole[n] = shown - last, work[n] = ready - last, n++;
	last = shown;
	if (shown - first > skip + number("FRAMES_SECONDS", 8) * 1000 || n == MOST) result(n);
	return ok;
}
