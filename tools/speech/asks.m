/* Uses the controls of `said.m` as VoiceOver does, inside of one program and in a window that nobody sees: `sh tools/speech/inside.sh`. So it needs no right, and shows and presses nothing on the desk. */
#import <Cocoa/Cocoa.h>
#include <SDL3/SDL.h>
#include "said.h"

typedef struct { uint32_t kind, pressed, echo, button, buttons, clicks, ctrl, shift; int64_t key; float x, y, across, down; } Happening;
int32_t window_next(Happening* to, SDL_Event* pad);
uint64_t window_typed(uint8_t* text, uint64_t room);

enum { ASKED = 21, BUTTON_KIND = 2, CHECK_KIND, SLIDER_KIND, FIELD_KIND };
enum { WIDE = 320, HIGH = 200 };
static const uint64_t first = 1099511627790;
static NSView* view;
static int faults, caret_moves;

/* Stands before that of the system, which would not say what it was told. */
void NSAccessibilityPostNotification(id part, NSAccessibilityNotificationName what) { caret_moves += part != nil && [what isEqual:NSAccessibilitySelectedTextChangedNotification]; }

static void want(bool good, const char* what) {
    printf("%s %s\n", good ? "good " : "WRONG", what);
    faults += !good;
}

static NSArray* children(void) { return view.accessibilityChildren; }

/* A control as the game tells it, with the words in it. Those behind each other in a menu are 40 pixels apart. */
static void tell_chosen(uint64_t node, uint32_t mark, uint32_t kind, double value, const char* name, const char* inside, uint32_t from, uint32_t pen, const float* edges, uint64_t count) {
    const float room[] = {10, 20 + 40 * (float)(node - first), 100, 30};
    window_part(node, mark, kind, value, room, 4, (const uint8_t*)name, strlen(name), (const uint8_t*)inside, strlen(inside), from, pen, edges, count);
}
static void tell_field(uint64_t node, uint32_t mark, uint32_t kind, double value, const char* name, const char* inside) { tell_chosen(node, mark, kind, value, name, inside, 0, 0, NULL, 0); }
static void tell(uint64_t node, uint32_t mark, uint32_t kind, double value, const char* name) { tell_field(node, mark, kind, value, name, ""); }

/* The only control of the menu, with the keys. */
static id alone(uint32_t mark, uint32_t kind, double value, const char* name) {
    tell(first, mark, kind, value, name);
    window_parts(&first, 1);
    window_keyed(first);
    return children().count == 1 ? children()[0] : nil;
}

/* The next wish, or one of the kind 0. SDL ends a row of events with a mark of its own, so a new event can stand behind the old mark: a game sees it in its next turn. */
static Happening wish(void) {
    Happening one;
    SDL_Event pad;
    for (int turn = 0; turn < 3; turn++) while (window_next(&one, &pad)) if (one.kind == ASKED) return one;
    return (Happening){0};
}

static bool of(Happening one, uint64_t node, uint32_t mark, uint32_t what, float value) { return one.kind == ASKED && one.key == (int64_t)node && one.clicks == mark && one.button == what && one.x == value; }
static bool is(Happening one, uint32_t mark, uint32_t what, float value) { return of(one, first, mark, what, value); }
static bool chooses(float from, float to) { const Happening one = wish(); return is(one, 30, CHOOSE, from) && one.y == to; }
/* What the last wish writes. */
static bool writes(const char* wanted) {
    static uint8_t text[4096];
    const uint64_t length = window_typed(text, sizeof(text));
    return length == strlen(wanted) && memcmp(text, wanted, length) == 0;
}
static bool may(id part, SEL what) { return [part isAccessibilitySelectorAllowed:what]; }

