#import "CharacterCreation.h"
#import "CharacterMenu.h"
#import "CharacterPortrait.h"
#import "MarkArt.h"
#import "MarkMenu.h"

#include <algorithm>

namespace {
struct Role {
    NSString *identifier;
    NSString *name;
    NSString *description;
    NSString *art;
    NSPoint light;
};

const Role roles[] = {
    {@"soldier", @"Soldado de la República", @"Escolta convoyes y protege puestos.",
     @"soldado-republica", {.33, .30}},
    {@"lumen-master", @"Maestro de Lumen", @"Investiga fenómenos y estabiliza fuentes de Lumen.",
     @"maestro-lumen-v3", {.33, .35}},
    {@"lumen-warrior", @"Guerrero de Lumen", @"Abre paso y protege a otros en combate cercano.",
     @"caminante-del-umbral-v2", {.36, .227}},
    {@"republic-traveler", @"Viajero de Lumen de la República", @"Explora rutas y rastrea señales en mundos remotos.",
     @"viajero-lumen-republica-v4", {.46, .30}},
};

NSColor *ink() {
    return [NSColor colorWithSRGBRed:.985 green:.935 blue:.845 alpha:1];
}

NSFont *font(CGFloat size, BOOL display = NO) {
    return [NSFont fontWithName:(display ? @"TheVoidDisplay-Regular" : @"TheVoidInterface-Regular") size:size] ?:
        [NSFont systemFontOfSize:size weight:(display ? NSFontWeightBold : NSFontWeightRegular)];
}

NSTextField *label(NSString *title, NSColor *color, BOOL wrap = NO) {
    NSTextField *field = wrap ? [NSTextField wrappingLabelWithString:title] : [NSTextField labelWithString:title];
    field.textColor = color;
    return field;
}

NSBezierPath *corners(NSRect rect, CGFloat cut) {
    const CGFloat left = NSMinX(rect), right = NSMaxX(rect);
    const CGFloat bottom = NSMinY(rect), top = NSMaxY(rect);
    NSPoint points[] = {{left + cut, bottom}, {right - cut, bottom}, {right, bottom + cut}, {right, top - cut},
                       {right - cut, top}, {left + cut, top}, {left, top - cut}, {left, bottom + cut}};
    NSBezierPath *path = [NSBezierPath bezierPath];
    [path appendBezierPathWithPoints:points count:8];
    [path closePath];
    return path;
}
}

typedef NS_ENUM(NSInteger, VoidCreationButtonStyle) {
    VoidCreationButtonRole, VoidCreationButtonSwatch, VoidCreationButtonSecondary, VoidCreationButtonPrimary
};

@interface VoidCreationButton : NSButton
@property(nonatomic) VoidCreationButtonStyle visualStyle;
@property(nonatomic, strong) NSColor *accent;
@property(nonatomic, strong) NSColor *swatch;
@end

@implementation VoidCreationButton
- (BOOL)acceptsFirstResponder { return self.enabled; }
- (NSRect)focusRingMaskBounds { return self.bounds; }
- (void)drawFocusRingMask { [corners(NSInsetRect(self.bounds, 1, 1), 6) fill]; }

- (void)highlight:(BOOL)highlight {
    [super highlight:highlight];
    self.needsDisplay = YES;
}

