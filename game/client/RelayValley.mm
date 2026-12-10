#import "RelayValley.h"
#import <SceneKit/SceneKit.h>

#include <algorithm>
#include <array>
#include <cmath>
#include <numbers>
#include <random>
#include <vector>

namespace {
constexpr float relayZ = -43;
constexpr float bridgeZ = -22;
constexpr float riverHalfWidth = 2.55f;
constexpr float startZ = 3.6f;
constexpr float trailTreeZ = startZ-2.7f;

NSColor *color(uint32_t rgb) {
    return [NSColor colorWithSRGBRed:((rgb >> 16) & 255) / 255.0 green:((rgb >> 8) & 255) / 255.0
                                blue:(rgb & 255) / 255.0 alpha:1];
}

float road(float z) { return 3.5f * std::sin(-.066f * z); }
float river(float z) { return road(z)*.35f + 8.5f + 1.3f * std::sin(.115f * z + .4f); }
float trailTreeX() { return road(startZ)-3.32f; }

float elevation(float x, float z) {
    float bank = std::abs(x - river(z));
    float bed = -.90f * std::clamp((riverHalfWidth + .14f - bank) / 1.1f, 0.0f, 1.0f);
    float verges = std::clamp((std::abs(x - road(z)) - 2.4f) / 8.f, 0.f, 1.f);
    float banks = std::clamp((bank - riverHalfWidth - .5f) / 2.f, 0.f, 1.f);
    const float hills = std::clamp((std::abs(x-road(z))-7.f)/20.f,0.f,1.f);
    return bed + verges * banks * (.19f + .28f * std::sin(.26f * x + .11f * z) +
                                 .16f * std::cos(.36f * z - .21f * x)) +
           hills*banks*(2.1f+1.28f*std::sin(.13f*x+.074f*z)+1.05f*std::cos(.094f*z-.23f*x));
}

bool onBridge(float x, float z) {
    return std::abs(z - bridgeZ) < 1.13f && std::abs(x - river(bridgeZ)) < 4.35f;
}

float walkingHeight(float x, float z) {
    return onBridge(x, z) ? .23f : elevation(x, z);
}

SCNMaterial *material(uint32_t pigment) {
    SCNMaterial *m = [SCNMaterial material];
    m.diffuse.contents = color(pigment);
    m.lightingModelName = SCNLightingModelLambert;
    return m;
}

template<class Sample>
void repeatTexture(SCNMaterialProperty *property, int size, Sample sample) {
    NSBitmapImageRep *image = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:nullptr pixelsWide:size
        pixelsHigh:size bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO
        colorSpaceName:NSDeviceRGBColorSpace bitmapFormat:NSBitmapFormatAlphaNonpremultiplied
        bytesPerRow:size*4 bitsPerPixel:32];
    for (int y = 0; y < size; ++y) {
        for (int x = 0; x < size; ++x) {
            auto rgb = sample(x,y,static_cast<float>(x)/size,static_cast<float>(y)/size);
            unsigned char *p = image.bitmapData + y*image.bytesPerRow + x*4;
            for (int c = 0; c < 3; ++c) p[c] = static_cast<unsigned char>(std::clamp(rgb[c],0.f,255.f));
            p[3] = 255;
        }
    }
    NSImage *texture = [[NSImage alloc] initWithSize:NSMakeSize(size,size)];
    [texture addRepresentation:image];
    property.contents = texture;
    property.wrapS = SCNWrapModeRepeat;
    property.wrapT = SCNWrapModeRepeat;
    property.mipFilter = SCNFilterModeLinear;
    property.maxAnisotropy = 8;
}

float grainAt(uint32_t x, uint32_t y) {
    uint32_t hash = x*374761393u + y*668265263u;
    hash = (hash ^ (hash >> 13))*1274126177u;
    return static_cast<float>((hash ^ (hash >> 16)) & 1023u)/1023.f;
}

constexpr float tau = 2*std::numbers::pi_v<float>;

float weathering(float u, float v) {
    return std::sin(tau*(3*u+v)+1.5f*std::sin(tau*(2*v-u))) *
           std::cos(tau*(2*v-u)+.76f*std::cos(tau*(v+2*u)));
}

float surfaceNoise(float u, float v, int frequency) {
    const float x = (u-std::floor(u))*frequency, y = (v-std::floor(v))*frequency;
    const int i = static_cast<int>(x), j = static_cast<int>(y);
    const int nextI = (i+1)%frequency, nextJ = (j+1)%frequency;
    auto smooth = [](float t) { return t*t*(3.f-2.f*t); };
    const float alongX = smooth(x-i), alongY = smooth(y-j);
    return std::lerp(std::lerp(grainAt(i,j),grainAt(nextI,j),alongX),
                     std::lerp(grainAt(i,nextJ),grainAt(nextI,nextJ),alongX),alongY);
}

SCNMaterial *pavingStone() {
    SCNMaterial *stone = material(0x94887f);
    stone.lightingModelName = SCNLightingModelBlinn;
    stone.specular.contents = color(0x241e1a);
    stone.shininess = .22;
    repeatTexture(stone.diffuse,1024,[](int x,int y,float u,float v) {
        const float sediment = surfaceNoise(u,v,7)*.63f + surfaceNoise(u,v,23)*.37f;
        const float stains = std::clamp((surfaceNoise(u,v,13)-.56f)*2.3f,0.f,1.f);
        const float grit = surfaceNoise(u,v,116) + .33f*(grainAt(x,y)-.5f);
        const float mineral = 30.f*std::pow(std::max(0.f,grit-.48f)*1.65f,2.3f);
        const float pores = 31.f*std::pow(std::max(0.f,.52f-grit)*1.9f,2.5f);
        const float base = 132.f+31.f*sediment+mineral-pores;
        return std::array<float,3>{base+16.f+12.f*stains,base+9.f-4.f*stains,base+12.f-15.f*stains};
    });
    repeatTexture(stone.normal,512,[](int,int,float u,float v) {
        auto height = [](float x,float y) {
            return surfaceNoise(x,y,14)*.14f + surfaceNoise(x,y,53)*.33f + surfaceNoise(x,y,119)*.53f;
        };
        const float step = 1.f/512;
        const float dx = (height(u+step,v)-height(u-step,v))*.36f;
        const float dy = (height(u,v+step)-height(u,v-step))*.36f;
        const float length = std::sqrt(dx*dx+dy*dy+1.f);
        return std::array<float,3>{127.5f*(1.f-dx/length),127.5f*(1.f-dy/length),127.5f*(1.f+1.f/length)};
    });
    return stone;
}

