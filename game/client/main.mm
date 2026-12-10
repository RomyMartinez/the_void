#import "Renderer.h"
#import "CharacterMenu.h"
#import "CharacterCreation.h"
#import "MarkMenu.h"
#import "RelayValley.h"
#import "TitleMenu.h"
#import <AppKit/AppKit.h>
#include <arpa/inet.h>
#include <sys/socket.h>
#include <unistd.h>
#include <set>

namespace {
NSDictionary *requestWorld(NSString *command) {
    int connection = socket(AF_INET, SOCK_STREAM, 0);
    if (connection < 0) return nil;
    int noSignal = 1;
    setsockopt(connection, SOL_SOCKET, SO_NOSIGPIPE, &noSignal, sizeof(noSignal));
    const timeval timeout{0, 400000};
    setsockopt(connection, SOL_SOCKET, SO_RCVTIMEO, &timeout, sizeof(timeout));
    setsockopt(connection, SOL_SOCKET, SO_SNDTIMEO, &timeout, sizeof(timeout));
    sockaddr_in address{};
    address.sin_family = AF_INET;
    address.sin_port = htons(4766);
    address.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    if (connect(connection, reinterpret_cast<sockaddr *>(&address), sizeof(address)) != 0) {
        close(connection);
        return nil;
    }

    NSData *request = [[command stringByAppendingString:@"\n"] dataUsingEncoding:NSUTF8StringEncoding];
    const auto *bytes = static_cast<const char *>(request.bytes);
    NSUInteger offset = 0;
    while (offset < request.length) {
        const ssize_t sent = send(connection, bytes + offset, request.length - offset, 0);
        if (sent <= 0) {
            close(connection);
            return nil;
        }
        offset += static_cast<NSUInteger>(sent);
    }

    NSMutableData *response = [NSMutableData data];
    char chunk[256];
    while (response.length < 1024) {
        const ssize_t received = recv(connection, chunk, sizeof(chunk), 0);
        if (received <= 0) break;
        [response appendBytes:chunk length:received];
        if (chunk[received - 1] == '\n') break;
    }
    close(connection);
    if (response.length == 0) return nil;
    id value = [NSJSONSerialization JSONObjectWithData:response options:0 error:nil];
    return [value isKindOfClass:NSDictionary.class] ? value : nil;
}

NSColor *ink() { return [NSColor colorWithRed:.92 green:.97 blue:.94 alpha:1]; }
NSColor *muted() { return [NSColor colorWithRed:.66 green:.75 blue:.72 alpha:1]; }
NSColor *accent() { return [NSColor colorWithRed:.59 green:.94 blue:.79 alpha:1]; }
NSColor *amber() { return [NSColor colorWithRed:.98 green:.74 blue:.48 alpha:1]; }

NSTextField *label(NSString *text, NSFont *font, NSColor *color) {
    NSTextField *field = [NSTextField labelWithString:text];
    field.font = font;
    field.textColor = color;
    return field;
}

NSView *panel(NSArray<NSTextField *> *labels) {
    NSView *card = [NSView new];
    card.translatesAutoresizingMaskIntoConstraints = NO;
    card.wantsLayer = YES;
    card.layer.backgroundColor = [NSColor colorWithRed:.05 green:.09 blue:.10 alpha:.97].CGColor;
    card.layer.borderColor = [NSColor colorWithRed:.19 green:.34 blue:.31 alpha:1].CGColor;
    card.layer.borderWidth = 1;

    NSStackView *stack = [NSStackView stackViewWithViews:labels];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.orientation = NSUserInterfaceLayoutOrientationVertical;
    stack.alignment = NSLayoutAttributeLeading;
    stack.spacing = 7;
    [card addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [stack.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:16],
        [stack.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-16],
        [stack.topAnchor constraintEqualToAnchor:card.topAnchor constant:13],
        [stack.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-13]
    ]];
    return card;
}
}

@interface GameView : NSView
@property(nonatomic, copy) void (^keyChanged)(unsigned short code, BOOL pressed, BOOL repeated);
@end

@implementation GameView
- (BOOL)acceptsFirstResponder { return YES; }
- (void)keyDown:(NSEvent *)event { self.keyChanged(event.keyCode, YES, event.isARepeat); }
- (void)keyUp:(NSEvent *)event { self.keyChanged(event.keyCode, NO, NO); }
- (void)mouseDown:(NSEvent *)event { [self.window makeFirstResponder:self]; }
- (NSView *)hitTest:(NSPoint)point { return [super hitTest:point] ? self : nil; }
@end

@interface VoidGame : NSObject <NSApplicationDelegate, NSWindowDelegate>
@end

