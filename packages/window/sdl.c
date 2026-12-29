// Passes calls on to SDL, and turns its events into one flat record. Keys get the numbers that Godot gives them.
#include <SDL3/SDL.h>
#include <stdatomic.h>
#include <stdint.h>
#include <string.h>

enum { X11, WAYLAND, WINDOWS, MACOS, ANDROID_NATIVE = 5 };
enum { NOTHING, QUIT, KEY, BUTTON, MOTION, TEXT, SIZE, AWAY, PAD, STICK, SEAT, PINCH, TILT, SWING, GEAR, AXIS, KNOB, SPIN, RUB, PEN };

typedef struct {
    uint32_t kind, pressed, echo, button, buttons, clicks, ctrl, shift;
    int64_t key;
    float x, y, across, down;
} Happening;

static SDL_Window* window;
#if defined(SDL_PLATFORM_MACOS) || defined(SDL_PLATFORM_IOS)
static SDL_MetalView metal;
#endif
static char typed[256];
static float wheel_x, wheel_y;
static Happening waiting[64];
static int waiting_count;

#if defined(SDL_PLATFORM_ANDROID) || defined(SDL_PLATFORM_IOS)
// The log says when the loudspeaker takes sound after a start or a sleep, for the test with fingers.
static _Atomic bool unheard = true;
static _Atomic bool slept;
static _Atomic bool behind;
static enum { AWAKE, SAYS_AWAY, MAY_REST } rest;

// SDL never queues the events of sleep: only a watcher sees them.
static bool SDLCALL watch_sleep(void* nothing, SDL_Event* event) {
    (void)nothing;
    if (event->type == SDL_EVENT_WILL_ENTER_BACKGROUND) slept = behind = true;
    if (event->type == SDL_EVENT_DID_ENTER_FOREGROUND) unheard = true, behind = false;
    return true;
}

static void SDLCALL heard(void* nothing, SDL_AudioStream* stream, int more, int whole) {
    (void)nothing, (void)stream;
    if (whole > 0 && more < whole && atomic_exchange(&unheard, false)) SDL_Log("bloodbit sound plays");
}
#endif

#if defined(SDL_PLATFORM_LINUX)
// A Wayland compositor calls back when it wants the next picture. It does not while nobody can see the window, and a driver that shows a picture then waits without an end.
#define UNSEEN_AFTER SDL_MS_TO_NS(100)
#define FRAME_OF_SURFACE 3
static struct {
    void* (*ask)(void* proxy, uint32_t what, const void* kind, ...);
    int (*listen)(void* proxy, void (**heard)(void), void* data);
    void (*drop)(void* proxy);
    const void* kind;
    void* surface;
    void* asked;
    uint64_t since;
} wayland;

static void wayland_wants(void* nothing, void* callback, uint32_t time) {
    (void)nothing, (void)time;
    wayland.drop(callback);
    wayland.asked = NULL;
}

static void (*wayland_hears[])(void) = {(void (*)(void))wayland_wants};

static void wayland_meet(void* surface) {
    SDL_SharedObject* library = SDL_LoadObject("libwayland-client.so.0");
    if (!library) return;
    wayland.ask = (void* (*)(void*, uint32_t, const void*, ...))SDL_LoadFunction(library, "wl_proxy_marshal_constructor");
    wayland.listen = (int (*)(void*, void (**)(void), void*))SDL_LoadFunction(library, "wl_proxy_add_listener");
    wayland.drop = (void (*)(void*))SDL_LoadFunction(library, "wl_proxy_destroy");
    wayland.kind = (const void*)SDL_LoadFunction(library, "wl_callback_interface");
    if (wayland.ask && wayland.listen && wayland.drop && wayland.kind) wayland.surface = surface;
}
#endif

/* Whether the system takes a picture now. With `wait` it gives the system a moment to want one. */
uint32_t window_takes(uint32_t wait) {
#if defined(SDL_PLATFORM_LINUX)
    while (wayland.asked) {
        SDL_PumpEvents();
        if (!wayland.asked) break;
        if (SDL_GetTicksNS() - wayland.since > UNSEEN_AFTER) return 0;
        if (!wait) break;
        SDL_DelayNS(250000);
    }
#else
    (void)wait;
#endif
    return 1;
}

/* Right before a picture goes to the system, and with 0 when it did not go. */
void window_gives(uint32_t yes) {
#if defined(SDL_PLATFORM_LINUX)
    if (!yes && wayland.asked) wayland_wants(NULL, wayland.asked, 0);
    if (!yes || wayland.asked || !wayland.surface) return;
    wayland.asked = wayland.ask(wayland.surface, FRAME_OF_SURFACE, wayland.kind, NULL);
    if (!wayland.asked) return;
    wayland.listen(wayland.asked, wayland_hears, NULL);
    wayland.since = SDL_GetTicksNS();
#else
    (void)yes;
#endif
}

int32_t window_open(const uint8_t* title, uint64_t length, uint32_t width, uint32_t height, uint32_t* system, void** display, void** surface) {
    char name[128] = {0};
    memcpy(name, title, length < 127 ? length : 127);
    SDL_SetAppMetadata(name, NULL, NULL);
#if defined(SDL_PLATFORM_ANDROID) || defined(SDL_PLATFORM_IOS)
    SDL_SetHint(SDL_HINT_TOUCH_MOUSE_EVENTS, "0");
    SDL_SetHint(SDL_HINT_RETURN_KEY_HIDES_IME, "1");
    SDL_SetHint(SDL_HINT_ANDROID_TRAP_BACK_BUTTON, "1");
    SDL_SetHint(SDL_HINT_ORIENTATIONS, "LandscapeLeft LandscapeRight Portrait PortraitUpsideDown");
#endif
    if (!SDL_Init(SDL_INIT_VIDEO)) return 1;
    if (!SDL_InitSubSystem(SDL_INIT_GAMEPAD)) SDL_Log("no gamepads: %s", SDL_GetError());
    SDL_PropertiesID wish = SDL_CreateProperties();
    SDL_SetStringProperty(wish, SDL_PROP_WINDOW_CREATE_TITLE_STRING, name);
    SDL_SetNumberProperty(wish, SDL_PROP_WINDOW_CREATE_WIDTH_NUMBER, width);
    SDL_SetNumberProperty(wish, SDL_PROP_WINDOW_CREATE_HEIGHT_NUMBER, height);
    SDL_SetBooleanProperty(wish, SDL_PROP_WINDOW_CREATE_RESIZABLE_BOOLEAN, true);
    SDL_SetBooleanProperty(wish, SDL_PROP_WINDOW_CREATE_HIGH_PIXEL_DENSITY_BOOLEAN, true);
#if defined(SDL_PLATFORM_MACOS) || defined(SDL_PLATFORM_IOS)
    SDL_SetBooleanProperty(wish, SDL_PROP_WINDOW_CREATE_METAL_BOOLEAN, true);
#else
    SDL_SetBooleanProperty(wish, SDL_PROP_WINDOW_CREATE_EXTERNAL_GRAPHICS_CONTEXT_BOOLEAN, true);
#endif
#if defined(SDL_PLATFORM_ANDROID) || defined(SDL_PLATFORM_IOS)
    SDL_SetBooleanProperty(wish, SDL_PROP_WINDOW_CREATE_FULLSCREEN_BOOLEAN, true);
#endif
    window = SDL_CreateWindowWithProperties(wish);
    SDL_DestroyProperties(wish);
    if (!window) return 2;
#if defined(SDL_PLATFORM_ANDROID) || defined(SDL_PLATFORM_IOS)
    SDL_AddEventWatch(watch_sleep, NULL);
#endif
    SDL_PropertiesID held = SDL_GetWindowProperties(window);
    *display = NULL;
#if defined(SDL_PLATFORM_WINDOWS)
    *system = WINDOWS;
    *surface = SDL_GetPointerProperty(held, SDL_PROP_WINDOW_WIN32_HWND_POINTER, NULL);
#elif defined(SDL_PLATFORM_ANDROID)
    *system = ANDROID_NATIVE;
    *surface = SDL_GetPointerProperty(held, SDL_PROP_WINDOW_ANDROID_WINDOW_POINTER, NULL);
#elif defined(SDL_PLATFORM_MACOS) || defined(SDL_PLATFORM_IOS)
    *system = MACOS;
    metal = SDL_Metal_CreateView(window);
    *surface = metal ? SDL_Metal_GetLayer(metal) : NULL;
#else
    *surface = SDL_GetPointerProperty(held, SDL_PROP_WINDOW_WAYLAND_SURFACE_POINTER, NULL);
    *system = *surface ? WAYLAND : X11;
    if (*surface) {
        *display = SDL_GetPointerProperty(held, SDL_PROP_WINDOW_WAYLAND_DISPLAY_POINTER, NULL);
#if defined(SDL_PLATFORM_LINUX)
        wayland_meet(*surface);
#endif
    } else {
        *display = SDL_GetPointerProperty(held, SDL_PROP_WINDOW_X11_DISPLAY_POINTER, NULL);
        *surface = (void*)(uintptr_t)SDL_GetNumberProperty(held, SDL_PROP_WINDOW_X11_WINDOW_NUMBER, 0);
    }
#endif
    if (!*surface) return 3;
    if (!SDL_HasScreenKeyboardSupport()) SDL_StartTextInput(window);
    return 0;
}