SCNNode *put(SCNNode *parent, SCNGeometry *shape, SCNMaterial *finish, SCNVector3 position) {
    shape.firstMaterial = finish;
    SCNNode *node = [SCNNode nodeWithGeometry:shape];
    node.position = position;
    [parent addChildNode:node];
    return node;
}

SCNNode *box(SCNNode *parent, SCNMaterial *finish, SCNVector3 position, SCNVector3 size, CGFloat bevel = 0) {
    return put(parent, [SCNBox boxWithWidth:size.x height:size.y length:size.z chamferRadius:bevel], finish, position);
}

SCNNode *stone(SCNNode *parent, SCNMaterial *finish, SCNVector3 position, SCNVector3 size, NSInteger facets = 6) {
    SCNSphere *sphere = [SCNSphere sphereWithRadius:1];
    sphere.segmentCount = facets;
    sphere.geodesic = YES;
    SCNNode *node = put(parent, sphere, finish, position);
    node.scale = size;
    return node;
}

struct MeshVertex {
    std::array<float, 3> position;
    std::array<float, 3> normal;
    std::array<float, 4> tint;
    std::array<float, 2> uv;
};

class Mesh {
public:
    explicit Mesh(float textureScale = 1.f) : scale(textureScale) {}

    void triangle(SCNVector3 a, SCNVector3 b, SCNVector3 c, std::array<float, 4> tint) {
        SCNVector3 normal = SCNVector3Make((b.y-a.y)*(c.z-a.z)-(b.z-a.z)*(c.y-a.y),
                                          (b.z-a.z)*(c.x-a.x)-(b.x-a.x)*(c.z-a.z),
                                          (b.x-a.x)*(c.y-a.y)-(b.y-a.y)*(c.x-a.x));
        const double size = std::max(.00001, std::sqrt(normal.x*normal.x + normal.y*normal.y + normal.z*normal.z));
        normal = SCNVector3Make(normal.x/size, normal.y/size, normal.z/size);
        triangle(a,b,c,normal,normal,normal,tint);
    }

    void triangle(SCNVector3 a, SCNVector3 b, SCNVector3 c, SCNVector3 na, SCNVector3 nb, SCNVector3 nc,
                  std::array<float,4> tint) {
        triangle(a,b,c,na,nb,nc,tint,worldUV(a),worldUV(b),worldUV(c));
    }

    void triangle(SCNVector3 a, SCNVector3 b, SCNVector3 c, SCNVector3 na, SCNVector3 nb, SCNVector3 nc,
                  std::array<float,4> tint, std::array<float,2> uvA, std::array<float,2> uvB, std::array<float,2> uvC) {
        vertices.push_back({packed(a),packed(na),tint,uvA});
        vertices.push_back({packed(b),packed(nb),tint,uvB});
        vertices.push_back({packed(c),packed(nc),tint,uvC});
    }

    void quad(SCNVector3 southWest, SCNVector3 southEast, SCNVector3 northEast, SCNVector3 northWest,
              std::array<float, 4> tint = {1, 1, 1, 1}) {
        triangle(southWest, southEast, northEast, tint);
        triangle(southWest, northEast, northWest, tint);
    }

    SCNGeometry *geometry() const {
        NSData *data = [NSData dataWithBytes:vertices.data() length:vertices.size() * sizeof(MeshVertex)];
        auto source = [&](SCNGeometrySourceSemantic semantic, NSInteger count, NSInteger offset) {
            return [SCNGeometrySource geometrySourceWithData:data semantic:semantic vectorCount:vertices.size()
                floatComponents:YES componentsPerVector:count bytesPerComponent:sizeof(float)
                dataOffset:offset dataStride:sizeof(MeshVertex)];
        };
        std::vector<uint32_t> indices(vertices.size());
        for (size_t i = 0; i < indices.size(); ++i) indices[i] = static_cast<uint32_t>(i);
        NSData *indexData = [NSData dataWithBytes:indices.data() length:indices.size() * sizeof(uint32_t)];
        SCNGeometryElement *element = [SCNGeometryElement geometryElementWithData:indexData
            primitiveType:SCNGeometryPrimitiveTypeTriangles primitiveCount:indices.size()/3 bytesPerIndex:sizeof(uint32_t)];
        return [SCNGeometry geometryWithSources:@[source(SCNGeometrySourceSemanticVertex, 3, offsetof(MeshVertex, position)),
            source(SCNGeometrySourceSemanticNormal, 3, offsetof(MeshVertex, normal)),
            source(SCNGeometrySourceSemanticColor, 4, offsetof(MeshVertex, tint)),
            source(SCNGeometrySourceSemanticTexcoord, 2, offsetof(MeshVertex, uv))] elements:@[element]];
    }

private:
    static std::array<float, 3> packed(SCNVector3 v) {
        return {static_cast<float>(v.x),static_cast<float>(v.y),static_cast<float>(v.z)};
    }
    std::array<float,2> worldUV(SCNVector3 point) const {
        return {static_cast<float>(point.x)*scale,static_cast<float>(point.z)*scale};
    }
    float scale;
    std::vector<MeshVertex> vertices;
};

SCNNode *branch(SCNNode *parent, SCNMaterial *finish, SCNVector3 from, SCNVector3 to,
                CGFloat bottom, CGFloat top, NSInteger sides = 10) {
    const SCNVector3 delta = SCNVector3Make(to.x-from.x,to.y-from.y,to.z-from.z);
    SCNCone *cone = [SCNCone coneWithTopRadius:top bottomRadius:bottom
                                      height:std::sqrt(delta.x*delta.x+delta.y*delta.y+delta.z*delta.z)];
    cone.radialSegmentCount = sides;
    SCNNode *node = put(parent,cone,finish,SCNVector3Make((from.x+to.x)*.5,(from.y+to.y)*.5,(from.z+to.z)*.5));
    [node lookAt:to up:SCNVector3Make(0,0,1) localFront:SCNVector3Make(0,1,0)];
    return node;
}

SCNVector3 ground(float x, float z, float lift = 0) {
    return SCNVector3Make(x, elevation(x, z) + lift, z);
}

