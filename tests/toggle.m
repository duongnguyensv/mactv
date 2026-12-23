#import "../macos/LanguageToggle.m"
int main(){@autoreleasepool{
 Chord c={0};
 CGEventFlags a=kCGEventFlagMaskControl,b=kCGEventFlagMaskShift;
 for(int i=0;i<2;i++){
  assert(!step(&c,i?a:b,1)); assert(!step(&c,a|b,1));assert(!step(&c,a|b,1));
  assert(!step(&c,i?b:a,1));assert(step(&c,0,1));assert(!step(&c,0,1));
 }
 assert(!step(&c,a|b,3));assert(!step(&c,0,4));
 assert(!step(&c,a|b,4));assert(!step(&c,a|b|kCGEventFlagMaskCommand,4));assert(!step(&c,0,4));
 assert(!step(&c,a,4));assert(!step(&c,0,4));
 NSLog(@"chord checks passed");
 if(![currentSource() isEqual:vietnamese])return 2;
 for(NSString *target in @[abc,vietnamese]){
    if(!toggleSource())return 3;
    CFRunLoopRunInMode(kCFRunLoopDefaultMode,0.35,false);
    NSLog(@"selected %@",currentSource());
    if(![currentSource() isEqual:target])return 4;
 }
}}