uint64_t window_trouble(uint8_t* text, uint64_t room) {
    const char* said = SDL_GetError();
    uint64_t length = strlen(said);
    if (length > room) length = room;
    memcpy(text, said, length);
    return length;
}

int32_t window_run_library(const uint8_t* path, uint64_t length, uint64_t* state) {
    char name[4096] = {0};
    if (length >= sizeof(name)) return -1;
    memcpy(name, path, length);
    SDL_SharedObject* library = SDL_LoadObject(name);
    int32_t (*play_on)(uint64_t*) = library ? (int32_t (*)(uint64_t*))SDL_LoadFunction(library, "play_on") : NULL;
    if (!play_on) SDL_Log("%s", SDL_GetError());
    return play_on ? play_on(state) : -1;
}

uint32_t window_gear(uint32_t yes);

void window_close(void) {
    window_gear(0);
    window_gives(0);
#if defined(SDL_PLATFORM_MACOS) || defined(SDL_PLATFORM_IOS)
    SDL_Metal_DestroyView(metal);
#endif
    SDL_QuitSubSystem(SDL_INIT_VIDEO);
}

uint64_t window_surface(void) {
#if defined(SDL_PLATFORM_ANDROID)
    return (uintptr_t)SDL_GetPointerProperty(SDL_GetWindowProperties(window), SDL_PROP_WINDOW_ANDROID_WINDOW_POINTER, NULL);
#else
    return 0;
#endif
}

void window_size(uint32_t* width, uint32_t* height, float* density) {
    int w = 0, h = 0;
    if (!(SDL_GetWindowFlags(window) & SDL_WINDOW_MINIMIZED)) SDL_GetWindowSizeInPixels(window, &w, &h);
    *width = (uint32_t)w, *height = (uint32_t)h;
    *density = SDL_GetWindowDisplayScale(window);
}

void window_edge(uint32_t* across, uint32_t* down) {
    int w = 0, h = 0;
    SDL_Rect safe;
    *across = *down = 0;
    if (!SDL_GetWindowSize(window, &w, &h) || !SDL_GetWindowSafeArea(window, &safe)) return;
    float density = SDL_GetWindowPixelDensity(window);
    *across = (uint32_t)(SDL_max(0, SDL_max(safe.x, w - safe.x - safe.w)) * density);
    *down = (uint32_t)(SDL_max(0, SDL_max(safe.y, h - safe.y - safe.h)) * density);
}

static int64_t key_of(SDL_Keycode key) {
    if (key >= SDLK_F1 && key <= SDLK_F12) return 4194332 + (key - SDLK_F1);
    if (key >= SDLK_KP_1 && key <= SDLK_KP_9) return 4194439 + (key - SDLK_KP_1);
    switch (key) {
        case SDLK_AC_BACK: // The back button of Android.
        case SDLK_ESCAPE: return 4194305;
        case SDLK_TAB: return 4194306;
        case SDLK_BACKSPACE: return 4194308;
        case SDLK_RETURN: return 4194309;
        case SDLK_KP_ENTER: return 4194310;
        case SDLK_INSERT: return 4194311;
        case SDLK_DELETE: return 4194312;
        case SDLK_PAUSE: return 4194313;
        case SDLK_PRINTSCREEN: return 4194314;
        case SDLK_HOME: return 4194317;
        case SDLK_END: return 4194318;
        case SDLK_LEFT: return 4194319;
        case SDLK_UP: return 4194320;
        case SDLK_RIGHT: return 4194321;
        case SDLK_DOWN: return 4194322;
        case SDLK_PAGEUP: return 4194323;
        case SDLK_PAGEDOWN: return 4194324;
        case SDLK_LSHIFT: case SDLK_RSHIFT: return 4194325;
        case SDLK_LCTRL: case SDLK_RCTRL: return 4194326;
        case SDLK_LGUI: case SDLK_RGUI: return 4194327;
        case SDLK_LALT: case SDLK_RALT: return 4194328;
        case SDLK_CAPSLOCK: return 4194329;
        case SDLK_KP_MULTIPLY: return 4194433;
        case SDLK_KP_DIVIDE: return 4194434;
        case SDLK_KP_MINUS: return 4194435;
        case SDLK_KP_PERIOD: return 4194436;
        case SDLK_KP_PLUS: return 4194437;
        case SDLK_KP_0: return 4194438;
        default: break;
    }
    if (key >= 'a' && key <= 'z') return key - 32;
    return key < 0x40000000 ? (int64_t)key : 0;
}

static uint32_t button_of(uint8_t button) { return button == SDL_BUTTON_MIDDLE ? 3 : button == SDL_BUTTON_RIGHT ? 2 : button >= 4 ? button + 4u : button; }

static uint32_t buttons_of(SDL_MouseButtonFlags held) {
    uint32_t all = 0;
    if (held & SDL_BUTTON_LMASK) all |= 1;
    if (held & SDL_BUTTON_RMASK) all |= 2;
    if (held & SDL_BUTTON_MMASK) all |= 4;
    if (held & SDL_BUTTON_X1MASK) all |= 128;
    if (held & SDL_BUTTON_X2MASK) all |= 256;
    return all;
}

