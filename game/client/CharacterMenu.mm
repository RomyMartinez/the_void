#import "CharacterMenu.h"
#import "MarkMenu.h"
#import "Renderer.h"

namespace {
NSString *const charactersKey = @"VoidCharacters";
NSString *const selectedKey = @"VoidSelectedCharacter";

NSArray<NSString *> *appearanceNames() {
    return @[@"Marfil", @"Pizarra", @"Cobre"];
}

NSColor *appearanceColor(NSInteger index) {
    NSArray<NSColor *> *colors = @[
        [NSColor colorWithSRGBRed:.82 green:.88 blue:.84 alpha:1],
        [NSColor colorWithSRGBRed:.32 green:.48 blue:.61 alpha:1],
        [NSColor colorWithSRGBRed:.79 green:.48 blue:.30 alpha:1],
    ];
    return colors[index];
}

NSInteger appearanceIndex(NSInteger index) {
    return index >= 0 && index < static_cast<NSInteger>(appearanceNames().count) ? index : 0;
}

NSTextField *caption(NSString *text, CGFloat size, NSFontWeight weight, NSColor *color) {
    NSTextField *field = [NSTextField labelWithString:text];
    field.font = [NSFont systemFontOfSize:size weight:weight];
    field.textColor = color;
    return field;
}
}