SCNMaterialProperty *addLandscape(SCNNode *root) {
    std::mt19937 random(618);
    auto between = [&](float lo, float hi) { return std::uniform_real_distribution<float>(lo, hi)(random); };
    const std::array<std::array<float, 4>, 5> grass{{
        {.50f,.61f,.32f,1}, {.46f,.57f,.28f,1}, {.56f,.64f,.35f,1},
        {.44f,.55f,.30f,1}, {.51f,.60f,.31f,1},
    }};
    Mesh groundMesh;
    for (int z = -105; z < 19; ++z) {
        for (int x = -64; x < 65; ++x) {
            groundMesh.quad(ground(x,z+1), ground(x+1,z+1), ground(x+1,z), ground(x,z),
                            grass[random() % grass.size()]);
        }
    }
    put(root, groundMesh.geometry(), material(0xffffff), SCNVector3Zero);

    Mesh concrete(.51f), curb(.91f), bed, water(.42f), ripples, flowers;
    for (int z = -49; z < 13; ++z) {
        const float nearZ = z + 1, farZ = z;
        auto strip = [&](Mesh &mesh, float left, float right, float lift, std::array<float,4> tint) {
            mesh.quad(ground(road(nearZ)+left,nearZ,lift), ground(road(nearZ)+right,nearZ,lift),
                      ground(road(farZ)+right,farZ,lift), ground(road(farZ)+left,farZ,lift), tint);
        };
        strip(bed,-2.14f,2.14f,.010f,{1,1,1,1});
        for (float lane : {-1.f,1.f}) {
            const float edge = lane*2.25f;
            strip(curb, lane < 0 ? edge : 2.04f, lane < 0 ? -2.04f : edge, .076f, {1,.95f,.82f,1});
            auto curbLow = ground(road(nearZ)+edge,nearZ,.005f);
            auto curbHigh = ground(road(nearZ)+edge,nearZ,.076f);
            auto farLow = ground(road(farZ)+edge,farZ,.005f);
            auto farHigh = ground(road(farZ)+edge,farZ,.076f);
            if (lane > 0) curb.quad(curbLow,curbHigh,farHigh,farLow,{.76f,.74f,.70f,1});
            else curb.quad(farLow,farHigh,curbHigh,curbLow,{.76f,.74f,.70f,1});
        }
        const float joint = (z%2 ? .21f : -.19f) + between(-.045f,.045f);
        const std::array<float,3> edges{-2.047f,joint,2.047f};
        for (int i = 0; i < 2; ++i) {
            const float left = edges[i]+.010f, right = edges[i+1]-.010f;
            const float near = nearZ-.007f, far = farZ+.007f;
            auto corner = [](float x,float depth,float y) { return ground(road(depth)+x,depth,y); };
            const float bevel = .020f;
            const std::array<SCNVector3,4> base{corner(left,near,.014f),corner(right,near,.014f),
                                              corner(right,far,.014f),corner(left,far,.014f)};
            const std::array<SCNVector3,4> top{corner(left+bevel,near-bevel,.038f),corner(right-bevel,near-bevel,.038f),
                                             corner(right-bevel,far+bevel,.038f),corner(left+bevel,far+bevel,.038f)};
            const float tint = between(.83f,.96f);
            const float warmth = 1.f+(static_cast<float>((z+84+i*3)%5)-2.f)*.021f;
            concrete.quad(top[0],top[1],top[2],top[3],{tint*warmth,tint,tint/warmth,1});
            for (int edge = 0; edge < 4; ++edge) {
                const int next = (edge+1)%4;
                concrete.quad(base[edge],base[next],top[next],top[edge],{tint*.90f,tint*.90f,tint*.88f,1});
            }
        }
    }
    for (int z = -101; z < 18; ++z) {
        const float shore = riverHalfWidth + .12f;
        auto flow = [](float x, float y, float depth) { return SCNVector3Make(river(depth) + x, y, depth); };
        for (int lane = 0; lane < 12; ++lane) {
            const float from = (lane/6.f-1)*shore, to = ((lane+1)/6.f-1)*shore;
            const float shallow = std::pow(std::abs(lane-5.5f)/5.5f,2.4f);
            water.quad(flow(from,-.30f,z+1),flow(to,-.30f,z+1),flow(to,-.30f,z),flow(from,-.30f,z),
                       {.55f+.36f*shallow,.74f+.23f*shallow,.91f-.14f*shallow,1});
        }
        for (int i = 0; i < 8; ++i) {
            float x = between(-2.15f,2.05f), offset = between(0.f,.9f), width = between(.10f,.62f);
            float depth = z+offset;
            float tint = between(.73f,1.f);
            ripples.quad(flow(x,-.292f,depth+.025f), flow(x+width,-.292f,depth+.07f),
                         flow(x+width*.85f,-.292f,depth+.09f), flow(x,-.292f,depth+.046f),
                         {tint,tint,1,1});
        }
    }
    SCNMaterial *curbstone = material(0xc4baa6);
    repeatTexture(curbstone.diffuse,256,[](int x,int y,float u,float v) {
        const float block = 177.f+25.f*surfaceNoise(u,v,21)+18.f*grainAt(x,y);
        const float course = v*3.f-std::floor(v*3.f);
        const float joint = course < .026f || course > .974f ? 52.f : 0.f;
        return std::array<float,3>{block+18-joint,block+10-joint,block-joint};
    });
    put(root, bed.geometry(), material(0x53504a), SCNVector3Zero);
    put(root, concrete.geometry(), pavingStone(), SCNVector3Zero);
    put(root, curb.geometry(), curbstone, SCNVector3Zero);
    SCNMaterial *current = material(0x248ca5);
    current.lightingModelName = SCNLightingModelBlinn;
    current.specular.contents = color(0xa4cfd2);
    current.shininess = .52;
    repeatTexture(current.diffuse,512,[](int x,int y,float u,float v) {
        const float bend = weathering(u,v);
        const float wave = std::sin(tau*(12*u+7*v) + 2.1f*bend) * .63f
                         + std::sin(tau*(5*u-14*v) + .62f*std::sin(tau*(2*u+v))) * .37f;
        const float braid = std::sin(tau*(19*u-8*v)+wave*2.3f);
        const float crest = 75.f*std::pow(std::max(0.f,braid*.65f+wave*.35f),6.f);
        const float depth = 18.f*wave+19.f*weathering(u*3.f,v*3.f)+3.f*grainAt(x,y);
        return std::array<float,3>{55+depth+crest,158+depth+crest,169+depth+crest*.83f};
    });
    put(root, water.geometry(), current, SCNVector3Zero).castsShadow = NO;
    SCNMaterial *foam = material(0xd8f1eb);
    foam.transparency = .74;
    foam.doubleSided = YES;
    foam.writesToDepthBuffer = NO;
    put(root, ripples.geometry(), foam, SCNVector3Zero).castsShadow = NO;

    SCNMaterial *limestone = material(0xaaa99b);
    SCNMaterial *darkRock = material(0x7b8276);
    SCNMaterial *leaf = material(0x67863d);
    SCNMaterial *leafLight = material(0x88a943);
    SCNMaterial *leafDark = material(0x426238);
    SCNMaterial *bark = material(0x6c5342);
    Mesh wakes;
    for (int i = 0; i < 129; ++i) {
        const bool foreground = i >= 122;
        float z = foreground ? 2.5f-(i-122)*2.45f : between(-75.f,11.f);
        float x = foreground ? river(z)-(1.88f+.27f*(i%3)) :
                  i % 3 == 0 ? river(z) + (i % 2 == 0 ? -2.95f : 2.95f) + between(-.42f,.42f)
                             : between(-32,36);
        if (std::abs(x-road(z)) < 2.64f || (!foreground && std::abs(x-river(z)) < 2.1f) ||
            (std::abs(z-relayZ) < 5.f && std::abs(x-road(relayZ)) < 5.f) ||
            (std::abs(z-bridgeZ) < 2.f && std::abs(x-river(bridgeZ)) < 5.f)) continue;
        float s = foreground ? between(.48f,.87f) : between(.24f,.83f);
        SCNVector3 pos = ground(x,z,s*.10f);
        if (foreground) pos.y = -.28f+s*.13f;
        SCNNode *rock = stone(root, (i % 3 == 0 ? limestone : darkRock), pos, SCNVector3Make(s,s*.74f,s*.85f), 8);
        rock.eulerAngles = SCNVector3Make(0, between(0,6.28f), .2f);
        if (std::abs(x-river(z)) < 3.23f && s > .36f) {
            for (int band = 0; band < 3; ++band) {
                const float radius = s*(.78f+.32f*band);
                auto arc = [&](float a, float thickness) {
                    return SCNVector3Make(x+std::cos(a)*(radius+thickness),-.285f,
                                          z+std::sin(a)*(radius*1.32f+thickness)-.065f*band);
                };
                for (int segment = 0; segment < 18; ++segment) {
                    const float a = (.88f+.043f*band)*segment/18.f*tau;
                    const float b = a+.042f*tau;
                    const float tint = .65f+.28f*grainAt(i*19+segment,band);
                    wakes.quad(arc(a,0),arc(b,0),arc(b,.026f),arc(a,.037f),{tint,tint,1.f,1});
                }
            }
        }
        if (i % 3 == 1) {
            stone(root, leaf, ground(x+.42f,z+.15f,.21f), SCNVector3Make(.54f,.38f,.52f));
            stone(root, leafLight, ground(x+.21f,z,.32f), SCNVector3Make(.36f,.30f,.34f));
        }
    }
    put(root, wakes.geometry(), foam, SCNVector3Zero).castsShadow = NO;
    Mesh blades;
    for (int i = 0; i < 3400; ++i) {
        const float z = between(-53,10);
        const float x = i < 2500 ? road(z) + (i%2 ? -1 : 1)*between(2.32f,6.4f) : between(-26,31);
        if (std::abs(x-road(z)) < 2.32f || std::abs(x-river(z)) < 2.86f ||
            (std::abs(z-relayZ) < 4.3f && std::abs(x-road(relayZ)) < 4.5f)) continue;
        const float h = between(.13f,.41f);
        const float width = between(.035f,.085f);
        const std::array<float,4> green{i%4 == 0 ? .68f : .44f, i%4 == 0 ? .72f : .58f, .245f, 1};
        blades.triangle(ground(x-width,z), ground(x+width,z), ground(x+.12f,z-.025f,h), green);
        blades.triangle(ground(x,z-width), ground(x,z+width), ground(x-.10f,z+.07f,h*.8f), green);
        if (i%6 == 0) {
            float y = elevation(x,z)+h;
            for (int petal = 0; petal < 5; ++petal) {
                float a = petal*2*std::numbers::pi_v<float>/5;
                float dx = .038f*std::cos(a), dz = .038f*std::sin(a);
                flowers.triangle({x,y,z},{x+dx-dz*.45f,y+.015f,z+dz+dx*.45f},
                                 {x+dx+dz*.45f,y+.025f,z+dz-dx*.45f},{1,.95f,.78f,1});
            }
        }
    }
    SCNMaterial *stems = material(0xffffff);
    stems.doubleSided = YES;
    put(root, blades.geometry(), stems, SCNVector3Zero);
    SCNMaterial *petals = material(0xfff6de);
    petals.doubleSided = YES;
    put(root, flowers.geometry(), petals, SCNVector3Zero);

    for (const auto &p : std::array<SCNVector3, 11>{{
        {-10,0,1},{-9,0,-8},{-11,0,-21},{-8,0,-32},{-13,0,-44},{-17,0,-49},
        {19,0,-10},{21,0,-19},{22,0,-33},{20,0,-49},{26,0,-55},
    }}) {
        const float scale = between(.78f,1.23f);
        box(root,bark,ground(p.x,p.z,scale),SCNVector3Make(.37f*scale,2.15f*scale,.37f*scale),.07);
        for (int i = 0; i < 5; ++i) {
            float angle = i * 1.2566f;
            float x = p.x + .64f * std::sin(angle)*scale;
            float z = p.z + .59f * std::cos(angle)*scale;
            stone(root,i % 3 == 0 ? leafLight : leafDark,ground(x,z,2.26f*scale + (i%2)*.49f),
                  SCNVector3Make(1.20f*scale,1.12f*scale,1.05f*scale),6);
        }
    }
    const float treeX = trailTreeX(), treeZ = trailTreeZ;
    const auto base = ground(treeX,treeZ);
    const SCNVector3 fork = {base.x-.25f,base.y+2.14f,base.z-.20f};
    branch(root,bark,base,fork,.54,.28,16);
    for (int i = 0; i < 7; ++i) {
        const float angle = i*2*std::numbers::pi_v<float>/7;
        branch(root,bark,ground(treeX+.89f*std::cos(angle),treeZ+.89f*std::sin(angle),.03f),
               {base.x,base.y+.40f,base.z},.037,.22);
        const SCNVector3 tip = {fork.x+std::cos(angle)*1.62f,fork.y+between(1.0f,2.35f),
                                fork.z+std::sin(angle)*1.68f};
        branch(root,bark,fork,tip,.19,.052);
        for (int cluster = 0; cluster < 9; ++cluster) {
            const SCNVector3 at = {tip.x+between(-.86f,.86f),tip.y+between(-.10f,.9f),tip.z+between(-.82f,.82f)};
            stone(root,cluster%3 == 0 ? leafLight : (cluster%3 == 1 ? leaf : leafDark),at,
                  SCNVector3Make(between(.41f,.77f),between(.30f,.58f),between(.41f,.72f)),10);
        }
    }
    for (int i = 0; i < 19; ++i) {
        float x = -94.f + i*10.3f;
        float z = between(-127.f,-88.f);
        float height = between(7.f,21.f);
        const uint32_t horizon[] = {0x607d68,0x78907a,0x6d8580,0x859786};
        stone(root,material(horizon[i%4]),SCNVector3Make(x,-2,z),
              SCNVector3Make(between(12,27),height,between(14,29)),10);
    }
    SCNMaterial *cliff = material(0xa7a799);
    for (int i = 0; i < 13; ++i) {
        const float x = -36.f + i*.96f, z = -39.f-i*1.05f;
        auto outcrop = stone(root,cliff,ground(x,z,between(.8f,1.5f)),
                             {between(1.6f,2.7f),between(1.9f,3.4f),between(1.1f,2.3f)},7);
        outcrop.eulerAngles = {between(-.15f,.15f),between(0.f,1.f),between(-.26f,.26f)};
    }
    SCNMaterial *cloud = material(0xe7eef1);
    cloud.lightingModelName = SCNLightingModelConstant;
    for (SCNVector3 center : {SCNVector3Make(-32,14,-79),SCNVector3Make(7,19,-93),SCNVector3Make(33,13,-72)}) {
        for (int i = 0; i < 12; ++i) {
            const float spread = (i-5.5f)*1.3f;
            SCNNode *puff = stone(root,cloud,{center.x+spread,center.y+between(-.6f,.8f),center.z+between(-1.f,1.f)},
                                  {between(1.6f,3.5f),between(.40f,1.65f),between(.70f,1.7f)},12);
            puff.castsShadow = NO;
        }
    }
    return current.diffuse;
}