static void turn(uint32_t button, Happening like) {
    if (waiting_count > 6) return;
    like.kind = BUTTON, like.button = button, like.pressed = 1;
    waiting[waiting_count++] = like;
    like.pressed = 0;
    waiting[waiting_count++] = like;
}

enum { SEATS = 4 };
static SDL_Gamepad* seats[SEATS];

static int seat_of(SDL_JoystickID which) {
    for (int i = 0; i < SEATS; i++) if (seats[i] && SDL_GetGamepadID(seats[i]) == which) return i;
    return -1;
}

// Wheels, pedals, flight sticks and throttles: all that has axes and buttons and is no gamepad. Nobody opens them before the game asks.
enum { GEARS = 8, AXES = 16, FIRST_OF_CROSS = 100 };
typedef struct {
    SDL_Joystick* open;
    uint32_t moved, met;
    float rests[AXES];
    uint8_t crosses[4];
    SDL_Haptic* force;
    bool asked;
    int effects[3];
    float pushes[6];
    uint64_t runs;
} Gear;
static Gear gears[GEARS];
static SDL_JoystickID coming[GEARS];
static int coming_count;
static bool gear_wanted;

static int gear_of(SDL_JoystickID which) {
    for (int i = 0; i < GEARS; i++) if (gears[i].open && SDL_GetJoystickID(gears[i].open) == which) return i;
    return -1;
}

static bool is_gear(SDL_JoystickID which) {
    const SDL_JoystickType type = SDL_GetJoystickTypeForID(which);
    return type == SDL_JOYSTICK_TYPE_WHEEL || type == SDL_JOYSTICK_TYPE_FLIGHT_STICK || type == SDL_JOYSTICK_TYPE_THROTTLE || !SDL_IsGamepad(which);
}

static float part_of(Sint16 value) { return value < 0 ? value / 32768.0f : value / 32767.0f; }

// Where an axis stood before somebody touched it: a pedal rests at an end.
static bool rest_of(int gear, int axis, Happening* to) {
    Gear* one = &gears[gear];
    Sint16 value;
    if (!SDL_GetJoystickAxisInitialState(one->open, axis, &value)) return false;
    if (one->met >> axis & 1 && one->rests[axis] == part_of(value)) return false;
    one->met |= 1u << axis, one->rests[axis] = part_of(value);
    *to = (Happening){.kind = AXIS, .key = gear, .button = axis, .echo = 1, .x = one->rests[axis]};
    return true;
}

static void close_gear(int i) {
    if (gears[i].force) SDL_CloseHaptic(gears[i].force);
    SDL_CloseJoystick(gears[i].open), gears[i] = (Gear){0};
}

static int32_t take_gear(SDL_JoystickID which, Happening* to) {
    int free = 0;
    while (free < GEARS && gears[free].open) free++;
    if (free == GEARS || gear_of(which) >= 0 || !is_gear(which)) return 0;
    for (int i = 0; i < SEATS; i++) {
        if (!seats[i] || SDL_GetGamepadID(seats[i]) != which) continue;
        SDL_CloseGamepad(seats[i]), seats[i] = NULL;
        waiting[waiting_count++] = (Happening){.kind = SEAT, .key = i};
    }
    SDL_Joystick* open = SDL_OpenJoystick(which);
    if (!open) return 0;
    gears[free] = (Gear){.open = open};
    const SDL_JoystickType type = SDL_GetJoystickType(open);
    const char* name = SDL_GetJoystickName(open);
    SDL_snprintf(typed, sizeof(typed), "%04x:%04x %s", SDL_GetJoystickVendor(open), SDL_GetJoystickProduct(open), name ? name : "");
    memset(to, 0, sizeof(*to));
    to->kind = GEAR, to->pressed = 1, to->key = free, to->buttons = (uint32_t)SDL_max(SDL_GetNumJoystickAxes(open), 0), to->button = type == SDL_JOYSTICK_TYPE_WHEEL ? 1 : type == SDL_JOYSTICK_TYPE_FLIGHT_STICK ? 2 : type == SDL_JOYSTICK_TYPE_THROTTLE ? 3 : 0;
    for (int axis = 0; axis < SDL_min(SDL_GetNumJoystickAxes(open), AXES); axis++) if (rest_of(free, axis, &waiting[waiting_count])) waiting_count++;
    return 1;
}

uint32_t window_gear(uint32_t yes) {
    gear_wanted = yes;
    coming_count = 0;
    for (int i = 0; i < GEARS; i++) if (gears[i].open) close_gear(i);
    if (!yes) return 0;
    int count = 0;
    SDL_JoystickID* all = SDL_GetJoysticks(&count);
    for (int i = 0; i < count && coming_count < GEARS; i++) if (is_gear(all[i])) coming[coming_count++] = all[i];
    SDL_free(all);
    return 1;
}

// A force lasts so many ms and starts again in time, so a game that hangs or crashes lets the wheel go.
enum { FORCE_LASTS = 500, FORCE_STARTS = 200 };

static bool open_force(Gear* one) {
    if (one->asked) return one->force != NULL;
    one->asked = true;
    if (SDL_InitSubSystem(SDL_INIT_HAPTIC)) one->force = SDL_OpenHapticFromJoystick(one->open);
    if (one->force) SDL_SetHapticAutocenter(one->force, 0);
    for (int i = 0; i < 3; i++) one->effects[i] = -1;
    return one->force != NULL;
}

static void run_force(Gear* one, int which, bool any, bool starts, SDL_HapticEffect* effect) {
    int* id = &one->effects[which];
    if (!any && *id >= 0) SDL_StopHapticEffect(one->force, *id);
    if (!any || !(SDL_GetHapticFeatures(one->force) & effect->type)) return;
    if (*id < 0) *id = SDL_CreateHapticEffect(one->force, effect), starts = true; else SDL_UpdateHapticEffect(one->force, *id, effect);
    if (*id >= 0 && starts) SDL_RunHapticEffect(one->force, *id, 1);
}

// Three pairs, for the first axis and the second one: a push, a spring to the middle and a damper. Nothing without the keys of the player.
void window_force(uint32_t gear, const float* pushes, uint64_t count) {
    if (count != 6 || gear >= GEARS || !gears[gear].open || !open_force(&gears[gear])) return;
    Gear* one = &gears[gear];
    float now[6] = {0};
    if (SDL_GetKeyboardFocus()) memcpy(now, pushes, sizeof(now));
    const uint64_t time = SDL_GetTicks();
    const bool starts = time - one->runs >= FORCE_STARTS;
    if (!starts && !memcmp(now, one->pushes, sizeof(now))) return;
    if (starts) one->runs = time;
    for (int which = 0; which < 3; which++) {
        const float across = now[which * 2], along = now[which * 2 + 1];
        SDL_HapticEffect effect = {0};
        if (which == 0) {
            // SDL names the side from which a force comes.
            const float much = SDL_min(SDL_sqrtf(across * across + along * along), 1.0f);
            effect.constant = (SDL_HapticConstant){.type = SDL_HAPTIC_CONSTANT, .length = FORCE_LASTS, .level = (Sint16)(much * 32767)};
            effect.constant.direction = (SDL_HapticDirection){.type = SDL_HAPTIC_CARTESIAN, .dir = {(Sint32)(across * -10000), (Sint32)(along * -10000), 0}};
        } else {
            effect.condition = (SDL_HapticCondition){.type = which == 1 ? SDL_HAPTIC_SPRING : SDL_HAPTIC_DAMPER, .length = FORCE_LASTS};
            effect.condition.direction = (SDL_HapticDirection){.type = SDL_HAPTIC_CARTESIAN, .dir = {1, 0, 0}};
            for (int axis = 0; axis < 2; axis++) {
                const float much = axis ? along : across;
                effect.condition.right_sat[axis] = effect.condition.left_sat[axis] = (Uint16)(much * 65535);
                effect.condition.right_coeff[axis] = effect.condition.left_coeff[axis] = (Sint16)(much * 32767);
            }
        }
        const bool was = one->pushes[which * 2] != 0 || one->pushes[which * 2 + 1] != 0;
        run_force(one, which, across != 0 || along != 0, starts || !was, &effect);
    }
    memcpy(one->pushes, now, sizeof(now));
}

