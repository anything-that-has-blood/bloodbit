/* What a screen reader learns of the window: its controls, which one has the keys of the player, and what the game says. Windows answers only through its own library, so this is not Blood.
   On Linux `reader.blood` does it, and only opens its lines here. macOS has `said.m`. */
#include <SDL3/SDL.h>
#include <stddef.h>
#include <stdint.h>
#include <string.h>
#include "said.h"

#if defined(SDL_PLATFORM_LINUX)
#include <sys/socket.h>
#include <sys/un.h>
#include <unistd.h>

void window_tell(const uint8_t* text, uint64_t length) { (void)text, (void)length; }
uint32_t window_listens(void) { return 0; }
void window_part(uint64_t node, uint32_t mark, uint32_t kind, double value, const float* room, uint64_t numbers, const uint8_t* name, uint64_t length, const uint8_t* words, uint64_t letters) { (void)node, (void)mark, (void)kind, (void)value, (void)room, (void)numbers, (void)name, (void)length, (void)words, (void)letters; }
void window_parts(const uint64_t* nodes, uint64_t count) { (void)nodes, (void)count; }
void window_keyed(uint64_t node) { (void)node; }

/* A line to a program on this computer. A place with `@` in front is no file. Blood has none that a thread beside the game may open. */
int32_t window_wire(const uint8_t* place, uint64_t length) {
    struct sockaddr_un to = {.sun_family = AF_UNIX};
    if (length == 0 || length >= sizeof(to.sun_path)) return -1;
    memcpy(to.sun_path, place, length);
    const bool file = place[0] != '@';
    if (!file) to.sun_path[0] = 0;
    const int line = socket(AF_UNIX, SOCK_STREAM | SOCK_CLOEXEC, 0);
    if (line < 0) return -1;
    if (connect(line, (struct sockaddr*)&to, (socklen_t)(offsetof(struct sockaddr_un, sun_path) + length + file)) == 0) return line;
    close(line);
    return -1;
}
#elif defined(SDL_PLATFORM_WINDOWS)
#define COBJMACROS
#include <windows.h>
#include <ole2.h>
#include <uiautomationcore.h>

/* The numbers of UI Automation. Its headers have them as variables, which a library would have to bring. */
enum { ASKED = -25, OWN_IDENTITY = 3 };
enum { FOCUS_MOVED = 20005 };
enum { INVOKE = 10000, TOGGLE = 10015, RANGE = 10003, VALUE = 10002 };
enum { KIND = 30003, NAME = 30005, HAS_KEYS = 30008, TAKES_KEYS = 30009, ENABLED = 30010, CONTROL = 30016, CONTENT = 30017, OUT_OF_SIGHT = 30022, WORDS_INSIDE = 30045, RANGE_VALUE = 30047, TOGGLE_STATE = 30086 };
enum { BUTTON = 50000, CHECK_BOX = 50002, FIELD = 50004, SLIDER = 50015, WORDS = 50020, WINDOW = 50032 };
enum { IS_GONE = (int)0x80040201 };
static const GUID unknown_id = {0x00000000, 0x0000, 0x0000, {0xc0, 0, 0, 0, 0, 0, 0, 0x46}};
static const GUID simple_id = {0xd6dd68d1, 0x86fd, 0x4332, {0x86, 0x66, 0x9a, 0xbe, 0xde, 0xa2, 0xd2, 0x4c}};
static const GUID fragment_id = {0xf7063da8, 0x8359, 0x439c, {0x92, 0x97, 0xbb, 0xc5, 0x29, 0x9a, 0x7d, 0x87}};
static const GUID root_id = {0x620ce2a5, 0xab8f, 0x40a9, {0x86, 0xcb, 0xde, 0x3c, 0x75, 0x59, 0x9b, 0x58}};
static const GUID invoke_id = {0x54fcb24b, 0xe18e, 0x47a2, {0xb4, 0xd3, 0xec, 0xcb, 0xe7, 0x75, 0x99, 0xa2}};
static const GUID toggle_id = {0x56d00bd0, 0xc4f4, 0x433c, {0xa8, 0x36, 0x1a, 0x52, 0xa5, 0x7e, 0x08, 0x92}};
static const GUID value_id = {0xc7935180, 0x6fb3, 0x4201, {0xb1, 0x74, 0x7d, 0xf7, 0x3a, 0xdb, 0xf6, 0x4a}};
static const GUID range_id = {0x36dc7aef, 0x33e6, 0x4691, {0xaf, 0xe1, 0x2b, 0xe7, 0x27, 0x4b, 0x3d, 0x33}};