int main(void) {
    @autoreleasepool {
        SDL_SetHint(SDL_HINT_MAC_BACKGROUND_APP, "1");
        if (!SDL_Init(SDL_INIT_VIDEO) || !SDL_CreateWindow("asks", WIDE, HIGH, SDL_WINDOW_HIDDEN)) { fprintf(stderr, "%s\n", SDL_GetError()); return 2; }
        const SEL press = @selector(accessibilityPerformPress), more = @selector(accessibilityPerformIncrement), less = @selector(accessibilityPerformDecrement), set = @selector(setAccessibilityValue:);
        window_keyed(0);
        view = NSApp.windows[0].contentView;
        wish();
        want(!window_listens(), "nobody asked yet, so the game tells nothing");
        want(children().count == 0 && window_listens(), "the first question wakes the game");

        id button = [alone(4294967295, BUTTON_KIND, 0, "Go on") retain];
        want(may(button, press) && !may(button, more) && !may(button, less) && !may(button, set), "a button can be pressed, and has no value");
        want([button accessibilityPerformPress] && is(wish(), 4294967295, PRESS, 0), "a press goes to the game, with the mark of the control");
        want(![button accessibilityPerformIncrement] && wish().kind == 0, "a button takes no step");
        alone(8, BUTTON_KIND, 0, "Go on now");
        want([button accessibilityPerformPress] && is(wish(), 8, PRESS, 0), "a button with other words brings their mark");

        id box = [alone(9, CHECK_KIND, 1, "Subtitles") retain];
        want(![button accessibilityPerformPress] && wish().kind == 0, "a button that is gone does nothing");
        want(may(box, press) && [[box accessibilityValue] intValue] == 1 && [box accessibilityPerformPress] && is(wish(), 9, PRESS, 0), "a check box is switched");

        id slider = [alone(10, SLIDER_KIND, 100, "Sound") retain];
        want(!may(slider, press) && may(slider, more) && may(slider, less) && may(slider, set), "a slider moves, and nobody presses it");
        want([slider accessibilityPerformDecrement] && is(wish(), 10, LESS, 0) && [slider accessibilityPerformIncrement] && is(wish(), 10, MORE, 0), "a slider takes a step down and up");
        [slider setAccessibilityValue:@37.5];
        want(is(wish(), 10, SET, 37.5f) && [[slider accessibilityValue] doubleValue] == 100, "a slider goes to a place, and shows it only when the game says so");
        alone(10, SLIDER_KIND, 40, "Sound");
        want([[slider accessibilityValue] doubleValue] == 40, "the game says where the slider stands");
        [slider setAccessibilityValue:@101], [slider setAccessibilityValue:@(NAN)], [slider setAccessibilityValue:nil];
        want(wish().kind == 0, "a place that there is not moves nothing");

        const uint64_t menu[] = {first + 2, first, first + 1};
        tell(first + 1, 21, BUTTON_KIND, 0, "Quit"), tell(first + 2, 22, CHECK_KIND, 0, "Rain");
        window_parts(menu, 3);
        NSArray* all = [children() retain];
        want(all.count == 3 && [[all[0] accessibilityLabel] isEqual:@"Rain"] && all[1] == slider && [[all[2] accessibilityLabel] isEqual:@"Quit"], "all controls are there, in the order of the menu");
        want([[slider accessibilityLabel] isEqual:@"Sound"] && view.accessibilityFocusedUIElement == slider, "the keys stay where they were");
        want([all[2] accessibilityPerformPress] && of(wish(), first + 1, 21, PRESS, 0), "a control without the keys is pressed directly");
        [all[0] setAccessibilityFocused:YES];
        want(may(all[0], @selector(setAccessibilityFocused:)) && of(wish(), first + 2, 22, KEYS, 0) && view.accessibilityFocusedUIElement == slider, "a control asks for the keys, and gets them only when the game says so");
        [all[0] setAccessibilityFocused:NO];
        window_keyed(first + 2);
        want(view.accessibilityFocusedUIElement == all[0] && wish().kind == 0, "the game gives the keys");

        const NSRect window = view.window.frame, there = [all[2] accessibilityFrame];
        const CGFloat dense = SDL_GetWindowPixelDensity(SDL_GetWindows(NULL)[0]);
        want(fabs(there.origin.x - window.origin.x - 10 / dense) < 0.01 && fabs(there.size.width - 100 / dense) < 0.01 && fabs(there.size.height - 30 / dense) < 0.01
            && fabs(window.origin.y + view.bounds.size.height - 60 / dense - NSMaxY(there)) < 0.01, "a control says where it is on the screen");
        want([view accessibilityHitTest:NSMakePoint(NSMidX(there), NSMidY(there))] == all[2] && [view accessibilityHitTest:NSMakePoint(NSMaxX(there) + 5, NSMidY(there))] == view, "the control under the mouse is found");
        const float nowhere[4] = {0};
        window_part(first + 1, 21, BUTTON_KIND, 0, nowhere, 4, (const uint8_t*)"Quit", 4, NULL, 0, 0, 0, NULL, 0);
        want([view accessibilityHitTest:NSMakePoint(NSMidX(there), NSMidY(there))] == view && NSEqualRects([all[2] accessibilityFrame], [view.window convertRectToScreen:view.bounds]), "one that the player must scroll to is not under the mouse, and has the place of the window");

        window_parts(menu, 1);
        want(children().count == 1 && ![slider accessibilityPerformIncrement] && ![all[2] accessibilityPerformPress] && wish().kind == 0, "controls that are gone do nothing");
        tell_field(first, 30, FIELD_KIND, 0, "Your name", "Zoë");
        window_parts(&first, 1);
        NSAccessibilityElement* field = [children()[0] retain];
        want([[field accessibilityLabel] isEqual:@"Your name"] && [[field accessibilityValue] isEqual:@"Zoë"] && [field.accessibilityRole isEqual:NSAccessibilityTextFieldRole], "a field has its name and the words in it");
        [field setAccessibilityValue:@"Ada of the hill, größer"];
        want(may(field, set) && !may(field, press) && is(wish(), 30, WRITE, 0) && writes("Ada of the hill, größer") && [[field accessibilityValue] isEqual:@"Zoë"], "a field is written, and shows it only when the game says so");
        tell_field(first, 30, FIELD_KIND, 0, "Your name", "Ada");
        want([[field accessibilityValue] isEqual:@"Ada"] && children()[0] == field, "the game says what is in the field");
        NSString* far = [@"" stringByPaddingToLength:3000 withString:@"far " startingAtIndex:0];
        [field setAccessibilityValue:far];
        want(is(wish(), 30, WRITE, 0) && writes(far.UTF8String), "long words come whole");
        [field setAccessibilityValue:@""];
        want(is(wish(), 30, WRITE, 0) && writes(""), "a field is emptied");
        [field setAccessibilityValue:@3], [field setAccessibilityValue:nil];
        want(wish().kind == 0, "a number is no text for a field");

        /* The heart is two units of UTF-16 and one letter. Each letter is 10 pixels wide, and the field begins 4 pixels before the first one. */
        const float edges[] = {4, 14, 24, 34, 44, 54, 64, 74, 84};
        tell_chosen(first, 30, FIELD_KIND, 0, "Your name", "Zoë 💜 Ri", 8, 8, edges, 9);
        want(field.accessibilityNumberOfCharacters == 9 && NSEqualRanges(field.accessibilitySelectedTextRange, NSMakeRange(9, 0)) && [field.accessibilitySelectedText isEqual:@""], "the caret stands behind the last letter");
        caret_moves = 0;
        tell_chosen(first, 30, FIELD_KIND, 0, "Your name", "Zoë 💜 Ri", 6, 4, edges, 9);
        want(NSEqualRanges(field.accessibilitySelectedTextRange, NSMakeRange(4, 3)) && [field.accessibilitySelectedText isEqual:@"💜 "] && caret_moves == 1, "a letter of two units is chosen whole, also from behind");
        want([[field accessibilityStringForRange:NSMakeRange(0, 3)] isEqual:@"Zoë"] && [[field accessibilityStringForRange:NSMakeRange(5, 1)] isEqual:@"💜"] && [[field accessibilityStringForRange:NSMakeRange(7, NSUIntegerMax - 7)] isEqual:@"Ri"]
            && [[field accessibilityStringForRange:NSMakeRange(NSNotFound, 1)] isEqual:@""] && [[[field accessibilityAttributedStringForRange:NSMakeRange(2, 1)] string] isEqual:@"ë"], "the words are read in parts, and a place that there is not has none");
        want(NSEqualRanges([field accessibilityRangeForIndex:5], NSMakeRange(4, 2)) && NSEqualRanges([field accessibilityRangeForIndex:9], NSMakeRange(9, 0)) && NSEqualRanges([field accessibilityRangeForLine:0], NSMakeRange(0, 9)) && [field accessibilityLineForIndex:4] == 0, "a letter says where it is, and all of them are one line");
        const NSRect border = [field accessibilityFrame], heart = [field accessibilityFrameForRange:NSMakeRange(4, 2)];
        want(fabs(heart.origin.x - border.origin.x - 44 / dense) < 0.01 && fabs(heart.size.width - 10 / dense) < 0.01 && NSMinY(heart) == NSMinY(border) && NSHeight(heart) == NSHeight(border), "a letter has its place on the screen");
        want(NSEqualRanges([field accessibilityRangeForPosition:NSMakePoint(NSMidX(heart), NSMidY(heart))], NSMakeRange(4, 2)) && NSEqualRanges([field accessibilityRangeForPosition:NSMakePoint(NSMaxX(border), NSMidY(border))], NSMakeRange(9, 0)), "the letter under a point is found");
        want(NSEqualRanges(field.accessibilityVisibleCharacterRange, NSMakeRange(0, 9)), "all letters are seen");
        tell_chosen(first, 30, FIELD_KIND, 0, "Your name", "Zoë 💜 Ri", 6, 4, edges, 9);
        want(caret_moves == 1, "the system hears of the caret only when it moves");
        const float shifted[] = {-31, -21, -11, -1, 9, 19, 29, 100, 110};
        tell_chosen(first, 30, FIELD_KIND, 0, "Your name", "Zoë 💜 Ri", 6, 4, shifted, 9);
        want(NSEqualRanges(field.accessibilityVisibleCharacterRange, NSMakeRange(3, 5)), "letters that left the field are not seen");
        [field setAccessibilitySelectedTextRange:NSMakeRange(4, 2)];
        want(chooses(4, 5) && field.accessibilitySelectedTextRange.length == 3, "a screen reader chooses letters, and the field shows it only when the game says so");
        [field setAccessibilitySelectedTextRange:NSMakeRange(7, 0)];
        want(chooses(6, 6), "it moves the caret, and the game counts letters");
        [field setAccessibilitySelectedTextRange:NSMakeRange(10, 0)];
        want(wish().kind == 0, "a place behind the end is none for the caret");
        [field setAccessibilitySelectedText:@"of "];
        want(is(wish(), 30, WRITE, 2) && writes("Zoë of Ri"), "words take the place of the chosen ones, and the caret stays behind them");
        want(may(field, @selector(accessibilitySelectedTextRange)) && may(field, @selector(setAccessibilitySelectedTextRange:)) && !may(all[2], @selector(accessibilitySelectedTextRange)) && !may(all[2], @selector(accessibilityStringForRange:)), "only a field has a caret");
        window_parts(NULL, 0);
        [field setAccessibilityValue:@"Late"], [field setAccessibilitySelectedTextRange:NSMakeRange(0, 1)], [field setAccessibilitySelectedText:@"x"];
        want(wish().kind == 0, "a field that is gone takes no words");
        want(children().count == 0 && view.accessibilityFocusedUIElement == view, "without a menu the window alone is there");
        SDL_Quit();
    }
    return faults != 0;
}
