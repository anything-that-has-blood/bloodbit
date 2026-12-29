#ifdef __linux__
#define _GNU_SOURCE
#endif
#include <stdint.h>
#include <string.h>

#if defined(__linux__) || defined(__APPLE__)
#include <dlfcn.h>
#include <pthread.h>
#include <signal.h>
#include <stdlib.h>
#include <sys/time.h>
#ifdef __linux__
#include <ucontext.h>
#include <elf.h>
#include <fcntl.h>
#include <link.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <unistd.h>
#endif

#define ROOM (1u << 20)
#define DEEP 48

static uint64_t *notes;
static uint32_t used;
static pthread_t asked;
static uintptr_t top;
static struct sigaction before;

static void registers(void *context, uintptr_t *at, uintptr_t *frame, uintptr_t *stack) {
    ucontext_t *all = context;
#if defined(__linux__) && defined(__x86_64__)
    *at = (uintptr_t)all->uc_mcontext.gregs[REG_RIP];
    *frame = (uintptr_t)all->uc_mcontext.gregs[REG_RBP];
    *stack = (uintptr_t)all->uc_mcontext.gregs[REG_RSP];
#elif defined(__linux__) && defined(__aarch64__)
    *at = all->uc_mcontext.pc;
    *frame = all->uc_mcontext.regs[29];
    *stack = all->uc_mcontext.sp;
#elif defined(__APPLE__) && defined(__x86_64__)
    *at = all->uc_mcontext->__ss.__rip;
    *frame = all->uc_mcontext->__ss.__rbp;
    *stack = all->uc_mcontext->__ss.__rsp;
#elif defined(__APPLE__)
    *at = __darwin_arm_thread_state64_get_pc(all->uc_mcontext->__ss);
    *frame = __darwin_arm_thread_state64_get_fp(all->uc_mcontext->__ss);
    *stack = __darwin_arm_thread_state64_get_sp(all->uc_mcontext->__ss);
#else
    *at = *frame = *stack = 0;
#endif
}

static void note(int number, siginfo_t *info, void *context) {
    (void)number;
    (void)info;
    uint32_t start = __atomic_fetch_add(&used, DEEP + 2, __ATOMIC_RELAXED);
    if (start + DEEP + 2 > ROOM) return;
    uintptr_t at, frame, stack;
    registers(context, &at, &frame, &stack);
    int mine = pthread_equal(pthread_self(), asked);
    uint32_t count = 0;
    notes[start + 2 + count++] = at;
    while (mine && count < DEEP && frame >= stack && frame + 16 <= top && frame % 8 == 0) {
        uintptr_t next = ((uintptr_t *)frame)[0];
        notes[start + 2 + count++] = ((uintptr_t *)frame)[1] - 1;
        if (next <= frame) break;
        frame = next;
    }
    notes[start] = (uint64_t)mine;
    notes[start + 1] = count;
}

/* The thread that asks, and where its stack begins. */
static int own_thread(void) {
    asked = pthread_self();
#ifdef __linux__
    pthread_attr_t shape;
    void *low;
    size_t size;
    if (pthread_getattr_np(asked, &shape)) return 0;
    pthread_attr_getstack(&shape, &low, &size);
    pthread_attr_destroy(&shape);
    top = (uintptr_t)low + size;
#else
    top = (uintptr_t)pthread_get_stackaddr_np(asked);
#endif
    return 1;
}

int32_t sampler_start(uint32_t each) {
    if (!notes) notes = malloc(ROOM * sizeof *notes);
    if (!notes || !own_thread()) return 0;
    used = 0;
    struct sigaction wish = {0};
    wish.sa_sigaction = note;
    wish.sa_flags = SA_SIGINFO | SA_RESTART;
    sigemptyset(&wish.sa_mask);
    if (sigaction(SIGPROF, &wish, &before)) return 0;
    struct itimerval pace = {{0, (int)each}, {0, (int)each}};
    return setitimer(ITIMER_PROF, &pace, 0) == 0;
}

/* The next signal can be on its way, so it is ignored from here on, and not given back to the old handler, which would end the program. */
uint64_t sampler_stop(void) {
    struct itimerval none = {{0, 0}, {0, 0}};
    setitimer(ITIMER_PROF, &none, 0);
    signal(SIGPROF, SIG_IGN);
    uint32_t end = __atomic_load_n(&used, __ATOMIC_RELAXED);
    return (end < ROOM ? end : ROOM) / (DEEP + 2);
}

/* Of one sample: whether it is of the thread that asked (bit 0), how many pieces of memory it asked for (24 bits) and how many bytes (the others), and the addresses, the innermost first. */
uint64_t sampler_read(uint64_t index, uint64_t *mine, uint64_t *to, uint64_t room) {
    uint64_t *from = notes + index * (DEEP + 2);
    uint64_t count = from[1] < room ? from[1] : room;
    *mine = from[0];
    memcpy(to, from + 2, count * sizeof *to);
    return count;
}

void sampler_free(void) {
    free(notes);
    notes = 0;
}