- (void)drawRect:(NSRect)dirtyRect {
    const BOOL selected = self.state == NSControlStateValueOn;
    const BOOL isRole = self.visualStyle == VoidCreationButtonRole;
    const BOOL isSwatch = self.visualStyle == VoidCreationButtonSwatch;
    const BOOL filled = self.visualStyle == VoidCreationButtonPrimary && self.enabled;
    NSColor *fill = filled ? [ink() colorWithAlphaComponent:self.isHighlighted ? .83 : 1] :
        [NSColor colorWithSRGBRed:.12 green:.12 blue:.19 alpha:self.isHighlighted ? 1 : .68];
    NSBezierPath *path = corners(NSInsetRect(self.bounds, 1, 1), 6);
    [fill setFill];
    [path fill];
    if (!filled) {
        NSColor *border = selected ? self.accent : [ink() colorWithAlphaComponent:.39];
        [border setStroke];
        path.lineWidth = selected ? 1.7 : 1;
        [path stroke];
    }
    if (isSwatch) {
        [self.swatch setFill];
        [corners(NSInsetRect(self.bounds, 4, 4), 3) fill];
        return;
    }

    if (isRole && selected) {
        const CGFloat x = 13, y = NSMidY(self.bounds);
        NSPoint diamond[] = {{x - 3, y}, {x, y - 3}, {x + 3, y}, {x, y + 3}};
        NSBezierPath *marker = [NSBezierPath bezierPath];
        [marker appendBezierPathWithPoints:diamond count:4];
        [marker closePath];
        [self.accent setFill];
        [marker fill];
    }
    NSColor *textColor = filled ? [NSColor colorWithSRGBRed:.075 green:.055 blue:.11 alpha:1] :
        [ink() colorWithAlphaComponent:(self.enabled || selected) ? 1 : .63];
    NSMutableParagraphStyle *paragraph = [NSMutableParagraphStyle new];
    paragraph.alignment = isRole ? NSTextAlignmentLeft : NSTextAlignmentCenter;
    NSDictionary *attributes = @{NSFontAttributeName: self.font,
                                  NSForegroundColorAttributeName: textColor,
                                  NSParagraphStyleAttributeName: paragraph};
    const CGFloat inset = isRole ? 26 : 7;
    const CGFloat textWidth = NSWidth(self.bounds) - inset - 7;
    const CGFloat textHeight = ceil([self.title boundingRectWithSize:NSMakeSize(textWidth, CGFLOAT_MAX)
        options:NSStringDrawingUsesLineFragmentOrigin attributes:attributes].size.height);
    [self.title drawWithRect:NSMakeRect(inset, floor(NSMidY(self.bounds) - textHeight / 2), textWidth, textHeight)
                     options:NSStringDrawingUsesLineFragmentOrigin attributes:attributes];
}
@end

@interface VoidCharacterCreation () <NSTextFieldDelegate>
@end

@implementation VoidCharacterCreation {
    VoidCharacterPortrait *_portrait;
    NSView *_panel;
    NSTextField *_heading;
    NSTextField *_markLabel;
    NSTextField *_rolesLabel;
    NSTextField *_roleDescription;
    NSTextField *_nameLabel;
    NSTextField *_name;
    NSTextField *_paletteLabel;
    NSTextField *_status;
    NSArray<VoidCreationButton *> *_roleButtons;
    NSArray<VoidCreationButton *> *_swatches;
    VoidCreationButton *_back;
    VoidCreationButton *_create;
    NSInteger _mark;
    NSInteger _role;
    VoidOutfitColor _outfitColor;
    BOOL _saved;
}

- (BOOL)isFlipped { return YES; }

