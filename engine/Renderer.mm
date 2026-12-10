#import "Renderer.h"
#include <algorithm>
#include <cmath>

namespace {
constexpr int framesPerDirection = 4;
constexpr int directionRows = 4;

enum class Facing { south, west, east, north };

NSImage *loadSprite(NSString *name) {
    NSURL *url = [NSBundle.mainBundle URLForResource:name withExtension:@"png"];
    return url ? [[NSImage alloc] initWithContentsOfURL:url] : nil;
}

NSArray<NSImage *> *loadActorFrames() {
    NSImage *sheet = loadSprite(@"explorer-atlas");
    CGImageRef pixels = [sheet CGImageForProposedRect:nullptr context:nil hints:nil];
    if (!pixels) return @[];

    // Crop by proportional boundaries so the final cell keeps any remainder pixels.
    const size_t width = CGImageGetWidth(pixels);
    const size_t height = CGImageGetHeight(pixels);
    NSMutableArray<NSImage *> *frames = [NSMutableArray arrayWithCapacity:framesPerDirection * directionRows];
    for (int row = 0; row < directionRows; ++row) {
        const size_t top = row * height / directionRows;
        const size_t bottom = (row + 1) * height / directionRows;
        for (int column = 0; column < framesPerDirection; ++column) {
            const size_t left = column * width / framesPerDirection;
            const size_t right = (column + 1) * width / framesPerDirection;
            CGRect cell = CGRectMake(left, top, right - left, bottom - top);
            CGImageRef crop = CGImageCreateWithImageInRect(pixels, cell);
            if (!crop) return @[];
            [frames addObject:[[NSImage alloc] initWithCGImage:crop size:NSZeroSize]];
            CGImageRelease(crop);
        }
    }
    return frames;
}

void drawSprite(NSImage *sprite, NSRect rectangle, NSColor *tint = nil) {
    if (!sprite) return;
    NSGraphicsContext *graphics = NSGraphicsContext.currentContext;
    CGContextRef context = graphics.CGContext;
    CGContextSaveGState(context);
    CGContextSetInterpolationQuality(context, kCGInterpolationNone);
    if (tint) CGContextBeginTransparencyLayer(context, nullptr);
    [sprite drawInRect:rectangle fromRect:NSZeroRect operation:NSCompositingOperationSourceOver
              fraction:1 respectFlipped:NO hints:@{NSImageHintInterpolation: @(NSImageInterpolationNone)}];
    if (tint) {
        CGContextSetBlendMode(context, kCGBlendModeSourceAtop);
        CGContextSetFillColorWithColor(context, [tint colorWithAlphaComponent:.32].CGColor);
        CGContextFillRect(context, rectangle);
        CGContextEndTransparencyLayer(context);
    }
    CGContextRestoreGState(context);
}

NSColor *color(CGFloat red, CGFloat green, CGFloat blue, CGFloat alpha = 1) {
    return [NSColor colorWithSRGBRed:red green:green blue:blue alpha:alpha];
}

void fill(NSRect rectangle, NSColor *fillColor) {
    [fillColor setFill];
    NSRectFill(rectangle);
}

void ellipse(NSRect rectangle, NSColor *fillColor) {
    [fillColor setFill];
    [[NSBezierPath bezierPathWithOvalInRect:rectangle] fill];
}

NSRect centered(NSPoint origin, CGFloat size) {
    return NSMakeRect(origin.x - size / 2, origin.y - size / 2, size, size);
}

NSRect fitSprite(NSImage *image, NSRect available) {
    const NSSize size = image.size;
    if (size.width <= 0 || size.height <= 0) return NSZeroRect;
    const CGFloat scale = std::min(NSWidth(available) / size.width, NSHeight(available) / size.height);
    const CGFloat width = size.width * scale;
    const CGFloat height = size.height * scale;
    return NSMakeRect(NSMidX(available) - width / 2, NSMidY(available) - height / 2, width, height);
}

struct MapView {
    NSPoint center;
    CGFloat unit;

    NSPoint at(float x, float z) const {
        return NSMakePoint(center.x + x * unit, center.y - z * unit);
    }

    NSRect tile(float x, float z, CGFloat size) const {
        return centered(at(x, z), unit * size);
    }
};

void drawOutpost(const MapView &map) {
    const NSRect deck = map.tile(0, 0, 17);
    fill(NSOffsetRect(NSInsetRect(deck, -7, -7), 0, -8), color(.024, .041, .054));
    fill(NSInsetRect(deck, -3, -3), color(.23, .37, .41));
    fill(deck, color(.086, .13, .17));
    for (int z = -8; z <= 8; ++z) {
        for (int x = -8; x <= 8; ++x) {
            const NSRect tile = NSInsetRect(map.tile(x, z, 1), 1, 1);
            const bool corridor = std::abs(x) <= 1;
            const CGFloat shade = ((x + z) & 1) ? .014 : 0;
            fill(tile, corridor ? color(.15 + shade, .23 + shade, .25 + shade)
                                : color(.107 + shade, .16 + shade, .20 + shade));
        }
    }

    for (float side : {-1.f, 1.f}) {
        for (float z : {-6.f, -1.f, 4.f}) {
            const NSRect cabinet = map.tile(side * 6.f, z, .82);
            fill(NSOffsetRect(cabinet, 2, -4), color(.045, .074, .09));
            fill(cabinet, color(.22, .33, .37));
            fill(NSInsetRect(cabinet, 3, 4), color(.13, .22, .27));
            fill(NSMakeRect(NSMinX(cabinet) + 5, NSMaxY(cabinet) - 7, 7, 2), color(.83, .59, .29));
        }
        for (float z = -7; z <= 7; z += 1) {
            const NSPoint point = map.at(side * 1.48f, z);
            fill(NSMakeRect(point.x - 1, point.y - 4, 2, 8), color(.29, .49, .49));
        }
    }
}
}

