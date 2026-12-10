# The Void

The Void es un juego original de ciencia ficción 2D con vista desde arriba y un mundo online. Su historia en línea comienza con el lanzamiento y avanza con la participación de los jugadores. El Viejo Imperio está en declive y la República Ascendente, nacida en un planeta, se expande. Ambas potencias son humanas. El horizonte de operación es de unos diez años reales.

Destiny y Anthem son referencias de experiencia. The Void tendrá PvP y su historia avanzará a través de distintos modos de juego. La exploración y las reglas que determinan cómo contribuye cada modo siguen en definición.

La primera prueba local ya tiene un cliente 2D para macOS y un servidor Rust. Consulta [cómo ejecutarla](../README.md) y [qué quedó verificado](foundation/online-world/implementation.md).

## Arquitectura

| Propuesta | Qué permite revisar | Estado |
| --- | --- | --- |
| [Motor propio y mundo persistente](foundation/online-world/architecture.md) | Cómo una acción del jugador produce una consecuencia que el mundo conserva | Borrador con decisiones abiertas |

## Design system

| Especificación | Qué permite revisar | Estado |
| --- | --- | --- |
| [Interfaz de la primera misión](features/game-design-system/spec.md) | Cómo el jugador entiende el objetivo, su resultado y la historia que deja | Borrador con decisiones abiertas |

## Orden de trabajo

El [roadmap](roadmap.md) empieza por el menú de selección y creación de personaje. Las [tareas de fundación](foundation/online-world/tasks.md) detallan la prueba de la baliza.

Las cuatro Marcas de personaje son Llama, Velo, Esencia y Abismo. La creación guarda la Marca elegida junto con el nombre y la apariencia.

## Fuentes

- Perspectiva, mundo online, horizonte y facciones en [Crear pixel art](https://chatgpt.com/c/6b1442ec-1964-83e9-9d38-189c6bd132b1).
- Nombre del proyecto y elección del motor propio desde el inicio en el chat de planificación actual.
- PvP y avance de la historia mediante distintos modos, confirmados en este chat. Exploración pendiente de diseño.
