/* `said.c` for macOS: what VoiceOver learns of the window. Only Objective-C reaches the accessibility of AppKit, so this is not Blood.
   The view of the window has the controls of the menu as its children, in their order. The system tells nobody whether a program listens, so the first question about the view counts as one. */
#import <Cocoa/Cocoa.h>
#include <SDL3/SDL.h>
#import <objc/runtime.h>
#include <stdint.h>
#include "said.h"
#include "words.h"

@interface BloodbitControl : NSAccessibilityElement
@property uint64_t node;
@property uint32_t mark, kind;
@property NSRect room;
@property(retain) id stand;
/* In a field the ends of what is chosen, in units of UTF-16, and the place of each letter. */
@property uint32_t from, pen;
@property(retain) NSData* edges;
@end

static NSMutableArray<BloodbitControl*>* parts;
static BloodbitControl* control;
static NSWindow* place;
static SDL_Window* shown;
static bool heard;

/* What only a field knows. Without this list the system would say that a button has words too. */
static bool is_of_words(SEL what) {
    const SEL all[] = {@selector(accessibilityNumberOfCharacters), @selector(accessibilitySelectedText), @selector(accessibilitySelectedTextRange), @selector(accessibilitySelectedTextRanges), @selector(accessibilityVisibleCharacterRange),
        @selector(accessibilityInsertionPointLineNumber), @selector(accessibilityLineForIndex:), @selector(accessibilityRangeForLine:), @selector(accessibilityStyleRangeForIndex:), @selector(accessibilityStringForRange:),
        @selector(accessibilityAttributedStringForRange:), @selector(accessibilityRangeForIndex:), @selector(accessibilityFrameForRange:), @selector(accessibilityRangeForPosition:),
        @selector(setAccessibilitySelectedTextRange:), @selector(setAccessibilitySelectedTextRanges:), @selector(setAccessibilitySelectedText:)};
    for (size_t i = 0; i < SDL_arraysize(all); i++) if (what == all[i]) return true;
    return false;
}

@implementation BloodbitControl
- (BOOL)isAccessibilityElement { return YES; }
- (BOOL)isAccessibilityEnabled { return YES; }
- (BOOL)isAccessibilityFocused { return self == control && place.keyWindow; }
- (id)accessibilityValue { return self.stand; }
- (void)dealloc { self.stand = nil, self.edges = nil; [super dealloc]; }

/* The system wants points of the screen, which begin below. A control that the player must scroll to has the place of the whole view, because VoiceOver passes over what has no size. */
- (NSRect)accessibilityFrame { return [self onScreen:self.room]; }
- (NSRect)onScreen:(NSRect)room {
    NSView* view = place.contentView;
    NSRect all = view.bounds;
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
    window_asked(self.node, self.mark, wish, value, 0, NULL, 0);
    return YES;
}
/* So many letters stay behind the pen. */
- (void)write:(NSString*)words behind:(uint32_t)letters {
    if ([parts indexOfObjectIdenticalTo:self] == NSNotFound) return;
    NSData* text = [words dataUsingEncoding:NSUTF8StringEncoding allowLossyConversion:YES];
    window_asked(self.node, self.mark, WRITE, letters, 0, text.bytes, text.length);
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
        if ([value isKindOfClass:NSString.class]) [self write:value behind:0];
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
    if (is_of_words(what)) return self.writes;
    return [super isAccessibilitySelectorAllowed:what];
}