#ifdef __linux__
static struct { char path[512]; const uint8_t *bytes; size_t size; } files[64];
static int known;

static const uint8_t *file_of(const char *path, size_t *size) {
    for (int i = 0; i < known; i++) if (!strcmp(files[i].path, path)) { *size = files[i].size; return files[i].bytes; }
    if (known == 64) return 0;
    int file = open(path, O_RDONLY);
    if (file < 0) file = open("/proc/self/exe", O_RDONLY);
    struct stat facts;
    const uint8_t *bytes = 0;
    if (file >= 0 && !fstat(file, &facts)) {
        void *all = mmap(0, (size_t)facts.st_size, PROT_READ, MAP_PRIVATE, file, 0);
        if (all != MAP_FAILED) bytes = all;
    }
    if (file >= 0) close(file);
    strncpy(files[known].path, path, sizeof files[known].path - 1);
    files[known].bytes = bytes;
    files[known].size = bytes ? (size_t)facts.st_size : 0;
    *size = files[known].size;
    known++;
    return bytes;
}

static const char *symbol_in(const char *path, uintptr_t base, uintptr_t at) {
    size_t size;
    const uint8_t *bytes = file_of(path, &size);
    if (!bytes || size < sizeof(Elf64_Ehdr) || memcmp(bytes, ELFMAG, SELFMAG)) return 0;
    const Elf64_Ehdr *head = (const Elf64_Ehdr *)bytes;
    uint64_t place = head->e_type == ET_EXEC ? at : at - base;
    if (head->e_shoff + (uint64_t)head->e_shnum * sizeof(Elf64_Shdr) > size) return 0;
    const Elf64_Shdr *parts = (const Elf64_Shdr *)(bytes + head->e_shoff);
    for (int i = 0; i < head->e_shnum; i++) {
        if (parts[i].sh_type != SHT_SYMTAB || parts[i].sh_offset + parts[i].sh_size > size) continue;
        const Elf64_Sym *all = (const Elf64_Sym *)(bytes + parts[i].sh_offset);
        const Elf64_Shdr *names = &parts[parts[i].sh_link];
        for (uint64_t k = 0; k < parts[i].sh_size / sizeof *all; k++) {
            if (ELF64_ST_TYPE(all[k].st_info) == STT_FUNC && place >= all[k].st_value && place < all[k].st_value + all[k].st_size) return (const char *)bytes + names->sh_offset + all[k].st_name;
        }
    }
    return 0;
}
#endif

/* The name of the function at an address, or the file it is in between < and >. */
uint64_t sampler_name(uint64_t at, uint8_t *to, uint64_t room) {
    Dl_info found;
    if (!dladdr((void *)(uintptr_t)at, &found) || !found.dli_fname) return 0;
    const char *name = found.dli_sname;
#ifdef __linux__
    const char *better = symbol_in(found.dli_fname, (uintptr_t)found.dli_fbase, (uintptr_t)at);
    if (better) name = better;
#endif
    const char *file = strrchr(found.dli_fname, '/');
    file = file ? file + 1 : found.dli_fname;
    int lonely = !name || strncmp(name, "blood$", 6) != 0;
    const char *text = lonely ? file : name;
    uint64_t length = strlen(text);
    if (length + 2 > room) length = room - 2;
    if (!lonely) { memcpy(to, text, length); return length; }
    to[0] = '<';
    memcpy(to + 1, text, length);
    to[length + 1] = '>';
    return length + 2;
}

#if defined(__linux__) && defined(__x86_64__)
/* Memory: Blood counts what a thread asks for in two numbers of the thread, `__blood_heap_allocs` and `__blood_heap_bytes`. A library finds their place
   with `__tls_get_addr`, so while it is measured ours stands in its table of addresses, and sees who is about to count. */
typedef struct { unsigned long module, place; } Which;
static void *(*real_place)(Which *);
static Which *counts, *sizes;
static void **changed[4];
static int changes;
static uintptr_t inside;
static int open_note;
static uint64_t last_count, last_size;

/* What was counted since the last look belongs to the stack that was noted then. */
static void settle(uint64_t count) {
    uint64_t size = *(uint64_t *)real_place(sizes);
    if (open_note && count > last_count) {
        notes[used] = 1 | ((count - last_count) & 0xffffff) << 1 | (size - last_size) << 25;
        used += DEEP + 2;
    }
    open_note = 0;
    last_count = count;
    last_size = size;
}

static void *our_place(Which *which) {
    void *at = real_place(which);
    if (which != counts || !pthread_equal(pthread_self(), asked)) return at;
    settle(*(uint64_t *)at);
    if (used + DEEP + 2 > ROOM) return at;
    uintptr_t *frame = __builtin_frame_address(0);
    uint32_t deep = 0;
    notes[used + 2 + deep++] = (uintptr_t)__builtin_return_address(0) - 1;
    uintptr_t low = (uintptr_t)frame;
    uintptr_t next = frame[0];
    while (deep < DEEP && next > low && next + 16 <= top && next % 8 == 0) {
        low = next;
        notes[used + 2 + deep++] = ((uintptr_t *)next)[1] - 1;
        next = ((uintptr_t *)next)[0];
    }
    notes[used + 1] = deep;
    open_note = 1;
    return at;
}