/* The window (kind 0) or a control. `room` has its corner and its size in pixels of the window, and `inside` are the words in a field. */
typedef struct Part {
    IRawElementProviderSimple simple;
    IRawElementProviderFragment fragment;
    IRawElementProviderFragmentRoot root;
    IInvokeProvider invoke;
    IToggleProvider toggle;
    IRangeValueProvider range;
    IValueProvider words;
    volatile LONG holders;
    uint64_t node;
    uint32_t mark, kind;
    double value;
    float room[4];
    BSTR name, inside;
} Part;

/* Windows asks from threads of its own, so all of a part is read and written with the lock. */
static SRWLOCK lock = SRWLOCK_INIT;
static Part whole;
/* The controls in their order, and the one with the keys. Only the thread of the game changes them. */
static Part** parts;
static uint32_t count, space;
static Part* control;
static HWND place;
static WNDPROC before;
static LRESULT(WINAPI* answer)(HWND, WPARAM, LPARAM, IRawElementProviderSimple*);
static HRESULT(WINAPI* of_window)(HWND, IRawElementProviderSimple**);
static BOOL(WINAPI* somebody_listens)(void);
static HRESULT(WINAPI* tell_event)(IRawElementProviderSimple*, int);
static HRESULT(WINAPI* tell_change)(IRawElementProviderSimple*, int, VARIANT, VARIANT);
static HRESULT(WINAPI* tell_order)(IRawElementProviderSimple*, enum StructureChangeType, int*, int);
static HRESULT(WINAPI* tell_words)(IRawElementProviderSimple*, int, int, BSTR, BSTR);

#define OWNER(me, face) ((Part*)((char*)(me) - offsetof(Part, face)))

static HRESULT part_as(Part* part, REFIID id, void** to) {
    *to = NULL;
    if (IsEqualIID(id, &unknown_id) || IsEqualIID(id, &simple_id)) *to = &part->simple;
    else if (IsEqualIID(id, &fragment_id)) *to = &part->fragment;
    else if (IsEqualIID(id, &root_id) && part == &whole) *to = &part->root;
    else if (IsEqualIID(id, &invoke_id) && part->kind == 2) *to = &part->invoke;
    else if (IsEqualIID(id, &toggle_id) && part->kind == 3) *to = &part->toggle;
    else if (IsEqualIID(id, &range_id) && part->kind == 4) *to = &part->range;
    else if (IsEqualIID(id, &value_id) && part->kind == 5) *to = &part->words;
    if (!*to) return E_NOINTERFACE;
    InterlockedIncrement(&part->holders);
    return S_OK;
}

static ULONG part_free(Part* part) {
    const LONG left = InterlockedDecrement(&part->holders);
    if (left == 0 && part != &whole) SysFreeString(part->name), SysFreeString(part->inside), HeapFree(GetProcessHeap(), 0, part);
    return (ULONG)left;
}

#define FACE(Type, face) \
    static HRESULT STDMETHODCALLTYPE face##_as(Type* me, REFIID id, void** to) { return part_as(OWNER(me, face), id, to); } \
    static ULONG STDMETHODCALLTYPE face##_hold(Type* me) { return (ULONG)InterlockedIncrement(&OWNER(me, face)->holders); } \
    static ULONG STDMETHODCALLTYPE face##_free(Type* me) { return part_free(OWNER(me, face)); }
FACE(IRawElementProviderSimple, simple)
FACE(IRawElementProviderFragment, fragment)
FACE(IRawElementProviderFragmentRoot, root)
FACE(IInvokeProvider, invoke)
FACE(IToggleProvider, toggle)
FACE(IRangeValueProvider, range)
FACE(IValueProvider, words)

