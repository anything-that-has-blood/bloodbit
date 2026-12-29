// The door of a phone: a thread of the game writes one line, and the system brings what it asks for, see packages/host/door.blood.
// Only Java and Objective-C reach the network with the rights and the certificates of a phone, so this is not Blood.
#include "door.h"
#include <errno.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <unistd.h>

static int inside;

static char *word(char **rest) {
    char *one = strsep(rest, "\t");
    return one ? one : "";
}

static uint64_t number(char **rest) { return strtoull(word(rest), NULL, 10); }

static void *listen_to_door(void *nothing) {
    (void)nothing;
    char line[8192];
    while (true) {
        const ssize_t count = read(inside, line, sizeof(line) - 1);
        if (count < 0 && errno == EINTR) continue;
        if (count <= 0) break;
        if (line[count - 1] != '\n') continue;
        line[count - 1] = 0;
        fprintf(stderr, "TRIAL door hears %s\n", line);
        char *rest = line;
        const char *what = word(&rest);
        if (!strcmp(what, "stop")) phone_stop(word(&rest));
        if (strcmp(what, "fetch")) continue;
        Fetch wish;
        wish.address = word(&rest);
        wish.to = word(&rest);
        wish.answer = word(&rest);
        wish.at = number(&rest);
        wish.size = number(&rest);
        wish.most = number(&rest);
        wish.silence = (uint32_t)number(&rest);
        wish.moves = number(&rest) != 0;
        wish.free = number(&rest) != 0;
        phone_fetch(&wish);
    }
    perror("nobody listens at the door any more");
    return NULL;
}

// Each write is one message, so the lines of two threads never mix.
void open_door(void) {
    int ends[2];
    pthread_t thread;
    if (socketpair(AF_UNIX, SOCK_DGRAM, 0, ends)) {
        perror("no way to a server");
        return;
    }
    inside = ends[0];
    const int room = 262144, longest = 16384;
    setsockopt(ends[0], SOL_SOCKET, SO_RCVBUF, &room, sizeof(room));
    setsockopt(ends[1], SOL_SOCKET, SO_SNDBUF, &longest, sizeof(longest));
    if (pthread_create(&thread, NULL, listen_to_door, NULL)) return;
    pthread_detach(thread);
    char name[16];
    snprintf(name, sizeof(name), "%d", ends[1]);
    setenv("BLOODBIT_DOOR", name, 1);
}