/* Finds the two numbers and the table in the library that `inside` lies in. */
static int look_in(struct dl_phdr_info *one, size_t size, void *unused) {
    (void)size;
    (void)unused;
    const ElfW(Dyn) *facts = 0;
    int here = 0;
    for (int i = 0; i < one->dlpi_phnum; i++) {
        const ElfW(Phdr) *part = &one->dlpi_phdr[i];
        uintptr_t begin = one->dlpi_addr + part->p_vaddr;
        if (part->p_type == PT_LOAD && inside >= begin && inside < begin + part->p_memsz) here = 1;
        if (part->p_type == PT_DYNAMIC) facts = (const void *)begin;
    }
    if (!here || !facts) return 0;
    const ElfW(Sym) *symbols = 0;
    const char *names = 0;
    const ElfW(Rela) *lists[2] = {0, 0};
    size_t sums[2] = {0, 0};
    for (; facts->d_tag != DT_NULL; facts++) {
        if (facts->d_tag == DT_SYMTAB) symbols = (const void *)facts->d_un.d_ptr;
        if (facts->d_tag == DT_STRTAB) names = (const void *)facts->d_un.d_ptr;
        if (facts->d_tag == DT_RELA) lists[0] = (const void *)facts->d_un.d_ptr;
        if (facts->d_tag == DT_RELASZ) sums[0] = facts->d_un.d_val;
        if (facts->d_tag == DT_JMPREL) lists[1] = (const void *)facts->d_un.d_ptr;
        if (facts->d_tag == DT_PLTRELSZ) sums[1] = facts->d_un.d_val;
    }
    if (!symbols || !names) return 1;
    for (int list = 0; list < 2; list++) for (size_t i = 0; lists[list] && i < sums[list] / sizeof(ElfW(Rela)); i++) {
        const ElfW(Rela) *entry = &lists[list][i];
        const char *name = names + symbols[ELF64_R_SYM(entry->r_info)].st_name;
        void *place = (void *)(one->dlpi_addr + entry->r_offset);
        if (ELF64_R_TYPE(entry->r_info) == R_X86_64_DTPMOD64) {
            if (!strcmp(name, "__blood_heap_allocs")) counts = place;
            if (!strcmp(name, "__blood_heap_bytes")) sizes = place;
        } else if (!strcmp(name, "__tls_get_addr") && changes < 4) changed[changes++] = place;
    }
    return 1;
}

static int put_all(void *what) {
    uintptr_t page = (uintptr_t)sysconf(_SC_PAGESIZE);
    for (int i = 0; i < changes; i++) {
        if (mprotect((void *)((uintptr_t)changed[i] / page * page), page, PROT_READ | PROT_WRITE)) return 0;
        *changed[i] = what;
    }
    return 1;
}
#endif

/* From now on each piece of memory is noted that this thread asks for in the library that calls this. 0 when this system cannot do it. */
int32_t sampler_watch_memory(void) {
#if defined(__linux__) && defined(__x86_64__)
    if (!notes) notes = malloc(ROOM * sizeof *notes);
    if (!notes || !own_thread()) return 0;
    used = 0;
    open_note = 0;
    changes = 0;
    counts = sizes = 0;
    inside = (uintptr_t)__builtin_return_address(0);
    dl_iterate_phdr(look_in, 0);
    if (!counts || !sizes || !changes) return 0;
    real_place = *(void *(**)(Which *))changed[0];
    last_count = *(uint64_t *)real_place(counts);
    last_size = *(uint64_t *)real_place(sizes);
    return put_all((void *)our_place);
#else
    return 0;
#endif
}

/* The end of that. The notes are read as those of `sampler_stop`. 0 when there was no room for all. */
int32_t sampler_watched(void) {
#if defined(__linux__) && defined(__x86_64__)
    put_all((void *)real_place);
    settle(*(uint64_t *)real_place(counts));
    return used + DEEP + 2 <= ROOM;
#else
    return 0;
#endif
}

/* The files that were read for the names. */
void sampler_forget(void) {
#ifdef __linux__
    for (int i = 0; i < known; i++) if (files[i].bytes) munmap((void *)files[i].bytes, files[i].size);
    known = 0;
#endif
}
#else
int32_t sampler_start(uint32_t each) { (void)each; return 0; }
uint64_t sampler_stop(void) { return 0; }
uint64_t sampler_read(uint64_t index, uint64_t *mine, uint64_t *to, uint64_t room) { (void)index; (void)to; (void)room; *mine = 0; return 0; }
void sampler_free(void) {}
uint64_t sampler_name(uint64_t at, uint8_t *to, uint64_t room) { (void)at; (void)to; (void)room; return 0; }
void sampler_forget(void) {}
int32_t sampler_watch_memory(void) { return 0; }
int32_t sampler_watched(void) { return 0; }
#endif