// A wheel can tell its place a thousand times in a second. The game hears the last one of each turn.
static int32_t next_axis(Happening* to) {
    for (int i = 0; gear_wanted && i < GEARS; i++) {
        if (!gears[i].open || !gears[i].moved) continue;
        int axis = 0;
        while (!(gears[i].moved >> axis & 1)) axis++;
        if (rest_of(i, axis, to)) return 1;
        gears[i].moved &= ~(1u << axis);
        *to = (Happening){.kind = AXIS, .key = i, .button = axis, .x = part_of(SDL_GetJoystickAxis(gears[i].open, axis))};
        return 1;
    }
    return 0;
}

static bool happened_on_gear(const SDL_Event* event, Happening* made) {
    if (!gear_wanted) return false;
    if (event->type == SDL_EVENT_JOYSTICK_ADDED) {
        if (coming_count < GEARS) coming[coming_count++] = event->jdevice.which;
        return false;
    }
    if (event->type < SDL_EVENT_JOYSTICK_AXIS_MOTION || event->type > SDL_EVENT_JOYSTICK_REMOVED) return false;
    const int gear = gear_of(event->jdevice.which);
    if (gear < 0) return false;
    *made = (Happening){.key = gear};
    switch (event->type) {
        case SDL_EVENT_JOYSTICK_REMOVED:
            made->kind = GEAR;
            close_gear(gear);
            return true;
        case SDL_EVENT_JOYSTICK_BUTTON_DOWN:
        case SDL_EVENT_JOYSTICK_BUTTON_UP:
            made->kind = KNOB, made->button = event->jbutton.button, made->pressed = event->jbutton.down;
            return true;
        case SDL_EVENT_JOYSTICK_AXIS_MOTION:
            if (event->jaxis.axis < AXES) gears[gear].moved |= 1u << event->jaxis.axis;
            return false;
        case SDL_EVENT_JOYSTICK_HAT_MOTION: {
            if (event->jhat.hat >= SDL_arraysize(gears[gear].crosses)) return false;
            static const uint8_t ways[] = {SDL_HAT_UP, SDL_HAT_DOWN, SDL_HAT_LEFT, SDL_HAT_RIGHT};
            uint8_t* cross = &gears[gear].crosses[event->jhat.hat];
            const uint8_t changed = *cross ^ event->jhat.value;
            *cross = event->jhat.value;
            for (int i = 0; i < 4; i++) if (changed & ways[i]) waiting[waiting_count++] = (Happening){.kind = KNOB, .key = gear, .button = FIRST_OF_CROSS + event->jhat.hat * 4u + i, .pressed = (*cross & ways[i]) != 0};
            return false;
        }
        default: return false;
    }
}

// How far a gamepad turned since the last turn of the game, in radians, to the right and up. No hand is still, so a very slow movement counts less.
static bool spin_wanted;
static float spun[SEATS][2];
static uint64_t spun_at[SEATS];
static const float STILL_HAND = 0.06f;

static void spin_pads(bool yes) {
    spin_wanted = yes;
    memset(spun, 0, sizeof(spun)), memset(spun_at, 0, sizeof(spun_at));
    for (int i = 0; i < SEATS; i++) if (seats[i]) SDL_SetGamepadSensorEnabled(seats[i], SDL_SENSOR_GYRO, yes);
}

static void spin_event(SDL_GamepadSensorEvent event) {
    const int seat = seat_of(event.which);
    if (seat < 0 || event.sensor != SDL_SENSOR_GYRO) return;
    const uint64_t since = event.sensor_timestamp - spun_at[seat];
    const float seconds = spun_at[seat] && event.sensor_timestamp > spun_at[seat] ? SDL_min((float)since / 1e9f, 0.05f) : 0;
    const float speed = SDL_sqrtf(event.data[0] * event.data[0] + event.data[1] * event.data[1]);
    const float much = seconds * SDL_min(speed / STILL_HAND, 1.0f);
    spun_at[seat] = event.sensor_timestamp;
    spun[seat][0] -= event.data[1] * much;
    spun[seat][1] += event.data[0] * much;
}

static int32_t next_spin(Happening* to) {
    for (int i = 0; spin_wanted && i < SEATS; i++) {
        if (!spun[i][0] && !spun[i][1]) continue;
        *to = (Happening){.kind = SPIN, .key = i, .x = spun[i][0], .y = spun[i][1]};
        spun[i][0] = spun[i][1] = 0;
        return 1;
    }
    return 0;
}

static int take_seat(SDL_JoystickID which) {
    if (seat_of(which) >= 0 || (gear_wanted && is_gear(which))) return -1;
    for (int i = 0; i < SEATS; i++) {
        if (seats[i]) continue;
        seats[i] = SDL_OpenGamepad(which);
        if (seats[i] && spin_wanted) SDL_SetGamepadSensorEnabled(seats[i], SDL_SENSOR_GYRO, true);
        return seats[i] ? i : -1;
    }
    return -1;
}

void window_light(uint32_t seat, uint32_t colour) {
    if (seat < SEATS && seats[seat]) SDL_SetGamepadLED(seats[seat], colour >> 16 & 255, colour >> 8 & 255, colour & 255);
}

// A pen tells its place, its pressure and its tilt one after the other. They are one thing when the next place comes, or at the end of the turn.
enum { PEN_DOWN = 1, PEN_ERASES = 2, PEN_PRESSES = 4, PEN_HERE = 8 };
static struct {
    uint32_t state;
    float x, y, pressure, across, down;
    bool stale;
} pen;

static bool next_pen(Happening* to) {
    if (!pen.stale) return false;
    pen.stale = false;
    const bool down = pen.state & PEN_DOWN;
    const float density = window ? SDL_GetWindowPixelDensity(window) : 1;
    *to = (Happening){.kind = PEN, .button = pen.state, .clicks = (uint32_t)(down ? pen.pressure * 65535 + 0.5f : 0), .x = pen.x * density, .y = pen.y * density, .across = pen.across, .down = pen.down};
    return true;
}