SCNNode *pivotAt(SCNNode *parent, SCNVector3 joint) {
    SCNNode *limb = [SCNNode node];
    limb.position = joint;
    [parent addChildNode:limb];
    return limb;
}

SCNMaterial *addRepublicStructures(SCNNode *root) {
    SCNMaterial *ivory = material(0xd0c6af);
    SCNMaterial *deck = material(0x808888);
    SCNMaterial *trim = material(0x475c63);
    SCNMaterial *blue = material(0x78dce8);
    blue.emission.contents = color(0x317382);
    SCNMaterial *distantIvory = material(0xe0e3db);
    const float citadelZ = -70, citadelX = 26;
    const auto plateau = ground(citadelX,citadelZ);
    box(root,distantIvory,{citadelX,plateau.y+1.05f,citadelZ},{10.f,2.1f,4.f},.16f);
    for (int i = 0; i < 4; ++i) {
        const float x = citadelX-3.6f+2.5f*i, height = 4.1f+(i%3)*1.45f;
        box(root,distantIvory,{x,plateau.y+height*.50f,citadelZ-.9f},{1.3f,height,1.7f},.10f);
        box(root,trim,{x,plateau.y+height*.65f,citadelZ-.03f},{.24f,height*.39f,.065f},.018f);
    }
    box(root,distantIvory,{citadelX+11.8f,plateau.y+1.86f,citadelZ},{14.f,.38f,.65f},.07f);
    for (int i = 1; i <= 3; ++i) {
        const float x = citadelX+5.5f+4.f*i;
        const float bottom = elevation(x,citadelZ);
        const float top = plateau.y+1.86f;
        box(root,distantIvory,{x,(top+bottom)*.50f,citadelZ},{.57f,std::max(.15f,top-bottom),.68f},.035f);
    }
    for (float z = 0; z >= relayZ+4; z -= 5) {
        SCNNode *drain = pivotAt(root,ground(road(z)+1.88f,z,.041f));
        drain.eulerAngles = {0,-std::atan((road(z+.1f)-road(z-.1f))/.2f),0};
        box(drain,trim,{0,0,0},{.29f,.017f,.70f},.009);
        for (int slot = -3; slot <= 3; ++slot) {
            box(drain,deck,{0,.012f,slot*.092f},{.24f,.015f,.032f},.004);
        }
    }
    for (float z = 2; z > relayZ + 4; z -= 5.5f) {
        for (float face : {-1.f,1.f}) {
            float x = road(z) + 2.56f * face;
            box(root,ivory,ground(x,z,.37f),SCNVector3Make(.33f,.74f,.34f),.04);
            box(root,blue,ground(x,z+.177f,.48f),SCNVector3Make(.10f,.21f,.021f),.009);
        }
    }
    for (const auto &coord : std::array<SCNVector3,3>{{{-3.45f,0,-2.3f},{-4.54f,0,-2.57f},{-3.82f,0,-4.1f}}}) {
        box(root,trim,ground(coord.x,coord.z,.43f),SCNVector3Make(1.05f,.86f,.87f),.08);
        box(root,ivory,ground(coord.x,coord.z,.855f),SCNVector3Make(1.01f,.16f,.84f),.035);
        box(root,blue,ground(coord.x,coord.z+.44f,.58f),SCNVector3Make(.38f,.075f,.02f),.009);
    }
    const float mastX = road(-1.f)-3.13f;
    box(root,ivory,ground(mastX,-1.f,.72f),{.53f,1.44f,.49f},.05);
    box(root,blue,ground(mastX+.154f,-.745f,.83f),{.058f,.63f,.026f},.008);
    branch(root,trim,ground(mastX,-1.f,1.4f),ground(mastX,-1.f,3.36f),.085,.048);
    for (float side : {-1.f,1.f}) {
        branch(root,ivory,ground(mastX+side*.19f,-1.f,2.37f),
               ground(mastX+side*.19f,-1.f,3.1f),.036,.031);
    }
    const float bridgeX = river(bridgeZ);
    box(root,deck,SCNVector3Make(bridgeX,.125f,bridgeZ),SCNVector3Make(8.7f,.21f,2.68f),.035);
    for (float side : {-1.f,1.f}) {
        box(root,ivory,SCNVector3Make(bridgeX,.85f,bridgeZ+1.35f*side),SCNVector3Make(8.7f,.14f,.16f),.025);
        for (int i = -3; i <= 3; ++i) {
            box(root,trim,SCNVector3Make(bridgeX+i*1.26f,.54f,bridgeZ+1.35f*side),
                SCNVector3Make(.19f,.71f,.22f),.026);
        }
    }
    const float relayX = road(relayZ);
    box(root,deck,SCNVector3Make(relayX,-.17f,relayZ),SCNVector3Make(8.12f,.36f,7.0f),.065);
    for (float side : {-1.f,1.f}) {
        box(root,trim,SCNVector3Make(relayX+3.96f*side,.38f,relayZ),SCNVector3Make(.24f,.76f,6.8f),.027);
        SCNNode *upright = box(root,ivory,SCNVector3Make(relayX+1.46f*side,2.0f,relayZ),
                              SCNVector3Make(.69f,3.95f,.88f),.1);
        upright.eulerAngles = SCNVector3Make(0,0,side*.24f);
        box(root,blue,SCNVector3Make(relayX+1.49f*side,.55f,relayZ+.55f),SCNVector3Make(.26f,.57f,.12f),.025);
        box(root,ivory,{relayX+3.12f*side,.51f,relayZ-.62f},{1.12f,1.04f,1.68f},.14);
        box(root,blue,{relayX+3.12f*side,.57f,relayZ+.25f},{.43f,.13f,.067f},.019);
    }
    put(root,[SCNCylinder cylinderWithRadius:.72 height:.46],trim,SCNVector3Make(relayX,.24f,relayZ));
    put(root,[SCNCylinder cylinderWithRadius:.29 height:3.4],trim,SCNVector3Make(relayX,1.75f,relayZ));
    put(root,[SCNCylinder cylinderWithRadius:.043 height:1.32],trim,SCNVector3Make(relayX,4.06f,relayZ));
    for (int ring = 0; ring < 6; ++ring) {
        put(root,[SCNCylinder cylinderWithRadius:.36f+ring*.008f height:.084f],deck,
            {relayX,.62f+ring*.34f,relayZ});
    }
    SCNMaterial *signal = material(0xce9b50);
    box(root,signal,SCNVector3Make(relayX,3.25f,relayZ),SCNVector3Make(.53f,.53f,.53f),.11);
    box(root,trim,{relayX,3.58f,relayZ},{.62f,.14f,.62f},.064);
    for (float side : {-1.f,1.f}) {
        box(root,trim,{relayX+.23f*side,3.25f,relayZ+.235f},{.042f,.47f,.046f},.009);
    }
    return signal;
}


}

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"

