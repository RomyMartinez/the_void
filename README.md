# The Void

Prototipo para macOS de The Void, un juego 2D de ciencia ficción con vista desde arriba.

## Jugar

Desde la raíz del proyecto, con las herramientas de Xcode y Cargo instalados:

```sh
make run
```

El comando compila el juego, arranca el servidor en `127.0.0.1:4766` y abre la aplicación. Cierra la ventana para detener la partida y el servidor.

Pulsa **Iniciar** en el menú y elige entre **Llama, Velo, Esencia y Abismo**. Pulsa **Continuar** para abrir **Crear personaje**. Allí puedes elegir un rol, probar los colores del atuendo y guardar el personaje con su nombre, Marca, rol y color. **Volver** te lleva al paso anterior.

El prototipo de la baliza conserva los siguientes controles y queda fuera del recorrido de creación:

- **WASD o flechas** para moverte en cuatro direcciones. Desde el punto de inicio, avanza con **W** o **↑** hasta que aparezca el aviso de interacción.
- **E** para activar la baliza cuando estés cerca.
- **R** para volver a entrar y consultar el historial guardado.
- **Esc** para volver a la selección de personajes.

El guardado local se conserva en `.build/the-void.world`. Para probar la misión desde cero en un guardado nuevo, ejecuta `make run WORLD=.build/otra-partida.world` después de cerrar la partida abierta.

## Código

- [Renderizador C++](engine/Renderer.mm). Escena 2D, animación y sprites del puesto de relevo.
- [Cliente macOS](game/client/main.mm). Ventana, entrada, comunicación local y HUD. Objective-C++ conecta el código C++ con AppKit.
- [Servidor Rust](game/server/src/main.rs). Sesión local, movimiento, validación de alcance y guardado del evento.
- [Planificación](specs/README.md) y [evidencias de la primera implementación](specs/foundation/online-world/implementation.md).

Esta primera prueba usa una sola sesión local. El combate, el PvP, la exploración y las reglas de avance narrativo entre modos están pendientes.
