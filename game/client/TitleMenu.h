#import <AppKit/AppKit.h>

@interface VoidTitleMenu : NSViewController
@property(nonatomic, copy) void (^start)(void);
@property(nonatomic, copy) void (^exploreValley)(void);
@end
