# Design system de The Void

**Estado.** Borrador con decisiones abiertas.

## Resumen

El design system empieza con lo que el jugador necesita para leer la primera misión. El objetivo, la confirmación y su registro comparten el mismo lenguaje visual. La identidad del Viejo Imperio y la República Ascendente se expresa en elementos propios de cada facción y conserva la legibilidad de los controles y estados comunes.

## Cómo funciona

```mermaid
sequenceDiagram
    actor P as Jugador
    participant G as The Void
    P->>G: Lee el objetivo y realiza la interacción
    G-->>P: Muestra que la acción está pendiente
    alt Resultado confirmado
        G-->>P: Muestra el cambio y lo registra en el historial
    else Acción rechazada o conexión interrumpida
        G-->>P: Explica el estado y conserva el último resultado confirmado
    end
    P->>G: Vuelve a entrar y consulta la misión
    G-->>P: Muestra el estado y el historial guardados
```

El objetivo se sigue durante la partida. El historial permite releer su consecuencia cuando ya pasó la confirmación en pantalla.

## Listo cuando

- Puedes distinguir el objetivo activo, la interacción pendiente, el resultado confirmado y un problema de conexión.
- Puedes entender cada estado con el texto o la forma del control, incluso si el color se pierde sobre la escena.
- La confirmación y el historial describen el mismo hecho antes y después de volver a entrar.
- Las dos identidades de facción se aplican a la misma pieza sin cambiar cómo se lee o se usa.

## Qué falta decidir

- Qué misión y contexto de facción se presentan en la prueba.
- En qué pantalla, resolución, escala e idioma se revisarán las composiciones y cuáles serán los controles.
- Qué dirección visual se aprueba para cada facción después de ver ambas aplicadas a la misma interfaz.

---

## Detalles técnicos

### Alcance y fuentes

