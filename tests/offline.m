#import <Cocoa/Cocoa.h>
#import "../macos/Clipboard.m"
#include "internal.h"
#import "../macos/WordRestore.h"
@interface DirectTest : NSObject {
 GtvEngine *engine;
 NSUInteger endOfWord;
 TelexToken token;
}
@end
@implementation DirectTest
#include "../build/logic.inc"
- (void)run {
 setenv("GTV_DATA_DIR","data",1);
 GtvConfig cfg={.mode=GTV_TELEX,.modern=TRUE};
 engine=gtv_engine_new(&cfg);
 NSTextView *view=[[NSTextView alloc]initWithFrame:NSMakeRect(0,0,600,300)];
 for(NSString *line in @[@"tooi ddang gox tieengs vieetj go",@"tie61ng vie65t"]){
   [self resetWord]; [view setString:@""];
   for(NSUInteger i=0;i<line.length;i++){
     NSString *key=[line substringWithRange:NSMakeRange(i,1)];
     if(![self inputText:key client:view])[view insertText:key replacementRange:NSMakeRange(NSNotFound,0)];
   }
   NSLog(@"result %@ marked %d",view.string,view.hasMarkedText);
   NSCAssert([view.string isEqual:engine->mode==GTV_TELEX?@"tôi đang gõ tiếng việt go":@"tiếng việt"] && !view.hasMarkedText,@"text");
   engine->mode=GTV_VNI;
 }
 engine->mode=GTV_TELEX;
 for(NSArray *pair in @[@[@"perfect ",@"perfect "],@[@"Perfect ",@"Perfect "],@[@"PERFECT ",@"PERFECT "],@[@"test ",@"tét "],@[@"as ",@"á "],@[@"gif ",@"gì "],@[@"giwx ",@"giữ "],@[@"giwax ",@"giữa "],@[@"tooi gox perfect tieengs vieetj ",@"tôi gõ perfect tiếng việt "]]) {
   [self resetWord];[view setString:@""];
   NSString *input=pair[0];
   for(NSUInteger i=0;i<input.length;i++){
     NSString *k=[input substringWithRange:NSMakeRange(i,1)];
     if(i==input.length-1) NSLog(@"before Space: %@",view.string);
     if(![self inputText:k client:view])[view insertText:k replacementRange:NSMakeRange(NSNotFound,0)];
   }
   NSLog(@"after Space: %@",view.string);
   if(![view.string isEqual:pair[1]]) exit(3);
 }
 for (NSArray *pair in @[
     @[@"(neesu", @"(nếu"], @[@"(neesu)", @"(nếu)"],
     @[@":neesu", @":nếu"], @[@";neesu", @";nếu"], @[@"<neesu", @"<nếu"],
     @[@"«neesu", @"«nếu"], @[@"!neesu", @"!nếu"], @[@"@neesu", @"@nếu"],
     @[@"(perfect ", @"(perfect "], @[@"(gif ", @"(gì "],
     @[@"(y)\t", @"👍"], @[@":heart:\t", @"❤️"]
 ]) {
   [self resetWord];
   [view setString:@""];
   NSString *input = pair[0];
   for (NSUInteger i = 0; i < input.length; i++) {
     NSString *key = [input substringWithRange:NSMakeRange(i, 1)];
     BOOL handled = [key isEqual:@"\t"] ?
       [self didCommandBySelector:@selector(insertTab:) client:view] : [self inputText:key client:view];
     if (!handled) [view insertText:key replacementRange:NSMakeRange(NSNotFound, 0)];
   }
   if (![view.string isEqual:pair[1]]) {
     NSLog(@"Expected %@, got %@ for %@", pair[1], view.string, input);
     exit(4);
   }
 }
 for(NSString *line in @[@"go ",@"mình go ",@"Go "]) {
   [self resetWord]; [view setString:line];[view setSelectedRange:NSMakeRange(line.length-2,0)];
   [self inputText:@"o" client:view];
   NSLog(@"edit %@",view.string);
   NSCAssert([view.string isEqual:[line stringByReplacingOccurrencesOfString:@"o" withString:@"õ"]],@"middle");
 }
}
@end
int main(){@autoreleasepool{ [NSApplication sharedApplication]; [[DirectTest new]run];
 OfflineClipboard *c=[OfflineClipboard new];[c setValue:[NSMutableArray array] forKey:@"history"];
 for(int i=0;i<23;i++)[c remember:[@(i) stringValue]];
 [c remember:@"12"];
 NSArray *a=[c valueForKey:@"history"];
 if(a.count!=20 || ![a.firstObject isEqual:@"12"] || ![a.lastObject isEqual:@"3"]) return 1;
 [c clear:nil];if(a.count)return 2;
NSLog(@"clipboard pass");return 0;}}
