# Roadmap de The Void

The Void será un juego de ciencia ficción 2D con vista desde arriba, PvP y una historia que avanza a través de distintos modos. Anthem es una referencia para la movilidad y las armaduras. Destiny orienta la variedad de actividades. El conflicto entre el Viejo Imperio y la República Ascendente da a esas actividades una historia común.

## Punto de partida

Ya existe una escena para macOS con motor propio en C++, sprites 2D y vista desde arriba y servidor Rust para una sesión local. La misión de la baliza tiene HUD e historial. Se comprobó el guardado en el servidor. Queda por verificar el recorrido completo con los controles en pantalla. [Registro de implementación](foundation/online-world/implementation.md)

## Etapas

| Etapa | Qué se construye | Listo cuando |
| --- | --- | --- |
| **0. Crear el menú de personajes** · Prioridad actual | Crear un personaje con nombre, una de cuatro Marcas y apariencia. Guardarlo y seleccionarlo desde el menú de inicio | Puedes crear un personaje con su Marca, cerrar el juego, volver a abrirlo y seleccionarlo |
| **1. Cerrar la prueba de la baliza** · En curso | Afinar movimiento en cuatro direcciones y lectura de los sprites. Confirmar que el objetivo se entiende, que la interacción responde y que el historial se recupera | Una persona abre la partida, llega a la baliza, la activa y vuelve a entrar. Ve el mismo resultado tras reiniciar el servidor |
| **2. Hacer una misión PvE completa** · Próxima | Una zona pequeña, un arma, un tipo de enemigo, daño, derrota y reintento. Dar a la baliza una razón para importarle a una de las facciones. Extender el HUD con objetivo, amenaza y resultado | Una persona entiende qué debe hacer, resuelve un encuentro, termina la misión y reconoce qué cambió. Si pierde, puede reintentar |
| **3. Jugar juntos en el mismo mundo** | Pasar de una sesión local a dos clientes con el servidor validando posiciones, daño y objetivos. Probar primero la misma misión en cooperativo | Dos jugadores ven el mismo encuentro y resultado. Si uno se desconecta y vuelve, recupera el estado correcto y el objetivo queda registrado una sola vez |
| **4. Probar el primer PvP** | Elegir un formato y usar una arena, un objetivo y el combate ya probado. La captura de una estación es una candidata. Diseñar resultado, reaparición y salida a mitad de partida | Dos lados pueden iniciar, disputar y cerrar una partida. Ambos reciben el mismo resultado, incluso si hay una desconexión |
| **5. Hacer que los modos escriban la historia** | Probar un arco corto que conecta una misión y un evento PvP. Definir qué resultados cuentan, a quién afectan y cómo se explica su origen en el historial. Incorporar exploración si su prueba de diseño se aprueba | Una persona que llega después puede ver la consecuencia, leer cómo ocurrió y jugar en el mundo que quedó tras el evento |
| **6. Abrir una alfa cerrada** | Preparar acceso para un grupo invitado, despliegue, seguimiento de fallos, moderación, copias de seguridad y restauración. Probar cuánto cuesta producir y publicar otro arco | El grupo puede completar un arco en una instalación compartida. Se publica otro arco, se recupera un guardado de prueba y los hechos previos siguen siendo legibles |
| **7. Preparar lanzamiento y operación** | Acordar capacidad inicial, mantenimiento, cadencia de contenido, reglas de avance y condiciones del desenlace para el horizonte de unos diez años | Hay un plan operativo con responsables y recursos, una restauración ensayada y un procedimiento para evolucionar el mundo sin perder su historia |

## Decisiones que cambian el roadmap

- **Exploración.** Probar un solo descubrimiento, por ejemplo una señal que revela una ruta. Decidir si el descubrimiento permite hacer algo nuevo y si merece un modo propio. Esta prueba puede realizarse después de la primera misión PvE sin aplazar el cooperativo ni el primer PvP.
- **Vuelo.** Si quieres que el vuelo también defina The Void, probar despegue, control en el aire y aterrizaje en una escena pequeña antes de diseñar zonas enteras alrededor de él.
- **Alcance narrativo.** La primera baliza puede quedar en el historial de una sesión. Antes del primer arco compartido hay que decidir qué resultados afectan al jugador, al grupo, a una facción o a todo el mundo.
- **Plataforma.** macOS es la plataforma de prueba actual. La plataforma de lanzamiento y la participación simultánea prevista se deciden con evidencia del prototipo y la alfa.

## Primer arco candidato

Una misión recupera una estación de comunicaciones. Un evento PvP determina qué facción conserva el acceso. Si se aprueba la exploración, puede aportar el descubrimiento previo de la ruta. El siguiente capítulo muestra la estación bajo control de la facción ganadora y explica el cambio a quien llega más tarde.

## Primer trabajo para pasar a SpecDD

1. **Crear el menú de selección y creación de personaje.** Revisar sus dos pantallas y el guardado local.
2. **Verificar los controles y la reentrada del prototipo.** Registrar un recorrido desde partida nueva, activar la baliza, reiniciar y confirmar el historial en pantalla.
3. **Definir el primer encuentro PvE.** Acordar su objetivo, el enemigo, qué cuenta como éxito y cuándo se puede reintentar.

El orden es una propuesta por hitos. Las estimaciones pueden salir de cuánto toma cerrar el primer encuentro y del trabajo real para admitir dos clientes. El horizonte de diez años corresponde a la operación del juego.

[Arquitectura](foundation/online-world/architecture.md) · [Tareas de fundación](foundation/online-world/tasks.md) · [Design system](features/game-design-system/spec.md)
