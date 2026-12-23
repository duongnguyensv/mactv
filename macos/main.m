#import <Cocoa/Cocoa.h>
#import <InputMethodKit/InputMethodKit.h>
#include "engine.h"
#include "SetupWindowController.h"

static const char *kConnectionName = "GoTVOffline_Connection";

int main(int argc, char *argv[]) {
    (void)argc; (void)argv;
    @autoreleasepool {
    gtv_init();

    gchar *config_dir = gtv_user_path(g_get_user_config_dir(), NULL);
    GtvConfig cfg;
    memset(&cfg, 0, sizeof(cfg));
    gtv_config_load(&cfg, config_dir);
    g_free(config_dir);
    gtv_config_clear(&cfg);

    /* Bundled tables live in Contents/Resources/data (packaged by make);
     * user files in ~/.config/gotv win as usual. */
    NSString *res = [[NSBundle mainBundle] resourcePath];
    if (res) {
        setenv("GTV_DATA_DIR",
               [[res stringByAppendingPathComponent:@"data"] UTF8String],
               1);
    }

    NSString *bid = [[NSBundle mainBundle] bundleIdentifier];
    [NSApplication sharedApplication];
    IMKServer *server = [[IMKServer alloc]
        initWithName:[NSString stringWithUTF8String:kConnectionName]
        bundleIdentifier:bid];
    (void)server;
    extern void StartClipboard(void);
    StartClipboard();
    extern void StartLanguageToggle(void);
    StartLanguageToggle();




    [[NSApplication sharedApplication] run];
    }
    return 0;
}
