// `host.Fetch`, whose text says what each of them means.
#pragma once
#include <stdbool.h>
#include <stdint.h>

typedef struct {
    const char *address, *to, *answer;
    uint64_t at, size, most;
    uint32_t silence;
    bool moves, free;
} Fetch;

void open_door(void);
// In android.c and apple.m. They come back at once.
void phone_fetch(const Fetch *wish);
void phone_stop(const char *to);
