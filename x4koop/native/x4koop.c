/*
 * x4koop — kleine x4native-Erweiterung, die vor dem Multiplayer-Mod (x4mp) lädt.
 *
 * x4mp liest seine Einstellungen nur über getenv() in seinem x4native_init.
 * Diese Erweiterung hat eine kleinere Priorität (10 < 50) und setzt vorher
 * X4MP_SAVE=koop_start. Das Spiel startet ganz normal im Titelbild.
 *
 *   host=1 (x4koop.cfg): Lädt man einen Spielstand (Laden-Menü), meldet das
 *     Menü ihn hier ("x4koop_load"). Er wird nach koop_start kopiert und x4mp
 *     bekommt "hosten" - der Mod lädt ihn und ist online.
 *   host=0: Laden bleibt ganz normal; Beitreten im Titelbild lädt koop_start.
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

/* Anfang von X4NativeAPI (eg3r/X4Native sdk/x4native_extension.h, API 1).
 * Nur die ersten Felder werden gebraucht; ihre Lage ist gegen x4mp.so geprüft
 * (log liegt bei +0x30). */
typedef void (*evcb_t)(const char *event_name, void *data, void *userdata);
typedef struct {
    int api_version;
    int (*subscribe)(const char *event_name, evcb_t cb, void *userdata, void *api);
    void (*unsubscribe)(int id);
    void (*raise_event)(const char *event_name, void *data);
    int (*raise_lua_event)(const char *event_name, const char *param);
    int (*register_lua_bridge)(const char *lua_event, const char *cpp_event);
    void (*log)(int level, const char *msg);
} X4API;

static X4API *g_api;
static char g_prof[1100];
static char g_dir[1024];
static int g_sub = -1;

static int valid_name(const char *n)
{
    if (!n || !*n || strlen(n) > 200) return 0;
    for (const char *c = n; *c; c++)
        if (!((*c >= 'a' && *c <= 'z') || (*c >= 'A' && *c <= 'Z') ||
              (*c >= '0' && *c <= '9') || *c == '_' || *c == '-'))
            return 0;
    return 1;
}

static int file_exists(const char *p)
{
    struct stat st;
    return stat(p, &st) == 0;
}

/* Spielstand <name> nach koop_start kopieren (gleiche Endung, die andere Fassung weg) */
static int make_koop_start(const char *name)
{
    if (!strcmp(name, "koop_start")) return 1;
    static const char *ext[] = { ".xml.gz", ".xml" };
    for (int i = 0; i < 2; i++) {
        char from[1600], to[1600], other[1600];
        snprintf(from, sizeof from, "%s" SEP "save" SEP "%s%s", g_prof, name, ext[i]);
        if (!file_exists(from)) continue;
        snprintf(to, sizeof to, "%s" SEP "save" SEP "koop_start%s", g_prof, ext[i]);
        snprintf(other, sizeof other, "%s" SEP "save" SEP "koop_start%s", g_prof, ext[1 - i]);
        if (!copy_file(from, to)) return 0;
        remove(other);
        return 1;
    }
    return 0;
}

/* Lua (Laden-Menü) -> "x4koop_load" mit dem Namen des Spielstands */
static void on_load(const char *ev, void *data, void *ud)
{
    (void)ev; (void)ud;
    const char *name = (const char *)data;
    int host = read_host_flag(g_dir);
    if (!host || env_set("X4KOOP_EXTERN") || !valid_name(name) || !g_prof[0]) {
        logf_("Laden '%s': normal (host=%d)", name ? name : "?", host);
        g_api->raise_lua_event("x4koop_ack", "plain");
        return;
    }
    if (!make_koop_start(name)) {
        logf_("Laden '%s': Kopieren nach koop_start fehlgeschlagen - normal laden", name);
        g_api->raise_lua_event("x4koop_ack", "plain");
        return;
    }
    setenv("X4MP_SAVE", "koop_start", 1);
    /* Beim Laden initialisiert x4native alle Erweiterungen neu; x4mp vergisst dabei
     * den Host-Auftrag. X4MP_AUTO=host liest es auch nach dem Neuladen - bis die
     * Welt geladen ist (on_game_loaded nimmt es zurück). */
    setenv("X4MP_AUTO", "host", 1);
    setenv("X4KOOP_AUTO_OURS", "1", 1);
    logf_("Laden '%s': als Host (koop_start)", name);
    g_api->raise_lua_event("x4koop_ack", "host");
    g_api->raise_event("x4mp_host_request", NULL);
}