- (instancetype)initWithFrame:(NSRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;
    self.appearance = [NSAppearance appearanceNamed:NSAppearanceNameDarkAqua];
    _portrait = [[VoidCharacterPortrait alloc] initWithFrame:NSZeroRect];
    [self addSubview:_portrait];
    _panel = [NSView new];
    _panel.wantsLayer = YES;
    _panel.layer.backgroundColor = [NSColor colorWithSRGBRed:.045 green:.045 blue:.075 alpha:1].CGColor;
    [self addSubview:_panel];

    _heading = label(@"Crear personaje", ink());
    _markLabel = label(@"", ink());
    _rolesLabel = label(@"Rol", ink());
    _roleDescription = label(@"", [ink() colorWithAlphaComponent:.87], YES);
    _nameLabel = label(@"Nombre", ink());
    _name = [NSTextField textFieldWithString:@""];
    _name.placeholderString = @"Nombre del personaje";
    _name.maximumNumberOfLines = 1;
    _name.delegate = self;
    [_name setAccessibilityLabel:@"Nombre"];
    _paletteLabel = label(@"Color del atuendo", ink());
    _status = label(@"", ink(), YES);
    for (NSView *view in @[_heading, _markLabel, _rolesLabel, _roleDescription, _nameLabel,
                           _name, _paletteLabel, _status]) {
        [_panel addSubview:view];
    }

    NSMutableArray<VoidCreationButton *> *buttons = [NSMutableArray new];
    for (const Role &role : roles) {
        VoidCreationButton *button = [self button:role.name style:VoidCreationButtonRole action:@selector(selectRole:)];
        button.tag = buttons.count;
        button.buttonType = NSButtonTypeRadio;
        buttons.lastObject.nextKeyView = button;
        [buttons addObject:button];
    }
    _roleButtons = [buttons copy];

    const NSArray<NSString *> *names = @[@"Azul", @"Morado", @"Verde", @"Rojo", @"Negro"];
    buttons = [NSMutableArray new];
    for (NSUInteger index = 0; index < names.count; ++index) {
        VoidCreationButton *button = [self button:names[index] style:VoidCreationButtonSwatch action:@selector(selectAppearance:)];
        const auto color = static_cast<VoidOutfitColor>(index + VoidOutfitBlue);
        button.tag = color;
        button.buttonType = NSButtonTypeRadio;
        button.swatch = VoidOutfitSwatch(color);
        [button setAccessibilityLabel:names[index]];
        button.toolTip = [names[index] stringByAppendingString:@" · pulsa otra vez para restablecer"];
        buttons.lastObject.nextKeyView = button;
        [buttons addObject:button];
    }
    _swatches = [buttons copy];

    _back = [self button:@"Volver" style:VoidCreationButtonSecondary action:@selector(back)];
    _back.keyEquivalent = @"\e";
    _create = [self button:@"Crear" style:VoidCreationButtonPrimary action:@selector(save)];
    _create.keyEquivalent = @"\r";
    _roleButtons.lastObject.nextKeyView = _name;
    _name.nextKeyView = _swatches.firstObject;
    _swatches.lastObject.nextKeyView = _back;
    _back.nextKeyView = _create;
    _create.nextKeyView = _roleButtons.firstObject;
    [self resetDraft];
    return self;
}

- (VoidCreationButton *)button:(NSString *)title style:(VoidCreationButtonStyle)style action:(SEL)action {
    VoidCreationButton *button = [VoidCreationButton new];
    button.title = title;
    button.visualStyle = style;
    button.bordered = NO;
    button.focusRingType = NSFocusRingTypeExterior;
    button.target = self;
    button.action = action;
    [_panel addSubview:button];
    return button;
}

- (void)resetDraft {
    _saved = NO;
    _role = 0;
    _outfitColor = VoidOutfitOriginal;
    _name.stringValue = @"";
    _name.enabled = YES;
    _status.stringValue = @"";
    _create.title = @"Crear";
    for (VoidCreationButton *control in [_roleButtons arrayByAddingObjectsFromArray:_swatches]) {
        control.enabled = YES;
    }
    [self updateCreateState];
}

- (void)showMark:(NSInteger)mark {
    if (_saved) [self resetDraft];
    _mark = mark;
    _markLabel.stringValue = [NSString stringWithFormat:@"Marca · %@", VoidMarks()[mark][@"name"]];
    _markLabel.textColor = VoidMarkAccent(mark);
    [self updatePreview];
}

- (void)updatePreview {
    const Role &role = roles[_role];
    for (VoidCreationButton *button in _roleButtons) {
        button.state = button.tag == _role ? NSControlStateValueOn : NSControlStateValueOff;
        button.accent = VoidMarkAccent(_mark);
        button.needsDisplay = YES;
    }
    for (VoidCreationButton *swatch in _swatches) {
        swatch.state = swatch.tag == _outfitColor ? NSControlStateValueOn : NSControlStateValueOff;
        swatch.accent = VoidMarkAccent(_mark);
        swatch.needsDisplay = YES;
    }
    _roleDescription.stringValue = role.description;
    [_portrait showAsset:role.art role:static_cast<VoidPortraitRole>(_role)
           lightPosition:role.light mark:_mark outfitColor:_outfitColor];
}

- (void)selectRole:(VoidCreationButton *)button {
    _role = button.tag;
    [self updatePreview];
}

- (void)selectAppearance:(VoidCreationButton *)button {
    const auto color = static_cast<VoidOutfitColor>(button.tag);
    _outfitColor = color == _outfitColor ? VoidOutfitOriginal : color;
    [self updatePreview];
}

- (void)controlTextDidChange:(NSNotification *)notification {
    _status.stringValue = @"";
    [self updateCreateState];
}