/* The place of a control in the order, or `count` when it is gone. With the lock. */
static uint32_t index_of(const Part* part) {
    uint32_t i = 0;
    while (i < count && parts[i] != part) i++;
    return i;
}

/* A control for somebody who gives it back, or NULL. With the lock. */
static IRawElementProviderFragment* hold(Part* part) { return part ? InterlockedIncrement(&part->holders), &part->fragment : NULL; }

static HRESULT STDMETHODCALLTYPE simple_options(IRawElementProviderSimple* me, enum ProviderOptions* to) { return (void)me, *to = ProviderOptions_ServerSideProvider, S_OK; }

static HRESULT STDMETHODCALLTYPE simple_pattern(IRawElementProviderSimple* me, PATTERNID pattern, IUnknown** to) {
    Part* part = OWNER(me, simple);
    *to = NULL;
    if (pattern == INVOKE && part->kind == 2) *to = (IUnknown*)&part->invoke;
    if (pattern == TOGGLE && part->kind == 3) *to = (IUnknown*)&part->toggle;
    if (pattern == RANGE && part->kind == 4) *to = (IUnknown*)&part->range;
    if (pattern == VALUE && part->kind == 5) *to = (IUnknown*)&part->words;
    if (*to) InterlockedIncrement(&part->holders);
    return S_OK;
}

static HRESULT STDMETHODCALLTYPE simple_property(IRawElementProviderSimple* me, PROPERTYID property, VARIANT* to) {
    static const long kinds[] = {WINDOW, WORDS, BUTTON, CHECK_BOX, SLIDER, FIELD};
    Part* part = OWNER(me, simple);
    VariantInit(to);
    if (property == KIND) return to->vt = VT_I4, to->lVal = kinds[part->kind], S_OK;
    if (part == &whole) return S_OK;
    AcquireSRWLockShared(&lock);
    if (property == NAME) to->vt = VT_BSTR, to->bstrVal = SysAllocString(part->name);
    if (property == HAS_KEYS) to->vt = VT_BOOL, to->boolVal = part == control && GetForegroundWindow() == place ? VARIANT_TRUE : VARIANT_FALSE;
    if (property == TAKES_KEYS || property == ENABLED || property == CONTROL || property == CONTENT) to->vt = VT_BOOL, to->boolVal = VARIANT_TRUE;
    if (property == OUT_OF_SIGHT) to->vt = VT_BOOL, to->boolVal = part->room[2] > 0 ? VARIANT_FALSE : VARIANT_TRUE;
    ReleaseSRWLockShared(&lock);
    return S_OK;
}

static HRESULT STDMETHODCALLTYPE simple_host(IRawElementProviderSimple* me, IRawElementProviderSimple** to) {
    *to = NULL;
    return OWNER(me, simple) == &whole ? of_window(place, to) : S_OK;
}

static HRESULT STDMETHODCALLTYPE fragment_walk(IRawElementProviderFragment* me, enum NavigateDirection where, IRawElementProviderFragment** to) {
    Part* part = OWNER(me, fragment);
    *to = NULL;
    AcquireSRWLockShared(&lock);
    if (part != &whole) {
        const uint32_t at = index_of(part);
        if (where == NavigateDirection_Parent) *to = hold(&whole);
        if (where == NavigateDirection_NextSibling && at + 1 < count) *to = hold(parts[at + 1]);
        if (where == NavigateDirection_PreviousSibling && at > 0 && at < count) *to = hold(parts[at - 1]);
    } else if (count) {
        if (where == NavigateDirection_FirstChild) *to = hold(parts[0]);
        if (where == NavigateDirection_LastChild) *to = hold(parts[count - 1]);
    }
    ReleaseSRWLockShared(&lock);
    return S_OK;
}