static uint32_t state_of(SDL_PenInputFlags flags) {
    return PEN_HERE | (flags & SDL_PEN_INPUT_DOWN ? PEN_DOWN : 0) | (flags & SDL_PEN_INPUT_ERASER_TIP ? PEN_ERASES : 0) | (flags & SDL_PEN_INPUT_BUTTON_1 ? PEN_PRESSES : 0);
}

static bool pen_event(const SDL_Event* event, Happening* before) {
    bool said = false;
    switch (event->type) {
        case SDL_EVENT_PEN_AXIS:
            if (event->paxis.axis == SDL_PEN_AXIS_PRESSURE) pen.pressure = event->paxis.value;
            else if (event->paxis.axis == SDL_PEN_AXIS_XTILT) pen.across = event->paxis.value;
            else if (event->paxis.axis == SDL_PEN_AXIS_YTILT) pen.down = event->paxis.value;
            else return false;
            pen.state = state_of(event->paxis.pen_state);
            break;
        case SDL_EVENT_PEN_MOTION:
            said = next_pen(before);
            pen.state = state_of(event->pmotion.pen_state), pen.x = event->pmotion.x, pen.y = event->pmotion.y;
            break;
        case SDL_EVENT_PEN_DOWN:
        case SDL_EVENT_PEN_UP:
            said = next_pen(before);
            pen.state = state_of(event->ptouch.pen_state), pen.x = event->ptouch.x, pen.y = event->ptouch.y;
            break;
        case SDL_EVENT_PEN_BUTTON_DOWN:
        case SDL_EVENT_PEN_BUTTON_UP:
            said = next_pen(before);
            pen.state = state_of(event->pbutton.pen_state);
            break;
        case SDL_EVENT_PEN_PROXIMITY_OUT:
            said = next_pen(before);
            pen.state = 0;
            break;
        default:
            return false;
    }
    pen.stale = true;
    return said;
}

#if defined(SDL_PLATFORM_ANDROID) || defined(SDL_PLATFORM_IOS)
// The phone feels where up is (in parts of the weight, to the right, up and out of the screen as the player holds it) and how it turns, in radians since the last turn.
static SDL_Sensor* senses[2];
static float up[3], told[3], swung[3];
static Uint64 swung_at;

// The sensors count from the way that a phone is made, and the screen may lie on its side.
static void as_held(const float* from, float* to) {
    const SDL_DisplayID screen = SDL_GetDisplayForWindow(window);
    const SDL_DisplayOrientation now = SDL_GetCurrentDisplayOrientation(screen), made = SDL_GetNaturalDisplayOrientation(screen);
    // Unknown, landscape, landscape the other way round, portrait, and portrait on its head, as quarter turns to the left.
    static const int quarters[] = {0, 1, 3, 0, 2};
    switch ((quarters[now] - quarters[made] + 4) % 4) {
        case 0: to[0] = from[0], to[1] = from[1]; break;
        case 1: to[0] = -from[1], to[1] = from[0]; break;
        case 2: to[0] = -from[0], to[1] = -from[1]; break;
        case 3: to[0] = from[1], to[1] = -from[0]; break;
    }
    to[2] = from[2];
}

static void sense_event(SDL_SensorEvent felt) {
    float now[3];
    as_held(felt.data, now);
    if (senses[0] && felt.which == SDL_GetSensorID(senses[0])) {
        const bool first = !up[0] && !up[1] && !up[2];
        // A hand is never still.
        for (int i = 0; i < 3; i++) up[i] += (now[i] / SDL_STANDARD_GRAVITY - up[i]) * (first ? 1 : 0.3f);
    } else {
        const float seconds = swung_at ? SDL_min((felt.sensor_timestamp - swung_at) * 1e-9f, 0.1f) : 0;
        swung_at = felt.sensor_timestamp;
        for (int i = 0; i < 3; i++) swung[i] += now[i] * seconds;
    }
}

static int32_t next_sense(Happening* to) {
    memset(to, 0, sizeof(*to));
    if (SDL_fabsf(up[0] - told[0]) + SDL_fabsf(up[1] - told[1]) + SDL_fabsf(up[2] - told[2]) > 0.004f) {
        memcpy(told, up, sizeof(up));
        *to = (Happening){.kind = TILT, .x = up[0], .y = up[1], .across = up[2]};
        return 1;
    }
    if (SDL_fabsf(swung[0]) + SDL_fabsf(swung[1]) < 0.0005f) return 0;
    *to = (Happening){.kind = SWING, .x = -swung[1], .y = swung[0]};
    memset(swung, 0, sizeof(swung));
    return 1;
}

uint32_t window_sense(uint32_t yes) {
    spin_pads(yes);
    const SDL_SensorType kinds[] = {SDL_SENSOR_ACCEL, SDL_SENSOR_GYRO};
    for (int i = 0; i < 2; i++) {
        SDL_CloseSensor(senses[i]);
        senses[i] = NULL;
    }
    memset(up, 0, sizeof(up)), memset(told, 0, sizeof(told)), memset(swung, 0, sizeof(swung));
    swung_at = 0;
    if (!yes || !SDL_InitSubSystem(SDL_INIT_SENSOR)) return 0;
    int count = 0;
    SDL_SensorID* all = SDL_GetSensors(&count);
    for (int i = 0; i < count; i++) for (int k = 0; k < 2; k++) if (!senses[k] && SDL_GetSensorTypeForID(all[i]) == kinds[k]) senses[k] = SDL_OpenSensor(all[i]);
    SDL_free(all);
    return senses[0] != NULL;
}
#else
uint32_t window_sense(uint32_t yes) {
    spin_pads(yes);
    return 0;
}
#endif

static int32_t happened_on_pad(const SDL_Event* event, Happening* made) {
    int seat = -1;
    switch (event->type) {
        case SDL_EVENT_GAMEPAD_ADDED:
            made->kind = SEAT, made->pressed = 1, seat = take_seat(event->gdevice.which);
            break;
        case SDL_EVENT_GAMEPAD_REMOVED:
            made->kind = SEAT, seat = seat_of(event->gdevice.which);
            if (seat >= 0) SDL_CloseGamepad(seats[seat]), seats[seat] = NULL;
            break;
        case SDL_EVENT_GAMEPAD_BUTTON_DOWN:
        case SDL_EVENT_GAMEPAD_BUTTON_UP:
            made->kind = PAD, made->button = event->gbutton.button, made->pressed = event->gbutton.down, seat = seat_of(event->gbutton.which);
            break;
        case SDL_EVENT_GAMEPAD_SENSOR_UPDATE:
            spin_event(event->gsensor);
            return 0;
        case SDL_EVENT_GAMEPAD_TOUCHPAD_DOWN:
        case SDL_EVENT_GAMEPAD_TOUCHPAD_MOTION:
        case SDL_EVENT_GAMEPAD_TOUCHPAD_UP:
            if (event->gtouchpad.touchpad > 0) return 0;
            made->kind = RUB, made->button = (uint32_t)event->gtouchpad.finger, made->pressed = event->type != SDL_EVENT_GAMEPAD_TOUCHPAD_UP;
            made->x = event->gtouchpad.x, made->y = event->gtouchpad.y, seat = seat_of(event->gtouchpad.which);
            break;
        case SDL_EVENT_GAMEPAD_AXIS_MOTION:
            made->kind = STICK, made->button = event->gaxis.axis, seat = seat_of(event->gaxis.which);
            made->x = part_of(event->gaxis.value);
            break;
    }
    made->key = seat;
    return seat >= 0;
}

