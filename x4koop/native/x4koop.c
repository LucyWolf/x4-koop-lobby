/*
 * x4koop — kleine x4native-Erweiterung, die vor dem Multiplayer-Mod (x4mp) lädt.
 *
 * x4mp liest seine Einstellungen nur über getenv() in seinem x4native_init.
 * Diese Erweiterung hat eine kleinere Priorität (10 < 50) und setzt die Werte
 * vorher im laufenden Prozess. Damit braucht es weder Starter noch
 * Steam-Startoption:
 *
 *   host=1 (x4koop.cfg): beim Spielstart wird der neueste Spielstand als
 *     koop_start kopiert und x4mp hostet ihn sofort (X4MP_AUTO=host).
 *     Spätere Initialisierungen (Zurück zum Hauptmenü) schalten das
 *     Auto-Hosten ab, sonst würde x4mp dort eine neue Welt anfangen.
 *   host=0: nur X4MP_SAVE=koop_start, damit Beitreten im Titelbild den
 *     Spielstand des Hosts lädt.
 *
 * Was schon von außen gesetzt ist (Starter, Startoption), bleibt unangetastet.
 */
#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <dirent.h>
#include <sys/stat.h>
#include <stdarg.h>

#ifdef _WIN32
#  include <windows.h>
#  define EXPORT __declspec(dllexport)
#  define SEP "\\"
/* x4mp.dll liest mit getenv aus der UCRT (ucrtbase.dll). Jede C-Laufzeit hat
 * ihre eigene Kopie der Umgebung - deshalb genau dort setzen und lesen,
 * zusätzlich in der Prozessumgebung von Windows. */
typedef char *(__cdecl *getenv_t)(const char *);
typedef int (__cdecl *putenv_s_t)(const char *, const char *);
static getenv_t u_getenv;
static putenv_s_t u_putenv_s;
static void ucrt_load(void)
{
    if (u_getenv) return;
    HMODULE h = LoadLibraryA("ucrtbase.dll");
    if (h) {
        u_getenv = (getenv_t)GetProcAddress(h, "getenv");
        u_putenv_s = (putenv_s_t)GetProcAddress(h, "_putenv_s");
    }
}
static char *w_getenv(const char *k)
{
    ucrt_load();
    return u_getenv ? u_getenv(k) : getenv(k);
}
static void w_setenv(const char *k, const char *v)
{
    ucrt_load();
    if (u_putenv_s) u_putenv_s(k, v);
    SetEnvironmentVariableA(k, (v && *v) ? v : NULL);
}
#  define getenv(k) w_getenv(k)
#  define setenv(k, v, o) w_setenv(k, v)
#  define unsetenv(k) w_setenv(k, "")
#else
#  include <dlfcn.h>
#  define EXPORT __attribute__((visibility("default")))
#  define SEP "/"
#endif

/* Beim Start initialisiert x4native zweimal kurz hintereinander (unter 2 s). Das Laden der
 * Welt löst keine weitere Initialisierung aus; die nächste kommt erst mit "Zurück zum
 * Hauptmenü" - frühestens nach dem Laden (20 s und mehr). */
#define FIRST_WINDOW 15

static char g_log[1024];

static void logf_(const char *fmt, ...)
{
    if (!g_log[0]) return;
    FILE *f = fopen(g_log, "a");
    if (!f) return;
    time_t t = time(NULL);
    char ts[32];
    strftime(ts, sizeof ts, "%Y-%m-%d %H:%M:%S", localtime(&t));
    fprintf(f, "[%s] ", ts);
    va_list ap;
    va_start(ap, fmt);
    vfprintf(f, fmt, ap);
    va_end(ap);
    fputc('\n', f);
    fclose(f);
}

static int env_set(const char *k)
{
    const char *v = getenv(k);
    return v && *v;
}

/* Ordner dieser .so/.dll, eine Ebene über native/ */
static void own_dir(char *out, size_t n)
{
    out[0] = 0;
#ifdef _WIN32
    HMODULE h = NULL;
    GetModuleHandleExA(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS |
                       GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT,
                       (LPCSTR)&own_dir, &h);
    GetModuleFileNameA(h, out, (DWORD)n);
#else
    Dl_info di;
    if (dladdr((void *)&own_dir, &di) && di.dli_fname)
        snprintf(out, n, "%s", di.dli_fname);
#endif
    for (int i = 0; i < 2; i++) {
        char *s = strrchr(out, SEP[0]);
        if (s) *s = 0;
    }
}

static int read_host_flag(const char *dir)
{
    char p[1100];
    snprintf(p, sizeof p, "%s" SEP "x4koop.cfg", dir);
    FILE *f = fopen(p, "r");
    if (!f) return 0;
    char line[256];
    int host = 0;
    while (fgets(line, sizeof line, f))
        if (!strncmp(line, "host=", 5)) host = atoi(line + 5);
    fclose(f);
    return host;
}