static HRESULT STDMETHODCALLTYPE fragment_identity(IRawElementProviderFragment* me, SAFEARRAY** to) {
    Part* part = OWNER(me, fragment);
    *to = NULL;
    if (part == &whole) return S_OK;
    const LONG numbers[] = {OWN_IDENTITY, (LONG)part->node, (LONG)(part->node >> 32)};
    *to = SafeArrayCreateVector(VT_I4, 0, 3);
    if (!*to) return E_OUTOFMEMORY;
    for (LONG i = 0; i < 3; i++) SafeArrayPutElement(*to, &i, (void*)&numbers[i]);
    return S_OK;
}

static HRESULT STDMETHODCALLTYPE fragment_room(IRawElementProviderFragment* me, struct UiaRect* to) {
    Part* part = OWNER(me, fragment);
    RECT room = {0};
    POINT corner = {0};
    GetClientRect(place, &room), ClientToScreen(place, &corner);
    if (part == &whole) return to->left = corner.x, to->top = corner.y, to->width = room.right, to->height = room.bottom, S_OK;
    AcquireSRWLockShared(&lock);
    const float* mine = part->room;
    if (mine[2] > 0) to->left = corner.x + mine[0], to->top = corner.y + mine[1], to->width = mine[2], to->height = mine[3];
    else to->left = to->top = to->width = to->height = 0;
    ReleaseSRWLockShared(&lock);
    return S_OK;
}

static HRESULT STDMETHODCALLTYPE fragment_inner(IRawElementProviderFragment* me, SAFEARRAY** to) { return (void)me, *to = NULL, S_OK; }
static HRESULT ask(Part* part, uint32_t wish, double value);
static HRESULT STDMETHODCALLTYPE fragment_focus(IRawElementProviderFragment* me) { return OWNER(me, fragment) == &whole ? S_OK : ask(OWNER(me, fragment), KEYS, 0); }
static HRESULT STDMETHODCALLTYPE fragment_top(IRawElementProviderFragment* me, IRawElementProviderFragmentRoot** to) { return (void)me, InterlockedIncrement(&whole.holders), *to = &whole.root, S_OK; }

static HRESULT STDMETHODCALLTYPE root_focus(IRawElementProviderFragmentRoot* me, IRawElementProviderFragment** to) {
    (void)me;
    AcquireSRWLockShared(&lock);
    *to = hold(control);
    ReleaseSRWLockShared(&lock);
    return S_OK;
}

/* The control at a point of the screen, or the window between them. */
static HRESULT STDMETHODCALLTYPE root_at(IRawElementProviderFragmentRoot* me, double x, double y, IRawElementProviderFragment** to) {
    (void)me;
    POINT corner = {0};
    ClientToScreen(place, &corner);
    x -= corner.x, y -= corner.y;
    Part* found = &whole;
    AcquireSRWLockShared(&lock);
    for (uint32_t i = 0; i < count && found == &whole; i++) {
        const float* room = parts[i]->room;
        if (x >= room[0] && y >= room[1] && x < room[0] + room[2] && y < room[1] + room[3]) found = parts[i];
    }
    *to = hold(found);
    ReleaseSRWLockShared(&lock);
    return S_OK;
}