La petición confirma un design system para un juego 2D con vista desde arriba. El alcance inicial de interfaz de misión y las reglas que siguen son propuestas de esta planificación. Las facciones humanas y sus trayectorias provienen del chat [Crear pixel art](https://chatgpt.com/c/6b1442ec-1964-83e9-9d38-189c6bd132b1). La carpeta inicial no contenía capturas, interfaz ni una biblioteca visual.

### Requisitos y aceptación

| ID | Requisito propuesto | Criterio de aceptación propuesto |
| --- | --- | --- |
| RF-DS-001 | El HUD presenta el objetivo actual y un aviso contextual para la interacción disponible | AC-DS-001. En la escena de prueba, el jugador identifica qué hacer y qué control usar. Al salir de alcance, el aviso contextual deja de ofrecer el control |
| RF-DS-002 | La interfaz diferencia lo pendiente, lo confirmado, lo rechazado y la conexión interrumpida | AC-DS-002. Al probar cada variante, la confirmación aparece solo cuando el resultado está guardado. Con respuesta perdida, la interfaz mantiene lo confirmado y reconcilia al reconectar |
| RF-DS-003 | El historial muestra el hecho de misión confirmado y se puede consultar tras volver a entrar | AC-DS-003. La vista recuperada y la confirmación original describen el mismo hecho. La interfaz no duplica su entrada cuando llega dos veces |
| RNF-DS-001 | Los estados tienen texto y una señal visual. El HUD deja visible la zona de interacción y se adapta a las condiciones de pantalla acordadas | AC-DS-004. Revisar el HUD sobre fondos claros y oscuros, en escala de grises y en las resoluciones acordadas. Las etiquetas se leen y el jugador distingue el objetivo y la interacción |
| RNF-DS-002 | La interfaz común usa tokens semánticos y las facciones usan identidades visuales aplicadas a los mismos componentes | AC-DS-005. La comparación de la misma pieza en ambas variantes muestra identidades diferenciables con iguales roles, orden de lectura y comportamiento. Los estilos comunes se trazan a sus tokens |

### Componentes y estados iniciales

| Componente | Función | Estados y límites |
| --- | --- | --- |
| Objetivo activo | Muestra la tarea de la escena y su estado actual | Activo, completado. Antes de recibir el estado, puede indicar que lo está consultando |
| Aviso de interacción | Nombra la acción local y presenta el control de entrada | Disponible, pendiente u oculto cuando no aplica. El texto refleja el control de la configuración elegida |
| Confirmación de misión | Comunica el cambio que acaba de quedar registrado | Confirmado. Es temporal y el mismo hecho se puede consultar en el historial |
| Aviso de estado de la acción | Explica rechazo o pérdida de conexión | Rechazado, conexión interrumpida, consultando resultado. La ayuda para continuar responde a lo que el servidor puede confirmar |
| Registro de misión | Conserva título y descripción del hecho para consultarlo después | Consultando, vacío, hecho disponible, consulta interrumpida. Al restablecer conexión, actualiza la vista confirmada |
| Identificación de facción | Identifica a quién pertenece el contenido | Nombre, emblema y tratamiento visual cuando el contenido identifica una facción. La interfaz común admite contenido sin facción |

### Fundamentos propuestos

| Familia | Roles iniciales | Regla de uso |
| --- | --- | --- |
| Color | Fondo de panel, texto principal y secundario, borde, foco, pendiente, confirmado, problema | Identidades de facción en acentos y ornamentos. Los roles de estado conservan su sentido en ambas variantes |
| Tipografía | Objetivo, texto de interfaz, indicador de control, título y descripción del hecho | Jerarquía por tamaño y peso. Ajustar saltos de línea, longitud y escala sobre la escena de prueba |
| Espaciado | Margen seguro, separación de grupos, relleno de panel y distancia entre etiqueta e icono | El margen y el área activa se prueban en la pantalla objetivo. La zona de interacción queda libre del HUD |
| Iconografía | Interacción, estado de misión, conexión y emblema | Los iconos de estado se acompañan de texto. Los emblemas tienen nombre en las piezas donde identifican una facción |
| Movimiento | Aparición de aviso, confirmación y cambio de estado | El contenido sigue legible en una versión estática. El resultado permanece accesible desde el historial |

### Dirección visual candidata

| Pieza | Viejo Imperio | República Ascendente |
| --- | --- | --- |
| Identificación de misión o facción | Carbón, bronce apagado, composición axial y marcos que sugieren placas heredadas | Grafito frío, azul hielo, marcos abiertos y marcas inspiradas en instrumentación |
| HUD y registro | Base común con emblema, rótulo y acento del Imperio | Misma base con emblema, rótulo y acento republicanos |

Probar ambos tratamientos en la misma pieza, sobre una captura o escena representativa. Validar primero la legibilidad y luego ajustar color, tipografía y detalle. Los nombres de trabajo, emblemas, valores de tokens y recursos gráficos quedan sujetos a revisión artística.

### Decisiones y límites

| ID | Resolución | Impacto |
| --- | --- | --- |
| Q-DS-001 | Romy confirma la misión, la facción visible y el alcance del cambio en la [fundación](../../foundation/online-world/architecture.md) | Bloquea texto y estados concretos del recorrido |
| Q-DS-002 | Romy confirma el perfil de pantalla, escala, idioma y controles junto con la plataforma inicial | Bloquea la validación final de legibilidad y la leyenda de interacción |
| Q-DS-003 | Romy revisa las dos variantes aplicadas y aprueba los roles y la dirección visual | Bloquea la aplicación definitiva de los tokens |

El alcance propuesto cubre HUD, avisos e historial de una misión. Inventario, mapa galáctico, menús generales e interfaz para otras modalidades se podrán especificar cuando sus flujos existan. Las herramientas de diseño y la entrega de arte definitivo siguen abiertas.

Para futuras interfaces de modo, proponemos reutilizar la señal de resultado confirmado y la entrada del historial. Cuando una actividad tenga una consecuencia narrativa, la interfaz indicará qué cambió y a quién afecta. El marcador de PvP y las señales de descubrimiento se definirán con sus respectivos flujos. [Modos de juego y avance de la historia](../../foundation/online-world/architecture.md#modos-de-juego-y-avance-de-la-historia)
