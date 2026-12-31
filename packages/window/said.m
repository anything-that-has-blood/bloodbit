/* `said.c` for macOS: what VoiceOver learns of the window. Only Objective-C reaches the accessibility of AppKit, so this is not Blood.
   The view of the window has the controls of the menu as its children, in their order. The system tells nobody whether a program listens, so the first question about the view counts as one. */
#import <Cocoa/Cocoa.h>
#include <SDL3/SDL.h>
#import <objc/runtime.h>
#include <stdint.h>
#include "said.h"

@interface BloodbitControl : NSAccessibilityElement
@property uint64_t node;
@property uint32_t mark, kind;
@property NSRect room;
@property(retain) id stand;
@end

static NSMutableArray<BloodbitControl*>* parts;
static BloodbitControl* control;
static NSWindow* place;
static SDL_Window* shown;
static bool heard;

@implementation BloodbitControl
- (BOOL)isAccessibilityElement { return YES; }
- (BOOL)isAccessibilityEnabled { return YES; }
- (BOOL)isAccessibilityFocused { return self == control && place.keyWindow; }
- (id)accessibilityValue { return self.stand; }
- (void)dealloc { self.stand = nil; [super dealloc]; }

/* The system wants points of the screen, which begin below. A control that the player must scroll to has the place of the whole view, because VoiceOver passes over what has no size. */
- (NSRect)accessibilityFrame {
    NSView* view = place.contentView;
    NSRect all = view.bounds, room = self.room;
    const CGFloat dense = shown ? SDL_GetWindowPixelDensity(shown) : 1;
    if (!NSIsEmptyRect(room)) {
        room = NSMakeRect(room.origin.x / dense, room.origin.y / dense, room.size.width / dense, room.size.height / dense);
        if (!view.isFlipped) room.origin.y = all.size.height - NSMaxY(room);
        all = room;
    }
    return [place convertRectToScreen:[view convertRect:all toView:nil]];
}

/* The wish goes to the next turn of the game. A control that is gone, or cannot do it, wants nothing. */
- (BOOL)ask:(uint32_t)wish value:(double)value for:(BOOL)able {
    if (!able || [parts indexOfObjectIdenticalTo:self] == NSNotFound) return NO;
    window_asked(self.node, self.mark, wish, value, NULL, 0);
    return YES;
}
- (void)write:(NSString*)words {
    if ([parts indexOfObjectIdenticalTo:self] == NSNotFound) return;
    NSData* text = [words dataUsingEncoding:NSUTF8StringEncoding allowLossyConversion:YES];
    window_asked(self.node, self.mark, WRITE, 0, text.bytes, text.length);
}
- (BOOL)presses { return self.kind == 2 || self.kind == 3; }
- (BOOL)slides { return self.kind == 4; }
- (BOOL)writes { return self.kind == 5; }
- (BOOL)accessibilityPerformPress { return [self ask:PRESS value:0 for:self.presses]; }
- (BOOL)accessibilityPerformIncrement { return [self ask:MORE value:0 for:self.slides]; }
- (BOOL)accessibilityPerformDecrement { return [self ask:LESS value:0 for:self.slides]; }
- (void)setAccessibilityFocused:(BOOL)yes { [self ask:KEYS value:0 for:yes]; }
- (void)setAccessibilityValue:(id)value {
    if (self.writes) {
        if ([value isKindOfClass:NSAttributedString.class]) value = [value string];
        if ([value isKindOfClass:NSString.class]) [self write:value];
        return;
    }
    const double to = [value respondsToSelector:@selector(doubleValue)] ? [value doubleValue] : -1;
    [self ask:SET value:to for:self.slides && to >= 0 && to <= 100];
}
- (BOOL)isAccessibilitySelectorAllowed:(SEL)what {
    if (what == @selector(accessibilityPerformPress)) return self.presses;
    if (what == @selector(accessibilityPerformIncrement) || what == @selector(accessibilityPerformDecrement)) return self.slides;
    if (what == @selector(setAccessibilityValue:)) return self.slides || self.writes;
    if (what == @selector(setAccessibilityFocused:)) return YES;
    return [super isAccessibilitySelectorAllowed:what];
}
@end

static id focused(id me, SEL name) { return (void)name, heard = true, control ? control : me; }
static NSArray* children(id me, SEL name) { return (void)me, (void)name, heard = true, [[parts copy] autorelease] ?: @[]; }
static id at_point(id me, SEL name, NSPoint point) {
    (void)name;
    heard = true;
    for (BloodbitControl* one in parts) if (!NSIsEmptyRect(one.room) && NSPointInRect(point, one.accessibilityFrame)) return one;
    return me;
}

static NSString* words_of(const uint8_t* text, uint64_t length) {
    return [[[NSString alloc] initWithBytes:text length:length encoding:NSUTF8StringEncoding] autorelease] ?: @"";
}