static double value_of(Part* part) {
    AcquireSRWLockShared(&lock);
    const double value = part->value;
    ReleaseSRWLockShared(&lock);
    return value;
}
/* The wish goes to the turn of the game, and these calls come back at once, as Windows wants it. A part that is gone asks for nothing. */
static HRESULT ask_words(Part* part, uint32_t wish, double value, const uint8_t* text, uint64_t length) {
    AcquireSRWLockShared(&lock);
    const bool here = index_of(part) < count;
    const uint32_t mark = part->mark;
    ReleaseSRWLockShared(&lock);
    if (!here) return IS_GONE;
    window_asked(part->node, mark, wish, value, text, length);
    return S_OK;
}
static HRESULT ask(Part* part, uint32_t wish, double value) { return ask_words(part, wish, value, NULL, 0); }
static HRESULT STDMETHODCALLTYPE invoke_do(IInvokeProvider* me) { return ask(OWNER(me, invoke), PRESS, 0); }
static HRESULT STDMETHODCALLTYPE toggle_do(IToggleProvider* me) { return ask(OWNER(me, toggle), PRESS, 0); }
static HRESULT STDMETHODCALLTYPE toggle_state(IToggleProvider* me, enum ToggleState* to) { return *to = value_of(OWNER(me, toggle)) != 0 ? ToggleState_On : ToggleState_Off, S_OK; }
static HRESULT STDMETHODCALLTYPE range_set(IRangeValueProvider* me, double value) { return value >= 0 && value <= 100 ? ask(OWNER(me, range), SET, value) : E_INVALIDARG; }
static HRESULT STDMETHODCALLTYPE range_value(IRangeValueProvider* me, double* to) { return *to = value_of(OWNER(me, range)), S_OK; }
static HRESULT STDMETHODCALLTYPE range_fixed(IRangeValueProvider* me, BOOL* to) { return (void)me, *to = FALSE, S_OK; }
static HRESULT STDMETHODCALLTYPE range_most(IRangeValueProvider* me, double* to) { return (void)me, *to = 100, S_OK; }
static HRESULT STDMETHODCALLTYPE range_least(IRangeValueProvider* me, double* to) { return (void)me, *to = 0, S_OK; }
static HRESULT STDMETHODCALLTYPE range_far(IRangeValueProvider* me, double* to) { return (void)me, *to = 10, S_OK; }
static HRESULT STDMETHODCALLTYPE range_near(IRangeValueProvider* me, double* to) { return (void)me, *to = 1, S_OK; }

static HRESULT STDMETHODCALLTYPE words_set(IValueProvider* me, LPCWSTR words) {
    const int count = words ? WideCharToMultiByte(CP_UTF8, 0, words, -1, NULL, 0, NULL, NULL) : 0;
    char* text = count > 0 ? HeapAlloc(GetProcessHeap(), 0, (SIZE_T)count) : NULL;
    if (!text) return words ? E_OUTOFMEMORY : E_INVALIDARG;
    WideCharToMultiByte(CP_UTF8, 0, words, -1, text, count, NULL, NULL);
    const HRESULT done = ask_words(OWNER(me, words), WRITE, 0, (const uint8_t*)text, (uint64_t)count - 1);
    HeapFree(GetProcessHeap(), 0, text);
    return done;
}
static HRESULT STDMETHODCALLTYPE words_get(IValueProvider* me, BSTR* to) {
    AcquireSRWLockShared(&lock);
    *to = SysAllocString(OWNER(me, words)->inside);
    ReleaseSRWLockShared(&lock);
    return *to ? S_OK : E_OUTOFMEMORY;
}
static HRESULT STDMETHODCALLTYPE words_fixed(IValueProvider* me, BOOL* to) { return (void)me, *to = FALSE, S_OK; }

static IRawElementProviderSimpleVtbl simple_calls = {simple_as, simple_hold, simple_free, simple_options, simple_pattern, simple_property, simple_host};
static IRawElementProviderFragmentVtbl fragment_calls = {fragment_as, fragment_hold, fragment_free, fragment_walk, fragment_identity, fragment_room, fragment_inner, fragment_focus, fragment_top};
static IRawElementProviderFragmentRootVtbl root_calls = {root_as, root_hold, root_free, root_at, root_focus};
static IInvokeProviderVtbl invoke_calls = {invoke_as, invoke_hold, invoke_free, invoke_do};
static IToggleProviderVtbl toggle_calls = {toggle_as, toggle_hold, toggle_free, toggle_do, toggle_state};
static IRangeValueProviderVtbl range_calls = {range_as, range_hold, range_free, range_set, range_value, range_fixed, range_most, range_least, range_far, range_near};
static IValueProviderVtbl words_calls = {words_as, words_hold, words_free, words_set, words_get, words_fixed};

static void begin_part(Part* part) {
    part->simple.lpVtbl = &simple_calls, part->fragment.lpVtbl = &fragment_calls, part->root.lpVtbl = &root_calls, part->invoke.lpVtbl = &invoke_calls, part->toggle.lpVtbl = &toggle_calls, part->range.lpVtbl = &range_calls, part->words.lpVtbl = &words_calls;
    part->holders = 1;
}

