/* Uses the control of `said.m` as VoiceOver does, inside of one program and in a window that nobody sees: `sh tools/speech/inside.sh`. So it needs no right, and shows and presses nothing on the desk. */
#import <Cocoa/Cocoa.h>
#include <SDL3/SDL.h>
#include "said.h"

typedef struct { uint32_t kind, pressed, echo, button, buttons, clicks, ctrl, shift; int64_t key; float x, y, across, down; } Happening;
void window_keyed(uint64_t node, uint32_t mark, uint32_t kind, double value, const uint8_t* text, uint64_t length);
int32_t window_next(Happening* to, SDL_Event* pad);

enum { ASKED = 21, BUTTON_KIND = 2, CHECK_KIND, SLIDER_KIND, FIELD_KIND };
static const uint64_t node = 1099511627790;
static int faults;

static void want(bool good, const char* what) {
    printf("%s %s\n", good ? "good " : "WRONG", what);
    faults += !good;
}

static id told(uint32_t mark, uint32_t kind, double value, const char* name) {
    window_keyed(node, mark, kind, value, (const uint8_t*)name, strlen(name));
    for (NSWindow* one in NSApp.windows) if (one.contentView.accessibilityChildren.count) return one.contentView.accessibilityChildren[0];
    return nil;
}

/* The next wish, or one of the kind 0. SDL ends a row of events with a mark of its own, so a new event can stand behind the old mark: a game sees it in its next turn. */
static Happening wish(void) {
    Happening one;
    SDL_Event pad;
    for (int turn = 0; turn < 3; turn++) while (window_next(&one, &pad)) if (one.kind == ASKED) return one;
    return (Happening){0};
}

static bool is(Happening one, uint32_t mark, uint32_t what, float value) { return one.kind == ASKED && one.key == (int64_t)node && one.clicks == mark && one.button == what && one.x == value; }
static bool may(id part, SEL what) { return [part isAccessibilitySelectorAllowed:what]; }

int main(void) {
    @autoreleasepool {
        SDL_SetHint(SDL_HINT_MAC_BACKGROUND_APP, "1");
        if (!SDL_Init(SDL_INIT_VIDEO) || !SDL_CreateWindow("asks", 320, 200, SDL_WINDOW_HIDDEN)) { fprintf(stderr, "%s\n", SDL_GetError()); return 2; }
        const SEL press = @selector(accessibilityPerformPress), more = @selector(accessibilityPerformIncrement), less = @selector(accessibilityPerformDecrement), set = @selector(setAccessibilityValue:);

        id button = [told(4294967295, BUTTON_KIND, 0, "Go on") retain];
        want(may(button, press) && !may(button, more) && !may(button, less) && !may(button, set), "a button can be pressed, and has no value");
        want([button accessibilityPerformPress] && is(wish(), 4294967295, PRESS, 0), "a press goes to the game, with the mark of the control");
        want(![button accessibilityPerformIncrement] && wish().kind == 0, "a button takes no step");
        told(8, BUTTON_KIND, 0, "Go on now");
        want([button accessibilityPerformPress] && is(wish(), 8, PRESS, 0), "a button with other words brings their mark");

        id box = [told(9, CHECK_KIND, 1, "Subtitles") retain];
        want(![button accessibilityPerformPress] && wish().kind == 0, "a button that lost the keys does nothing");
        want(may(box, press) && [[box accessibilityValue] intValue] == 1 && [box accessibilityPerformPress] && is(wish(), 9, PRESS, 0), "a check box is switched");

        id slider = [told(10, SLIDER_KIND, 100, "Sound") retain];
        want(!may(slider, press) && may(slider, more) && may(slider, less) && may(slider, set), "a slider moves, and nobody presses it");
        want([slider accessibilityPerformDecrement] && is(wish(), 10, LESS, 0) && [slider accessibilityPerformIncrement] && is(wish(), 10, MORE, 0), "a slider takes a step down and up");
        [slider setAccessibilityValue:@37.5];
        want(is(wish(), 10, SET, 37.5f) && [[slider accessibilityValue] doubleValue] == 100, "a slider goes to a place, and shows it only when the game says so");
        told(10, SLIDER_KIND, 40, "Sound");
        want([[slider accessibilityValue] doubleValue] == 40, "the game says where the slider stands");
        [slider setAccessibilityValue:@101], [slider setAccessibilityValue:@(NAN)], [slider setAccessibilityValue:nil];
        want(wish().kind == 0, "a place that there is not moves nothing");

        id field = [told(11, FIELD_KIND, 0, "Name") retain];
        want(!may(field, press) && !may(field, set) && ![field accessibilityPerformPress] && wish().kind == 0, "a field is typed into with the keys");
        window_keyed(0, 0, 0, 0, NULL, 0);
        want(![field accessibilityPerformPress] && ![slider accessibilityPerformIncrement] && wish().kind == 0, "without a menu nothing is pressed");
        SDL_Quit();
    }
    return faults != 0;
}