#if defined(SDL_PLATFORM_ANDROID) || defined(SDL_PLATFORM_IOS)
typedef struct {
    unsigned button;
    float x, y, w, h;
    SDL_FingerID finger;
} Pane;
static Pane panes[32];
static int pane_count;
static SDL_FingerID pointer;

static void finger_event(SDL_TouchFingerEvent finger) {
    int w, h;
    SDL_GetWindowSizeInPixels(window, &w, &h);
    float scale = SDL_GetWindowDisplayScale(window);
    float x = finger.x * w / scale, y = finger.y * h / scale;
    bool down = finger.type == SDL_EVENT_FINGER_DOWN;
    bool up = finger.type == SDL_EVENT_FINGER_UP || finger.type == SDL_EVENT_FINGER_CANCELED;
    for (int i = 0; i < pane_count; ++i) {
        Pane *p = &panes[i];
        if (down && !p->finger && x >= p->x && y >= p->y && x < p->x + p->w && y < p->y + p->h) p->finger = finger.fingerID;
        if (p->finger != finger.fingerID) continue;
        if (up) p->finger = 0;
        if (p->button == 99) {
            float a = 2 * (x - p->x) / p->w - 1, b = 2 * (y - p->y) / p->h - 1;
            float length = SDL_max(1.0f, SDL_sqrtf(a*a + b*b));
            waiting[waiting_count++] = (Happening){.kind=STICK, .x=up ? 0 : a/length};
            waiting[waiting_count++] = (Happening){.kind=STICK, .button=1, .x=up ? 0 : b/length};
        } else if (down || up) {
            waiting[waiting_count++] = (Happening){.kind=PAD, .button=p->button, .pressed=down};
        }
        return;
    }
    if (down && !pointer) pointer = finger.fingerID;
    if (pointer != finger.fingerID) return;
    waiting[waiting_count++] = (Happening){.kind=down || up ? BUTTON : MOTION, .button=1, .buttons=!up, .pressed=down, .clicks=1,
        .x=finger.x*w, .y=finger.y*h, .across=finger.dx*w, .down=finger.dy*h};
    if (up) pointer = 0;
}

uint32_t window_glass(const uint8_t* pieces, uint64_t length) {
    char *lines = SDL_strndup((const char *)pieces, length);
    if (!lines) return 0;
    for (int i = 0; i < pane_count; i++) {
        if (!panes[i].finger) continue;
        if (panes[i].button == 99) {
            waiting[waiting_count++] = (Happening){.kind=STICK};
            waiting[waiting_count++] = (Happening){.kind=STICK, .button=1};
        } else waiting[waiting_count++] = (Happening){.kind=PAD, .button=panes[i].button};
    }
    pane_count = 0;
    for (char *line = lines; line && *line && pane_count < 32;) {
        Pane p = {0};
        if (SDL_sscanf(line, "%u %f %f %f %f", &p.button, &p.x, &p.y, &p.w, &p.h) == 5 && p.w > 0 && p.h > 0) panes[pane_count++] = p;
        line = strchr(line, '\n');
        if (line) ++line;
    }
    SDL_free(lines);
    return 1;
}
#else
uint32_t window_glass(const uint8_t* pieces, uint64_t length) {
    (void)pieces, (void)length;
    return 0;
}

#endif
#if defined(SDL_PLATFORM_ANDROID) || defined(SDL_PLATFORM_IOS)
void window_tell(const uint8_t* text, uint64_t length) { (void)text, (void)length; }
void window_keyed(uint64_t node, uint32_t kind, double value, const uint8_t* text, uint64_t length) { (void)node, (void)kind, (void)value, (void)text, (void)length; }
int32_t window_wire(const uint8_t* place, uint64_t length) { return (void)place, (void)length, -1; }
#endif

uint64_t window_languages(uint8_t* text, uint64_t room) {
    int count = 0;
    SDL_Locale** all = SDL_GetPreferredLocales(&count);
    uint64_t length = 0;
    for (int i = 0; all && i < count; i++) {
        const char* parts[] = {length ? " " : "", all[i]->language, all[i]->country ? "-" : "", all[i]->country ? all[i]->country : ""};
        const uint64_t whole = strlen(parts[0]) + strlen(parts[1]) + strlen(parts[2]) + strlen(parts[3]);
        if (length + whole > room) break;
        for (int k = 0; k < 4; k++) memcpy(text + length, parts[k], strlen(parts[k])), length += strlen(parts[k]);
    }
    SDL_free(all);
    return length;
}

#if defined(SDL_PLATFORM_ANDROID) || defined(SDL_PLATFORM_IOS)
uint32_t phone_ask(uint32_t what, const char* name, const char* title, const char* words, double seconds);
#endif

#if defined(SDL_PLATFORM_IOS)
void phone_shake(float low, float high, float seconds);
#elif defined(SDL_PLATFORM_ANDROID)
static void phone_shake(float low, float high, float seconds) {
    static SDL_Haptic* motor;
    if (!motor && SDL_InitSubSystem(SDL_INIT_HAPTIC)) {
        int count = 0;
        SDL_HapticID* all = SDL_GetHaptics(&count);
        if (count > 0) motor = SDL_OpenHaptic(all[0]);
        SDL_free(all);
        if (motor) SDL_InitHapticRumble(motor);
    }
    if (motor) SDL_PlayHapticRumble(motor, SDL_max(low, high), (Uint32)(seconds * 1000));
}
#endif

// The numbers of `window.Ask`.
enum { ASK_PAGE };

uint32_t window_ask(uint32_t what, const uint8_t* name, uint64_t name_length, const uint8_t* title, uint64_t title_length, const uint8_t* words, uint64_t words_length, double seconds) {
    char* texts[3] = {SDL_strndup((const char*)name, name_length), SDL_strndup((const char*)title, title_length), SDL_strndup((const char*)words, words_length)};
    uint32_t done = 0;
    if (what == ASK_PAGE) done = SDL_OpenURL(texts[0]);
#if defined(SDL_PLATFORM_ANDROID) || defined(SDL_PLATFORM_IOS)
    else done = phone_ask(what, texts[0], texts[1], texts[2], seconds);
#else
    (void)seconds;
#endif
    for (int i = 0; i < 3; i++) SDL_free(texts[i]);
    return done;
}

void window_rumble(uint32_t seat, float low, float high, float seconds) {
#if defined(SDL_PLATFORM_ANDROID) || defined(SDL_PLATFORM_IOS)
    if (seat == 0 && !seats[0]) phone_shake(low, high, seconds);
#endif
    if (seat < SEATS && seats[seat]) SDL_RumbleGamepad(seats[seat], (Uint16)(low * 65535), (Uint16)(high * 65535), (Uint32)(seconds * 1000));
}

#if defined(SDL_PLATFORM_ANDROID) || defined(SDL_PLATFORM_IOS)
uint32_t phone_heat(void);
#endif
#if defined(SDL_PLATFORM_ANDROID)
void phone_pace(void* surface, float frames);
#endif

uint32_t window_heat(void) {
#if defined(SDL_PLATFORM_ANDROID) || defined(SDL_PLATFORM_IOS)
    return phone_heat();
#else
    return 0;
#endif
}

