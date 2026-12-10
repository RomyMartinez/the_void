#import "MarkArt.h"

#include <algorithm>
#include <array>
#include <cmath>
#include <cstdint>
#include <cstring>
#include <initializer_list>
#include <vector>

namespace {
struct Color {
    double r, g, b;
};

struct Point {
    double x, y;
};

struct Pixel {
    uint8_t r, g, b;
};
static_assert(sizeof(Pixel) == 3);

constexpr std::array<Color, 4> markColors{{
    {1.00, .61, .35}, {.81, .71, 1.00}, {.42, .95, .75}, {.62, .51, .99},
}};
constexpr Color white{1, .99, .98};
constexpr NSInteger skyWidth = 420;
constexpr NSInteger skyHeight = 252;

Color mix(Color a, Color b, double amount) {
    amount = std::clamp(amount, 0.0, 1.0);
    return {std::lerp(a.r, b.r, amount), std::lerp(a.g, b.g, amount), std::lerp(a.b, b.b, amount)};
}

Pixel toPixel(Color color) {
    return {static_cast<uint8_t>(std::clamp(color.r, 0.0, 1.0) * 255),
            static_cast<uint8_t>(std::clamp(color.g, 0.0, 1.0) * 255),
            static_cast<uint8_t>(std::clamp(color.b, 0.0, 1.0) * 255)};
}

double hash(int x, int y) {
    uint32_t value = static_cast<uint32_t>(x) * 374761393u + static_cast<uint32_t>(y) * 668265263u;
    value = (value ^ (value >> 13)) * 1274126177u;
    return (value ^ (value >> 16)) / 4294967295.0;
}

double noise(double x, double y) {
    const int u = static_cast<int>(std::floor(x));
    const int v = static_cast<int>(std::floor(y));
    double a = x - u;
    double b = y - v;
    a = a * a * (3 - 2 * a);
    b = b * b * (3 - 2 * b);
    return std::lerp(std::lerp(hash(u, v), hash(u + 1, v), a),
                     std::lerp(hash(u, v + 1), hash(u + 1, v + 1), a), b);
}

double clouds(double x, double y) {
    return .45 * noise(x, y) + .26 * noise(2.1 * x + 38, 2.1 * y)
         + .16 * noise(4.4 * x, 4.4 * y + 8) + .09 * noise(9 * x, 9 * y)
         + .04 * noise(19 * x + 6, 19 * y);
}

double stepped(double value, double dither) {
    return std::floor(value * 12 + dither) / 12;
}

NSBitmapImageRep *bitmap(NSInteger width, NSInteger height, BOOL alpha) {
    const NSInteger components = alpha ? 4 : 3;
    return [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:nullptr pixelsWide:width pixelsHigh:height
        bitsPerSample:8 samplesPerPixel:components hasAlpha:alpha isPlanar:NO colorSpaceName:NSCalibratedRGBColorSpace
        bitmapFormat:alpha ? NSBitmapFormatAlphaNonpremultiplied : 0 bytesPerRow:width * components
        bitsPerPixel:components * 8];
}

NSImage *imageFromBitmap(NSBitmapImageRep *bitmap) {
    NSImage *image = [[NSImage alloc] initWithSize:NSMakeSize(bitmap.pixelsWide, bitmap.pixelsHigh)];
    [image addRepresentation:bitmap];
    return image;
}

struct Planet {
    Point center;
    double radius;
    Color day;
    Color night;
    double tilt;
};

constexpr std::array<Planet, 3> planets{{
    {{46, 43}, 12, {.77, .70, .72}, {.062, .056, .12}, .43},
    {{392, 33}, 40, {.68, .39, .78}, {.07, .035, .16}, -.47},
    {{270, 204}, 8, {.43, .64, .86}, {.024, .045, .10}, .30},
}};

struct SkyPixel {
    Color surface;
    double filament;
};

// The background is painted independently of the controls, so the Lumen can
// respond to the chosen mark and the art never carries baked-in labels.
std::vector<SkyPixel> paintSky() {
    std::vector<SkyPixel> pixels(skyWidth * skyHeight);
    for (int x = 0; x < skyWidth; ++x) {
        const double u = static_cast<double>(x) / skyWidth;
        const double warp = (noise(5 * u + 18, 8) - .5) * 51;
        const double cloudArm = 99 + 32 * std::sin(7 * u - .6) + warp;
        const double lowerArm = 218 - 35 * std::sin(4.6 * u - .5) - warp;
        const double upperArm = 21 + 26 * std::sin(6 * u + 1.2) - warp;
        const double titleClearance = 13 * std::exp(-std::pow((u - .50) * 4.5, 2));
        const double upperWave = 52 + titleClearance + 14 * std::sin(10 * u - .8) + 9 * std::sin(20 * u + 2);
        const double lowerWave = 196 + 24 * std::sin(8.5 * u - .14) + 11 * std::sin(18 * u + .65);
        for (int y = 0; y < skyHeight; ++y) {
            const double dither = ((x + y) & 1) ? .30 : .68;
            const double skyNoise = clouds(x / 47.0, y / 37.0);
            const double streak = clouds(x / 83.0 + 31, y / 21.0 + skyNoise * 2.25);
            const double nearCloud = std::max({1 - std::abs(y - cloudArm) / 55,
                                               .96 - std::abs(y - lowerArm) / 41,
                                               .72 - std::abs(y - upperArm) / 32});
            const double density = stepped(std::clamp(nearCloud * .69 + streak * 1.19 - .55, 0.0, .91), dither);
            const Color gas = mix({.19, .23, .55}, {.69, .28, .71},
                                  std::clamp((skyNoise - .29) * 2.45, 0.0, 1.0));
            Color color = mix({.016, .011, .033}, gas, density * density);

            const double star = hash(x + 1001, y + 1);
            if (star > .998) color = mix(color, {.78, .73, .91}, (star - .998) * 495);

            const double upperDistance = std::abs(y - upperWave);
            const double lowerDistance = std::abs(y - lowerWave);
            double light = std::max(
                std::exp(-upperDistance * .88) * (.56 + .32 * std::sin(u * 17 + 1)),
                std::exp(-lowerDistance * .76) * (.64 + .29 * std::sin(u * 21 - 2)));
            light = std::max(light, std::exp(-std::abs(y - lowerWave - 5 - 4 * std::sin(u * 20)) * 1.27) * .23);

            for (const Planet &planet : planets) {
                const double dx = (x - planet.center.x) / planet.radius;
                const double dy = (y - planet.center.y) / planet.radius;
                const double radiusSquared = dx * dx + dy * dy;
                if (std::abs(dx) > 1.25 || std::abs(dy) > 1.04) continue;

                const double orbitCenter = dx * planet.tilt;
                const double orbitExtent = std::sqrt(std::max(0.0, 1.53 - dx * dx)) * .34;
                const double front = orbitCenter + orbitExtent;
                const double back = orbitCenter - orbitExtent;
                const double orbitStrength = .88 * std::clamp((1.25 - std::abs(dx)) * 13, 0.0, 1.0);
                if (radiusSquared <= 1) {
                    const double z = std::sqrt(1 - radiusSquared);
                    const double sun = std::clamp(-dx * .67 - dy * .45 + z * .14, 0.0, 1.0);
                    const double mineral = clouds(x / 9.0 + 22, y / 5.0);
                    const double bands = .5 + .5 * std::sin((dy + dx * .30 + mineral * .31) * 17);
                    color = mix(planet.night, planet.day, stepped(sun * (.45 + .36 * bands) + mineral * sun * .33, dither));
                    const double rim = std::max(0.0, radiusSquared - .88) * 5.6 * sun;
                    color = mix(color, white, rim);
                    light = 0;
                }
                double distance = std::abs(dy - front);
                if (radiusSquared > 1) distance = std::min(distance, std::abs(dy - back));
                light = std::max(light, std::exp(-distance * planet.radius * .89) * orbitStrength);
            }
            pixels[y * skyWidth + x] = {color, light};
        }
    }
    return pixels;
}

bool inside(Point point, std::initializer_list<Point> polygon) {
    bool result = false;
    const Point *previous = polygon.end() - 1;
    for (const Point &current : polygon) {
        if ((current.y > point.y) != (previous->y > point.y) &&
            point.x < (previous->x - current.x) * (point.y - current.y) / (previous->y - current.y) + current.x) {
            result = !result;
        }
        previous = &current;
    }
    return result;
}

// Each row of the switch describes the silhouette and its lit internal facets.
double iconValue(NSInteger index, Point p) {
    switch (index) {
        case 0: {
            if (inside(p, {{17,2},{25,11},{25,19},{22,25},{28,29},{29,23},{33,30},{31,36},{20,46},
                           {9,38},{5,30},{8,23},{10,32},{14,25},{12,20},{18,12}})) {
                if (inside(p, {{19,15},{22,21},{18,30},{24,32},{22,39},{20,45},{13,37},{12,32}})) return .98;
                return .64;
            }
            return 0;
        }
        case 1:
            if (inside(p, {{1,26},{8,18},{16,16},{25,20},{34,19},{45,12},{37,22},{24,25},{15,21},{8,21}}) ||
                inside(p, {{5,37},{12,28},{19,27},{28,30},{35,28},{43,22},{35,33},{26,35},{19,31},{13,31}}) ||
                inside(p, {{15,17},{23,10},{31,7},{46,6},{38,13},{31,15},{24,14}})) return .79;
            return 0;
        case 2:
            if (inside(p, {{23,3},{28,11},{27,17},{24,22},{24,44},{21,46},{21,26},{17,24},{11,22},
                           {5,13},{14,16},{19,21},{22,25},{21,21},{18,16},{18,11}}) ||
                inside(p, {{22,31},{28,22},{40,15},{36,23},{29,28},{23,33}})) {
                return inside(p, {{23,3},{28,11},{24,16},{23,23},{21,14},{18,11}}) ? .93 : .64;
            }
            return 0;
        case 3:
            if (inside(p, {{3,24},{8,12},{21,4},{29,5},{40,12},{39,19},{34,14},{24,11},{16,15},{13,21}}) ||
                inside(p, {{43,22},{40,35},{28,43},{20,42},{7,35},{8,28},{13,34},{23,36},{32,32},{34,27}})) {
                return inside(p, {{3,24},{8,12},{21,4},{16,15},{13,21}}) ||
                       inside(p, {{43,22},{40,35},{28,43},{32,32},{34,27}}) ? .96 : .57;
            }
            return 0;
    }
    return 0;
}
}

