#import <Foundation/Foundation.h>

// Only retain the current token, never the sentence or a history of words.
typedef struct { char letters[65]; unsigned count; BOOL disabled; } TelexToken;

static NSSet *wordList(NSString *path) {
    NSString *text=[NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:nil];
    if (!text) return nil;
    return [NSSet setWithArray:[text componentsSeparatedByCharactersInSet:NSCharacterSet.newlineCharacterSet]];
}

static BOOL shouldRestore(NSString *visible, NSString *typed) {
    if (typed.length<2 || [typed isEqual:visible]) return NO;
    static NSSet *vi,*en,*systemWords;
    static dispatch_once_t once;
    dispatch_once(&once,^{
        NSString *dir=[NSString stringWithUTF8String:g_getenv("GTV_DATA_DIR") ?: ""];
        vi=[wordList([dir stringByAppendingPathComponent:@"dict-vi.txt"]) retain];
        en=[wordList([dir stringByAppendingPathComponent:@"dict-en.txt"]) retain];
        systemWords=[wordList(@"/usr/share/dict/words") retain];
    });
    if (!vi.count || [vi containsObject:visible.lowercaseString.precomposedStringWithCanonicalMapping]) return NO;
    NSString *lower=typed.lowercaseString;
    return [en containsObject:lower] || [systemWords containsObject:lower];
}