/* The words of a field. The system counts units of UTF-16, and a place beyond the words is their end. */
- (NSUInteger)units_inside { return self.writes ? [self.stand length] : 0; }
- (NSInteger)accessibilityNumberOfCharacters { return (NSInteger)self.units_inside; }
- (NSRange)accessibilitySelectedTextRange { return NSMakeRange(MIN(self.from, self.pen), MAX(self.from, self.pen) - MIN(self.from, self.pen)); }
- (NSArray<NSValue*>*)accessibilitySelectedTextRanges { return @[[NSValue valueWithRange:self.accessibilitySelectedTextRange]]; }
- (NSString*)accessibilitySelectedText { return [self accessibilityStringForRange:self.accessibilitySelectedTextRange]; }
- (NSInteger)accessibilityInsertionPointLineNumber { return 0; }
- (NSInteger)accessibilityLineForIndex:(NSInteger)index { return (void)index, 0; }
- (NSRange)accessibilityRangeForLine:(NSInteger)line { return line == 0 ? NSMakeRange(0, self.units_inside) : NSMakeRange(NSNotFound, 0); }
- (NSRange)accessibilityStyleRangeForIndex:(NSInteger)index { return (void)index, NSMakeRange(0, self.units_inside); }
- (NSString*)accessibilityStringForRange:(NSRange)range {
    const NSRange whole = [self whole:range];
    return self.writes ? [self.stand substringWithRange:whole] : nil;
}
- (NSAttributedString*)accessibilityAttributedStringForRange:(NSRange)range { return self.writes ? [[[NSAttributedString alloc] initWithString:[self accessibilityStringForRange:range]] autorelease] : nil; }
- (NSRange)accessibilityRangeForIndex:(NSInteger)index {
    const NSUInteger at = index < 0 ? NSNotFound : (NSUInteger)index;
    return at < self.units_inside ? [self.stand rangeOfComposedCharacterSequenceAtIndex:at] : NSMakeRange(self.units_inside, 0);
}
- (NSRect)accessibilityFrameForRange:(NSRange)range {
    const NSRange whole = [self whole:range];
    NSRect room = self.room;
    if (NSIsEmptyRect(room)) return NSZeroRect;
    const CGFloat left = [self edge:whole.location];
    /* The system takes a place without a width for none, and the caret is a line. */
    room.size.width = MAX([self edge:NSMaxRange(whole)] - left, 1), room.origin.x = left;
    return [self onScreen:room];
}
/* The letter under a point of the screen, or the end behind the last one. */
- (NSRange)accessibilityRangeForPosition:(NSPoint)point {
    const NSUInteger count = self.units_inside;
    for (NSUInteger at = 0; at < count;) {
        const NSRange letter = [self whole:NSMakeRange(at, 1)];
        const NSRect room = [self accessibilityFrameForRange:letter];
        if (point.x < NSMaxX(room)) return letter;
        at = NSMaxRange(letter);
    }
    return NSMakeRange(count, 0);
}
- (NSRange)accessibilityVisibleCharacterRange {
    const NSUInteger count = self.units_inside;
    NSUInteger from = 0, to = count;
    while (from < to && [self edge:from + 1] <= NSMinX(self.room)) from++;
    while (to > from && [self edge:to - 1] >= NSMaxX(self.room)) to--;
    return [self whole:NSMakeRange(from, to - from)];
}
- (void)setAccessibilitySelectedTextRange:(NSRange)range {
    if (!self.writes || range.location > self.units_inside || [parts indexOfObjectIdenticalTo:self] == NSNotFound) return;
    const NSRange whole = [self whole:range];
    window_asked(self.node, self.mark, CHOOSE, [self letter:whole.location], [self letter:NSMaxRange(whole)], NULL, 0);
}
- (void)setAccessibilitySelectedTextRanges:(NSArray<NSValue*>*)ranges { if (ranges.count == 1) [self setAccessibilitySelectedTextRange:ranges[0].rangeValue]; }
- (void)setAccessibilitySelectedText:(NSString*)words {
    if (!self.writes || ![words isKindOfClass:NSString.class]) return;
    const NSRange chosen = self.accessibilitySelectedTextRange;
    [self write:[self.stand stringByReplacingCharactersInRange:chosen withString:words] behind:[self letter:[self.stand length]] - [self letter:NSMaxRange(chosen)]];
}

/* The same range in the words, without half letters: one that is cut counts whole. */
- (NSRange)whole:(NSRange)range {
    const uint32_t count = (uint32_t)self.units_inside;
    if (range.location >= count) return NSMakeRange(count, 0);
    const uint32_t last = (uint32_t)(range.length > count - range.location ? count : NSMaxRange(range));
    NSData* units = [self units];
    const uint32_t from = words_place(units.bytes, count, (uint32_t)range.location);
    uint32_t to = words_place(units.bytes, count, last);
    if (to < last) to = words_next(units.bytes, count, A_LETTER, to);
    return NSMakeRange(from, to - from);
}
- (NSData*)units { return [self.stand dataUsingEncoding:NSUTF16LittleEndianStringEncoding allowLossyConversion:YES]; }
- (uint32_t)letter:(NSUInteger)at { return words_letter([self units].bytes, (uint32_t)[self.stand length], (uint32_t)at); }
/* Where a letter begins in the window, as far as the player sees the field. */
- (CGFloat)edge:(NSUInteger)at {
    const uint32_t letter = [self letter:at];
    if (letter >= self.edges.length / sizeof(float)) return NSMinX(self.room);
    return NSMinX(self.room) + MIN(MAX(((const float*)self.edges.bytes)[letter], 0), NSWidth(self.room));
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

void window_part(uint64_t node, uint32_t mark, uint32_t kind, double value, const float* room, uint64_t numbers, const uint8_t* text, uint64_t length, const uint8_t* words, uint64_t letters, uint32_t from, uint32_t pen, const float* edges, uint64_t count) {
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
        const bool says = stand && ![stand isEqual:part.stand];
        if (says) part.stand = stand;
        bool moves = false;
        if (kind == 5) {
            NSData* units = part.units;
            const uint32_t units_count = (uint32_t)[stand length];
            from = words_unit(units.bytes, units_count, from), pen = words_unit(units.bytes, units_count, pen);
            moves = part.from != from || part.pen != pen;
            part.from = from, part.pen = pen;
            part.edges = [NSData dataWithBytes:edges length:count * sizeof(float)];
        }
        if (says) NSAccessibilityPostNotification(part, NSAccessibilityValueChangedNotification);
        if (moves) NSAccessibilityPostNotification(part, NSAccessibilitySelectedTextChangedNotification);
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