/* Welt geladen: Auto-Hosten zurücknehmen, sonst hostet x4mp nach "Zurück zum
 * Hauptmenü" wieder (x4mp hat den Wert schon bei seiner Initialisierung gelesen). */
static void on_game_loaded(const char *ev, void *data, void *ud)
{
    (void)ev; (void)data; (void)ud;
    if (env_set("X4KOOP_AUTO_OURS")) {
        unsetenv("X4MP_AUTO");
        unsetenv("X4KOOP_AUTO_OURS");
        logf_("Welt geladen - Auto-Hosten zurückgenommen");
    }
}

static int g_sub2 = -1;
static int g_sub3 = -1;

/* Testschalter: X4KOOP_TEST=<spielstand> löst nach ~5 s im Titelbild einmal
 * "Laden" aus, genau wie das Laden-Menü (für Tests ohne Mausklick). */
static int g_frames;
static void on_frame(const char *ev, void *data, void *ud)
{
    (void)ev; (void)data; (void)ud;
    const char *t = getenv("X4KOOP_TEST");
    if (!t || !*t || env_set("X4KOOP_TEST_DONE")) return;
    if (++g_frames < 300) return;
    setenv("X4KOOP_TEST_DONE", "1", 1);
    char name[256];
    snprintf(name, sizeof name, "%s", t);
    logf_("Test: lade '%s'", name);
    on_load("x4koop_load", name, NULL);
}

EXPORT int x4native_api_version(void) { return 1; }

EXPORT int x4native_init(void *api)
{
    g_api = (X4API *)api;
    own_dir(g_dir, sizeof g_dir);

    char save[256] = "";
    if (newest_save(g_prof, sizeof g_prof, save, sizeof save))
        snprintf(g_log, sizeof g_log, "%s" SEP "x4koop.log", g_prof);

    /* Was Starter oder Steam-Startoption setzen, bleibt unangetastet */
    if (env_set("X4MP_AUTO") && !env_set("X4KOOP_AUTO_OURS") && !env_set("X4KOOP_EXTERN_CHECKED")) {
        setenv("X4KOOP_EXTERN", "1", 1);
        logf_("X4MP_AUTO ist von außen gesetzt (%s) - x4koop greift nicht ein", getenv("X4MP_AUTO"));
    }
    setenv("X4KOOP_EXTERN_CHECKED", "1", 1);
    if (!env_set("X4MP_SAVE")) setenv("X4MP_SAVE", "koop_start", 1);

    if (g_api && g_api->api_version >= 1 && g_api->subscribe)
    {
        g_sub = g_api->subscribe("x4koop_load", on_load, NULL, api);
        g_sub2 = g_api->subscribe("on_game_loaded", on_game_loaded, NULL, api);
        if (env_set("X4KOOP_TEST") && !env_set("X4KOOP_TEST_DONE"))
            g_sub3 = g_api->subscribe("on_frame_update", on_frame, NULL, api);
    }
    logf_("bereit (host=%d)", read_host_flag(g_dir));
    return 0;
}

EXPORT void x4native_shutdown(void)
{
    if (g_api && g_api->unsubscribe) {
        if (g_sub >= 0) g_api->unsubscribe(g_sub);
        if (g_sub2 >= 0) g_api->unsubscribe(g_sub2);
        if (g_sub3 >= 0) g_api->unsubscribe(g_sub3);
    }
    g_sub = g_sub2 = g_sub3 = -1;
}