@implementation VoidGame {
    NSWindow *_window;
    GameView *_gameView;
    VoidTitleMenu *_titleMenu;
    VoidRelayValley *_valley;
    VoidMarkMenu *_markMenu;
    VoidCharacterCreation *_creation;
    VoidCharacterMenu *_characterMenu;
    VoidRenderer *_renderer;
    NSTimer *_timer;
    NSTextField *_objective;
    NSTextField *_history;
    NSTextField *_instruction;
    dispatch_queue_t _network;
    std::set<unsigned short> _keys;
    NSNumber *_session;
    BOOL _connected;
    BOOL _requestPending;
    BOOL _activationQueued;
    BOOL _reconnectQueued;
    BOOL _restored;
    BOOL _near;
    BOOL _playing;
}

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    _renderer = [[VoidRenderer alloc] initWithFrame:NSZeroRect];
    _renderer.translatesAutoresizingMaskIntoConstraints = NO;
    NSView *scene = _renderer;

    GameView *view = [GameView new];
    _gameView = view;
    [view addSubview:scene];
    _objective = label(@"Conectando…", [NSFont systemFontOfSize:14], muted());
    NSView *mission = panel(@[
        label(@"THE VOID  /  PUESTO DE RELEVO", [NSFont monospacedSystemFontOfSize:10 weight:NSFontWeightSemibold], accent()),
        label(@"Reactivar la baliza", [NSFont systemFontOfSize:23 weight:NSFontWeightSemibold], ink()),
        _objective
    ]);
    _history = label(@"Sin registros", [NSFont systemFontOfSize:13], muted());
    NSView *journal = panel(@[
        label(@"HISTORIAL DE MISIÓN", [NSFont monospacedSystemFontOfSize:10 weight:NSFontWeightSemibold], accent()),
        _history
    ]);
    _instruction = label(@"WASD o flechas mover · E interactuar · R volver · Esc personajes",
                         [NSFont systemFontOfSize:13 weight:NSFontWeightMedium], ink());
    NSView *controls = panel(@[_instruction]);
    [view addSubview:mission];
    [view addSubview:journal];
    [view addSubview:controls];
    [NSLayoutConstraint activateConstraints:@[
        [scene.topAnchor constraintEqualToAnchor:view.topAnchor],
        [scene.bottomAnchor constraintEqualToAnchor:view.bottomAnchor],
        [scene.leadingAnchor constraintEqualToAnchor:view.leadingAnchor],
        [scene.trailingAnchor constraintEqualToAnchor:view.trailingAnchor],
        [mission.topAnchor constraintEqualToAnchor:view.topAnchor constant:20],
        [mission.leadingAnchor constraintEqualToAnchor:view.leadingAnchor constant:20],
        [journal.topAnchor constraintEqualToAnchor:view.topAnchor constant:20],
        [journal.trailingAnchor constraintEqualToAnchor:view.trailingAnchor constant:-20],
        [controls.centerXAnchor constraintEqualToAnchor:view.centerXAnchor],
        [controls.bottomAnchor constraintEqualToAnchor:view.bottomAnchor constant:-20]
    ]];

    _window = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 1040, 680)
                                         styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable |
                                                   NSWindowStyleMaskResizable | NSWindowStyleMaskMiniaturizable
                                           backing:NSBackingStoreBuffered defer:NO];
    _window.title = @"The Void";
    _window.minSize = NSMakeSize(700, 510);
    _window.delegate = self;

    __weak VoidGame *game = self;
    view.keyChanged = ^(unsigned short code, BOOL pressed, BOOL repeated) {
        [game keyChanged:code pressed:pressed repeated:repeated];
    };
    _network = dispatch_queue_create("the-void.connection", DISPATCH_QUEUE_SERIAL);
    _timer = [NSTimer scheduledTimerWithTimeInterval:.1 repeats:YES block:^(NSTimer *timer) {
        [game requestNextAction];
    }];

    _characterMenu = [VoidCharacterMenu new];
    _characterMenu.enterGame = ^(NSColor *color) {
        [game beginGameWithSuitColor:color];
    };
    _characterMenu.returnToTitle = ^{
        [game showTitleMenu];
    };
    _titleMenu = [VoidTitleMenu new];
    _titleMenu.start = ^{
        [game showMarkMenu];
    };
    _titleMenu.exploreValley = ^{
        [game showValley];
    };
    _markMenu = [[VoidMarkMenu alloc] initWithFrame:NSZeroRect];
    _markMenu.goBack = ^{
        [game showTitleMenu];
    };
    _markMenu.continueWithMark = ^(NSInteger mark) {
        [game showCreationForMark:mark];
    };
    _creation = [[VoidCharacterCreation alloc] initWithFrame:NSZeroRect];
    _creation.goBack = ^{
        [game showMarks];
    };
    [self showTitleMenu];
    [_window center];
    [_window makeKeyAndOrderFront:nil];
    [NSApp activate];
}

- (void)showTitleMenu {
    [_valley stop];
    _window.contentView = _titleMenu.view;
}