@implementation VoidRelayValley {
    SCNView *_render;
    SCNNode *_camera;
    SCNNode *_walker;
    SCNNode *_limbs[4];
    SCNNode *_lowerLimbs[4];
    SCNNode *_ankles[2];
    SCNNode *_torso;
    SCNNode *_head;
    SCNNode *_walkerRig;
    SCNNode *_coat[2][3];
    SCNMaterial *_signal;
    SCNMaterialProperty *_currentTexture;
    float _waterOffset;
    NSTextField *_objective;
    NSTimer *_movement;
    NSMutableIndexSet *_keys;
    NSTimeInterval _lastTick;
    float _phase;
    BOOL _restored;
}

- (instancetype)initWithFrame:(NSRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;
    _keys = [NSMutableIndexSet new];
    NSDictionary *options = @{SCNPreferredRenderingAPIKey: @(SCNRenderingAPIMetal)};
    _render = [[SCNView alloc] initWithFrame:self.bounds options:options];
    _render.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    _render.antialiasingMode = SCNAntialiasingModeMultisampling2X;
    [self addSubview:_render];
    [self buildScene];

    _objective = [NSTextField labelWithString:@"Valle del Relevo"];
    _objective.font = [NSFont fontWithName:@"TheVoidDisplay-Regular" size:17] ?: [NSFont boldSystemFontOfSize:17];
    _objective.textColor = color(0xf9f0db);
    NSTextField *controls = [NSTextField labelWithString:@"WASD o flechas · Esc volver"];
    controls.font = [NSFont fontWithName:@"TheVoidInterface-Regular" size:13] ?: [NSFont systemFontOfSize:13];
    controls.textColor = color(0xe2e8d7);
    for (NSTextField *field in @[_objective, controls]) {
        field.drawsBackground = YES;
        field.backgroundColor = [color(0x1b2926) colorWithAlphaComponent:.87];
        field.alignment = NSTextAlignmentCenter;
        field.translatesAutoresizingMaskIntoConstraints = NO;
        [self addSubview:field];
    }
    [NSLayoutConstraint activateConstraints:@[
        [_objective.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:16],
        [_objective.topAnchor constraintEqualToAnchor:self.topAnchor constant:16],
        [_objective.widthAnchor constraintGreaterThanOrEqualToConstant:222],
        [_objective.heightAnchor constraintEqualToConstant:34],
        [controls.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:16],
        [controls.bottomAnchor constraintEqualToAnchor:self.bottomAnchor constant:-16],
        [controls.widthAnchor constraintEqualToConstant:216],
        [controls.heightAnchor constraintEqualToConstant:27],
    ]];
    return self;
}

