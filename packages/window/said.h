/* What a screen reader learns of the controls in the window, and the way back into the game. */
#pragma once
#include <stdint.h>

/* The numbers of `window.Wish`. */
enum { PRESS = 1, LESS, MORE, SET, KEYS, WRITE, CHOOSE };

/* Whether a program asked what stands in the window. The game tells nothing of its controls before. */
uint32_t window_listens(void);
/* A control is new, or something of it is. `room` has four numbers: its corner and its size in pixels of the window, or 0 when the player must scroll to it. `words` are those in a field. `from` and `pen` say which of them are chosen, and the pen stands at `pen`: the same place twice chooses nothing. Both count letters (scalars of Unicode). `edges` has a place for each letter and the end of the last one, in pixels to the right of the corner. */
void window_part(uint64_t node, uint32_t mark, uint32_t kind, double value, const float* room, uint64_t numbers, const uint8_t* name, uint64_t length, const uint8_t* words, uint64_t letters, uint32_t from, uint32_t pen, const float* edges, uint64_t count);
/* All controls in their order. Those that are not among them are gone. */
void window_parts(const uint64_t* nodes, uint64_t count);
/* The control that has the keys, or 0. */
void window_keyed(uint64_t node);
/* Words that stand nowhere. */
void window_tell(const uint8_t* text, uint64_t length);

/* The way back: `said.c`, `said.m` and `reader.blood` call it, and `window_next` in `sdl.c` tells it in the next turn. From any thread, because Windows and Linux ask on threads of their own. `mark` is that of the control as the screen reader knows it, and `text` what it writes into a field. There `value` says how many letters stay behind the pen. To choose letters it is where they begin, and `until` where the pen goes. */
void window_asked(uint64_t node, uint32_t mark, uint32_t wish, double value, double until, const uint8_t* text, uint64_t length);
