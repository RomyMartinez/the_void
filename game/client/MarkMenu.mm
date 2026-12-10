#import "MarkMenu.h"
#import "MarkArt.h"

NSArray<NSDictionary<NSString *, NSString *> *> *VoidMarks(void) {
    return @[
        @{@"id": @"flame", @"name": @"Llama", @"description": @"Fuerza, calor y energía cinética"},
        @{@"id": @"veil", @"name": @"Velo", @"description": @"Ilusiones, camuflaje y percepción"},
        @{@"id": @"essence", @"name": @"Esencia", @"description": @"Curación, protección y vida"},
        @{@"id": @"abyss", @"name": @"Abismo", @"description": @"Atracción, repulsión y ecos del pasado"},
    ];
}

namespace {
NSColor *ink() {
    return [NSColor colorWithSRGBRed:.985 green:.935 blue:.845 alpha:1];
}

NSFont *displayFont(CGFloat size) {
    return [NSFont fontWithName:@"TheVoidDisplay-Regular" size:size] ?:
        [NSFont systemFontOfSize:size weight:NSFontWeightBold];
}

NSFont *interfaceFont(CGFloat size) {
    return [NSFont fontWithName:@"TheVoidInterface-Regular" size:size] ?: [NSFont systemFontOfSize:size];
}

NSBezierPath *clippedCorners(NSRect rect, CGFloat cut) {
    const CGFloat l = NSMinX(rect), r = NSMaxX(rect);
    const CGFloat b = NSMinY(rect), t = NSMaxY(rect);
    NSPoint points[] = {{l + cut, b}, {r - cut, b}, {r, b + cut}, {r, t - cut},
                        {r - cut, t}, {l + cut, t}, {l, t - cut}, {l, b + cut}};
    NSBezierPath *path = [NSBezierPath bezierPath];
    [path appendBezierPathWithPoints:points count:8];
    [path closePath];
    return path;
}

void drawCentered(NSString *text, NSFont *font, NSColor *color, NSPoint midpoint) {
    NSDictionary *attributes = @{NSFontAttributeName: font, NSForegroundColorAttributeName: color};
    const NSSize size = [text sizeWithAttributes:attributes];
    [text drawAtPoint:NSMakePoint(midpoint.x - size.width / 2, midpoint.y - size.height / 2)
       withAttributes:attributes];
}
}

@interface VoidMarkCard : NSButton
@property(nonatomic, strong) NSImage *symbol;
@end

@implementation VoidMarkCard
- (BOOL)acceptsFirstResponder { return YES; }
- (BOOL)isFlipped { return NO; }
- (NSRect)focusRingMaskBounds { return self.bounds; }
- (void)drawFocusRingMask { [clippedCorners(NSInsetRect(self.bounds, 4, 4), 5) fill]; }

- (void)highlight:(BOOL)flag {
    [super highlight:flag];
    self.needsDisplay = YES;
}

- (void)drawRect:(NSRect)dirtyRect {
    const BOOL selected = self.state == NSControlStateValueOn;
    NSRect rect = NSInsetRect(self.bounds, 5, 5);
    NSBezierPath *outline = clippedCorners(rect, 5);
    [[NSColor colorWithSRGBRed:.02 green:.012 blue:.037 alpha:self.isHighlighted ? .78 : .55] setFill];
    [outline fill];
    NSColor *accent = VoidMarkAccent(self.tag);
    if (selected) {
        [[accent colorWithAlphaComponent:.36] setStroke];
        outline.lineWidth = 5;
        [outline stroke];
        [accent setStroke];
        outline.lineWidth = 2;
    } else {
        [[ink() colorWithAlphaComponent:.73] setStroke];
        outline.lineWidth = 1;
    }
    [outline stroke];

    const CGFloat side = MIN(NSWidth(rect) - 16, NSHeight(rect) * .72);
    [NSGraphicsContext saveGraphicsState];
    NSGraphicsContext.currentContext.imageInterpolation = NSImageInterpolationNone;
    [self.symbol drawInRect:NSMakeRect(floor(NSMidX(rect) - side / 2), floor(NSMidY(rect) - side * .37), side, side)];
    [NSGraphicsContext restoreGraphicsState];
    drawCentered(self.title, self.font, ink(), NSMakePoint(NSMidX(rect), NSMinY(rect) + NSHeight(rect) * .14));
}
@end

