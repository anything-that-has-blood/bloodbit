/* What a screen reader learns of the window: which control has the keys of the player, and what the game says. Windows and macOS answer only through their own libraries, so this is not Blood.
   On Linux `reader.blood` does it, and only opens its lines here. */
#include <SDL3/SDL.h>
#include <stdint.h>
#include <string.h>

#if defined(SDL_PLATFORM_LINUX)
#include <stddef.h>
#include <sys/socket.h>
#include <sys/un.h>
#include <unistd.h>

void window_tell(const uint8_t* text, uint64_t length) { (void)text, (void)length; }
void window_keyed(uint32_t kind, double value, const uint8_t* text, uint64_t length) { (void)kind, (void)value, (void)text, (void)length; }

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
#else
void window_tell(const uint8_t* text, uint64_t length) { (void)text, (void)length; }
void window_keyed(uint32_t kind, double value, const uint8_t* text, uint64_t length) { (void)kind, (void)value, (void)text, (void)length; }
int32_t window_wire(const uint8_t* place, uint64_t length) { return (void)place, (void)length, -1; }
#endif
