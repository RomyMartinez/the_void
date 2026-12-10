# Tareas de fundación

[Arquitectura](architecture.md) · [Plan](plan.md)

## Resumen

| Tarea | Depende de | Situación |
| --- | --- | --- |
| Definir la primera misión y su consecuencia | — | Baliza implementada como prueba local. Decisión narrativa pendiente |
| Fijar el alcance técnico del motor propio | — | C++ y AppKit para el cliente 2D de macOS, Rust para el servidor local |
| Hacer jugable la escena de prueba | Misión y alcance del motor | Escena renderizada. Verificación parcial |
| Conservar el resultado y el historial de la misión | Misión y alcance del motor | Persistencia local comprobada. Revisiones de contenido pendientes |
| Integrar y verificar la misión de punta a punta | Escena, persistencia e interfaz | Arranque integrado y pruebas del servidor comprobados. Recorrido en pantalla pendiente |
| Diseñar la contribución de los modos a la historia | Misión integrada | Pendiente de decisiones sobre PvP y exploración |

---

## Detalles técnicos

| ID y tarea | Depende de | Bloqueos y condiciones de entrada | Área, límites y salida | Conclusión y validación futura |
| --- | --- | --- | --- | --- |
| T-001. Definir la primera misión y su consecuencia | [] | Resolver la misión (Q-001) con Romy. Leer la propuesta del plan y el contexto de las dos potencias | Diseño de juego y narrativa. Ficha de misión con interacción, regla, cambio visible, visibilidad y comportamiento ante repetición | Recorrer los casos de éxito, rechazo y regreso. Habilita las pruebas de escena, persistencia e interfaz |
| T-002. Fijar el alcance técnico del motor propio | [] | Resolver plataforma y controles de Q-002 con Romy. Leer responsabilidades y alternativas de arquitectura | Motor y herramientas. Decisión sobre plataforma, lenguajes, bibliotecas y capacidades mínimas. Registrar condiciones para la compilación local | Documentar la elección y una verificación reproducible de arranque. Habilita T-003 y T-004 |
| T-003. Hacer jugable la escena de prueba | [T-001, T-002] | Ficha aprobada y entorno elegido | Motor y cliente. Escena, personaje, sprites y una interacción. Respetar la frontera con reglas y persistencia | Jugar la escena compilada y activar la interacción (AC-001) |
| T-004. Conservar el resultado y el historial de la misión | [T-001, T-002] | Ficha de misión y plataforma aprobadas. Fijar el contrato antes de conectar el cliente | Servidor, reglas, contrato y contenido. Una escritura de estado, historial y deduplicación. Documentar cómo ejecutar la prueba | Pasar casos de repetición, reinicio, rechazo, fallo, reconexión y cambio de versión de contenido (AC-002 a AC-004) |
| T-005. Integrar y verificar la misión de punta a punta | [T-003, T-004] | Hito de interfaz del [design system, T-DS-003](../../features/game-design-system/tasks.md). Resultado e historial disponibles para el cliente | Integración de cliente y servidor. Conectar la escena y la interfaz al contrato revisado y guardar evidencia del recorrido | Completar la misión, reiniciar servidor, reconectar y constatar el mismo resultado en la interfaz y el historial (AC-001 a AC-004) |
| T-006. Diseñar la contribución de los modos a la historia | [T-005] | Decidir formato de PvP y papel de la exploración (Q-004). Leer el apartado de modos de la arquitectura y revisar el resultado de la misión integrada | Diseño de juego y narrativa. Fichas de actividades con resultado, condición de avance narrativo y alcance. Referencia para futuras especificaciones de cada modo | Recorrer un resultado con consecuencia narrativa y otro que queda dentro de su modo. Definir cómo se verifica que un reintento conserve un solo hecho |

Orden base. T-001 → T-002 → T-003 → T-004 → T-005 → T-006, con el hito de interfaz antes de la integración. T-003 y T-004 comparten el contrato y el estado del entorno inicial. Mantener el orden de ejecución hasta que se puedan verificar ambos componentes por separado con un contrato acordado.

Para una eventual delegación, entregar la ficha de misión, los contratos relevantes y las secciones vinculadas del plan. Pedir como retorno los cambios, casos comprobados, evidencia y bloqueos. La región de edición de cada tarea figura en su área y límites.

El [registro de la primera implementación](implementation.md) reúne los resultados y las verificaciones pendientes.
