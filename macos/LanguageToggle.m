#import <Cocoa/Cocoa.h>
#import <Carbon/Carbon.h>

static NSString *const vietnamese=@"local.gnouden.inputmethod.GoTVOffline";
static NSString *const abc=@"com.apple.keylayout.ABC";
static NSString *currentSource(void) {
    TISInputSourceRef s=TISCopyCurrentKeyboardInputSource();
    if (!s) return nil;
    NSString *name=[(NSString *)TISGetInputSourceProperty(s,kTISPropertyInputSourceID) copy];
    CFRelease(s);
    return [name autorelease];
}
static BOOL toggleSource(void) {
    NSString *current=currentSource();
    if (!current) return NO;
    NSString *target=[current isEqual:vietnamese]?abc:vietnamese;
    NSDictionary *filter=@{(NSString *)kTISPropertyInputSourceID:target};
    NSArray *matches=(NSArray *)TISCreateInputSourceList((CFDictionaryRef)filter,false);
    BOOL ok=matches.count && TISSelectInputSource((TISInputSourceRef)matches.firstObject)==noErr;
    [matches release];
    return ok;
}

typedef struct { BOOL tracking,armed,cancelled; uint32_t activity; } Chord;
static BOOL step(Chord *c, CGEventFlags flags, uint32_t activity) {
    const CGEventFlags pair=kCGEventFlagMaskControl|kCGEventFlagMaskShift;
    flags &= pair|kCGEventFlagMaskCommand|kCGEventFlagMaskAlternate|kCGEventFlagMaskSecondaryFn;
    if (!flags) {
        BOOL fire=c->armed && !c->cancelled && c->activity==activity;
        *c=(Chord){0};
        return fire;
    }
    if (!c->tracking) { c->tracking=YES; c->activity=activity; }
    if ((flags & ~pair) || activity!=c->activity) c->cancelled=YES;
    if (flags==pair) c->armed=YES;
    return NO;
}

// Only modifier state and aggregate counters. No keystrokes or event tap.
void StartLanguageToggle(void) {
    __block Chord chord={0};
    NSTimer *timer=[NSTimer timerWithTimeInterval:0.025 repeats:YES block:^(NSTimer *t){
        CGEventSourceStateID state=kCGEventSourceStateCombinedSessionState;
        CGEventFlags flags=CGEventSourceFlagsState(state);
        if (!chord.tracking && !(flags & (kCGEventFlagMaskControl|kCGEventFlagMaskShift))) return;
        uint32_t count=CGEventSourceCounterForEventType(state,kCGEventKeyDown)
                      +CGEventSourceCounterForEventType(state,kCGEventLeftMouseDown)
                      +CGEventSourceCounterForEventType(state,kCGEventRightMouseDown);
        if (step(&chord,flags,count)) toggleSource();
    }];
    [[NSRunLoop mainRunLoop] addTimer:timer forMode:NSRunLoopCommonModes];
}