void window_pace(float frames) {
#if defined(SDL_PLATFORM_ANDROID)
    phone_pace((void*)(uintptr_t)window_surface(), frames);
#else
    (void)frames;
#endif
}

void window_rest(double seconds) {
#if defined(SDL_PLATFORM_ANDROID) || defined(SDL_PLATFORM_IOS)
    // SDL's own wait would let the system stop the game before its last turn.
    const Uint64 end = SDL_GetTicks() + (Uint64)(seconds * 1000);
    while (rest == AWAKE && waiting_count == 0 && !slept && !SDL_HasEvents(SDL_EVENT_FIRST, SDL_EVENT_SENSOR_UPDATE - 1) && !SDL_HasEvents(SDL_EVENT_SENSOR_UPDATE + 1, SDL_EVENT_LAST) && SDL_GetTicks() < end) {
        SDL_Delay(4);
        SDL_PumpEvents();
    }
#else
    SDL_WaitEventTimeout(NULL, (Sint32)(seconds * 1000));
#endif
}

int32_t window_next(Happening* to) {
    for (;;) {
        if (waiting_count > 0) {
            *to = waiting[0];
            waiting_count--;
            memmove(waiting, waiting + 1, sizeof(Happening) * (size_t)waiting_count);
            return 1;
        }
#if defined(SDL_PLATFORM_ANDROID) || defined(SDL_PLATFORM_IOS)
        // The game has its turn first: then SDL stops it until the player comes back.
        if (rest == SAYS_AWAY) {
            rest = MAY_REST;
            return 0;
        }
        if (rest == MAY_REST) {
            rest = AWAKE;
            SDL_PumpEvents();
#if defined(SDL_PLATFORM_IOS)
            // SDL stops a game on Android by itself. On iOS it would go on for some seconds, and the tape would not end with its sleep.
            while (behind) {
                SDL_Delay(10);
                SDL_PumpEvents();
            }
#endif
        }
        if (atomic_exchange(&slept, false)) {
            rest = SAYS_AWAY;
            pointer = 0;
            for (int i = 0; i < pane_count; i++) panes[i].finger = 0;
            memset(to, 0, sizeof(*to));
            to->kind = AWAY;
            return 1;
        }
#endif
        while (coming_count > 0) {
            const SDL_JoystickID first = coming[0];
            memmove(coming, coming + 1, sizeof(coming[0]) * (size_t)--coming_count);
            if (take_gear(first, to)) return 1;
        }
        SDL_Event event;
#if defined(SDL_PLATFORM_ANDROID) || defined(SDL_PLATFORM_IOS)
        if (!SDL_PollEvent(&event)) return next_axis(to) || next_spin(to) || next_pen(to) || next_sense(to);
#else
        if (!SDL_PollEvent(&event)) return next_axis(to) || next_spin(to) || next_pen(to);
#endif
        Happening made;
        memset(&made, 0, sizeof(made));
        float density = SDL_GetWindowPixelDensity(window);
        SDL_Keymod held = SDL_GetModState();
        made.ctrl = (held & SDL_KMOD_CTRL) != 0;
        made.shift = (held & SDL_KMOD_SHIFT) != 0;
        made.buttons = buttons_of(SDL_GetMouseState(&made.x, &made.y));
        if (event.type >= SDL_EVENT_PEN_PROXIMITY_IN && event.type <= SDL_EVENT_PEN_AXIS) {
            if (pen_event(&event, to)) return 1;
            continue;
        }
        switch (event.type) {
#if defined(SDL_PLATFORM_ANDROID) || defined(SDL_PLATFORM_IOS)
            case SDL_EVENT_SENSOR_UPDATE:
                sense_event(event.sensor);
                continue;
            case SDL_EVENT_FINGER_DOWN:
            case SDL_EVENT_FINGER_MOTION:
            case SDL_EVENT_FINGER_UP:
            case SDL_EVENT_FINGER_CANCELED:
                finger_event(event.tfinger);
                continue;
#endif
            case SDL_EVENT_QUIT:
                made.kind = QUIT;
                break;
            case SDL_EVENT_KEY_DOWN:
            case SDL_EVENT_KEY_UP:
                made.kind = KEY;
                made.pressed = event.key.down;
                made.echo = event.key.repeat;
                made.key = key_of(event.key.key);
                break;
            case SDL_EVENT_TEXT_INPUT:
                made.kind = TEXT;
                SDL_strlcpy(typed, event.text.text, sizeof(typed));
                break;
            case SDL_EVENT_MOUSE_BUTTON_DOWN:
            case SDL_EVENT_MOUSE_BUTTON_UP:
                made.kind = BUTTON;
                made.pressed = event.button.down;
                made.button = button_of(event.button.button);
                made.clicks = event.button.clicks;
                made.x = event.button.x, made.y = event.button.y;
                break;
            case SDL_EVENT_MOUSE_MOTION:
                made.kind = MOTION;
                made.x = event.motion.x, made.y = event.motion.y;
                made.across = event.motion.xrel, made.down = event.motion.yrel;
                made.buttons = buttons_of(event.motion.state);
                break;
            case SDL_EVENT_MOUSE_WHEEL:
                made.x = event.wheel.mouse_x * density, made.y = event.wheel.mouse_y * density;
                wheel_x += event.wheel.x, wheel_y += event.wheel.y;
                while (wheel_y >= 1) turn(4, made), wheel_y -= 1;
                while (wheel_y <= -1) turn(5, made), wheel_y += 1;
                while (wheel_x <= -1) turn(6, made), wheel_x += 1;
                while (wheel_x >= 1) turn(7, made), wheel_x -= 1;
                continue;
            case SDL_EVENT_WINDOW_PIXEL_SIZE_CHANGED:
            case SDL_EVENT_WINDOW_DISPLAY_SCALE_CHANGED:
                made.kind = SIZE;
                break;
            case SDL_EVENT_WINDOW_FOCUS_LOST:
                made.kind = AWAY;
                break;
            default:
                memset(&made, 0, sizeof(made));
                if (!happened_on_pad(&event, &made) && !happened_on_gear(&event, &made)) continue;
                *to = made;
                return 1;
        }
        made.x *= density, made.y *= density, made.across *= density, made.down *= density;
        *to = made;
        return 1;
    }
}

uint64_t window_typed(uint8_t* text, uint64_t room) {
    uint64_t length = strlen(typed);
    if (length > room) length = room;
    memcpy(text, typed, length);
    return length;
}

// A window over the whole screen without a frame. On Wayland a program cannot place its window, and the whole screen is the same there.
static void cover_screen(void) {
    SDL_Rect all;
    if (!SDL_GetDisplayBounds(SDL_GetDisplayForWindow(window), &all) || !SDL_strcmp(SDL_GetCurrentVideoDriver(), "wayland")) { SDL_SetWindowFullscreen(window, true); return; }
    SDL_SetWindowFullscreen(window, false);
    SDL_RestoreWindow(window);
    SDL_SetWindowBordered(window, false);
    SDL_SetWindowPosition(window, all.x, all.y);
    SDL_SetWindowSize(window, all.w, all.h);
}

