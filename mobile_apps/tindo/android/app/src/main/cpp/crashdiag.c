#define _GNU_SOURCE
#include <dlfcn.h>
#include <errno.h>
#include <fcntl.h>
#include <inttypes.h>
#include <jni.h>
#include <pthread.h>
#include <signal.h>
#include <stdint.h>
#include <string.h>
#include <sys/prctl.h>
#include <sys/syscall.h>
#include <ucontext.h>
#include <unistd.h>
#include <unwind.h>

static char g_crash_path[512] = {0};
static char g_last_step[256] = "NONE";
static uint8_t g_alt_stack[65536];
static volatile sig_atomic_t g_handling_crash = 0;

static const int kSignals[] = {SIGSEGV, SIGABRT, SIGBUS, SIGILL, SIGFPE, SIGTRAP};
static const char* kSignalNames[] = {"SIGSEGV", "SIGABRT", "SIGBUS", "SIGILL", "SIGFPE", "SIGTRAP"};
static struct sigaction g_old_sa[6];
static int g_old_valid[6] = {0};

static void write_str(int fd, const char* s) {
    if (!s) return;
    size_t len = 0;
    while (s[len]) len++;
    if (len > 0) {
        ssize_t ignored = write(fd, s, len);
        (void)ignored;
    }
}

static void write_hex(int fd, uintptr_t v) {
    char buf[2 + sizeof(uintptr_t) * 2 + 1];
    buf[0] = '0';
    buf[1] = 'x';
    const char* hex = "0123456789abcdef";
    int started = 0;
    int pos = 2;
    for (int shift = (int)(sizeof(uintptr_t) * 8 - 4); shift >= 0; shift -= 4) {
        unsigned d = (unsigned)((v >> shift) & 0xf);
        if (d != 0 || started || shift == 0) {
            started = 1;
            buf[pos++] = hex[d];
        }
    }
    buf[pos] = '\0';
    write_str(fd, buf);
}

static void write_dec(int fd, long v) {
    char buf[32];
    int pos = 30;
    buf[31] = '\0';
    int neg = 0;
    unsigned long uv;
    if (v < 0) {
        neg = 1;
        uv = (unsigned long)(-(v + 1)) + 1UL;
    } else {
        uv = (unsigned long)v;
    }
    do {
        buf[pos--] = (char)('0' + (uv % 10));
        uv /= 10;
    } while (uv > 0 && pos > 0);
    if (neg && pos > 0) {
        buf[pos--] = '-';
    }
    write_str(fd, &buf[pos + 1]);
}

static void write_addr_info(int fd, const char* label, uintptr_t addr) {
    write_str(fd, label);
    write_hex(fd, addr);
    if (addr != 0) {
        Dl_info info;
        if (dladdr((void*)addr, &info) != 0) {
            write_str(fd, " ");
            write_str(fd, info.dli_fname ? info.dli_fname : "?");
            if (info.dli_fbase) {
                write_str(fd, "+");
                write_hex(fd, addr - (uintptr_t)info.dli_fbase);
            }
            if (info.dli_sname) {
                write_str(fd, " (");
                write_str(fd, info.dli_sname);
                if (info.dli_saddr) {
                    write_str(fd, "+");
                    write_hex(fd, addr - (uintptr_t)info.dli_saddr);
                }
                write_str(fd, ")");
            }
        }
    }
    write_str(fd, "\n");
}

typedef struct {
    uintptr_t frames[24];
    int count;
} BacktraceState;

static _Unwind_Reason_Code unwind_cb(struct _Unwind_Context* ctx, void* arg) {
    BacktraceState* st = (BacktraceState*)arg;
    uintptr_t pc = _Unwind_GetIP(ctx);
    if (pc != 0) {
        if (st->count < 24) {
            st->frames[st->count++] = pc;
        } else {
            return _URC_END_OF_STACK;
        }
    }
    return _URC_NO_REASON;
}

