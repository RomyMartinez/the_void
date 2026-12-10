#import <AppKit/AppKit.h>

@interface VoidRenderer : NSView
- (void)enableCharacterPreview;
- (void)setSuitColor:(NSColor *)color;
- (void)placePlayerAtX:(float)x z:(float)z;
- (void)movePlayerToX:(float)x z:(float)z;
- (void)setBeaconRestored:(BOOL)restored;
@end
