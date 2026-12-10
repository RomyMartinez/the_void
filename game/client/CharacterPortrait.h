#import <AppKit/AppKit.h>

typedef NS_ENUM(NSInteger, VoidPortraitRole) {
    VoidPortraitSoldier, VoidPortraitMaster, VoidPortraitWarrior, VoidPortraitTraveler
};

typedef NS_ENUM(NSInteger, VoidOutfitColor) {
    VoidOutfitOriginal, VoidOutfitBlue, VoidOutfitPurple, VoidOutfitGreen, VoidOutfitRed, VoidOutfitBlack
};

NSString *VoidOutfitColorID(VoidOutfitColor color);
NSColor *VoidOutfitSwatch(VoidOutfitColor color);

@interface VoidCharacterPortrait : NSView
- (void)showAsset:(NSString *)asset role:(VoidPortraitRole)role lightPosition:(NSPoint)position
             mark:(NSInteger)mark outfitColor:(VoidOutfitColor)color;
@end
