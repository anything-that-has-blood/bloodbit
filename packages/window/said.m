/* `said.c` for macOS: what VoiceOver learns of the window. Only Objective-C reaches the accessibility of AppKit, so this is not Blood.
   The view of the window has one child, the control that has the keys. Nothing here asks whether somebody listens: AppKit drops what nobody waits for. */
#import <Cocoa/Cocoa.h>
#include <SDL3/SDL.h>
#import <objc/runtime.h>
#include <stdint.h>
#include "said.h"

@interface BloodbitControl : NSAccessibilityElement
@property uint64_t node;
@property uint32_t mark, kind;
@property(retain) id stand;
@end

static BloodbitControl* control;
static NSWindow* place;

@implementation BloodbitControl
- (BOOL)isAccessibilityElement { return YES; }
- (BOOL)isAccessibilityEnabled { return YES; }
- (BOOL)isAccessibilityFocused { return self == control && place.keyWindow; }
- (id)accessibilityValue { return self.stand; }
- (void)dealloc { self.stand = nil; [super dealloc]; }

/* The wish goes to the next turn of the game. A control that lost the keys, or cannot do it, wants nothing. */
- (BOOL)ask:(uint32_t)wish value:(double)value for:(BOOL)able {
    if (self != control || !able) return NO;
    window_asked(self.node, self.mark, wish, value);
    return YES;
}
- (BOOL)presses { return self.kind == 2 || self.kind == 3; }
- (BOOL)slides { return self.kind == 4; }
- (BOOL)accessibilityPerformPress { return [self ask:PRESS value:0 for:self.presses]; }
- (BOOL)accessibilityPerformIncrement { return [self ask:MORE value:0 for:self.slides]; }
- (BOOL)accessibilityPerformDecrement { return [self ask:LESS value:0 for:self.slides]; }
- (void)setAccessibilityValue:(id)value {
    const double to = [value respondsToSelector:@selector(doubleValue)] ? [value doubleValue] : -1;
    [self ask:SET value:to for:self.slides && to >= 0 && to <= 100];
}
- (BOOL)isAccessibilitySelectorAllowed:(SEL)what {
    if (what == @selector(accessibilityPerformPress)) return self.presses;
    if (what == @selector(accessibilityPerformIncrement) || what == @selector(accessibilityPerformDecrement) || what == @selector(setAccessibilityValue:)) return self.slides;
    return [super isAccessibilitySelectorAllowed:what];
}
@end

static id focused(id me, SEL name) { return (void)name, control ? control : me; }

static NSString* words_of(const uint8_t* text, uint64_t length) {
    return [[[NSString alloc] initWithBytes:text length:length encoding:NSUTF8StringEncoding] autorelease] ?: @"";
}

/* SDL gives the keys to its view, and to another one while the player types. */
static void find_window(void) {
    if (place) return;
    SDL_Window** all = SDL_GetWindows(NULL);
    if (all && all[0]) place = (NSWindow*)SDL_GetPointerProperty(SDL_GetWindowProperties(all[0]), SDL_PROP_WINDOW_COCOA_WINDOW_POINTER, NULL);
    SDL_free(all);
    if (!place) return;
    class_addMethod(object_getClass(place.contentView), @selector(accessibilityFocusedUIElement), (IMP)focused, "@@:");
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

void window_keyed(uint64_t node, uint32_t mark, uint32_t kind, double value, const uint8_t* text, uint64_t length) {
    find_window();
    if (!place) return;
    @autoreleasepool {
        NSView* view = place.contentView;
        if (kind == 0) {
            [control release], control = nil;
            view.accessibilityChildren = @[];
            return;
        }
        NSString* name = words_of(text, length);
        NSNumber* number = kind == 3 || kind == 4 ? @(value) : nil;
        if (control && control.node == node && control.kind == kind) {
            control.mark = mark;
            if (![control.accessibilityLabel isEqualToString:name]) {
                control.accessibilityLabel = name;
                if (kind == 1) control.stand = name;
                NSAccessibilityPostNotification(control, NSAccessibilityTitleChangedNotification);
                window_tell(text, length);
            }
            if (number && ![number isEqual:control.stand]) {
                control.stand = number;
                NSAccessibilityPostNotification(control, NSAccessibilityValueChangedNotification);
            }
            return;
        }
        NSAccessibilityRole roles[] = {NSAccessibilityStaticTextRole, NSAccessibilityButtonRole, NSAccessibilityCheckBoxRole, NSAccessibilitySliderRole, NSAccessibilityTextFieldRole};
        [control release];
        control = [BloodbitControl new];
        control.node = node, control.mark = mark, control.kind = kind;
        control.accessibilityRole = roles[kind - 1];
        control.accessibilityLabel = name;
        control.stand = kind == 1 ? name : number;
        if (kind == 4) control.accessibilityMinValue = @0, control.accessibilityMaxValue = @100;
        control.accessibilityParent = view;
        control.accessibilityFrameInParentSpace = view.bounds;
        view.accessibilityChildren = @[control];
        NSAccessibilityPostNotification(control, NSAccessibilityFocusedUIElementChangedNotification);
    }
}

int32_t window_wire(const uint8_t* place_of, uint64_t length) { return (void)place_of, (void)length, -1; }
