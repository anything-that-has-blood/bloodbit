/* The way back from a screen reader into the game: `said.c`, `said.m` and `reader.blood` call it, and `window_next` in `sdl.c` tells it in the next turn. */
#pragma once
#include <stdint.h>

/* The numbers of `window.Wish`. */
enum { PRESS = 1, LESS, MORE, SET };

/* From any thread, because Windows and Linux ask on threads of their own. `mark` is that of the control as the screen reader knows it. */
void window_asked(uint64_t node, uint32_t mark, uint32_t wish, double value);
