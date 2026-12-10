#import "TitleMenu.h"
#import <CoreText/CoreText.h>

namespace {
NSColor *ivory() {
    return [NSColor colorWithSRGBRed:.98 green:.93 blue:.83 alpha:1];
}

NSColor *navy(CGFloat alpha = 1) {
    return [NSColor colorWithSRGBRed:.04 green:.10 blue:.17 alpha:alpha];
}

void registerFont(NSString *name) {
    NSURL *url = [NSBundle.mainBundle URLForResource:name withExtension:@"ttf"];
    if (url) CTFontManagerRegisterFontsForURL((__bridge CFURLRef)url, kCTFontManagerScopeProcess, nullptr);
}

NSFont *interfaceFont(CGFloat size) {
    return [NSFont fontWithName:@"TheVoidInterface-Regular" size:size] ?: [NSFont systemFontOfSize:size];
}
}

@interface VoidTitleLandscape : NSView
@property(nonatomic, strong) NSImage *landscape;
@end

@implementation VoidTitleLandscape
- (void)drawRect:(NSRect)dirtyRect {
    NSRect bounds = self.bounds;
    [navy() setFill];
    NSRectFill(dirtyRect);
    if (self.landscape) {
        NSSize imageSize = self.landscape.size;
        CGFloat scale = MAX(NSWidth(bounds) / imageSize.width, NSHeight(bounds) / imageSize.height);
        NSSize crop = NSMakeSize(NSWidth(bounds) / scale, NSHeight(bounds) / scale);
        NSRect source = NSMakeRect((imageSize.width - crop.width) / 2,
                                   (imageSize.height - crop.height) / 2, crop.width, crop.height);
        [self.landscape drawInRect:bounds fromRect:source operation:NSCompositingOperationSourceOver fraction:1];
    }

    const CGFloat locations[] = {0, .34, .68, 1};
    NSGradient *shade = [[NSGradient alloc] initWithColors:@[navy(.81), navy(.58), navy(.08), navy(0)]
                                             atLocations:locations colorSpace:NSColorSpace.sRGBColorSpace];
    [shade drawInRect:bounds angle:0];
}
@end

@interface VoidTitleButton : NSButton
@property(nonatomic) BOOL primary;
@end

@implementation VoidTitleButton {
    NSTrackingArea *_hoverArea;
    BOOL _hovered;
}

- (void)updateTrackingAreas {
    [super updateTrackingAreas];
    if (_hoverArea) [self removeTrackingArea:_hoverArea];
    _hoverArea = [[NSTrackingArea alloc] initWithRect:NSZeroRect
        options:NSTrackingMouseEnteredAndExited | NSTrackingActiveInKeyWindow | NSTrackingInVisibleRect
        owner:self userInfo:nil];
    [self addTrackingArea:_hoverArea];
}

- (void)mouseEntered:(NSEvent *)event {
    _hovered = YES;
    self.needsDisplay = YES;
}

- (void)mouseExited:(NSEvent *)event {
    _hovered = NO;
    self.needsDisplay = YES;
}

- (void)highlight:(BOOL)flag {
    [super highlight:flag];
    self.needsDisplay = YES;
}

- (BOOL)acceptsFirstResponder { return YES; }
- (NSRect)focusRingMaskBounds { return self.bounds; }
- (void)drawFocusRingMask { NSRectFill(self.bounds); }

- (void)drawRect:(NSRect)dirtyRect {
    NSColor *background = navy(_hovered ? .62 : .34);
    if (self.primary) {
        background = self.isHighlighted
            ? [NSColor colorWithSRGBRed:.85 green:.77 blue:.63 alpha:1]
            : (_hovered ? NSColor.whiteColor : ivory());
    }
    [background setFill];
    NSRectFill(self.bounds);
    if (!self.primary) {
        [[ivory() colorWithAlphaComponent:_hovered ? .88 : .56] setStroke];
        [NSBezierPath strokeRect:NSInsetRect(self.bounds, .5, .5)];
    }

    NSDictionary *attributes = @{NSFontAttributeName: self.font,
                                  NSForegroundColorAttributeName: self.primary ? navy() : ivory()};
    CGFloat textHeight = [self.title sizeWithAttributes:attributes].height;
    [self.title drawAtPoint:NSMakePoint(17, floor((NSHeight(self.bounds) - textHeight) / 2))
             withAttributes:attributes];
}
@end