// The window goes back into its frame.
static void frame_window(void) {
    SDL_SetWindowFullscreen(window, false);
    SDL_SetWindowBordered(window, true);
}

void window_change(uint32_t how, uint32_t width, uint32_t height) {
    switch (how) {
        case 0: frame_window(); SDL_SetWindowSize(window, (int)width, (int)height); break;
        case 1: SDL_SetWindowFullscreen(window, true); break;
        case 2: frame_window(); break;
        case 3: SDL_MinimizeWindow(window); break;
        case 5: frame_window(); SDL_MaximizeWindow(window); break;
        case 6: cover_screen(); break;
        default: SDL_RestoreWindow(window); break;
    }
}

void window_place(int32_t x, int32_t y, uint32_t width, uint32_t height) {
    frame_window();
    SDL_RestoreWindow(window);
    SDL_SetWindowPosition(window, x, y);
    SDL_SetWindowSize(window, (int)width, (int)height);
}

/* How the window stands, whether it has the keys, its place, and what each screen leaves free, that of the window first. Gives how many numbers it wrote. */
uint64_t window_desk(int32_t* to, uint64_t room) {
    enum { HEAD = 6, EACH = 4 };
    SDL_WindowFlags flags = SDL_GetWindowFlags(window);
    SDL_Rect all = {0}, at = {0};
    SDL_DisplayID mine = SDL_GetDisplayForWindow(window);
    if (room < HEAD) return 0;
    SDL_GetWindowPosition(window, &at.x, &at.y);
    SDL_GetWindowSize(window, &at.w, &at.h);
    bool covers = (flags & SDL_WINDOW_BORDERLESS) && SDL_GetDisplayBounds(mine, &all) && at.w >= all.w && at.h >= all.h;
    to[0] = flags & SDL_WINDOW_MINIMIZED ? 2 : flags & SDL_WINDOW_FULLSCREEN || covers ? 3 : flags & SDL_WINDOW_MAXIMIZED ? 1 : 0;
    to[1] = (flags & SDL_WINDOW_INPUT_FOCUS) != 0;
    to[2] = at.x, to[3] = at.y, to[4] = at.w, to[5] = at.h;
    uint64_t wrote = HEAD;
    int count = 0;
    SDL_DisplayID* screens = SDL_GetDisplays(&count);
    for (int i = -1; i < count && wrote + EACH <= room; i++) {
        SDL_DisplayID one = i < 0 ? mine : screens[i];
        SDL_Rect free;
        if ((i >= 0 && one == mine) || !SDL_GetDisplayUsableBounds(one, &free)) continue;
        to[wrote] = free.x, to[wrote + 1] = free.y, to[wrote + 2] = free.w, to[wrote + 3] = free.h;
        wrote += EACH;
    }
    SDL_free(screens);
    return wrote;
}

void window_write(uint32_t how, float x, float y, float width, float height) {
    const float density = SDL_GetWindowPixelDensity(window);
    const SDL_Rect area = {(int)(x / density), (int)(y / density), (int)(width / density), (int)(height / density)};
    if (how) SDL_SetTextInputArea(window, &area, 0);
    if (!SDL_HasScreenKeyboardSupport()) return;
    if (how == 2) {
        // A phone that corrects words would change the name that the player typed.
        static SDL_PropertiesID exact;
        if (!exact) {
            exact = SDL_CreateProperties();
            SDL_SetBooleanProperty(exact, SDL_PROP_TEXTINPUT_AUTOCORRECT_BOOLEAN, false);
        }
        SDL_StartTextInputWithProperties(window, exact);
    }
    if (how == 0) SDL_StopTextInput(window);
}

void window_capture(uint32_t yes) { SDL_SetWindowRelativeMouseMode(window, yes != 0); }

void window_copy(const uint8_t* text, uint64_t length) {
    char* whole = SDL_malloc(length + 1);
    memcpy(whole, text, length);
    whole[length] = 0;
    SDL_SetClipboardText(whole);
    SDL_free(whole);
}

uint64_t window_paste(uint8_t* text, uint64_t room) {
    char* held = SDL_GetClipboardText();
    uint64_t length = strlen(held);
    if (length > room) length = room;
    memcpy(text, held, length);
    SDL_free(held);
    return length;
}

void window_pointer(uint32_t shape) {
    static SDL_Cursor* shapes[5];
    static const SDL_SystemCursor kinds[5] = {SDL_SYSTEM_CURSOR_DEFAULT, SDL_SYSTEM_CURSOR_POINTER, SDL_SYSTEM_CURSOR_TEXT, SDL_SYSTEM_CURSOR_MOVE, SDL_SYSTEM_CURSOR_CROSSHAIR};
    if (shape > 4) shape = 0;
    if (!shapes[shape]) shapes[shape] = SDL_CreateSystemCursor(kinds[shape]);
    SDL_SetCursor(shapes[shape]);
}

static _Atomic(SDL_AudioStream*) speaker;

// Two numbers for each moment, left and right, `rate` moments in a second.
int32_t window_speaker(uint32_t rate) {
    if (!SDL_InitSubSystem(SDL_INIT_AUDIO)) return 1;
    SDL_AudioSpec spec = {SDL_AUDIO_F32, 2, (int)rate};
    speaker = SDL_OpenAudioDeviceStream(SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK, &spec, NULL, NULL);
    if (!speaker) return 2;
#if defined(SDL_PLATFORM_ANDROID) || defined(SDL_PLATFORM_IOS)
    SDL_SetAudioStreamGetCallback(speaker, heard, NULL);
#endif
    SDL_ResumeAudioStreamDevice(speaker);
    return 0;
}

uint32_t window_speaking(void) { return speaker != NULL; }

// The microphone. The game opens it only after the player agreed. A phone would end the game, because its app does not say yet what it wants the microphone for.
static SDL_AudioStream* ear;

uint32_t window_listen(uint32_t rate) {
#if defined(SDL_PLATFORM_ANDROID) || defined(SDL_PLATFORM_IOS)
    rate = 0;
#endif
    if (ear) SDL_DestroyAudioStream(ear);
    ear = NULL;
    if (!rate || !SDL_InitSubSystem(SDL_INIT_AUDIO)) return 0;
    const SDL_AudioSpec spec = {SDL_AUDIO_F32, 1, (int)rate};
    ear = SDL_OpenAudioDeviceStream(SDL_AUDIO_DEVICE_DEFAULT_RECORDING, &spec, NULL, NULL);
    if (ear) SDL_ResumeAudioStreamDevice(ear);
    return ear != NULL;
}

uint64_t window_heard(float* to, uint64_t room) {
    const int bytes = ear ? SDL_GetAudioStreamData(ear, to, (int)(room * sizeof(float))) : 0;
    return bytes > 0 ? (uint64_t)bytes / sizeof(float) : 0;
}

uint32_t window_queued(void) { return speaker ? (uint32_t)(SDL_GetAudioStreamQueued(speaker) / 8) : 0; }

void window_sound(const float* sound, uint64_t count) {
    if (speaker) SDL_PutAudioStreamData(speaker, sound, (int)(count * sizeof(float)));
}

void window_silence(void) {
    window_listen(0);
    if (speaker) SDL_DestroyAudioStream(speaker);
    speaker = NULL;
    SDL_Quit();
}
