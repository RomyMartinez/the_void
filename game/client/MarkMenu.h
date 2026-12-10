#import <AppKit/AppKit.h>

NSArray<NSDictionary<NSString *, NSString *> *> *VoidMarks(void);

@interface VoidMarkMenu : NSView
- (instancetype)initWithFrame:(NSRect)frame;
- (void)resetSelection;
@property(nonatomic, copy) void (^goBack)(void);
@property(nonatomic, copy) void (^continueWithMark)(NSInteger index);
@end
