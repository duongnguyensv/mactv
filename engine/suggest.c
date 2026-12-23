#include "internal.h"
#include <gio/gio.h>

#define GTV_SUGGEST_MAX 5

gchar *gtv_fold_accents(const gchar *text){
    gchar *lower=g_utf8_strdown(text,-1),*decomposed=g_utf8_normalize(lower,-1,G_NORMALIZE_NFD);
    GString *folded=g_string_new("");
    for(const gchar *p=decomposed;*p;p=g_utf8_next_char(p)){
        gunichar c=g_utf8_get_char(p);
        if(!g_unichar_ismark(c))g_string_append_unichar(folded,c==0x0111 ? 'd' : c);
    }
    g_free(lower);g_free(decomposed);return g_string_free(folded,FALSE);
}

static GPtrArray *suggest_for_app(const GtvConfig *config,const gchar *app_id,const gchar *context,const gchar *prefix,gboolean bad){
    GPtrArray *out=g_ptr_array_new_with_free_func(g_free);
    (void)context;
    if(!config || !config->suggest_enabled)return out;
    if(prefix && !g_utf8_validate(prefix,-1,NULL))return out;
    if(!prefix || !*prefix)return out;
    gchar eff_dicts[128];
    gtv_config_resolve_dicts(config, app_id, NULL, eff_dicts, sizeof(eff_dicts));
    if(eff_dicts[0])gtv_dict_set_langs(eff_dicts);
    if(bad){
        gtv_dict_correct(prefix,out,GTV_SUGGEST_MAX);
    }else{
        if(out->len<GTV_SUGGEST_MAX)
            gtv_dict_complete(prefix,out,GTV_SUGGEST_MAX);
    }
    return out;
}

gboolean gtv_dict_available(const GtvConfig *config){
    if(!config || !config->suggest_enabled)return FALSE;
    return gtv_dict_count()>0;
}

GPtrArray *gtv_suggest_combined(const GtvConfig *config,const gchar *context,const gchar *preedit,gboolean bad){
    return suggest_for_app(config,NULL,context,preedit,bad);
}

GPtrArray *gtv_suggest_combined_for_app(const GtvConfig *config,const gchar *app_id,const gchar *context,const gchar *preedit,gboolean bad){
    return suggest_for_app(config,app_id,context,preedit,bad);
}

typedef struct {
    GtvConfig config;
    gchar *app_id;
    gchar *context;
    gchar *preedit;
    gboolean bad;
} SuggestTaskData;

static void suggest_task_data_free(gpointer data) {
    SuggestTaskData *d = data;
    if (!d) return;
    gtv_config_clear(&d->config);
    g_free(d->app_id);
    g_free(d->context);
    g_free(d->preedit);
    g_free(d);
}

static void suggest_worker_thread(GTask *task, gpointer source_object, gpointer task_data, GCancellable *cancellable) {
    SuggestTaskData *d = task_data;
    if (g_task_return_error_if_cancelled(task)) return;
    GPtrArray *results = suggest_for_app(&d->config, d->app_id, d->context, d->preedit, d->bad);
    if (g_task_return_error_if_cancelled(task)) {
        g_ptr_array_unref(results);
        return;
    }
    g_task_return_pointer(task, results, (GDestroyNotify)g_ptr_array_unref);
}

void gtv_suggest_combined_for_app_async(const GtvConfig *config, const gchar *app_id,
                                        const gchar *context, const gchar *preedit, gboolean bad,
                                        GCancellable *cancellable, GAsyncReadyCallback callback, gpointer user_data) {
    GTask *task = g_task_new(NULL, cancellable, callback, user_data);
    SuggestTaskData *d = g_new0(SuggestTaskData, 1);
    if (config) {
        d->config = *config;
    }
    d->app_id = g_strdup(app_id);
    d->context = g_strdup(context);
    d->preedit = g_strdup(preedit);
    d->bad = bad;
    g_task_set_task_data(task, d, suggest_task_data_free);
    g_task_run_in_thread(task, suggest_worker_thread);
    g_object_unref(task);
}

void gtv_suggest_combined_async(const GtvConfig *config, const gchar *context, const gchar *preedit, gboolean bad,
                               GCancellable *cancellable, GAsyncReadyCallback callback, gpointer user_data) {
    gtv_suggest_combined_for_app_async(config, NULL, context, preedit, bad, cancellable, callback, user_data);
}

GPtrArray *gtv_suggest_combined_finish(GAsyncResult *res, GError **error) {
    g_return_val_if_fail(g_task_is_valid(res, NULL), NULL);
    return g_task_propagate_pointer(G_TASK(res), error);
}
gchar *gtv_word_key(const gchar *word){
    if(!word || !g_utf8_validate(word,-1,NULL))return NULL;
    gchar *lower=g_utf8_strdown(word,-1),*key=g_utf8_normalize(lower,-1,G_NORMALIZE_NFC);g_free(lower);
    if(!*key || g_utf8_strlen(key,-1)>64){g_free(key);return NULL;}
    gunichar first=g_utf8_get_char(key);
    if(!g_unichar_isalpha(first)){g_free(key);return NULL;}
    for(const gchar *p=key;*p;p=g_utf8_next_char(p)){
        gunichar c=g_utf8_get_char(p);
        if(!g_unichar_isalpha(c) && !g_unichar_isdigit(c) && c!='_'){g_free(key);return NULL;}
    }
    return key;
}