@interface VoidMarkAction : NSButton
@property(nonatomic) BOOL primary;
@end

@implementation VoidMarkAction
- (NSRect)focusRingMaskBounds { return self.bounds; }
- (void)drawFocusRingMask { [clippedCorners(self.bounds, 8) fill]; }

- (void)highlight:(BOOL)flag {
    [super highlight:flag];
    self.needsDisplay = YES;
}

- (void)drawRect:(NSRect)dirtyRect {
    NSColor *dark = [NSColor colorWithSRGBRed:.045 green:.028 blue:.066 alpha:1];
    NSColor *textColor = self.enabled ? ink() : [ink() colorWithAlphaComponent:.49];
    if (self.primary) {
        NSColor *fill = self.enabled ? [ink() colorWithAlphaComponent:self.isHighlighted ? .82 : 1] :
            [NSColor colorWithSRGBRed:.18 green:.14 blue:.21 alpha:.92];
        [fill setFill];
        [clippedCorners(self.bounds, 8) fill];
        if (self.enabled) textColor = dark;
    }
    drawCentered(self.title, self.font, textColor, NSMakePoint(NSMidX(self.bounds), NSMidY(self.bounds)));
}
@end

@interface VoidMarkMenu ()
@property(nonatomic) NSInteger selectedIndex;
@end

@implementation VoidMarkMenu {
    NSArray<NSDictionary<NSString *, NSString *> *> *_marks;
    NSArray<VoidMarkCard *> *_cards;
    NSTextField *_heading;
    NSTextField *_description;
    VoidMarkAction *_back;
    VoidMarkAction *_next;
}

- (instancetype)initWithFrame:(NSRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;
    _marks = VoidMarks();
    self.appearance = [NSAppearance appearanceNamed:NSAppearanceNameDarkAqua];
    _heading = [NSTextField labelWithString:@"Elige tu Marca"];
    _heading.textColor = ink();
    _heading.alignment = NSTextAlignmentCenter;
    [self addSubview:_heading];

    NSMutableArray<VoidMarkCard *> *cards = [NSMutableArray arrayWithCapacity:_marks.count];
    for (NSUInteger i = 0; i < _marks.count; ++i) {
        VoidMarkCard *card = [VoidMarkCard new];
        card.title = _marks[i][@"name"];
        card.symbol = VoidMarkIcon(i);
        card.tag = i;
        card.target = self;
        card.action = @selector(choose:);
        card.buttonType = NSButtonTypeRadio;
        card.bordered = NO;
        card.focusRingType = NSFocusRingTypeExterior;
        cards.lastObject.nextKeyView = card;
        [cards addObject:card];
        [self addSubview:card];
    }
    _cards = [cards copy];
    _description = [NSTextField wrappingLabelWithString:@""];
    _description.alignment = NSTextAlignmentCenter;
    _description.textColor = ink();
    [self addSubview:_description];

    _back = [self action:@"Volver" selector:@selector(back) primary:NO];
    _back.keyEquivalent = @"\e";
    _next = [self action:@"Continuar" selector:@selector(advance) primary:YES];
    _next.keyEquivalent = @"\r";
    self.nextKeyView = _cards.firstObject;
    _cards.lastObject.nextKeyView = _back;
    _back.nextKeyView = _next;
    _next.nextKeyView = _cards.firstObject;
    [self resetSelection];
    return self;
}

- (VoidMarkAction *)action:(NSString *)title selector:(SEL)selector primary:(BOOL)primary {
    VoidMarkAction *button = [VoidMarkAction new];
    button.title = title;
    button.primary = primary;
    button.target = self;
    button.action = selector;
    button.bordered = NO;
    button.focusRingType = NSFocusRingTypeExterior;
    [self addSubview:button];
    return button;
}

- (BOOL)acceptsFirstResponder { return YES; }

