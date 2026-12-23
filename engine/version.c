#include "internal.h"
static const gchar *strip_tag(const gchar *v) {
    if (!v) return "";
    while (g_ascii_isspace(*v)) v++;
    if (*v == 'v' || *v == 'V') v++;
    return v;
}

/* Numeric prefix comparison; a version without suffix (release) beats the
 * same numbers with a suffix (prerelease); two suffixes compare lexically. */
gint gtv_version_compare(const gchar *a, const gchar *b) {
    const gchar *pa = strip_tag(a), *pb = strip_tag(b);
    for (;;) {
        if (!g_ascii_isdigit(*pa) || !g_ascii_isdigit(*pb)) break;
        gchar *enda = NULL, *endb = NULL;
        gint64 na = g_ascii_strtoll(pa, &enda, 10);
        gint64 nb = g_ascii_strtoll(pb, &endb, 10);
        if (na != nb) return na < nb ? -1 : 1;
        pa = enda; pb = endb;
        gboolean da = *pa == '.', db = *pb == '.';
        if (da && db) { pa++; pb++; continue; }
        if (da) {
            /* a has more parts: remaining must be all zero to stay equal. */
            pa++;
            while (g_ascii_isdigit(*pa)) {
                gchar *end = NULL;
                if (g_ascii_strtoll(pa, &end, 10) != 0) return 1;
                pa = end;
                if (*pa != '.') break;
                pa++;
            }
            break;
        }
        if (db) {
            pb++;
            while (g_ascii_isdigit(*pb)) {
                gchar *end = NULL;
                if (g_ascii_strtoll(pb, &end, 10) != 0) return -1;
                pb = end;
                if (*pb != '.') break;
                pb++;
            }
            break;
        }
        break;
    }
    gboolean sa = *pa && *pa != ' ' && *pa != '\t' && *pa != '\r' && *pa != '\n';
    gboolean sb = *pb && *pb != ' ' && *pb != '\t' && *pb != '\r' && *pb != '\n';
    if (!sa && !sb) return 0;
    if (!sa) return 1;   /* release beats prerelease with same numbers */
    if (!sb) return -1;
    return g_strcmp0(pa, pb);
}
