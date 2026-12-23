#include "engine.h"
int main(void) {
    const char *cases[][2] = {
        {"giw","giư"},{"Giw","Giư"},{"GIW","GIƯ"},{"giwx","giữ"},
        {"giwax","giữa"},{"giww","giw"},{"gif","gì"},{"dw","dư"},
        {"ow","ơ"},{"aw","ă"},{"gox","gõ"},{"tieengs","tiếng"},{"vieetj","việt"},
        {"tie61ng","tiếng"},{"vie65t","việt"}
    };
    int fail=0;
    for (unsigned i=0;i<G_N_ELEMENTS(cases);i++) {
        const char *input=cases[i][0];
        gchar *text=gtv_transform(input,strpbrk(input,"156")?GTV_VNI:GTV_TELEX,TRUE);
        if (g_strcmp0(text,cases[i][1])) {
            g_printerr("%s -> %s (expected %s)\n",input,text,cases[i][1]);
            fail++;
        }
        g_free(text);
    }
    g_print("%d failed\n",fail);
    return fail;
}