- (void)buildScene {
    SCNScene *scene = [SCNScene scene];
    scene.background.contents = color(0x79ade8);
    scene.fogColor = color(0x9bbccd);
    scene.fogStartDistance = 47;
    scene.fogEndDistance = 130;
    SCNNode *root = scene.rootNode;
    _currentTexture = addLandscape(root);
    _signal = addRepublicStructures(root);

    SCNNode *sun = [SCNNode node];
    sun.light = [SCNLight light];
    sun.light.type = SCNLightTypeDirectional;
    sun.light.color = color(0xffedcc);
    sun.light.intensity = 1060;
    sun.light.castsShadow = YES;
    sun.light.shadowRadius = 4;
    sun.light.shadowSampleCount = 8;
    sun.light.shadowMapSize = CGSizeMake(2048,2048);
    sun.light.maximumShadowDistance = 58;
    sun.eulerAngles = SCNVector3Make(-.77f, -.98f, 0);
    [root addChildNode:sun];
    SCNNode *skyLight = [SCNNode node];
    skyLight.light = [SCNLight light];
    skyLight.light.type = SCNLightTypeAmbient;
    skyLight.light.color = color(0xc5d9f6);
    skyLight.light.intensity = 650;
    [root addChildNode:skyLight];

    [self buildWalker:root];
    _camera = [SCNNode node];
    _camera.camera = [SCNCamera camera];
    _camera.camera.fieldOfView = 52;
    _camera.camera.projectionDirection = SCNCameraProjectionDirectionVertical;
    _camera.camera.zNear = .075;
    _camera.camera.zFar = 160;
    [root addChildNode:_camera];
    _render.scene = scene;
    _render.pointOfView = _camera;
}