NSString *VoidSaveCharacter(NSString *name, NSString *mark, NSInteger appearance,
                            NSDictionary<NSString *, NSString *> *customization) {
    name = [name stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (!name.length || [name rangeOfCharacterFromSet:NSCharacterSet.newlineCharacterSet].location != NSNotFound
        || name.length > 24) {
        return @"Escribe un nombre de 1 a 24 caracteres.";
    }
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    NSArray<NSDictionary *> *profiles = [defaults arrayForKey:charactersKey] ?: @[];
    for (NSDictionary *profile in profiles) {
        if ([name caseInsensitiveCompare:profile[@"name"]] == NSOrderedSame) {
            return @"Ya existe un personaje con ese nombre.";
        }
    }
    NSString *identifier = NSUUID.UUID.UUIDString;
    NSMutableDictionary *profile = [@{@"id": identifier, @"name": name, @"mark": mark,
                                      @"appearance": @(appearanceIndex(appearance))} mutableCopy];
    if (customization.count) [profile addEntriesFromDictionary:customization];
    [defaults setObject:[profiles arrayByAddingObject:profile] forKey:charactersKey];
    [defaults setObject:identifier forKey:selectedKey];
    return nil;
}

@implementation VoidCharacterMenu {
    VoidRenderer *_preview;
    NSStackView *_form;
    NSPopUpButton *_characters;
    NSTextField *_name;
    NSTextField *_message;
    NSTextField *_markDetail;
    NSPopUpButton *_mark;
    NSSegmentedControl *_appearance;
    NSUserDefaults *_defaults;
    NSArray<NSDictionary *> *_profiles;
}

- (void)loadView {
    _defaults = NSUserDefaults.standardUserDefaults;
    NSView *root = [NSView new];
    root.appearance = [NSAppearance appearanceNamed:NSAppearanceNameDarkAqua];
    root.wantsLayer = YES;
    root.layer.backgroundColor = [NSColor colorWithSRGBRed:.045 green:.08 blue:.09 alpha:1].CGColor;

    NSView *showcase = [NSView new];
    showcase.translatesAutoresizingMaskIntoConstraints = NO;
    showcase.wantsLayer = YES;
    showcase.layer.masksToBounds = YES;
    showcase.layer.backgroundColor = [NSColor colorWithSRGBRed:.032 green:.055 blue:.065 alpha:1].CGColor;
    NSURL *artURL = [NSBundle.mainBundle URLForResource:@"character-bay" withExtension:@"png"];
    if (artURL) {
        NSImage *artwork = [[NSImage alloc] initWithContentsOfURL:artURL];
        showcase.layer.contents = (__bridge id)[artwork CGImageForProposedRect:nullptr context:nil hints:nil];
        showcase.layer.contentsGravity = kCAGravityResizeAspectFill;
    }

    _preview = [[VoidRenderer alloc] initWithFrame:NSZeroRect];
    _preview.translatesAutoresizingMaskIntoConstraints = NO;
    [_preview enableCharacterPreview];

    NSView *navigation = [NSView new];
    navigation.translatesAutoresizingMaskIntoConstraints = NO;
    NSColor *accent = [NSColor colorWithSRGBRed:.61 green:.92 blue:.80 alpha:1];
    NSTextField *brand = caption(@"THE VOID", 17, NSFontWeightSemibold, accent);
    brand.translatesAutoresizingMaskIntoConstraints = NO;

    _form = [NSStackView new];
    _form.translatesAutoresizingMaskIntoConstraints = NO;
    _form.orientation = NSUserInterfaceLayoutOrientationVertical;
    _form.alignment = NSLayoutAttributeLeading;
    _form.spacing = 14;
    [root addSubview:navigation];
    [root addSubview:showcase];
    [showcase addSubview:_preview];
    [navigation addSubview:brand];
    [navigation addSubview:_form];

    [NSLayoutConstraint activateConstraints:@[
        [navigation.leadingAnchor constraintEqualToAnchor:root.leadingAnchor],
        [navigation.topAnchor constraintEqualToAnchor:root.topAnchor],
        [navigation.bottomAnchor constraintEqualToAnchor:root.bottomAnchor],
        [navigation.widthAnchor constraintEqualToConstant:330],
        [brand.topAnchor constraintEqualToAnchor:navigation.topAnchor constant:32],
        [brand.leadingAnchor constraintEqualToAnchor:navigation.leadingAnchor constant:28],
        [_form.leadingAnchor constraintEqualToAnchor:navigation.leadingAnchor constant:28],
        [_form.trailingAnchor constraintEqualToAnchor:navigation.trailingAnchor constant:-24],
        [_form.topAnchor constraintEqualToAnchor:brand.bottomAnchor constant:37],
        [showcase.leadingAnchor constraintEqualToAnchor:navigation.trailingAnchor],
        [showcase.trailingAnchor constraintEqualToAnchor:root.trailingAnchor],
        [showcase.topAnchor constraintEqualToAnchor:root.topAnchor],
        [showcase.bottomAnchor constraintEqualToAnchor:root.bottomAnchor],
        [_preview.leadingAnchor constraintEqualToAnchor:showcase.leadingAnchor],
        [_preview.trailingAnchor constraintEqualToAnchor:showcase.trailingAnchor],
        [_preview.topAnchor constraintEqualToAnchor:showcase.topAnchor],
        [_preview.bottomAnchor constraintEqualToAnchor:showcase.bottomAnchor]
    ]];
    self.view = root;
}

- (void)clearForm {
    for (NSView *view in _form.arrangedSubviews.copy) {
        [_form removeArrangedSubview:view];
        [view removeFromSuperview];
    }
}

- (void)addControl:(NSView *)control {
    [_form addArrangedSubview:control];
    [control.widthAnchor constraintEqualToAnchor:_form.widthAnchor].active = YES;
}

- (void)showSelection {
    (void)self.view;
    [self clearForm];
    _profiles = [_defaults arrayForKey:charactersKey] ?: @[];
    [_form addArrangedSubview:caption(@"Seleccionar personaje", 24, NSFontWeightSemibold, NSColor.labelColor)];

    _characters = [[NSPopUpButton alloc] initWithFrame:NSZeroRect];
    [_characters setAccessibilityLabel:@"Personaje guardado"];
    NSString *lastSelected = [_defaults stringForKey:selectedKey];
    NSInteger selected = 0;
    for (NSDictionary *profile in _profiles) {
        [_characters addItemWithTitle:profile[@"name"]];
        if ([profile[@"id"] isEqual:lastSelected]) selected = _characters.numberOfItems - 1;
    }
    if (_profiles.count) {
        [_characters selectItemAtIndex:selected];
        _characters.target = self;
        _characters.action = @selector(updatePreview);
        [self addControl:_characters];
        _markDetail = caption(@"", 13, NSFontWeightMedium, NSColor.secondaryLabelColor);
        [_form addArrangedSubview:_markDetail];
        NSButton *play = [NSButton buttonWithTitle:@"Jugar" target:self action:@selector(play)];
        play.keyEquivalent = @"\r";
        [_form addArrangedSubview:play];
    } else {
        _markDetail = nil;
        [_form addArrangedSubview:caption(@"Todavía no tienes personajes.", 13, NSFontWeightRegular, NSColor.secondaryLabelColor)];
    }
    NSButton *create = [NSButton buttonWithTitle:@"Crear personaje" target:self action:@selector(showCreation)];
    if (!_profiles.count) create.keyEquivalent = @"\r";
    [_form addArrangedSubview:create];
    NSButton *back = [NSButton buttonWithTitle:@"Volver al menú" target:self action:@selector(showTitle)];
    back.keyEquivalent = @"\e";
    [_form addArrangedSubview:back];
    [self updatePreview];
}

- (void)showTitle {
    if (self.returnToTitle) self.returnToTitle();
}

- (void)showCreation {
    [self clearForm];
    [_form addArrangedSubview:caption(@"Crear personaje", 24, NSFontWeightSemibold, NSColor.labelColor)];

    [_form addArrangedSubview:caption(@"Nombre", 13, NSFontWeightMedium, NSColor.labelColor)];
    _name = [NSTextField textFieldWithString:@""];
    [_name setAccessibilityLabel:@"Nombre"];
    _name.placeholderString = @"Nombre del personaje";
    [self addControl:_name];

    [_form addArrangedSubview:caption(@"Marca", 13, NSFontWeightMedium, NSColor.labelColor)];
    _mark = [[NSPopUpButton alloc] initWithFrame:NSZeroRect];
    [_mark setAccessibilityLabel:@"Marca"];
    for (NSDictionary *mark in VoidMarks()) {
        [_mark addItemWithTitle:mark[@"name"]];
    }
    _mark.target = self;
    _mark.action = @selector(updateMarkDetail);
    [self addControl:_mark];
    _markDetail = caption(@"", 12, NSFontWeightRegular, NSColor.secondaryLabelColor);
    [_form addArrangedSubview:_markDetail];
    [self updateMarkDetail];

    [_form addArrangedSubview:caption(@"Color de armadura", 13, NSFontWeightMedium, NSColor.labelColor)];
    _appearance = [NSSegmentedControl segmentedControlWithLabels:appearanceNames()
        trackingMode:NSSegmentSwitchTrackingSelectOne target:self action:@selector(previewAppearance)];
    _appearance.selectedSegment = 0;
    [_appearance setAccessibilityLabel:@"Color de armadura"];
    [self addControl:_appearance];

    _message = caption(@"", 12, NSFontWeightRegular, NSColor.systemOrangeColor);
    _message.lineBreakMode = NSLineBreakByWordWrapping;
    _message.maximumNumberOfLines = 2;
    [self addControl:_message];

    NSButton *save = [NSButton buttonWithTitle:@"Guardar personaje" target:self action:@selector(save)];
    save.keyEquivalent = @"\r";
    NSButton *back = [NSButton buttonWithTitle:@"Volver" target:self action:@selector(showSelection)];
    back.keyEquivalent = @"\e";
    [_form addArrangedSubview:save];
    [_form addArrangedSubview:back];
    [self previewAppearance];
    [self.view.window makeFirstResponder:_name];
}

- (void)previewAppearance {
    [_preview setSuitColor:appearanceColor(appearanceIndex(_appearance.selectedSegment))];
}

- (void)updateMarkDetail {
    _markDetail.stringValue = VoidMarks()[_mark.indexOfSelectedItem][@"description"];
}

- (NSDictionary *)selectedProfile {
    NSInteger index = _characters.indexOfSelectedItem;
    return index >= 0 && index < static_cast<NSInteger>(_profiles.count) ? _profiles[index] : nil;
}

- (void)updatePreview {
    NSDictionary *profile = [self selectedProfile];
    const NSInteger index = [profile[@"appearance"] integerValue];
    [_preview setSuitColor:appearanceColor(appearanceIndex(index))];
    _markDetail.stringValue = @"Marca sin registrar";
    for (NSDictionary *mark in VoidMarks()) {
        if ([mark[@"id"] isEqual:profile[@"mark"]]) _markDetail.stringValue = mark[@"name"];
    }
}

- (void)save {
    NSString *error = VoidSaveCharacter(_name.stringValue, VoidMarks()[_mark.indexOfSelectedItem][@"id"],
                                        _appearance.selectedSegment, nil);
    if (error) {
        _message.stringValue = error;
        return;
    }
    [self showSelection];
}

- (void)play {
    NSDictionary *profile = [self selectedProfile];
    if (!profile) return;
    [_defaults setObject:profile[@"id"] forKey:selectedKey];
    if (self.enterGame) self.enterGame(appearanceColor(appearanceIndex([profile[@"appearance"] integerValue])));
}
@end
