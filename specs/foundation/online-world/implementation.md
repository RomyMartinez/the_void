# Primera implementación de The Void

## Conversión a 2D con vista desde arriba

El cliente macOS renderiza un puesto de relevo en 2D. El personaje tiene 16 fotogramas repartidos entre cuatro direcciones. El color de armadura se aplica al retrato y al sprite jugable. El servidor Rust conserva las coordenadas, la validación de la baliza y el formato del historial.

Los tres PNG se generaron con ImageGen integrado en ChatGPT. Se empaquetan como recursos de la aplicación.

Se compiló la aplicación y se renderizó la escena fuera de pantalla con el mismo renderizador. Se comprobaron los sprites visibles y el cambio de la baliza apagada a activa. Pasaron las tres pruebas de Rust. La prueba interactiva con teclado quedó pendiente por un fallo de la herramienta de control de la ventana.

- [Retrato del explorador](../../../game/client/assets/explorer-portrait.png)
- [Hoja de animación](../../../game/client/assets/explorer-atlas.png)
- [Baliza](../../../game/client/assets/relay-beacon.png)

Prompts de ImageGen

> Stylized concept, a single original full-body 2D game character sprite for The Void, transparent PNG background, intended as the larger character-selection portrait as well as visual reference for in-game sprites. Hand-crafted 32-bit pixel art in the style of polished late-1990s sci-fi game sprites, crisp individual pixels with no anti-aliased outline. Front three-quarter view facing slightly right, steady idle standing stance, entire figure including boots. Human frontier explorer in original narrow utilitarian space armor, neutral light gray armor plating easily distinguishable from dark graphite undersuit, narrow turquoise visor and two tiny teal status lights, compact life support backpack. Bold readable silhouette with chunky boots and separated legs. Center the sprite with ample empty space on all sides. Body art only. No ground, shadows, background, text, symbols, weapon, vignette, or presentation panel. Use real transparency.

> Stylized concept art, production asset for an original 2D overhead sci-fi game called The Void. Create a transparent PNG sprite atlas, square image, exactly sixteen small sprites in an accurate 4 by 4 uniform grid centered in each equal invisible cell. Orthographic view from above at a fixed steep angle, like a legible overhead 2D action game. The SAME slim human frontier explorer appears in all sixteen cells: pale-gray shell armor plates, dark graphite undersuit, compact dark life support backpack, narrow turquoise visor, chunky boots, no weapon. Rows from top to bottom: facing DOWN toward bottom edge; facing LEFT; facing RIGHT; facing UP away from viewer. Four columns from left to right: idle, walking left foot forward, walking passing pose, walking right foot forward. Ground contact at an identical relative point in each cell. Each individual sprite uses at most 58% of its cell width and 68% of its cell height, all poses have large transparent gutters and ample outer margin. Crisp hand-crafted late-1990s sci-fi pixel art; clean hard silhouette and controlled cluster shading. No scenery, ground, shadows, interface, grid lines, captions, text, logos or watermark. Actual alpha transparency everywhere outside sprites.

> Stylized concept art, production sprite for an original science-fiction overhead 2D game, The Void. A single compact radio relay beacon viewed orthographically from above at a fixed steep angle. A square beveled graphite platform, a vertical steel housing, short antenna and bright neutral off-white lamp at the very top. Color palette graphite, gunmetal, restrained neutrals. Crisp hand-crafted late-1990s sci-fi pixel art with controlled cluster shading and hard edges. Full beacon, upright, centered in a square image and occupying about 66 percent of width and height with large transparent outer margins. True transparent PNG outside the sprite. No terrain, cast shadow, backdrop, character, logo, text or user interface.

## Menú de personajes y arte

El cliente abre en la selección de personajes. La creación guarda nombre, Marca y color de armadura en el Mac. El selector carga la ficha guardada y pasa el color al personaje 3D. El arte del fondo se genera con ImageGen de ChatGPT y se incluye dentro de la aplicación. Se comprobó en macOS el formulario y la composición del fondo con el personaje. Queda por verificar el guardado después de cerrar y volver a abrir la aplicación.

