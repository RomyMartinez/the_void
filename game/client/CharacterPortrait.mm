#import "CharacterPortrait.h"
#import "MarkArt.h"

#include <algorithm>
#include <array>
#include <cmath>
#include <cstdint>
#include <span>

namespace {
using RGB = std::array<double, 3>;

struct OutfitShade {
    NSString *identifier;
    RGB swatch;
};

const OutfitShade outfitShades[] = {
    {@"original", {.69, .63, .54}},
    {@"blue", {.57, .70, .83}},
    {@"purple", {.69, .61, .78}},
    {@"green", {.57, .72, .62}},
    {@"red", {.80, .59, .59}},
    {@"black", {.12, .12, .14}},
};

NSImage *loadArt(NSString *name) {
    NSURL *url = [NSBundle.mainBundle URLForResource:name withExtension:@"png"];
    return url ? [[NSImage alloc] initWithContentsOfURL:url] : nil;
}

NSImage *republicLandscape() {
    NSImage *reference = loadArt(@"personalizacion-v1");
    CGImageRef original = [reference CGImageForProposedRect:nullptr context:nil hints:nil];
    if (!original) return nil;
    // Use the unobstructed valley and platform to the right of the concept portrait.
    CGImageRef crop = CGImageCreateWithImageInRect(original, CGRectMake(1324, 194, 348, 680));
    if (!crop) return nil;
    NSImage *image = [[NSImage alloc] initWithCGImage:crop size:NSZeroSize];
    CGImageRelease(crop);
    return image;
}

double feather(double value, double low, double high) {
    return std::clamp((value - low) / (high - low), 0.0, 1.0);
}

CGContextRef rgbaCanvas(CGImageRef image) {
    const size_t width = CGImageGetWidth(image), height = CGImageGetHeight(image);
    CGColorSpaceRef space = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    const CGBitmapInfo format = static_cast<CGBitmapInfo>(kCGImageAlphaPremultipliedLast) | kCGBitmapByteOrder32Big;
    CGContextRef canvas = CGBitmapContextCreate(nullptr, width, height, 8, width * 4, space, format);
    CGColorSpaceRelease(space);
    if (canvas) CGContextDrawImage(canvas, CGRectMake(0, 0, width, height), image);
    return canvas;
}

double blueFabric(RGB color) {
    const auto [red, green, blue] = color;
    return feather(blue - red, .026, .097) * feather(blue - green, .013, .051) *
        feather(green - red, -.031, .017);
}

double brightness(RGB color) {
    return .2126 * color[0] + .7152 * color[1] + .0722 * color[2];
}

double visorCoverage(RGB color, double luminance, double x, double y) {
    if (x < .506 || x > .596 || y < .096 || y > .125) return 0;
    return blueFabric(color) * feather(luminance, .045, .19);
}

RGB shadeWithSwatch(RGB original, VoidOutfitColor outfit, double luminance, double textile, double visor) {
    // Shift the hue around the pixel's existing lightness to keep folds,
    // grain, and reflections visible through the selected color.
    const RGB &swatch = outfitShades[outfit].swatch;
    const double swatchLightness = brightness(swatch);
    const double lightnessLift = (.080 * textile + .026 * visor) *
        feather(luminance, .065, .22) * (1 - feather(luminance, .52, .87));
    const double chroma = (.65 + .27 * feather(luminance, .12, .49)) + .16 * visor;
    const double coverage = std::max(textile * .91, visor * .96);
    const double lightness = outfit == VoidOutfitBlack
        ? luminance * (visor > 0 ? .68 : .61) + .012
        : luminance + lightnessLift;
    for (size_t channel = 0; channel < original.size(); ++channel) {
        const double target = lightness + (swatch[channel] - swatchLightness) * chroma;
        original[channel] = std::lerp(original[channel], target, coverage);
    }
    return original;
}

struct TravelerMaterial {
    uint8_t dyeablePanel;
    uint8_t overcoat;
};

double warmFabric(RGB color, double luminance) {
    const auto [red, green, blue] = color;
    return feather(luminance, .25, .48) * feather(red - blue, .025, .084) *
        (1 - feather(red - green, .112, .202)) * (1 - feather(green - blue, .086, .144));
}

double masterTrimCoverage(RGB color, double luminance, double y) {
    const auto [red, green, blue] = color;
    return feather(y, .142, .158) * (1 - feather(y, .811, .832)) *
        feather(luminance, .303, .535) * feather(red - blue, .021, .061) *
        (1 - feather(red - green, .101, .168)) * (1 - feather(green - blue, .082, .124));
}

bool insideContour(NSPoint point, std::span<const NSPoint> contour) {
    bool inside = false;
    NSPoint previous = contour.back();
    for (NSPoint vertex : contour) {
        if ((vertex.y > point.y) != (previous.y > point.y) &&
            point.x < vertex.x + (previous.x - vertex.x) * (point.y - vertex.y) / (previous.y - vertex.y)) {
            inside = !inside;
        }
        previous = vertex;
    }
    return inside;
}

double travelerGearCoverage(RGB color, double luminance, double x, double y) {
    // These contours follow the exposed skin in the 1024 × 1536 portrait.
    constexpr NSPoint neck[] = {{460, 218}, {560, 220}, {580, 242}, {556, 269}, {513, 265}, {468, 249}};
    constexpr NSPoint leftHand[] = {
        {352, 738}, {376, 726}, {391, 735}, {408, 758}, {414, 800}, {411, 815},
        {398, 808}, {398, 824}, {412, 835}, {409, 845}, {388, 843}, {368, 831},
        {348, 814}, {337, 792}, {338, 763},
    };
    constexpr NSPoint rightHand[] = {
        {657, 733}, {674, 725}, {687, 733}, {697, 756}, {705, 779}, {699, 811},
        {689, 825}, {676, 837}, {663, 845}, {652, 836}, {655, 825}, {676, 805},
        {674, 785}, {672, 815}, {658, 817}, {653, 800}, {653, 774}, {648, 751},
    };
    const NSPoint point = NSMakePoint(x * 1024, y * 1536);
    double skin = 0;
    if ((point.y < 271 && insideContour(point, neck)) ||
        (point.y > 725 && point.y < 846 &&
         (insideContour(point, leftHand) || insideContour(point, rightHand)))) {
        const auto [red, green, blue] = color;
        skin = feather(red - green, .084, .137) * feather(green - blue, .052, .085) *
            feather(luminance, .25, .34);
    }
    return feather(y, .151, .174) * (1 - skin);
}

NSData *travelerMaterialMask() {
    // The approved brown portrait preserves the cut of this blue design.
    // Use that design's blue panels as a material guide, then intersect it
    // with the brown fabric in the current portrait.
    NSImage *source = loadArt(@"explorador-de-frontera");
    CGImageRef reference = [source CGImageForProposedRect:nullptr context:nil hints:nil];
    if (!reference || CGImageGetWidth(reference) != 1024 || CGImageGetHeight(reference) != 1536) return nil;
    CGContextRef canvas = rgbaCanvas(reference);
    if (!canvas) return nil;
    const auto *pixels = static_cast<const uint8_t *>(CGBitmapContextGetData(canvas));
    constexpr size_t count = 1024 * 1536;
    NSMutableData *mask = [NSMutableData dataWithLength:count * sizeof(TravelerMaterial)];
    auto *coverage = static_cast<TravelerMaterial *>(mask.mutableBytes);
    for (size_t offset = 0; offset < count; ++offset) {
        const uint8_t *pixel = pixels + offset * 4;
        const double alpha = pixel[3];
        if (alpha < 64) continue;
        const RGB color{pixel[0] / alpha, pixel[1] / alpha, pixel[2] / alpha};
        const double y = static_cast<double>(offset / 1024) / 1536;
        const double x = static_cast<double>(offset % 1024) / 1024;
        const double coat = feather(y, .149, .16) * (1 - feather(y, .602, .652)) *
            feather(x, .275, .304) * (1 - feather(x, .667, .69));
        coverage[offset] = {
            static_cast<uint8_t>(std::lround(255 * blueFabric(color))),
            static_cast<uint8_t>(std::lround(255 * coat * warmFabric(color, brightness(color))))
        };
    }
    CGContextRelease(canvas);
    return mask;
}

double garmentCoverage(VoidPortraitRole role, RGB color, double luminance, double y, double panel) {
    const auto [red, green, blue] = color;
    const double texture = feather(luminance, .054, .15);
    switch (role) {
        case VoidPortraitSoldier:
            return texture * feather(y, .151, .186) * (1 - feather(y, .84, .882)) * blueFabric(color);
        case VoidPortraitMaster:
            return texture * feather(y, .144, .169) * (1 - feather(y, .852, .88)) *
                (1 - feather(luminance, .298, .445)) * (1 - feather(red - blue, .052, .154));
        case VoidPortraitWarrior:
            return texture * feather(y, .144, .164) * (1 - feather(y, .73, .778)) *
                (1 - feather(luminance, .32, .50)) *
                (1 - feather(red - blue, .048, .126)) * (1 - feather(red - green, .052, .114));
        case VoidPortraitTraveler:
            return texture * feather(y, .154, .19) * (1 - feather(y, .637, .657)) * panel *
                feather(red - green, .023, .083) * (1 - feather(luminance, .326, .484));
    }
    return 0;
}

NSImage *coloredPortrait(NSImage *source, VoidPortraitRole role, NSPoint position,
                         NSInteger mark, VoidOutfitColor outfit) {
    CGImageRef original = [source CGImageForProposedRect:nullptr context:nil hints:nil];
    const BOOL hasIvoryLayer = role == VoidPortraitMaster || role == VoidPortraitTraveler;
    if (!original || (outfit == VoidOutfitOriginal && mark == 1 && !hasIvoryLayer)) return source;
    const size_t width = CGImageGetWidth(original), height = CGImageGetHeight(original);
    CGContextRef canvas = rgbaCanvas(original);
    if (!canvas) return source;
    auto *pixels = static_cast<uint8_t *>(CGBitmapContextGetData(canvas));

    NSColor *markColor = VoidMarkAccent(mark);
    const RGB light{markColor.redComponent, markColor.greenComponent, markColor.blueComponent};
    const TravelerMaterial *traveler = nullptr;
    if (role == VoidPortraitTraveler && width == 1024 && height == 1536) {
        static NSData *materials = travelerMaterialMask();
        traveler = static_cast<const TravelerMaterial *>(materials.bytes);
    }
    for (size_t y = 0; y < height; ++y) {
        const double v = static_cast<double>(y) / height;
        for (size_t x = 0; x < width; ++x) {
            const size_t offset = y * width + x;
            uint8_t *pixel = pixels + offset * 4;
            const double alpha = pixel[3];
            if (alpha < 32) continue;
            RGB color{pixel[0] / alpha, pixel[1] / alpha, pixel[2] / alpha};
            const auto [red, green, blue] = color;
            const double u = static_cast<double>(x) / width;
            const double luminance = brightness(color);
            const BOOL nearLight = std::abs(u - position.x) < .078 && std::abs(v - position.y) < .066;
            const double purple = feather(blue - green, .025, .15) * feather(red - green, -.035, .09);
            const double emission = nearLight ? feather(luminance, .40, .71) * purple : 0;
            const double panel = traveler ? traveler[offset].dyeablePanel / 255.0 : 0;
            const double masterTrim = role == VoidPortraitMaster ? masterTrimCoverage(color, luminance, v) : 0;
            const double travelerGear = role == VoidPortraitTraveler
                ? travelerGearCoverage(color, luminance, u, v) * (1 - emission) : 0;
            const double travelerTrim = traveler ? feather(traveler[offset].overcoat / 255.0, .06, .77) *
                feather(luminance, .215, .41) * travelerGear : 0;
            const double ivoryCoverage = std::max(masterTrim, travelerTrim) * (1 - emission);
            const double textile = outfit == VoidOutfitOriginal ? 0 :
                garmentCoverage(role, color, luminance, v, panel) * (1 - emission) *
                (1 - feather(ivoryCoverage, .05, .38)) * (role == VoidPortraitTraveler ? travelerGear : 1);
            const double visor = outfit != VoidOutfitOriginal && role == VoidPortraitSoldier
                ? visorCoverage(color, luminance, u, v) : 0;
            if (textile == 0 && visor == 0 && ivoryCoverage == 0 && travelerGear == 0 &&
                (mark == 1 || emission == 0)) continue;
            if (travelerGear > 0) {
                const RGB neutral{luminance * .978, luminance, luminance * 1.034};
                for (size_t i = 0; i < color.size(); ++i) color[i] = std::lerp(color[i], neutral[i], travelerGear);
            }
            if (ivoryCoverage > 0) {
                const double value = std::min(.972, luminance * .67 + (travelerTrim > 0 ? .54 : .48));
                const RGB ivory = travelerTrim > 0 ? RGB{value, value, value * 1.012} :
                    RGB{value + .026, value + .017, value - .017};
                for (size_t i = 0; i < color.size(); ++i) color[i] = std::lerp(color[i], ivory[i], ivoryCoverage);
            }
            if (textile > 0 || visor > 0) {
                color = shadeWithSwatch(color, outfit, luminance, textile, visor);
            }
            if (mark != 1 && emission > 0) {
                const double intensity = std::max({red, green, blue});
                for (size_t i = 0; i < color.size(); ++i) {
                    color[i] = std::lerp(color[i], intensity * (.20 + .80 * light[i]), emission);
                }
            }
            for (size_t i = 0; i < color.size(); ++i) {
                pixel[i] = static_cast<uint8_t>(std::lround(std::clamp(color[i], 0.0, 1.0) * alpha));
            }
        }
    }
    CGImageRef portrait = CGBitmapContextCreateImage(canvas);
    NSImage *image = portrait ? [[NSImage alloc] initWithCGImage:portrait size:source.size] : source;
    if (portrait) CGImageRelease(portrait);
    CGContextRelease(canvas);
    return image;
}
}