- (void)buildWalker:(SCNNode *)root {
    _walker = [SCNNode node];
    _walker.name = @"Caminante del Umbral";
    [root addChildNode:_walker];
    NSURL *modelURL = [NSBundle.mainBundle URLForResource:@"caminante-tripo-h25-espalda" withExtension:@"usdz"];
    NSError *error = nil;
    SCNScene *model = modelURL ? [SCNScene sceneWithURL:modelURL options:nil error:&error] : nil;
    SCNNode *rig = [model.rootNode childNodeWithName:@"CaminanteRig" recursively:YES];
    if (!rig) {
        NSLog(@"No se pudo cargar el Caminante de Tripo: %@", error ?: @"falta el esqueleto");
        return;
    }
    [rig removeFromParentNode];
    // The USD asset is authored Z-up. Keep the actor and chase camera in the existing Y-up world.
    rig.eulerAngles = SCNVector3Make(-std::numbers::pi_v<float>*.5f,0,0);
    [_walker addChildNode:rig];
    _walkerRig = rig;
    _torso = [rig childNodeWithName:@"Torso" recursively:YES];
    _head = [rig childNodeWithName:@"Head" recursively:YES];
    for (NSInteger i = 0; i < 2; ++i) {
        NSString *side = i == 0 ? @"L" : @"R";
        _limbs[i] = [rig childNodeWithName:[@"Thigh" stringByAppendingString:side] recursively:YES];
        _lowerLimbs[i] = [rig childNodeWithName:[@"Shin" stringByAppendingString:side] recursively:YES];
        _ankles[i] = [rig childNodeWithName:[@"Foot" stringByAppendingString:side] recursively:YES];
        _limbs[i+2] = [rig childNodeWithName:[@"Arm" stringByAppendingString:side] recursively:YES];
        _lowerLimbs[i+2] = [rig childNodeWithName:[@"Forearm" stringByAppendingString:side] recursively:YES];
        for (NSInteger level = 0; level < 3; ++level) {
            NSString *panel = [NSString stringWithFormat:@"Coat%@%ld", i == 0 ? @"Front" : @"Back", (long)level];
            _coat[i][level] = [rig childNodeWithName:panel recursively:YES];
        }
    }
}

- (BOOL)acceptsFirstResponder { return YES; }
- (NSView *)hitTest:(NSPoint)point { return [super hitTest:point] ? self : nil; }
- (void)mouseDown:(NSEvent *)event { [self.window makeFirstResponder:self]; }

- (void)start {
    [self stop];
    _phase = 0;
    _waterOffset = 0;
    _currentTexture.contentsTransform = SCNMatrix4Identity;
    _restored = NO;
    _walker.position = ground(road(startZ),startZ);
    _walker.eulerAngles = SCNVector3Zero;
    [self poseWalkerMoving:NO blend:1];
    _signal.emission.contents = color(0xb85620);
    [self updateCamera:1];
    [self updateObjective];
    _render.playing = YES;
    _render.rendersContinuously = YES;
    _lastTick = NSProcessInfo.processInfo.systemUptime;
    __weak VoidRelayValley *valley = self;
    _movement = [NSTimer scheduledTimerWithTimeInterval:1.0/60 repeats:YES block:^(NSTimer *timer) {
        [valley advance];
    }];
}

- (void)clearInput { [_keys removeAllIndexes]; }

- (void)stop {
    [self clearInput];
    [_movement invalidate];
    _movement = nil;
    _render.playing = NO;
    _render.rendersContinuously = NO;
}

- (void)keyDown:(NSEvent *)event {
    if (event.keyCode == 53) {
        if (self.leave) self.leave();
        return;
    }
    if (event.keyCode == 14 && !event.isARepeat && [self nearRelay]) {
        _restored = YES;
        _signal.emission.contents = color(0xffb64e);
        [self updateObjective];
    }
    [_keys addIndex:event.keyCode];
}

- (void)keyUp:(NSEvent *)event { [_keys removeIndex:event.keyCode]; }

- (BOOL)nearRelay {
    const SCNVector3 position = _walker.position;
    return std::hypot(position.x-road(relayZ),position.z-relayZ) < 3.4f;
}

- (void)updateObjective {
    NSString *objective = _restored ? @"Baliza operativa" :
        ([self nearRelay] ? @"E · Activar baliza" : @"Sigue el camino hasta la baliza");
    if (![_objective.stringValue isEqualToString:objective]) _objective.stringValue = objective;
}

- (void)updateCamera:(float)blend {
    const SCNVector3 actor = _walker.position;
    const SCNVector3 goal = SCNVector3Make(actor.x+.73f, actor.y+1.47f, actor.z+2.88f);
    const SCNVector3 old = _camera.position;
    _camera.position = SCNVector3Make(std::lerp(old.x,goal.x,blend), std::lerp(old.y,goal.y,blend),
                                     std::lerp(old.z,goal.z,blend));
    const float aimX = std::lerp(static_cast<float>(_camera.position.x)+.16f,road(actor.z-7.f)+.58f,.21f);
    [_camera lookAt:SCNVector3Make(aimX, _camera.position.y-.48f, _camera.position.z-7.4f)];
}

