// A copy of the running game, made by the system in a moment, whatever turn it is in.
#include <stdint.h>

#ifdef __linux__
#include <signal.h>
#include <sys/prctl.h>
#include <sys/wait.h>
#include <unistd.h>

int64_t sampler_copy(void) {
    pid_t child = fork();
    if (child == 0) prctl(PR_SET_PDEATHSIG, SIGKILL);
    return child;
}

int32_t sampler_ended(int64_t copy) {
    int status = 0;
    pid_t found = waitpid((pid_t)copy, &status, WNOHANG);
    if (found == 0) return 0;
    return found == copy && WIFEXITED(status) && WEXITSTATUS(status) == 0 ? 1 : 2;
}

void sampler_drop(int64_t copy) {
    kill((pid_t)copy, SIGKILL);
    waitpid((pid_t)copy, 0, 0);
}

void sampler_leave(int32_t code) { _exit(code); }
#else
int64_t sampler_copy(void) { return -1; }
int32_t sampler_ended(int64_t copy) { (void)copy; return 2; }
void sampler_drop(int64_t copy) { (void)copy; }
void sampler_leave(int32_t code) { (void)code; }
#endif