- (void)showValley {
    if (!_valley) {
        _valley = [[VoidRelayValley alloc] initWithFrame:_window.contentView.bounds];
        __weak VoidGame *game = self;
        _valley.leave = ^{ [game showTitleMenu]; };
    }
    _window.contentView = _valley;
    [_window makeFirstResponder:_valley];
    [_valley start];
}

- (void)showMarkMenu {
    [_markMenu resetSelection];
    [_creation resetDraft];
    [self showMarks];
}

- (void)showMarks {
    _window.contentView = _markMenu;
    [_window makeFirstResponder:_markMenu];
}

- (void)showCreationForMark:(NSInteger)mark {
    [_creation showMark:mark];
    _window.contentView = _creation;
}

- (void)showCharacterMenu {
    _playing = NO;
    _keys.clear();
    _activationQueued = NO;
    [_characterMenu showSelection];
    _window.contentView = _characterMenu.view;
}

- (void)beginGameWithSuitColor:(NSColor *)color {
    _playing = YES;
    _reconnectQueued = YES;
    [_renderer setSuitColor:color];
    _window.contentView = _gameView;
    [_window makeFirstResponder:_gameView];
}

- (void)keyChanged:(unsigned short)code pressed:(BOOL)pressed repeated:(BOOL)repeated {
    if (pressed) {
        if (!repeated && code == 53) {
            [self showCharacterMenu];
            return;
        }
        if (!repeated && code == 14) _activationQueued = YES;
        if (!repeated && code == 15) _reconnectQueued = YES;
        _keys.insert(code);
    } else {
        _keys.erase(code);
    }
}

- (void)windowDidResignKey:(NSNotification *)notification {
    [_valley clearInput];
    _keys.clear();
    _activationQueued = NO;
}

- (BOOL)applicationShouldTerminateAfterLastWindowClosed:(NSApplication *)sender { return YES; }

- (void)requestNextAction {
    if (!_playing || _requestPending) return;
    if (_reconnectQueued) {
        _reconnectQueued = NO;
        _activationQueued = NO;
        _objective.stringValue = @"Consultando el mundo…";
        _objective.textColor = muted();
        [self sendCommand:@"JOIN" joining:YES];
        return;
    }
    if (!_connected) return;
    if (_activationQueued) {
        _activationQueued = NO;
        _objective.stringValue = @"Esperando confirmación…";
        _objective.textColor = muted();
        [self sendCommand:[NSString stringWithFormat:@"ACTIVATE %@", _session] joining:NO];
        return;
    }
    const int x = (_keys.contains(2) || _keys.contains(124)) - (_keys.contains(0) || _keys.contains(123));
    const int z = (_keys.contains(1) || _keys.contains(125)) - (_keys.contains(13) || _keys.contains(126));
    if (x || z) {
        NSString *command = [NSString stringWithFormat:@"MOVE %@ %d %d", _session, x, z];
        [self sendCommand:command joining:NO];
    }
}

- (void)sendCommand:(NSString *)command joining:(BOOL)joining {
    _requestPending = YES;
    dispatch_async(_network, ^{
        NSDictionary *view = requestWorld(command);
        dispatch_async(dispatch_get_main_queue(), ^{
            self->_requestPending = NO;
            [self showView:view joining:joining];
        });
    });
}

- (void)showView:(NSDictionary *)view joining:(BOOL)joining {
    NSString *status = view[@"status"];
    if (!view || [status isEqualToString:@"reconnect"]) {
        _connected = NO;
        _objective.stringValue = @"Conexión interrumpida · R para volver";
        _objective.textColor = amber();
        return;
    }
    if ([status isEqualToString:@"save_failed"]) {
        _objective.stringValue = @"Guardado pendiente · E para reintentar";
        _objective.textColor = amber();
        return;
    }
    _connected = YES;
    _session = view[@"session"];
    const float x = [view[@"x"] floatValue];
    const float z = [view[@"z"] floatValue];
    _near = [view[@"near"] boolValue];
    _restored = [view[@"event"] isKindOfClass:NSString.class];
    if (joining) {
        [_renderer placePlayerAtX:x z:z];
    } else {
        [_renderer movePlayerToX:x z:z];
    }
    [_renderer setBeaconRestored:_restored];
    _history.stringValue = _restored ? @"Baliza reactivada" : @"Sin registros";
    _history.textColor = _restored ? accent() : muted();
    _objective.textColor = _restored || _near ? accent() : muted();
    if (_restored) {
        _objective.stringValue = @"✓ Baliza operativa";
    } else if ([status isEqualToString:@"out_of_range"]) {
        _objective.stringValue = @"Fuera de alcance · acércate";
        _objective.textColor = amber();
    } else {
        _objective.stringValue = _near ? @"E · Activar baliza" : @"Acércate a la baliza";
    }
}
@end

int main() {
    @autoreleasepool {
        NSApplication *app = NSApplication.sharedApplication;
        [app setActivationPolicy:NSApplicationActivationPolicyRegular];
        VoidGame *game = [VoidGame new];
        app.delegate = game;
        [app run];
    }
}