NSString *VoidOutfitColorID(VoidOutfitColor color) {
    return outfitShades[color].identifier;
}

NSColor *VoidOutfitSwatch(VoidOutfitColor color) {
    const auto [red, green, blue] = outfitShades[color].swatch;
    return [NSColor colorWithSRGBRed:red green:green blue:blue alpha:1];
}

@implementation VoidCharacterPortrait {
    NSImage *_landscape;
    NSImage *_portrait;
    NSMutableDictionary<NSString *, NSImage *> *_sources;
    NSCache<NSString *, NSImage *> *_portraits;
}

- (instancetype)initWithFrame:(NSRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;
    _landscape = republicLandscape();
    _sources = [NSMutableDictionary new];
    _portraits = [NSCache new];
    _portraits.countLimit = 8;
    return self;
}

- (void)showAsset:(NSString *)asset role:(VoidPortraitRole)role lightPosition:(NSPoint)position
             mark:(NSInteger)mark outfitColor:(VoidOutfitColor)color {
    NSString *key = [NSString stringWithFormat:@"%@-%ld-%ld", asset, (long)mark, (long)color];
    NSImage *image = [_portraits objectForKey:key];
    if (!image) {
        NSImage *source = _sources[asset] ?: loadArt(asset);
        if (source) {
            _sources[asset] = source;
            image = coloredPortrait(source, role, position, mark, color);
            [_portraits setObject:image forKey:key];
        }
    }
    _portrait = image;
    self.needsDisplay = YES;
}

- (void)drawRect:(NSRect)dirtyRect {
    const NSRect bounds = self.bounds;
    [NSGraphicsContext saveGraphicsState];
    NSGraphicsContext.currentContext.imageInterpolation = NSImageInterpolationNone;
    [[NSColor colorWithSRGBRed:.18 green:.22 blue:.32 alpha:1] setFill];
    NSRectFill(bounds);
    [_landscape drawInRect:bounds];

    const CGFloat height = MIN(NSHeight(bounds) * .92, NSWidth(bounds) * 1.72);
    const CGFloat width = height * 2 / 3;
    const CGFloat bottom = NSHeight(bounds) * .085;
    NSRect figure = NSMakeRect(floor(NSMidX(bounds) - width / 2), floor(bottom), width, height);
    if (_portrait) {
        [[NSColor colorWithSRGBRed:.14 green:.17 blue:.24 alpha:.50] setFill];
        [[NSBezierPath bezierPathWithOvalInRect:NSMakeRect(NSMidX(bounds) - width * .275,
            bottom + height * .048, width * .53, height * .025)] fill];
        [_portrait drawInRect:figure];
    }
    [NSGraphicsContext restoreGraphicsState];
}
@end