/* The library comes only when a program asks for the first time. Without one, a game never opens it. */
static bool ready(void) {
    static bool tried;
    if (tried) return answer != NULL;
    tried = true;
    const HMODULE library = LoadLibraryExW(L"uiautomationcore.dll", NULL, LOAD_LIBRARY_SEARCH_SYSTEM32);
    if (!library) return false;
    *(FARPROC*)&of_window = GetProcAddress(library, "UiaHostProviderFromHwnd");
    *(FARPROC*)&somebody_listens = GetProcAddress(library, "UiaClientsAreListening");
    *(FARPROC*)&tell_event = GetProcAddress(library, "UiaRaiseAutomationEvent");
    *(FARPROC*)&tell_change = GetProcAddress(library, "UiaRaiseAutomationPropertyChangedEvent");
    *(FARPROC*)&tell_order = GetProcAddress(library, "UiaRaiseStructureChangedEvent");
    *(FARPROC*)&tell_words = GetProcAddress(library, "UiaRaiseNotificationEvent");
    if (of_window && somebody_listens && tell_event && tell_change && tell_order) *(FARPROC*)&answer = GetProcAddress(library, "UiaReturnRawElementProvider");
    begin_part(&whole);
    return answer != NULL;
}

static LRESULT CALLBACK asked(HWND window, UINT message, WPARAM one, LPARAM two) {
    if (message == WM_GETOBJECT && (LONG)two == ASKED && ready()) return answer(window, one, two, &whole.simple);
    if (message == WM_DESTROY && answer) answer(window, 0, 0, NULL);
    return CallWindowProcW(before, window, message, one, two);
}

static void find_window(void) {
    if (place) return;
    SDL_Window** all = SDL_GetWindows(NULL);
    if (all && all[0]) place = (HWND)SDL_GetPointerProperty(SDL_GetWindowProperties(all[0]), SDL_PROP_WINDOW_WIN32_HWND_POINTER, NULL);
    SDL_free(all);
    if (place) before = (WNDPROC)SetWindowLongPtrW(place, GWLP_WNDPROC, (LONG_PTR)asked);
}

static BSTR wide(const uint8_t* text, uint64_t length) {
    const int count = length ? MultiByteToWideChar(CP_UTF8, 0, (const char*)text, (int)length, NULL, 0) : 0;
    BSTR words = SysAllocStringLen(NULL, (UINT)count);
    if (words && count) MultiByteToWideChar(CP_UTF8, 0, (const char*)text, (int)length, words, count);
    return words;
}

void window_tell(const uint8_t* text, uint64_t length) {
    if (!answer || !tell_words || !somebody_listens()) return;
    const BSTR words = wide(text, length), all = SysAllocString(L"bloodbit");
    tell_words(&whole.simple, 4, 2, words, all); /* Of another kind than the ones for buttons, and all of them after each other. */
    SysFreeString(words), SysFreeString(all);
}

uint32_t window_listens(void) { return answer && somebody_listens(); }

static uint32_t place_of_node(uint64_t node) {
    uint32_t i = 0;
    while (i < count && parts[i]->node != node) i++;
    return i;
}

/* Puts a part behind the others. False without memory. */
static bool add_part(Part* part) {
    if (count == space) {
        const uint32_t more = space ? space * 2 : 16;
        Part** larger = HeapAlloc(GetProcessHeap(), 0, more * sizeof(Part*));
        if (!larger) return false;
        AcquireSRWLockExclusive(&lock);
        if (parts) memcpy(larger, parts, count * sizeof(Part*));
        Part** old = parts;
        parts = larger, space = more;
        ReleaseSRWLockExclusive(&lock);
        if (old) HeapFree(GetProcessHeap(), 0, old);
    }
    AcquireSRWLockExclusive(&lock);
    parts[count++] = part;
    ReleaseSRWLockExclusive(&lock);
    return true;
}

