#import <AppKit/AppKit.h>

@interface VoidCharacterCreation : NSView
- (void)resetDraft;
- (void)showMark:(NSInteger)mark;
@property(nonatomic, copy) void (^goBack)(void);
@end
