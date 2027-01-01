/* Places in the words of a field, for `said.c` and `said.m`. Windows and macOS count in UTF-16, where some letters have two units, and the game counts letters. A field has one line. */
#pragma once
#include <stdint.h>

enum { A_LETTER, A_WORD, ALL_WORDS };
enum { SPACE = ' ' };

static inline int words_second_half(const uint16_t* text, uint32_t length, uint32_t at) {
    return at > 0 && at < length && text[at] >= 0xdc00 && text[at] < 0xe000 && text[at - 1] >= 0xd800 && text[at - 1] < 0xdc00;
}

/* A place that no letter covers: the middle of one counts as its begin. */
static inline uint32_t words_place(const uint16_t* text, uint32_t length, uint32_t at) {
    if (at >= length) return length;
    return at - (uint32_t)words_second_half(text, length, at);
}

/* From a count of letters to a place, and back. */
static inline uint32_t words_unit(const uint16_t* text, uint32_t length, uint32_t letters) {
    uint32_t at = 0;
    for (; letters > 0 && at < length; letters--) at += 1 + (uint32_t)words_second_half(text, length, at + 1);
    return at;
}
static inline uint32_t words_letter(const uint16_t* text, uint32_t length, uint32_t at) {
    uint32_t letters = 0;
    for (uint32_t i = 0; i < words_place(text, length, at); i++) letters += !words_second_half(text, length, i);
    return letters;
}

/* Whether a word begins here. The spaces behind a word belong to it. */
static inline int words_begins(const uint16_t* text, uint32_t at) { return at == 0 || (text[at - 1] == SPACE && text[at] != SPACE); }

/* The next place where a letter, a word or all of it begins, or the end. */
static inline uint32_t words_next(const uint16_t* text, uint32_t length, int size, uint32_t at) {
    if (at >= length || size == ALL_WORDS) return length;
    at += 1 + (uint32_t)words_second_half(text, length, at + 1);
    while (size == A_WORD && at < length && !words_begins(text, at)) at++;
    return at;
}

/* The place where the letter, the word or the line round a place begins. At the end there is no letter and no word, but still the line. */
static inline uint32_t words_begin(const uint16_t* text, uint32_t length, int size, uint32_t at) {
    if (size == ALL_WORDS) return 0;
    at = words_place(text, length, at);
    while (size == A_WORD && at < length && !words_begins(text, at)) at--;
    return at;
}

/* Goes so many letters, words or lines, less than 0 is back, and tells how many there were. */
static inline int words_go(const uint16_t* text, uint32_t length, int size, uint32_t* at, int count) {
    int gone = 0;
    for (; gone < count && *at < length; gone++) *at = words_next(text, length, size, *at);
    for (; gone > count && *at > 0; gone--) *at = words_begin(text, length, size, *at - 1);
    return gone;
}