/* All events go out without the lock, because the library asks the part again before it returns. */
void window_part(uint64_t node, uint32_t mark, uint32_t kind, double value, const float* room, uint64_t numbers, const uint8_t* text, uint64_t length, const uint8_t* words, uint64_t letters) {
    find_window();
    if (kind < 1 || kind > 5 || numbers != 4) return;
    const BSTR name = wide(text, length), inside = wide(words, letters);
    if (!name || !inside) { SysFreeString(name), SysFreeString(inside); return; }
    const uint32_t at = place_of_node(node);
    Part* old = at < count ? parts[at] : NULL;
    if (old && old->kind == kind) {
        const bool listens = window_listens();
        const VARIANT name_before = {.vt = VT_BSTR, .bstrVal = old->name}, name_now = {.vt = VT_BSTR, .bstrVal = name};
        const VARIANT inside_before = {.vt = VT_BSTR, .bstrVal = old->inside}, inside_now = {.vt = VT_BSTR, .bstrVal = inside};
        const double value_before = old->value;
        AcquireSRWLockExclusive(&lock);
        old->name = name, old->inside = inside, old->value = value, old->mark = mark;
        memcpy(old->room, room, sizeof(old->room));
        ReleaseSRWLockExclusive(&lock);
        if (listens && wcscmp(name_before.bstrVal, name) != 0) tell_change(&old->simple, NAME, name_before, name_now);
        if (listens && wcscmp(inside_before.bstrVal, inside) != 0) tell_change(&old->simple, WORDS_INSIDE, inside_before, inside_now);
        if (listens && value_before != value) {
            VARIANT from = {.vt = VT_R8, .dblVal = value_before}, to = {.vt = VT_R8, .dblVal = value};
            if (kind == 3) from.vt = to.vt = VT_I4, from.lVal = value_before != 0, to.lVal = value != 0;
            tell_change(&old->simple, kind == 3 ? TOGGLE_STATE : RANGE_VALUE, from, to);
        }
        SysFreeString(name_before.bstrVal), SysFreeString(inside_before.bstrVal);
        return;
    }
    Part* now = HeapAlloc(GetProcessHeap(), HEAP_ZERO_MEMORY, sizeof(Part));
    if (!now) { SysFreeString(name), SysFreeString(inside); return; }
    begin_part(now);
    now->node = node, now->mark = mark, now->kind = kind, now->value = value, now->name = name, now->inside = inside;
    memcpy(now->room, room, sizeof(now->room));
    if (!old) {
        if (!add_part(now)) part_free(now);
        return;
    }
    AcquireSRWLockExclusive(&lock);
    parts[at] = now;
    if (control == old) control = now;
    ReleaseSRWLockExclusive(&lock);
    part_free(old);
}

void window_parts(const uint64_t* nodes, uint64_t wanted) {
    /* Those that stay go to the front in their new order, so that the others are behind them. */
    uint32_t kept = 0;
    AcquireSRWLockExclusive(&lock);
    for (uint64_t i = 0; i < wanted; i++) {
        uint32_t at = kept;
        while (at < count && parts[at]->node != nodes[i]) at++;
        if (at == count) continue;
        Part* one = parts[at];
        parts[at] = parts[kept], parts[kept++] = one;
    }
    const uint32_t all = count;
    count = kept;
    if (control && index_of(control) == count) control = NULL;
    ReleaseSRWLockExclusive(&lock);
    for (uint32_t i = kept; i < all; i++) part_free(parts[i]);
    if (window_listens()) tell_order(&whole.simple, StructureChangeType_ChildrenInvalidated, NULL, 0);
}

void window_keyed(uint64_t node) {
    find_window();
    const uint32_t at = node ? place_of_node(node) : count;
    Part* now = at < count ? parts[at] : NULL;
    if (now == control) return;
    AcquireSRWLockExclusive(&lock);
    control = now;
    ReleaseSRWLockExclusive(&lock);
    if (now && window_listens()) tell_event(&now->simple, FOCUS_MOVED);
}

int32_t window_wire(const uint8_t* place_of, uint64_t length) { return (void)place_of, (void)length, -1; }
#endif