NSColor *VoidMarkAccent(NSInteger index) {
    const Color color = index == NSNotFound ? white : markColors.at(index);
    return [NSColor colorWithSRGBRed:color.r green:color.g blue:color.b alpha:1];
}

NSImage *VoidMarkIcon(NSInteger index) {
    const NSInteger side = 48;
    NSBitmapImageRep *rep = bitmap(side, side, YES);
    unsigned char *bytes = rep.bitmapData;
    const Color hue = markColors.at(index);
    for (int y = 0; y < side; ++y) {
        for (int x = 0; x < side; ++x) {
            const double facet = iconValue(index, {x + .5, y + .5});
            const double texture = stepped(clouds(x / 8.0 + 8, y / 7.0), (x + y) & 1 ? .25 : .60);
            const double light = std::clamp(facet * (.51 + .75 * texture) + (47 - y) * .004, 0.0, 1.0);
            const Color shadow{hue.r * .14, hue.g * .12, hue.b * .22};
            Color color = mix(shadow, hue, light);
            color = mix(color, white, std::max(0.0, light - .73) * 2.2);
            const Pixel pixel = toPixel(color);
            const NSInteger offset = (y * side + x) * 4;
            bytes[offset] = pixel.r;
            bytes[offset + 1] = pixel.g;
            bytes[offset + 2] = pixel.b;
            bytes[offset + 3] = facet > 0 ? 255 : 0;
        }
    }
    return imageFromBitmap(rep);
}

NSImage *VoidMarkSky(NSInteger index) {
    static const std::vector<SkyPixel> sky = paintSky();
    static NSMutableDictionary<NSNumber *, NSImage *> *cache = [NSMutableDictionary new];
    NSImage *cached = cache[@(index)];
    if (cached) return cached;
    const Color hue = index == NSNotFound ? white : markColors.at(index);
    NSBitmapImageRep *rep = bitmap(skyWidth, skyHeight, NO);
    unsigned char *bytes = rep.bitmapData;
    for (size_t i = 0; i < sky.size(); ++i) {
        const SkyPixel &sample = sky[i];
        const Color fringe = mix(white, hue, .45);
        const Color glow = mix(fringe, white, sample.filament);
        const Pixel pixel = toPixel(mix(sample.surface, glow, sample.filament));
        std::memcpy(bytes + i * sizeof(Pixel), &pixel, sizeof(Pixel));
    }
    NSImage *image = imageFromBitmap(rep);
    cache[@(index)] = image;
    return image;
}
