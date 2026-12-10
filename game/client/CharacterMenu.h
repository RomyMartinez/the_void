#import <AppKit/AppKit.h>

NSString *VoidSaveCharacter(NSString *name, NSString *mark, NSInteger appearance,
                            NSDictionary<NSString *, NSString *> *customization);

@interface VoidCharacterMenu : NSViewController
@property(nonatomic, copy) void (^enterGame)(NSColor *suitColor);
@property(nonatomic, copy) void (^returnToTitle)(void);
- (void)showSelection;
@end
