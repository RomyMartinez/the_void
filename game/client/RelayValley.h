#import <AppKit/AppKit.h>

@interface VoidRelayValley : NSView
@property(nonatomic, copy) void (^leave)(void);
- (void)start;
- (void)stop;
- (void)clearInput;
@end