- (void)updateCreateState {
    NSString *name = [_name.stringValue stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    _create.enabled = !_saved && name.length > 0;
    _create.needsDisplay = YES;
}

- (void)back {
    [self.window makeFirstResponder:nil];
    if (self.goBack) self.goBack();
}

- (void)save {
    if (_saved) return;
    [self.window makeFirstResponder:nil];
    NSMutableDictionary<NSString *, NSString *> *customization =
        [@{@"role": roles[_role].identifier, @"outfitColor": VoidOutfitColorID(_outfitColor)} mutableCopy];
    if (_role == VoidPortraitWarrior) {
        customization[@"outfitStyle"] = @"threshold-walker";
    }
    NSString *error = VoidSaveCharacter(_name.stringValue, VoidMarks()[_mark][@"id"], 0, customization);
    if (error) {
        _status.textColor = [NSColor colorWithSRGBRed:1 green:.69 blue:.48 alpha:1];
        _status.stringValue = error;
        return;
    }
    _saved = YES;
    _status.textColor = [NSColor colorWithSRGBRed:.63 green:.91 blue:.76 alpha:1];
    _status.stringValue = @"Personaje guardado.";
    _name.enabled = NO;
    _create.title = @"Creado";
    for (VoidCreationButton *control in [_roleButtons arrayByAddingObjectsFromArray:_swatches]) {
        control.enabled = NO;
    }
    [self updateCreateState];
}

- (void)layout {
    [super layout];
    const CGFloat width = NSWidth(self.bounds), height = NSHeight(self.bounds);
    if (width <= 0 || height <= 0) return;
    const CGFloat panelWidth = std::clamp(width * .42, 322.0, 580.0);
    const CGFloat left = floor(panelWidth * .077);
    const CGFloat usableWidth = panelWidth - left * 2;
    const CGFloat scale = std::clamp(height / 650, .72, 1.25);
    _panel.frame = NSMakeRect(0, 0, panelWidth, height);
    _portrait.frame = NSMakeRect(panelWidth, 0, width - panelWidth, height);
    _portrait.needsDisplay = YES;

    auto place = [&](NSView *view, CGFloat y, CGFloat h) {
        view.frame = NSMakeRect(left, height - (y + h) * scale, usableWidth, h * scale);
    };
    _heading.font = font(MIN(usableWidth / 8.7, 42 * scale), YES);
    _markLabel.font = font(18 * scale);
    _rolesLabel.font = font(23 * scale, YES);
    _roleDescription.font = font(16 * scale);
    _nameLabel.font = font(19 * scale, YES);
    _name.font = font(18 * scale);
    _paletteLabel.font = font(18 * scale, YES);
    _status.font = font(15 * scale);
    place(_heading, 15, 47);
    place(_markLabel, 65, 24);
    place(_rolesLabel, 104, 29);

    CGFloat top = 140;
    for (VoidCreationButton *button in _roleButtons) {
        const CGFloat rowHeight = button == _roleButtons.lastObject ? 52 : 37;
        button.font = font(MIN(21 * scale, usableWidth * .059));
        place(button, top, rowHeight);
        button.needsDisplay = YES;
        top += rowHeight + 5;
    }
    place(_roleDescription, 326, 43);
    place(_nameLabel, 373, 25);
    place(_name, 400, 35);
    place(_paletteLabel, 447, 25);
    const CGFloat step = MIN(54 * scale, usableWidth / _swatches.count);
    const CGFloat side = MIN(41 * scale, step - 6);
    for (VoidCreationButton *swatch in _swatches) {
        swatch.frame = NSMakeRect(left + (swatch.tag - VoidOutfitBlue) * step, height - 520 * scale, side, side);
        swatch.needsDisplay = YES;
    }
    place(_status, 536, 33);
    const CGFloat buttonWidth = (usableWidth - 14) / 2;
    _back.font = _create.font = font(23 * scale, YES);
    _back.frame = NSMakeRect(left, height - 625 * scale, buttonWidth, 46 * scale);
    _create.frame = NSMakeRect(left + buttonWidth + 14, NSMinY(_back.frame), buttonWidth, NSHeight(_back.frame));
    _back.needsDisplay = _create.needsDisplay = YES;
}
@end
