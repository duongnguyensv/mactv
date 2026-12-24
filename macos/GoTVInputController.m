#import "GoTVInputController.h"
#import "SetupWindowController.h"
#include "engine.h"
#include "internal.h"
#import "WordRestore.h"


#ifndef NSOnState
#define NSOnState 1
#define NSOffState 0
#endif

#ifndef NSControlStateValueOn
#define NSControlStateValueOn 1
#define NSControlStateValueOff 0
#endif
@interface GoTVInputController ()
{
    GtvEngine *engine;
    NSUInteger endOfWord;
    TelexToken token;
}
- (void)resetWord;
@end

@implementation GoTVInputController

- (id)initWithServer:(id)server delegate:(id)delegate client:(id)inputClient
{
    self = [super initWithServer:server delegate:delegate client:inputClient];
    if (self) {
        gchar *config_dir = gtv_user_path(g_get_user_config_dir(), NULL);
        GtvConfig config;
        memset(&config, 0, sizeof(config));
        gtv_config_load(&config, config_dir);
        g_free(config_dir);
        engine = gtv_engine_new(&config);
        gtv_config_clear(&config);
        [[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(configDidChange:)
                                                     name:@"GoTVConfigDidChange"
                                                   object:nil];
    }
    return self;
}

- (void)dealloc
{
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    if (engine) {
        gtv_engine_free(engine);
        engine = NULL;
    }
    [super dealloc];
}

- (void)configDidChange:(NSNotification *)note {
    (void)note;
    if (engine) {
        gchar *config_dir = gtv_user_path(g_get_user_config_dir(), NULL);
        GtvConfig config;
        memset(&config, 0, sizeof(config));
        gtv_config_load(&config, config_dir);
        g_free(config_dir);
        engine->mode = config.mode;
        engine->modern = config.modern;
        engine->spellcheck = config.spellcheck;
        gtv_config_clear(&config);
    }
}

- (void)activateServer:(id)sender
{
    if (engine) {
        gchar *config_dir = gtv_user_path(g_get_user_config_dir(), NULL);
        GtvConfig config;
        memset(&config, 0, sizeof(config));
        gtv_config_load(&config, config_dir);
        g_free(config_dir);
        engine->mode = config.mode;
        engine->modern = config.modern;
        engine->spellcheck = config.spellcheck;
        gtv_config_clear(&config);
        [self resetWord];
    }
    [super activateServer:sender];
}

- (void)deactivateServer:(id)sender
{
    [self resetWord];
    [super deactivateServer:sender];
}

// Only replace the active word when the client confirms both text and caret.
- (void)resetWord {
    gtv_engine_reset(engine);
    endOfWord = NSNotFound;
    memset(&token,0,sizeof token);
}

// Recover only a bounded local syllable on a modifier after caret movement.
// Never use surrounding text to replace a selection or cross a word boundary.
- (NSString *)resumeWord:(id<IMKTextInput>)client at:(NSUInteger)pos key:(gunichar)key {
    if (pos==NSNotFound || !pos || key>127 ||
        !strchr(engine->mode==GTV_TELEX?"aAeEoOdDsSfFrRxXjJwWzZ":"0123456789",key)) return @"";
    @try {
        NSUInteger n=MIN(pos,16);
        NSString *left=[[client attributedSubstringFromRange:NSMakeRange(pos-n,n)] string];
        if (left.length!=n) return @"";
        NSUInteger i=n;
        while(i && [[NSCharacterSet letterCharacterSet] characterIsMember:[left characterAtIndex:i-1]]) i--;
        if (i==n || (!i && pos>n) || n-i>12) return @"";
        NSString *word=[left substringFromIndex:i];
        for (NSUInteger j=0;j<word.length;j++) {
            gunichar c=[word characterAtIndex:j];
            if (g_unichar_get_script(c)!=G_UNICODE_SCRIPT_LATIN) { [self resetWord]; return @""; }
            g_array_append_val(engine->buffer,c);
        }
        return word;
    } @catch (NSException *e) { [self resetWord]; return @""; }
}

- (BOOL)processKey:(gunichar)key client:(id<IMKTextInput>)client {
    NSRange sel = [client selectedRange];
    gchar *prior = gtv_engine_buffer(engine);
    NSString *old = [NSString stringWithUTF8String:prior];
    g_free(prior);
    if (old.length) {
        BOOL valid = sel.location != NSNotFound && !sel.length &&
                     sel.location == endOfWord && sel.location >= old.length;
        if (valid) {
            NSRange word = NSMakeRange(sel.location-old.length,old.length);
            @try {
                NSString *actual = [[client attributedSubstringFromRange:word] string];
                valid = [actual isEqualToString:old];
            } @catch (NSException *exception) { valid = NO; }
        }
        if (!valid) { [self resetWord]; old = @""; }
    }
    if (!old.length && !sel.length && sel.location!=NSNotFound) {
        old=[self resumeWord:client at:sel.location key:key];
        // Custom mid-word gesture g|o + o. Ordinary 'goo' at the end stays 'gô'.
        if (engine->mode==GTV_TELEX && (key=='o' || key=='O') &&
            [old.lowercaseString isEqualToString:@"g"]) {
            @try {
                NSString *right=[[client attributedSubstringFromRange:NSMakeRange(sel.location,1)] string];
                if ([right.lowercaseString isEqualToString:@"o"]) {
                    [client insertText:[right isEqual:@"O"]?@"Õ":@"õ" replacementRange:NSMakeRange(sel.location,1)];
                    [self resetWord];
                    return YES;
                }
            } @catch (NSException *e) { /* End of document. */ }
        }
    }
    if ((key == '\b' || key == '\t') && !old.length) return NO;
    if (engine->mode==GTV_TELEX) {
        NSCharacterSet *letters = [NSCharacterSet letterCharacterSet];
        NSUInteger prefix = 0;
        while (prefix < old.length && ![letters characterIsMember:[old characterAtIndex:prefix]]) prefix++;
        NSString *word = [old substringFromIndex:prefix];
        if (!word.length) memset(&token,0,sizeof token);
        if (key==' ' && word.length && !token.disabled && token.count) {
            NSString *typed=[NSString stringWithUTF8String:token.letters];
            if (shouldRestore(word,typed)) {
                NSRange range=NSMakeRange(sel.location-word.length,word.length);
                [self resetWord];
                [client insertText:[typed stringByAppendingString:@" "] replacementRange:range];
                return YES;
            }
        }
        // Do not reconstruct keys for pre-existing text or after editing.
        if ((word.length && !token.count) || key>127 || !g_ascii_isalpha(key) ||
            token.count>=sizeof(token.letters)-1) token.disabled=YES;
        if (!token.disabled) token.letters[token.count++]=(char)key;
    }
    gchar *commit = gtv_engine_process(engine,key,NULL);
    if (key == '\t' && !commit) { [self resetWord]; return NO; }
    BOOL done = commit != NULL;
    gchar *raw = commit ?: gtv_engine_buffer(engine);
    NSString *next = [NSString stringWithUTF8String:raw];
    g_free(raw);
    if (!next) { [self resetWord]; return NO; }
    if (key == '\b') {
        // Let the host perform its normal deletion.
        endOfWord = sel.location - 1;
        return NO;
    }
    if (done && key != '\t') { [self resetWord]; return NO; }
    NSUInteger common = 0;
    while (common < old.length && common < next.length &&
           [old characterAtIndex:common] == [next characterAtIndex:common]) common++;
    NSUInteger remove = old.length - common;
    NSRange range = remove ? NSMakeRange(sel.location-remove,remove) : NSMakeRange(NSNotFound,0);
    endOfWord = sel.location == NSNotFound ? NSNotFound : sel.location-old.length+next.length;
    [client insertText:[next substringFromIndex:common] replacementRange:range];
    if (done) [self resetWord];
    return YES;
}

- (BOOL)inputText:(id)string client:(id)sender {
    if ([string isKindOfClass:[NSAttributedString class]]) string = [string string];
    if (![string isKindOfClass:[NSString class]] || [string length] != 1) {
        [self resetWord]; return NO;
    }
    unichar key = [string characterAtIndex:0];
    if (key < 32 || key == 127) { [self resetWord]; return NO; }
    return [self processKey:key client:sender];
}

- (BOOL)didCommandBySelector:(SEL)action client:(id)sender {
    if (action == @selector(insertSpace:)) return [self processKey:' ' client:sender];
    if (action == @selector(deleteBackward:)) return [self processKey:'\b' client:sender];
    if (action == @selector(insertTab:)) return [self processKey:'\t' client:sender];
    [self resetWord];
    return NO;
}
/* -------------------------------------------------------------------------
 * macOS Input Method Status Menu (top right menu bar)
 * ------------------------------------------------------------------------- */
- (NSMenu *)menu
{
    NSMenu *m = [[[NSMenu alloc] initWithTitle:@"GoTV"] autorelease];

    BOOL isTelex = (!engine || engine->mode == GTV_TELEX);
    NSMenuItem *telexItem = [m addItemWithTitle:@"Telex" action:@selector(selectTelexAction:) keyEquivalent:@""];
    [telexItem setTarget:self];
    [telexItem setState:(isTelex ? NSControlStateValueOn : NSControlStateValueOff)];

    NSMenuItem *vniItem = [m addItemWithTitle:@"VNI" action:@selector(selectVniAction:) keyEquivalent:@""];
    [vniItem setTarget:self];
    [vniItem setState:(!isTelex ? NSControlStateValueOn : NSControlStateValueOff)];

    [m addItem:[NSMenuItem separatorItem]];

    NSMenuItem *prefItem = [m addItemWithTitle:@"Cài đặt GoTV..." action:@selector(openSettingsAction:) keyEquivalent:@","];
    [prefItem setTarget:self];

    NSMenuItem *dataItem = [m addItemWithTitle:@"Gõ tắt & Emoji..." action:@selector(openDataWindowAction:) keyEquivalent:@""];
    [dataItem setTarget:self];


    return m;
}

- (void)saveAndBroadcastConfig:(GtvConfig *)cfg {
    gchar *dir = gtv_user_path(g_get_user_config_dir(), NULL);
    gtv_config_save(cfg, dir, NULL);
    g_free(dir);
    [[NSNotificationCenter defaultCenter] postNotificationName:@"GoTVConfigDidChange" object:nil];
}

- (void)selectTelexAction:(id)sender {
    (void)sender;
    gchar *dir = gtv_user_path(g_get_user_config_dir(), NULL);
    GtvConfig cfg;
    memset(&cfg, 0, sizeof(cfg));
    gtv_config_load(&cfg, dir);
    g_free(dir);
    cfg.mode = GTV_TELEX;
    if (engine) engine->mode = GTV_TELEX;
    [self saveAndBroadcastConfig:&cfg];
    gtv_config_clear(&cfg);
}

- (void)selectVniAction:(id)sender {
    (void)sender;
    gchar *dir = gtv_user_path(g_get_user_config_dir(), NULL);
    GtvConfig cfg;
    memset(&cfg, 0, sizeof(cfg));
    gtv_config_load(&cfg, dir);
    g_free(dir);
    cfg.mode = GTV_VNI;
    if (engine) engine->mode = GTV_VNI;
    [self saveAndBroadcastConfig:&cfg];
    gtv_config_clear(&cfg);
}

- (void)toggleModernAction:(id)sender {
    (void)sender;
    if (!engine) return;
    gchar *dir = gtv_user_path(g_get_user_config_dir(), NULL);
    GtvConfig cfg;
    memset(&cfg, 0, sizeof(cfg));
    gtv_config_load(&cfg, dir);
    g_free(dir);
    cfg.modern = !engine->modern;
    engine->modern = cfg.modern;
    [self saveAndBroadcastConfig:&cfg];
    gtv_config_clear(&cfg);
}

- (void)toggleSpellcheckAction:(id)sender {
    (void)sender;
    if (!engine) return;
    gchar *dir = gtv_user_path(g_get_user_config_dir(), NULL);
    GtvConfig cfg;
    memset(&cfg, 0, sizeof(cfg));
    gtv_config_load(&cfg, dir);
    g_free(dir);
    cfg.spellcheck = !engine->spellcheck;
    engine->spellcheck = cfg.spellcheck;
    [self saveAndBroadcastConfig:&cfg];
    gtv_config_clear(&cfg);
}

- (void)openDataWindowAction:(id)sender {
    (void)sender;
    GoTVShowDataWindow();
}

- (void)openSettingsAction:(id)sender {
    (void)sender;
    GoTVShowSettings();
}

@end