- (BOOL)performKeyEquivalent:(NSEvent *)event {
    const auto modifiers = NSEventModifierFlagCommand | NSEventModifierFlagControl | NSEventModifierFlagOption;
    const BOOL left = event.keyCode == 123;
    const BOOL right = event.keyCode == 124;
    if ((left || right) && !(event.modifierFlags & modifiers)) {
        const NSInteger count = _cards.count;
        const NSInteger start = self.selectedIndex;
        self.selectedIndex = start == NSNotFound ? (left ? count - 1 : 0) :
            (start + count + (left ? -1 : 1)) % count;
        [self.window makeFirstResponder:_cards[self.selectedIndex]];
        return YES;
    }
    return [super performKeyEquivalent:event];
}

- (void)choose:(VoidMarkCard *)card { self.selectedIndex = card.tag; }
- (void)back { if (self.goBack) self.goBack(); }

- (void)resetSelection { self.selectedIndex = NSNotFound; }

- (void)advance {
    if (self.selectedIndex != NSNotFound && self.continueWithMark) self.continueWithMark(self.selectedIndex);
}

- (void)setSelectedIndex:(NSInteger)index {
    _selectedIndex = index;
    const BOOL selected = index != NSNotFound;
    for (VoidMarkCard *card in _cards) {
        card.state = card.tag == index ? NSControlStateValueOn : NSControlStateValueOff;
        card.needsDisplay = YES;
    }
    _description.hidden = !selected;
    _description.stringValue = selected ? [_marks[index][@"description"] stringByAppendingString:@"."] : @"";
    _next.enabled = selected;
    _next.needsDisplay = YES;
    self.needsLayout = YES;
    self.needsDisplay = YES;
}

- (void)layout {
    [super layout];
    const CGFloat width = NSWidth(self.bounds);
    const CGFloat height = NSHeight(self.bounds);
    const CGFloat margin = floor(width * .05);
    const CGFloat gap = floor(width * .019);
    const CGFloat rowWidth = width - 2 * margin;
    const CGFloat cardWidth = floor((rowWidth - gap * (_cards.count - 1)) / _cards.count);
    const CGFloat cardHeight = floor(height * .332);
    const CGFloat rowBottom = floor(height * .377);

    _heading.font = displayFont(MIN(64, MIN(width * .063, height * .111)));
    _heading.frame = NSMakeRect(margin, floor(height * .77), rowWidth, floor(height * .17));
    for (VoidMarkCard *card in _cards) {
        card.font = interfaceFont(MIN(32, cardWidth * .175));
        card.frame = NSMakeRect(margin + card.tag * (cardWidth + gap), rowBottom, cardWidth, cardHeight);
        card.needsDisplay = YES;
    }
    if (self.selectedIndex != NSNotFound) {
        NSRect card = _cards[self.selectedIndex].frame;
        _description.font = interfaceFont(MIN(21, MAX(14, cardWidth * .102)));
        const CGFloat labelWidth = NSWidth(card) + 4;
        const CGFloat labelHeight = [_description.cell cellSizeForBounds:NSMakeRect(0, 0, labelWidth, height)].height;
        _description.frame = NSMakeRect(NSMidX(card) - labelWidth / 2, NSMinY(card) - 7 - labelHeight,
                                        labelWidth, labelHeight);
    }
    const CGFloat buttonHeight = floor(height * .084);
    const CGFloat buttonWidth = floor(width * .209);
    _back.font = _next.font = interfaceFont(MIN(29, buttonHeight * .54));
    _back.frame = NSMakeRect(margin - 5, floor(height * .049), 100, buttonHeight);
    _next.frame = NSMakeRect(width - margin - buttonWidth + 5, floor(height * .049), buttonWidth, buttonHeight);
}

- (void)drawRect:(NSRect)dirtyRect {
    [NSGraphicsContext saveGraphicsState];
    NSGraphicsContext.currentContext.imageInterpolation = NSImageInterpolationNone;
    [VoidMarkSky(self.selectedIndex) drawInRect:self.bounds];
    [NSGraphicsContext restoreGraphicsState];
}
@end
