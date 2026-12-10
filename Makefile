APP_BUNDLE := .build/TheVoid.app
APP := $(APP_BUNDLE)/Contents/MacOS/the-void
APP_INFO := $(APP_BUNDLE)/Contents/Info.plist
ART_NAMES := character-bay.png explorer-portrait.png explorer-atlas.png relay-beacon.png
ART := $(addprefix $(APP_BUNDLE)/Contents/Resources/,$(ART_NAMES))
MENU_NAMES := fondo-campo-v2.png TheVoidDisplay.ttf TheVoidInterface.ttf
MENU := $(addprefix $(APP_BUNDLE)/Contents/Resources/,$(MENU_NAMES))
CREATION_NAMES := personalizacion-v1.png soldado-republica.png maestro-lumen-v3.png viajero-lumen-republica-v4.png explorador-de-frontera.png
CREATION := $(addprefix $(APP_BUNDLE)/Contents/Resources/,$(CREATION_NAMES))
WARRIOR := $(APP_BUNDLE)/Contents/Resources/caminante-del-umbral-v2.png
WALKER_MODEL := $(APP_BUNDLE)/Contents/Resources/caminante-tripo-h25-espalda.usdz
SERVER := .build/rust/debug/the-void-server
WORLD := .build/the-void.world
RUST_MANIFEST := game/server/Cargo.toml
CXXFLAGS := -std=c++20 -fobjc-arc -Wall -Wextra -Wno-unused-parameter -Iengine

.PHONY: build run

build: $(APP) $(APP_INFO) $(ART) $(MENU) $(CREATION) $(WARRIOR) $(WALKER_MODEL) $(SERVER)

$(APP): game/client/main.mm game/client/TitleMenu.mm game/client/TitleMenu.h game/client/CharacterMenu.mm game/client/CharacterMenu.h game/client/MarkMenu.mm game/client/MarkMenu.h game/client/MarkArt.mm game/client/MarkArt.h game/client/CharacterCreation.mm game/client/CharacterCreation.h game/client/CharacterPortrait.mm game/client/CharacterPortrait.h game/client/RelayValley.mm game/client/RelayValley.h engine/Renderer.mm engine/Renderer.h
	@mkdir -p $(dir $@)
	xcrun clang++ $(CXXFLAGS) $(filter %.mm,$^) -framework AppKit -framework QuartzCore -framework CoreText -framework SceneKit -o $@

$(APP_INFO): game/client/Info.plist
	@mkdir -p $(dir $@)
	cp $< $@

$(APP_BUNDLE)/Contents/Resources/%.png: game/client/assets/%.png
	@mkdir -p $(dir $@)
	cp $< $@

$(APP_BUNDLE)/Contents/Resources/fondo-campo-v2.png: content/menu/fondo-campo-v2.png
	@mkdir -p $(dir $@)
	cp $< $@

$(APP_BUNDLE)/Contents/Resources/%.ttf: content/typography/%.ttf
	@mkdir -p $(dir $@)
	cp $< $@

$(APP_BUNDLE)/Contents/Resources/personalizacion-v1.png: content/creacion-personaje/personalizacion-v1.png
	@mkdir -p $(dir $@)
	cp $< $@

$(APP_BUNDLE)/Contents/Resources/explorador-de-frontera.png: content/creacion-personaje/roles/viajero-variantes/explorador-de-frontera.png
	@mkdir -p $(dir $@)
	cp $< $@

$(filter-out $(addprefix $(APP_BUNDLE)/Contents/Resources/,personalizacion-v1.png explorador-de-frontera.png),$(CREATION)): $(APP_BUNDLE)/Contents/Resources/%.png: content/creacion-personaje/roles/%.png
	@mkdir -p $(dir $@)
	cp $< $@

$(WARRIOR): $(APP_BUNDLE)/Contents/Resources/%.png: content/creacion-personaje/roles/guerrero-variantes/%.png
	@mkdir -p $(dir $@)
	cp $< $@

$(WALKER_MODEL): content/creacion-personaje/modelos/caminante-tripo-h25-espalda.usdz
	@mkdir -p $(dir $@)
	cp $< $@

$(SERVER): $(RUST_MANIFEST) game/server/Cargo.lock game/server/src/main.rs
	cargo build --offline --locked --manifest-path $(RUST_MANIFEST) --target-dir .build/rust

run: build
	@$(SERVER) 127.0.0.1:4766 $(WORLD) & \
	server_pid=$$!; \
	trap 'kill "$$server_pid" 2>/dev/null || true' EXIT; \
	trap 'exit 130' INT; trap 'exit 143' TERM; \
	sleep 0.2; kill -0 "$$server_pid" || exit 1; \
	open -W $(APP_BUNDLE)