/* Profilordner mit dem zuletzt geänderten Spielstand suchen */
static int newest_save(char *profdir, size_t pn, char *name, size_t nn)
{
    char base[1024];
#ifdef _WIN32
    const char *up = getenv("USERPROFILE");
    if (!up) return 0;
    snprintf(base, sizeof base, "%s\\Documents\\Egosoft\\X4", up);
#else
    const char *xdg = getenv("XDG_CONFIG_HOME");
    const char *home = getenv("HOME");
    if (xdg && *xdg) snprintf(base, sizeof base, "%s/EgoSoft/X4", xdg);
    else if (home) snprintf(base, sizeof base, "%s/.config/EgoSoft/X4", home);
    else return 0;
#endif
    DIR *d = opendir(base);
    if (!d) return 0;
    time_t best = 0;
    struct dirent *e;
    while ((e = readdir(d))) {
        if (e->d_name[0] == '.' && e->d_name[1]) continue; /* "." = X4 selbst (ohne Profilordner) */
        char sd[1300];
        snprintf(sd, sizeof sd, "%s" SEP "%s" SEP "save", base, e->d_name);
        DIR *s = opendir(sd);
        if (!s) continue;
        struct dirent *f;
        while ((f = readdir(s))) {
            size_t l = strlen(f->d_name);
            if (l < 8 || strcmp(f->d_name + l - 7, ".xml.gz")) continue;
            char fp[1600];
            struct stat st;
            snprintf(fp, sizeof fp, "%s" SEP "%s", sd, f->d_name);
            if (stat(fp, &st) || st.st_size < 1024) continue;
            if (st.st_mtime > best) {
                best = st.st_mtime;
                if (!strcmp(e->d_name, ".")) snprintf(profdir, pn, "%s", base);
                else snprintf(profdir, pn, "%s" SEP "%s", base, e->d_name);
                snprintf(name, nn, "%.*s", (int)(l - 7), f->d_name);
            }
        }
        closedir(s);
    }
    closedir(d);
    return best != 0;
}

static int copy_file(const char *from, const char *to)
{
    char tmp[1700];
    snprintf(tmp, sizeof tmp, "%s.tmp", to);
    FILE *a = fopen(from, "rb");
    if (!a) return 0;
    FILE *b = fopen(tmp, "wb");
    if (!b) { fclose(a); return 0; }
    static char buf[1 << 16];
    size_t r;
    int ok = 1;
    while ((r = fread(buf, 1, sizeof buf, a)) > 0)
        if (fwrite(buf, 1, r, b) != r) { ok = 0; break; }
    fclose(a);
    if (fclose(b)) ok = 0;
    if (!ok) { remove(tmp); return 0; }
    remove(to);
    return rename(tmp, to) == 0;
}

EXPORT int x4native_api_version(void) { return 1; }

EXPORT int x4native_init(void *api)
{
    (void)api;
    char dir[1024];
    own_dir(dir, sizeof dir);

    char prof[1100] = "", save[256] = "";
    int have = newest_save(prof, sizeof prof, save, sizeof save);
    if (have) snprintf(g_log, sizeof g_log, "%s" SEP "x4koop.log", prof);

    time_t now = time(NULL);
    const char *t0s = getenv("X4KOOP_T0");
    if (!t0s || !*t0s) {
        char b[32];
        snprintf(b, sizeof b, "%lld", (long long)now);
        setenv("X4KOOP_T0", b, 1);
        t0s = getenv("X4KOOP_T0");
    }
    long long t0 = t0s ? atoll(t0s) : (long long)now;
    int startphase = (now - t0) < FIRST_WINDOW;
    int host = read_host_flag(dir);
    int we_set_auto = env_set("X4KOOP_AUTO_OURS");

    if (env_set("X4MP_AUTO") && !we_set_auto) {
        logf_("X4MP_AUTO ist von außen gesetzt (%s) - nichts geändert", getenv("X4MP_AUTO"));
        return 0;
    }

    if (host && startphase) {
        if (!we_set_auto) {
            if (!have) {
                logf_("kein Spielstand gefunden - normaler Start");
                return 0;
            }
            if (strcmp(save, "koop_start")) {
                char from[1600], to[1600];
                snprintf(from, sizeof from, "%s" SEP "save" SEP "%s.xml.gz", prof, save);
                snprintf(to, sizeof to, "%s" SEP "save" SEP "koop_start.xml.gz", prof);
                if (!copy_file(from, to)) {
                    logf_("Kopieren %s -> koop_start fehlgeschlagen - normaler Start", save);
                    return 0;
                }
            }
            setenv("X4MP_SAVE", "koop_start", 1);
            setenv("X4MP_AUTO", "host", 1);
            setenv("X4KOOP_AUTO_OURS", "1", 1);
            logf_("Start: hoste neuesten Spielstand '%s' (als koop_start)", save);
        } else {
            logf_("Startphase, Auto-Hosten bleibt an");
        }
    } else {
        if (we_set_auto) {
            unsetenv("X4MP_AUTO");
            unsetenv("X4KOOP_AUTO_OURS");
            logf_("nach der Startphase: Auto-Hosten aus (kein neues Spiel im Hauptmenü)");
        }
        if (!env_set("X4MP_SAVE")) setenv("X4MP_SAVE", "koop_start", 1);
        if (!host) logf_("Beitreten-Modus: X4MP_SAVE=koop_start");
    }
    return 0;
}

EXPORT void x4native_shutdown(void) {}
