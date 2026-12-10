# Plan de fundación

[Borrador de arquitectura](architecture.md) · [Tareas](tasks.md)

## Resumen de etapas

1. Elegir la misión y acordar qué cambio va a recordar el mundo.
2. Decidir en qué plataforma correrá la prueba y fijar el alcance del motor propio.
3. Recorrer la escena 2D con vista desde arriba y activar el objetivo.
4. Guardar su consecuencia y recuperarla al volver a entrar.
5. Integrar la interfaz y revisar qué se aprendió antes de ampliar el juego.
6. Diseñar cómo contribuyen el PvP y una posible actividad de exploración a la historia a partir de lo aprendido.

### Primera misión candidata

Una baliza está fuera de servicio. El jugador llega hasta ella y la activa. El mundo registra que volvió a operar y la misión muestra ese hecho al volver a entrar. El escenario concreto, quién controla la baliza y si el cambio es individual o compartido siguen abiertos. Esta propuesta aprovecha un cambio visible y un registro sencillo para probar la arquitectura y el design system con el mismo recorrido.

---

## Detalles técnicos

| Etapa | Entrada | Resultado que permite avanzar | Verificación futura |
| --- | --- | --- | --- |
| Misión | Premisa humana de las dos potencias y visión online | Ficha con interacción, condición válida, contexto narrativo, consecuencia, visibilidad y casos de repetición. Resuelve la decisión de misión (Q-001) | Revisar el recorrido, el rechazo y la reconexión sobre el papel |
| Motor | Ficha de misión y plataforma inicial | Decisión sobre lenguajes, herramientas, bibliotecas, plataforma y límite del motor. Resuelve la definición técnica (Q-002) | Revisar cómo se desarrolla, ejecuta y depura en la plataforma elegida |
| Escena | Contrato de sprites, entrada y escena | Una escena abre, el personaje se desplaza y puede interactuar en 2D con vista desde arriba | Recorrido de movimiento e interacción (AC-001) |
| Mundo y servidor | Semántica de misión, versión de contenido y contrato cliente-servidor | Un resultado persiste y se recupera junto con su hecho histórico | Integración con reintento, dos sesiones compitiendo según la regla aprobada, reinicio, rechazo, fallo de guardado y respuesta perdida (AC-002, AC-003, AC-004) |
| Integración | Cliente, servidor y [design system](../../features/game-design-system/spec.md) | La misión se puede seguir y el resultado visible coincide con el mundo persistido | Recorrido en el cliente con conexión normal y reconexión. Revisar además una nueva versión del contenido (AC-001 a AC-004) |
| Modos y narrativa | Flujo de misión probado y decisión de diseño de modos (Q-004) | Ficha por modo con objetivo, resultado del modo, posible repercusión narrativa y a quién afecta | Revisar un resultado que aporta a la historia, uno que queda dentro del modo y un reintento que conserva un solo hecho |

### Orden de integración y recuperación

El cliente puede probar el movimiento y la interacción con una respuesta local antes de conectar el servidor. La prueba de persistencia usa un entorno de desarrollo recreable. Ante un fallo, se registra qué acción y qué versión de contenido lo provocaron y se repite el caso antes de ampliar el recorrido. Las pruebas que impliquen reiniciar o provocar fallos de escritura se reservan al entorno de prueba.

Las primeras verificaciones son propuestas. La carpeta inicial no tenía comandos ni suites de prueba. Los comandos reproducibles para compilar, iniciar el entorno y verificar cada caso forman parte de la implementación futura.

### Mantenimiento de historia y operación

Antes de publicar cambios de misión, revisar juntos la condición del mundo, el texto visible y el efecto en hechos históricos. Registrar la decisión narrativa junto a la versión de contenido que la implementa. El reinicio de la prueba verifica recuperación básica. Una operación de diez años requerirá revisar por separado evolución de datos, restauración, compatibilidad entre versiones y reglas de reloj y desenlace.