@implementation VoidRenderer {
    NSArray<NSImage *> *_actorFrames;
    NSImage *_portrait;
    NSImage *_beacon;
    NSColor *_tint;
    NSTimer *_timer;
    BOOL _characterPreview;
    BOOL _restored;
    float _x, _z, _targetX, _targetZ;
    Facing _facing;
}

- (instancetype)initWithFrame:(NSRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self placePlayerAtX:0 z:6];
    }
    return self;
}

- (void)enableCharacterPreview {
    _characterPreview = YES;
    _portrait = loadSprite(@"explorer-portrait");
    [self setNeedsDisplay:YES];
}

- (void)setSuitColor:(NSColor *)suitColor {
    _tint = suitColor;
    [self setNeedsDisplay:YES];
}

- (void)placePlayerAtX:(float)x z:(float)z {
    _x = _targetX = x;
    _z = _targetZ = z;
    _facing = Facing::north;
    [self setNeedsDisplay:YES];
}

- (void)movePlayerToX:(float)x z:(float)z {
    const float dx = x - _targetX;
    const float dz = z - _targetZ;
    if (dx || dz) {
        _facing = std::abs(dx) > std::abs(dz)
            ? (dx > 0 ? Facing::east : Facing::west)
            : (dz > 0 ? Facing::south : Facing::north);
    }
    _targetX = x;
    _targetZ = z;
}

- (void)setBeaconRestored:(BOOL)restored {
    _restored = restored;
    [self setNeedsDisplay:YES];
}

- (void)viewDidMoveToWindow {
    [super viewDidMoveToWindow];
    [_timer invalidate];
    _timer = nil;
    if (!self.window || _characterPreview) return;
    __weak VoidRenderer *renderer = self;
    _timer = [NSTimer scheduledTimerWithTimeInterval:1.0 / 60.0 repeats:YES block:^(NSTimer *timer) {
        [renderer advance];
    }];
}

- (void)advance {
    const float dx = _targetX - _x;
    const float dz = _targetZ - _z;
    if (dx == 0 && dz == 0) return;
    if (std::hypot(dx, dz) < .017f) {
        _x = _targetX;
        _z = _targetZ;
    } else {
        _x += dx * .26f;
        _z += dz * .26f;
    }
    [self setNeedsDisplay:YES];
}

- (void)drawRect:(NSRect)dirtyRect {
    const NSRect bounds = self.bounds;
    if (_characterPreview) {
        const CGFloat size = std::min(NSWidth(bounds) * .95, NSHeight(bounds) * .94);
        const NSRect preview = centered(NSMakePoint(NSMidX(bounds), NSMidY(bounds)), size);
        drawSprite(_portrait, fitSprite(_portrait, preview), _tint);
        return;
    }

    fill(bounds, color(.036, .064, .083));
    if (!_actorFrames) _actorFrames = loadActorFrames();
    if (!_beacon) _beacon = loadSprite(@"relay-beacon");
    const auto unit = std::min(NSWidth(bounds) / 19.0, NSHeight(bounds) / 20.0);
    const MapView map{NSMakePoint(NSMidX(bounds), NSMidY(bounds) - 4), unit};
    drawOutpost(map);

    const NSPoint relay = map.at(0, -3);
    NSColor *signal = _restored ? color(.40, .96, .69) : color(1, .64, .32);
    ellipse(centered(relay, unit * 3.4), [signal colorWithAlphaComponent:.12]);
    ellipse(centered(relay, unit * 2.85), [signal colorWithAlphaComponent:.19]);
    drawSprite(_beacon, centered(relay, unit * 3.65));
    const NSPoint indicator = NSMakePoint(relay.x, relay.y + unit * 1.53);
    ellipse(centered(indicator, unit * .35), [signal colorWithAlphaComponent:.28]);
    ellipse(centered(indicator, unit * .20), signal);

    const NSPoint player = map.at(_x, _z);
    const NSPoint spriteCenter = NSMakePoint(player.x, player.y + unit * .30);
    ellipse(NSMakeRect(player.x - unit * .45, player.y - unit * .37, unit * .9, unit * .49),
            color(.025, .046, .059, .75));
    const bool walking = _x != _targetX || _z != _targetZ;
    const NSInteger column = walking ? 1 + static_cast<NSInteger>(NSProcessInfo.processInfo.systemUptime * 10) % 3 : 0;
    const NSInteger index = static_cast<NSInteger>(_facing) * framesPerDirection + column;
    if (_actorFrames.count) {
        drawSprite(_actorFrames[index], centered(spriteCenter, unit * 2.95), _tint);
    }
}
@end