@implementation VoidTitleMenu
- (void)loadView {
    registerFont(@"TheVoidDisplay");
    registerFont(@"TheVoidInterface");

    VoidTitleLandscape *background = [VoidTitleLandscape new];
    NSURL *artURL = [NSBundle.mainBundle URLForResource:@"fondo-campo-v2" withExtension:@"png"];
    if (artURL) background.landscape = [[NSImage alloc] initWithContentsOfURL:artURL];

    NSTextField *title = [NSTextField labelWithString:@"THE VOID"];
    title.font = [NSFont fontWithName:@"TheVoidDisplay-Regular" size:72] ?:
        [NSFont systemFontOfSize:72 weight:NSFontWeightHeavy];
    title.textColor = ivory();

    VoidTitleButton *startButton = [self button:@"Iniciar" action:@selector(startGame) primary:YES];
    startButton.keyEquivalent = @"\r";
    VoidTitleButton *valleyButton = [self button:@"Explorar el valle" action:@selector(openValley) primary:NO];
    VoidTitleButton *exitButton = [self button:@"Salir" action:@selector(exitGame) primary:NO];
    startButton.nextKeyView = valleyButton;
    valleyButton.nextKeyView = exitButton;
    exitButton.nextKeyView = startButton;
    NSStackView *actions = [NSStackView stackViewWithViews:@[startButton, valleyButton, exitButton]];
    actions.orientation = NSUserInterfaceLayoutOrientationVertical;
    actions.alignment = NSLayoutAttributeLeading;
    actions.spacing = 10;

    NSStackView *menu = [NSStackView stackViewWithViews:@[title, actions]];
    menu.orientation = NSUserInterfaceLayoutOrientationVertical;
    menu.alignment = NSLayoutAttributeLeading;
    menu.spacing = 28;
    menu.translatesAutoresizingMaskIntoConstraints = NO;
    [background addSubview:menu];

    NSLayoutGuide *margin = [NSLayoutGuide new];
    [background addLayoutGuide:margin];
    [NSLayoutConstraint activateConstraints:@[
        [margin.leadingAnchor constraintEqualToAnchor:background.leadingAnchor],
        [margin.widthAnchor constraintEqualToAnchor:background.widthAnchor multiplier:.077],
        [margin.topAnchor constraintEqualToAnchor:background.topAnchor],
        [margin.heightAnchor constraintEqualToConstant:0],
        [menu.leadingAnchor constraintEqualToAnchor:margin.trailingAnchor],
        [menu.centerYAnchor constraintEqualToAnchor:background.centerYAnchor constant:8]
    ]];
    self.view = background;
}

- (VoidTitleButton *)button:(NSString *)title action:(SEL)action primary:(BOOL)primary {
    VoidTitleButton *button = [VoidTitleButton new];
    button.translatesAutoresizingMaskIntoConstraints = NO;
    button.title = title;
    button.primary = primary;
    button.font = interfaceFont(21);
    button.target = self;
    button.action = action;
    button.bordered = NO;
    button.focusRingType = NSFocusRingTypeExterior;
    [NSLayoutConstraint activateConstraints:@[
        [button.widthAnchor constraintEqualToConstant:201],
        [button.heightAnchor constraintEqualToConstant:46]
    ]];
    return button;
}

- (void)startGame {
    if (self.start) self.start();
}

- (void)openValley {
    if (self.exploreValley) self.exploreValley();
}

- (void)exitGame {
    [NSApp terminate:self];
}
@end