/* SDL gives the keys to its view, and to another one while the player types. */
static void find_window(void) {
    if (place) return;
    SDL_Window** all = SDL_GetWindows(NULL);
    if (all && all[0]) shown = all[0], place = (NSWindow*)SDL_GetPointerProperty(SDL_GetWindowProperties(all[0]), SDL_PROP_WINDOW_COCOA_WINDOW_POINTER, NULL);
    SDL_free(all);
    if (!place) return;
    class_addMethod(object_getClass(place.contentView), @selector(accessibilityFocusedUIElement), (IMP)focused, "@@:");
    class_addMethod(object_getClass(place.contentView), @selector(accessibilityChildren), (IMP)children, "@@:");
    class_addMethod(object_getClass(place.contentView), @selector(accessibilityHitTest:), (IMP)at_point, "@@:{CGPoint=dd}");
    Class typing = objc_getClass("SDL3TranslatorResponder");
    if (typing) class_addMethod(typing, @selector(accessibilityFocusedUIElement), (IMP)focused, "@@:");
    place.contentView.accessibilityElement = YES;
    place.contentView.accessibilityRole = NSAccessibilityGroupRole;
}

void window_tell(const uint8_t* text, uint64_t length) {
    if (!place) return;
    @autoreleasepool {
        NSAccessibilityPostNotificationWithUserInfo(place, NSAccessibilityAnnouncementRequestedNotification,
            @{NSAccessibilityAnnouncementKey: words_of(text, length), NSAccessibilityPriorityKey: @(NSAccessibilityPriorityHigh)});
    }
}

uint32_t window_listens(void) { return heard; }

static NSUInteger index_of(uint64_t node) {
    for (NSUInteger i = 0; i < parts.count; i++) if (parts[i].node == node) return i;
    return NSNotFound;
}

void window_part(uint64_t node, uint32_t mark, uint32_t kind, double value, const float* room, uint64_t numbers, const uint8_t* text, uint64_t length, const uint8_t* words, uint64_t letters) {
    find_window();
    if (!place || kind < 1 || kind > 5 || numbers != 4) return;
    @autoreleasepool {
        if (!parts) parts = [NSMutableArray new];
        NSString* name = words_of(text, length);
        id stand = kind == 1 ? name : kind == 5 ? words_of(words, letters) : kind == 3 || kind == 4 ? @(value) : nil;
        const NSUInteger at = index_of(node);
        BloodbitControl* part = at == NSNotFound ? nil : parts[at];
        if (part.kind != kind) {
            NSAccessibilityRole roles[] = {NSAccessibilityStaticTextRole, NSAccessibilityButtonRole, NSAccessibilityCheckBoxRole, NSAccessibilitySliderRole, NSAccessibilityTextFieldRole};
            BloodbitControl* made = [[BloodbitControl new] autorelease];
            made.node = node, made.kind = kind;
            made.accessibilityRole = roles[kind - 1];
            made.accessibilityLabel = name;
            made.stand = stand;
            if (kind == 4) made.accessibilityMinValue = @0, made.accessibilityMaxValue = @100;
            made.accessibilityParent = place.contentView;
            if (part && part == control) control = made;
            if (part) parts[at] = made; else [parts addObject:made];
            part = made;
        }
        part.mark = mark;
        part.room = NSMakeRect(room[0], room[1], room[2], room[3]);
        if (![part.accessibilityLabel isEqualToString:name]) {
            part.accessibilityLabel = name;
            NSAccessibilityPostNotification(part, NSAccessibilityTitleChangedNotification);
            if (part == control) window_tell(text, length);
        }
        if (stand && ![stand isEqual:part.stand]) {
            part.stand = stand;
            NSAccessibilityPostNotification(part, NSAccessibilityValueChangedNotification);
        }
    }
}

void window_parts(const uint64_t* nodes, uint64_t count) {
    if (!place) return;
    @autoreleasepool {
        NSMutableArray* now = [NSMutableArray new];
        for (uint64_t i = 0; i < count; i++) {
            const NSUInteger at = index_of(nodes[i]);
            if (at != NSNotFound) [now addObject:parts[at]];
        }
        NSMutableArray<BloodbitControl*>* old = parts;
        parts = now;
        for (BloodbitControl* one in old) {
            if ([now indexOfObjectIdenticalTo:one] != NSNotFound) continue;
            if (one == control) control = nil;
            NSAccessibilityPostNotification(one, NSAccessibilityUIElementDestroyedNotification);
        }
        [old release];
        NSAccessibilityPostNotificationWithUserInfo(place.contentView, NSAccessibilityLayoutChangedNotification, @{NSAccessibilityUIElementsKey: [[parts copy] autorelease]});
    }
}

void window_keyed(uint64_t node) {
    find_window();
    const NSUInteger at = node ? index_of(node) : NSNotFound;
    BloodbitControl* now = at == NSNotFound ? nil : parts[at];
    if (now == control) return;
    control = now;
    if (now) NSAccessibilityPostNotification(now, NSAccessibilityFocusedUIElementChangedNotification);
}

int32_t window_wire(const uint8_t* place_of, uint64_t length) { return (void)place_of, (void)length, -1; }