static void diag_signal_handler(int sig, siginfo_t* info, void* uctx) {
    if (__sync_lock_test_and_set(&g_handling_crash, 1) != 0) {
        _exit(128 + sig);
    }

    int sig_idx = -1;
    for (int i = 0; i < 6; i++) {
        if (kSignals[i] == sig) {
            sig_idx = i;
            break;
        }
    }

    if (g_crash_path[0] != '\0') {
        int fd = open(g_crash_path, O_WRONLY | O_CREAT | O_TRUNC, 0644);
        if (fd >= 0) {
            char tname[32];
            memset(tname, 0, sizeof(tname));
            prctl(PR_GET_NAME, (unsigned long)tname, 0, 0, 0);

            write_str(fd, "SIG=");
            write_dec(fd, sig);
            write_str(fd, " (");
            write_str(fd, sig_idx >= 0 ? kSignalNames[sig_idx] : "UNKNOWN");
            write_str(fd, ") code=");
            write_dec(fd, info ? info->si_code : 0);
            write_str(fd, " addr=");
            write_hex(fd, info ? (uintptr_t)info->si_addr : 0);
            write_str(fd, " tid=");
            write_dec(fd, (long)syscall(SYS_gettid));
            write_str(fd, " tname=");
            write_str(fd, tname[0] ? tname : "?");
            write_str(fd, "\nLAST_STEP=");
            write_str(fd, g_last_step);
            write_str(fd, "\n");

            if (uctx) {
                ucontext_t* uc = (ucontext_t*)uctx;
#if defined(__aarch64__)
                write_addr_info(fd, "PC=", (uintptr_t)uc->uc_mcontext.pc);
                write_addr_info(fd, "LR=", (uintptr_t)uc->uc_mcontext.regs[30]);
                write_str(fd, "SP=");
                write_hex(fd, (uintptr_t)uc->uc_mcontext.sp);
                write_str(fd, "\n");
#elif defined(__arm__)
                write_addr_info(fd, "PC=", (uintptr_t)uc->uc_mcontext.arm_pc);
                write_addr_info(fd, "LR=", (uintptr_t)uc->uc_mcontext.arm_lr);
                write_str(fd, "SP=");
                write_hex(fd, (uintptr_t)uc->uc_mcontext.arm_sp);
                write_str(fd, "\n");
#endif
            }

            BacktraceState bt;
            bt.count = 0;
            _Unwind_Backtrace(unwind_cb, &bt);
            for (int i = 0; i < bt.count; i++) {
                write_str(fd, "#");
                write_dec(fd, i);
                write_addr_info(fd, " ", bt.frames[i]);
            }
            fsync(fd);
            close(fd);
        }
    }

    if (sig_idx >= 0 && g_old_valid[sig_idx]) {
        sigaction(sig, &g_old_sa[sig_idx], NULL);
        if ((g_old_sa[sig_idx].sa_flags & SA_SIGINFO) && g_old_sa[sig_idx].sa_sigaction) {
            g_old_sa[sig_idx].sa_sigaction(sig, info, uctx);
        } else if (g_old_sa[sig_idx].sa_handler != SIG_DFL && g_old_sa[sig_idx].sa_handler != SIG_IGN && g_old_sa[sig_idx].sa_handler != NULL) {
            g_old_sa[sig_idx].sa_handler(sig);
        } else {
            raise(sig);
        }
    } else {
        signal(sig, SIG_DFL);
        raise(sig);
    }
}

JNIEXPORT void JNICALL
Java_com_chatallucan_app_CrashDiag_install(JNIEnv* env, jclass clazz, jstring crashPath) {
    (void)clazz;
    if (crashPath) {
        const char* utf = (*env)->GetStringUTFChars(env, crashPath, NULL);
        if (utf) {
            size_t i = 0;
            while (utf[i] && i < sizeof(g_crash_path) - 1) {
                g_crash_path[i] = utf[i];
                i++;
            }
            g_crash_path[i] = '\0';
            (*env)->ReleaseStringUTFChars(env, crashPath, utf);
        }
    }

    stack_t ss;
    memset(&ss, 0, sizeof(ss));
    ss.ss_sp = g_alt_stack;
    ss.ss_size = sizeof(g_alt_stack);
    ss.ss_flags = 0;
    sigaltstack(&ss, NULL);

    struct sigaction sa;
    memset(&sa, 0, sizeof(sa));
    sigemptyset(&sa.sa_mask);
    sa.sa_sigaction = diag_signal_handler;
    sa.sa_flags = SA_SIGINFO | SA_ONSTACK | SA_RESTART;

    for (int i = 0; i < 6; i++) {
        struct sigaction cur;
        if (sigaction(kSignals[i], NULL, &cur) == 0 && cur.sa_sigaction == diag_signal_handler) {
            continue;
        }
        if (sigaction(kSignals[i], &sa, &g_old_sa[i]) == 0) {
            g_old_valid[i] = 1;
        }
    }
}

JNIEXPORT void JNICALL
Java_com_chatallucan_app_CrashDiag_setStep(JNIEnv* env, jclass clazz, jstring step) {
    (void)clazz;
    if (!step) return;
    const char* utf = (*env)->GetStringUTFChars(env, step, NULL);
    if (utf) {
        size_t i = 0;
        while (utf[i] && i < sizeof(g_last_step) - 1) {
            g_last_step[i] = utf[i];
            i++;
        }
        g_last_step[i] = '\0';
        (*env)->ReleaseStringUTFChars(env, step, utf);
    }
}