- (void)advance {
    const NSTimeInterval now = NSProcessInfo.processInfo.systemUptime;
    const float dt = std::clamp(static_cast<float>(now-_lastTick),0.f,.045f);
    _lastTick = now;
    _waterOffset = std::fmod(_waterOffset+dt*.28f,1.f);
    _currentTexture.contentsTransform = SCNMatrix4MakeTranslation(0,_waterOffset,0);
    const int xDirection = ([_keys containsIndex:2] || [_keys containsIndex:124]) -
                           ([_keys containsIndex:0] || [_keys containsIndex:123]);
    const int zDirection = ([_keys containsIndex:1] || [_keys containsIndex:125]) -
                           ([_keys containsIndex:13] || [_keys containsIndex:126]);
    const float length = std::hypot(xDirection,zDirection);
    if (length > 0) {
        SCNVector3 pos = _walker.position;
        const float distance = 4.65f * dt / length;
        auto walkable = [](float x, float z) {
            return (std::abs(x-river(z)) > riverHalfWidth+.34f || onBridge(x,z)) &&
                   std::hypot(x-road(relayZ),z-relayZ) > 1.17f &&
                   std::hypot(x-trailTreeX(),z-trailTreeZ) > .70f;
        };
        float x = std::clamp<float>(pos.x+xDirection*distance,-17.f,26.f);
        float z = std::clamp<float>(pos.z+zDirection*distance,-54.f,9.f);
        if (walkable(x,pos.z)) pos.x = x;
        if (walkable(pos.x,z)) pos.z = z;
        pos.y = walkingHeight(pos.x,pos.z) + std::abs(std::sin(_phase))*.019f;
        _walker.position = pos;
        float target = std::atan2(-static_cast<float>(xDirection),-static_cast<float>(zDirection));
        SCNVector3 angle = _walker.eulerAngles;
        angle.y += std::remainder(target-angle.y,2.f*std::numbers::pi_v<float>) * (1.f-std::exp(-15.f*dt));
        _walker.eulerAngles = angle;
        _phase = std::fmod(_phase+dt*12.2f,2.f*std::numbers::pi_v<float>);
    }
    [self poseWalkerMoving:length>0 blend:1.f-std::exp(-23.f*dt)];
    [self updateCamera:1.f-std::exp(-8.f*dt)];
    [self updateObjective];
}

- (void)poseWalkerMoving:(BOOL)moving blend:(float)blend {
    auto pose = [](SCNNode *bone, SCNVector3 gameAngles, float alpha) {
        if (!bone) return;
        // Rest axes are aligned in the export. Map a Y-up pose to the Z-up skeleton.
        const auto previous = bone.eulerAngles;
        bone.eulerAngles = {std::lerp(previous.x,gameAngles.x,alpha),
                            std::lerp(previous.y,-gameAngles.z,alpha),
                            std::lerp(previous.z,gameAngles.y,alpha)};
    };
    for (NSInteger i = 0; i < 2; ++i) {
        const float side = i == 0 ? -1.f : 1.f;
        const float cycle = _phase+i*std::numbers::pi_v<float>;
        const float step = moving ? std::sin(cycle) : 0.f;
        const float recovery = moving ? std::max(0.f,std::sin(cycle-.72f)) : 0.f;
        pose(_limbs[i],{step*.73f,0,0},blend);
        pose(_lowerLimbs[i],{-.055f-recovery*1.16f,0,0},blend);
        pose(_ankles[i],{moving ? .12f*std::cos(cycle)-.14f*recovery : .025f,0,0},blend);
        pose(_limbs[i+2],{-.47f*step,0,-side*(moving ? .29f : .36f)},blend);
        pose(_lowerLimbs[i+2],{moving ? .79f-.29f*step : .13f,0,0},blend);
    }
    const float twist = moving ? std::sin(_phase)*.091f : 0.f;
    pose(_torso,{moving ? -.105f : 0.f,twist,twist*.43f},blend);
    pose(_head,{moving ? .077f : 0.f,-twist*.72f,-twist*.35f},blend);
    for (int level = 0; level < 3; ++level) {
        pose(_coat[0][level],{0,twist*.32f,0},blend);
        pose(_coat[1][level],{moving ? -.09f : 0.f,twist*.48f,twist*.21f},blend);
    }
    [self keepCoatClearWithBlend:blend];
}

- (void)keepCoatClearWithBlend:(float)blend {
    if (!_walkerRig) return;
    // Three control heights follow the swept leg envelope in the rig's Z-up coordinates.
    SCNVector3 legs[2][3];
    for (int side = 0; side < 2; ++side) {
        legs[side][0] = [_walkerRig convertPosition:SCNVector3Zero fromNode:_limbs[side]];
        legs[side][1] = [_walkerRig convertPosition:SCNVector3Zero fromNode:_lowerLimbs[side]];
        legs[side][2] = [_walkerRig convertPosition:SCNVector3Zero fromNode:_ankles[side]];
    }
    for (int level = 0; level < 3; ++level) {
        SCNNode *front = _coat[0][level], *back = _coat[1][level];
        if (!front || !back) continue;
        const double height = front.position.z;
        const double band = level == 0 ? .085 : .103;
        double forward = 0, backward = 0;
        for (const auto &leg : legs) {
            for (int section = 0; section < 2; ++section) {
                SCNVector3 from = leg[section], to = leg[section+1];
                if (from.z > to.z) std::swap(from,to);
                if (from.z > height+band || to.z < height-band) continue;
                const double span = std::max(.001,to.z-from.z);
                const double start = std::clamp((height-band-from.z)/span,0.,1.);
                const double end = std::clamp((height+band-from.z)/span,0.,1.);
                const double y0 = std::lerp(from.y,to.y,start), y1 = std::lerp(from.y,to.y,end);
                const double padding = section == 0 ? .111 : .103;
                forward = std::max(forward,std::max(y0,y1)+padding);
                backward = std::max(backward,-std::min(y0,y1)+padding);
            }
        }
        const double allowance = level == 0 ? .106 : .141;
        auto protect = [&](SCNNode *panel, double extent, double sign) {
            SCNVector3 translation = panel.position;
            const double reach = std::clamp(extent-allowance,0.,level == 0 ? .115 : .335);
            // Move outward immediately. Let the cloth ease back as the leg moves away.
            translation.y = sign*std::max(reach,std::lerp(std::abs(translation.y),reach,blend*.68));
            panel.position = translation;
        };
        protect(front,forward,1);
        protect(back,backward,-1);
    }
}

@end

#pragma clang diagnostic pop