[Imagen del menú](../../../game/client/assets/character-bay.png)

Prompt de ImageGen

> Stylized concept art for the right-side 3D character-preview backdrop in The Void, an original science-fiction game. A dark, quiet orbital outfitting bay with brushed graphite bulkheads, sparse pale-teal practical lighting, and a window showing the thin curved rim of a distant planet. View at human eye level with simple perspective and a subtle floor. Leave the central third low-contrast, dark and empty for a separate standing 3D character. Put architectural detail and atmospheric light near the edges. Polished cinematic game environment, near-square crop. Environment only, no characters, no interface, no text, no logo, no watermark.

## Historial del prototipo 3D

El prototipo anterior usó una cámara en perspectiva detrás del hombro y arrastre del botón derecho para cambiar el giro y la inclinación. Se observó el encuadre en macOS y se comprobó el movimiento diagonal en el servidor.

## Alcance

Prueba local para macOS con el motor propio en C++ y el servidor en Rust, lenguajes confirmados por Romy. Metal, el teclado y el guardado de archivo único son decisiones para la primera prueba. La baliza es la misión candidata del [plan](plan.md); su alcance narrativo para el mundo futuro sigue abierto.

El servidor Rust escucha en loopback y mantiene una sesión de juego. Valida los pasos de movimiento, la posición y el alcance de la interacción. La activación se guarda como un registro versionado que representa tanto el estado de la baliza como el hecho histórico. El archivo se escribe completo antes de reemplazarlo. El cliente macOS lee el resultado confirmado y representa el estado de la baliza y el historial.

## Tareas

| Tarea | Estado | Evidencia y pendiente |
| --- | --- | --- |
| T-001. Definir la primera misión y su consecuencia | Candidata implementada | Baliza interactiva con consecuencia local. Pendiente decidir su papel narrativo y visibilidad en el mundo publicado |
| T-002. Fijar el alcance técnico del motor propio | Definido para la prueba | C++20, Rust, Metal, AppKit y teclado en macOS. Plataforma de lanzamiento abierta |
| T-003. Hacer jugable la escena de prueba | Parcialmente verificada | La aplicación abre y el render 3D, la cámara y el HUD se observaron. El movimiento fue validado por TCP. El recorrido con teclado no quedó comprobado mediante el control de UI |
| T-004. Conservar el resultado y el historial de la misión | Verificada en el servidor local | Prueba por TCP de alcance, activación, reintento, reinicio y fallo de escritura. Comparación entre versiones de contenido pendiente |
| T-005. Integrar y verificar la misión de punta a punta | Parcialmente verificada | La aplicación presentó el estado inicial del servidor. Activación y reentrada verificadas por TCP. La automatización del teclado nativo agotó el tiempo antes de completar el flujo en pantalla |
| T-006. Diseñar la contribución de los modos a la historia | Pendiente | Depende de las decisiones de PvP, exploración y avance narrativo |

## Verificaciones

| Verificación | Resultado |
| --- | --- |
| Compilación y arranque mediante `make build` y `make run` | Cliente y servidor compilados. Ventana de The Void abrió en macOS con escena, HUD e historial inicial |
| `cargo test --offline --locked --manifest-path game/server/Cargo.toml --target-dir .build/test-rust` | Dos pruebas aprobadas. Cubren rechazo fuera de alcance, guardado, reintento, recuperación y fallo de escritura |
| Prueba TCP con el binario de Rust y guardados temporales | Pasó movimiento, rechazo fuera de alcance, confirmación ignorada, reintento sin duplicado, reinicio y fallo de guardado |
| Evolución y compatibilidad de versiones de contenido | El hecho de la baliza tiene versión inicial. Falta probar una revisión posterior y la compatibilidad de ambas |
