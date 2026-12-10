# Motor propio y mundo persistente

**Estado.** Borrador con decisiones abiertas.

## Resumen

La primera prueba propone una misión 2D en un escenario pequeño. El jugador completa un objetivo, el servidor confirma la consecuencia y el jugador vuelve a encontrarla después de salir y regresar. El motor propio empieza con las capacidades necesarias para jugar y leer esa misión.

La historia avanzará mediante distintos modos. PvP forma parte del juego. La exploración sigue en definición, al igual que la forma en que los resultados de cada modo afectan la historia.

## Hoy

La carpeta de The Void estaba vacía al comenzar esta planificación. El juego y sus decisiones hasta ahora se describían en el chat [Crear pixel art](https://chatgpt.com/c/6b1442ec-1964-83e9-9d38-189c6bd132b1).

## Cómo queda

```mermaid
flowchart LR
    Game["Cliente del juego (nuevo)"] --> Engine["Motor 2D propio (nuevo)"]
    Game --> UI["Interfaz de juego (nueva)"]
    Game --> Server["Servidor autoritativo (nuevo)"]
    Server --> World["Reglas de misión y mundo (nuevas)"]
    World --> Content["Contenido narrativo versionado (nuevo)"]
    Server --> Store["Estado e historial persistentes (nuevos)"]
```

Las flechas apuntan a la dependencia. El servidor confirma el resultado según las reglas de misión y conserva tanto el estado actual como el hecho que lo explica. El cliente usa esa confirmación para actualizar la interfaz.

## Por qué esta elección

La misma prueba permite revisar si se lee y se juega bien con la vista desde arriba y si las acciones tienen continuidad en el mundo. Proponemos un servidor modular en un solo proceso para la prueba. La misión permite comprobar sus fronteras antes de asumir el coste de desplegar varios servicios.

## Listo cuando

- Puedes recorrer la escena y operar el objetivo con la vista desde arriba.
- El servidor registra una sola consecuencia aunque la solicitud se repita, y el jugador la ve después de volver a entrar.
- Puedes localizar el contenido narrativo que define la misión y el hecho que produjo esa partida.

## Qué falta decidir

- Qué hace el jugador en la misión y qué cambio ve en el mundo.
- En qué plataforma se hará la primera prueba y qué lenguajes y dependencias necesita el motor.
- Qué formato tendrá el PvP, qué se podrá descubrir jugando y qué resultados de cada modo podrán avanzar la historia.
- Cómo se mide el tiempo del mundo desde el lanzamiento y en qué condiciones termina. Esta decisión puede esperar a después de la prueba.

---

## Detalles técnicos

### Estado y procedencia

| Hallazgo | Estado | Evidencia |
| --- | --- | --- |
| Juego 2D con vista desde arriba | Confirmado | Elección del usuario al pedir la conversión a 2D |
| Juego online cuyo progreso empieza al entrar en línea, con participación de jugadores durante unos diez años | Confirmado como visión | Mensaje del usuario sobre el mundo online en ese chat |
| Viejo Imperio en declive y República Ascendente de origen planetario. Ambas potencias son humanas | Confirmado | Mensaje de las dos potencias y respuesta «Humanas» en ese chat |
| Motor propio desde la primera prueba | Confirmado | Respuesta del usuario en el chat de planificación actual |
| PvP y una historia que avanza a través de distintos modos | Confirmado como dirección de producto | Aclaración del usuario en el chat de planificación actual |
| Exploración | Pendiente de diseño | Aclaración del usuario en el chat de planificación actual |
| C++ para cliente y Rust para servidor | Alternativa discutida | El usuario acepta explorar ambos lenguajes. La asignación, bibliotecas y compatibilidad siguen en evaluación |
| Código, repositorio Git, manifiestos, reglas de proyecto y arquitectura implementada | Carpeta inicial vacía | Inventario de la raíz y revisión de instrucciones aplicables en sus directorios superiores |

Destiny y Anthem orientan la experiencia. La estética de cada facción, el canon detallado, el Lumen y las mecánicas concretas requieren su propia decisión.

### Modos de juego y avance de la historia

```mermaid
flowchart LR
    M["Misión candidata"] --> R["Resultados validados"]
    P["PvP confirmado<br/>Formato abierto"] --> R
    E["Exploración por definir"] -.-> R
    R --> N["Reglas narrativas propuestas<br/>Deciden si el resultado cuenta y a quién afecta"]
    N --> H["Estado del mundo e historial"]
```

Propuesta de arquitectura. Cada modo valida sus acciones y entrega un resultado identificable al servidor. Las reglas narrativas determinan si el resultado queda como progreso del modo o si también cambia el mundo. El servidor conserva la escritura de toda consecuencia narrativa. La baliza permite probar este recorrido con una sola actividad.

Un ejemplo para discutir sería reactivar una baliza en una misión, que la exploración revele una ruta y que una competición PvP autorizada decida quién controla esa ruta. Cuándo se activa ese evento, qué se disputa y quién puede ver la consecuencia son decisiones abiertas.

### Objetivos y aceptación propuesta

| Objetivo | Criterio de aceptación | Verificación futura |
| --- | --- | --- |
| OBJ-001. Jugar una escena con motor propio | AC-001. En la plataforma acordada, el jugador mueve al personaje en cuatro direcciones y usa la interacción de la misión | Recorrido en el cliente compilado |
| OBJ-002. Conservar el resultado de una misión | AC-002. Una acción aceptada cambia el estado y deja un único hecho. Reintentar la misma acción, reiniciar el servidor y volver a entrar conserva el resultado | Prueba de integración con reintento, reinicio y reconexión |
| OBJ-002. Conservar el resultado de una misión | AC-003. Ante rechazo, fallo de guardado o respuesta perdida, el cliente conserva el último estado confirmado. Si desconoce el resultado de la acción, lo reconcilia al reconectar | Prueba de integración con rechazo, fallo de escritura y respuesta perdida después del guardado |
| OBJ-003. Mantener historia y software juntos | AC-004. El hecho persistido identifica la versión de contenido que definió la misión. Editar el contenido para futuras misiones conserva el hecho anterior | Leer el hecho antes y después de publicar una revisión de contenido |

### Decisiones y alternativas

| ID | Elección | Estado y motivo |
| --- | --- | --- |
| D-001 | Motor propio desde la primera prueba | Confirmado por el usuario. La plataforma y las bibliotecas son decisiones de implementación abiertas |
| D-002 | Servidor autoritativo con módulos internos de misión, mundo y persistencia | Propuesta. Permite confirmar estado e historial juntos y desplegar una unidad. Servicios separados requerirían coordinar fallos y escrituras entre procesos. Reevaluar si las cargas o la operación aportan evidencia para separarlos |
| D-003 | Comparar una herramienta de compilación y un lenguaje compartidos con la división C++ para el cliente y Rust para el servidor | Abierta. La segunda opción requiere dos flujos de compilación y un contrato de red probado por ambos lados. Comparar arranque en la plataforma objetivo, edición de la escena, depuración, pruebas y mantenimiento |
| D-004 | Guardar estado actual y hechos relevantes de la misión en una misma operación de persistencia | Propuesta. El estado actual permite cargar el mundo y el historial explica lo ocurrido. Reconstruir todo el estado mediante eventos sería otra opción si aparecen necesidades concretas de reproducción o auditoría |
| D-005 | Separar el contenido narrativo versionado de los hechos que producen los jugadores | Propuesta. Permite editar futuras misiones, mantener referencias históricas y revisar cambios de canon junto con su efecto en la interfaz |
| D-006 | Compartir las reglas de avance narrativo y el registro de consecuencias entre modos | Propuesta. Cada modo conserva sus reglas de juego. El servidor aplica las condiciones de avance y guarda el origen de la consecuencia cuando corresponda |

### Componentes y dependencias

Árbol lógico propuesto. La plataforma y las herramientas acordadas determinan los directorios y formatos definitivos.

```text
engine/         # Ventana, entrada, render 2D, recursos y utilidades de escena
game/client/    # Cámara, representación del mundo, entrada de juego e interfaz
game/server/    # Sesiones, validación y coordinación de escrituras
game/world/     # Reglas de misión y cambios de estado del mundo
content/        # Canon, contenido de misión y versiones de publicación
contracts/      # Contrato cliente-servidor y casos de compatibilidad
```

El motor ofrece capacidades técnicas al cliente. Cámara, juego e interfaz se componen en el cliente. Las reglas del mundo consumen contenido y reciben acciones ya asociadas a una sesión por el servidor. Las reglas devuelven un resultado propuesto al servidor, que es responsable de aplicar el cambio y escribirlo. El cliente presenta una vista recibida y envía intenciones por el contrato, con una capa de renderizado de interfaz que use el motor.

| Contrato propuesto | Productor y consumidor | Garantía y casos de fallo |
| --- | --- | --- |
| Intención de interacción | Cliente → servidor | Asociada a una sesión autorizada y a una clave estable para reintentos. El servidor valida permisos de juego, objetivo y estado actual. Una acción repetida devuelve su resultado previo. La misma clave con una intención distinta se rechaza |
| Resultado de misión y vista del mundo | Servidor → cliente | Éxito solo tras el guardado. Rechazo explícito o estado desconocido cuando se pierde la respuesta. Al reconectar, el cliente consulta el estado confirmado y restablece su vista. El contrato debe detectar versiones incompatibles |
| Cambio persistente | Reglas → servidor → almacenamiento | El servidor es el único escritor. El cambio del estado, el hecho histórico y el registro necesario para deduplicar se confirman juntos. Un fallo antes de confirmar mantiene el estado anterior. Cambios simultáneos sobre el mismo objetivo se resuelven según las reglas de misión pendientes |
| Contenido narrativo | Contenido versionado → reglas y cliente | La misión referencia una versión publicable. El historial guarda esa referencia y un identificador estable del hecho. Revisiones futuras conservan la capacidad de interpretar los hechos previos |
| Resultado elegible para la historia | Reglas del modo → reglas narrativas del servidor | Una evaluación propuesta considera el modo de origen, la actividad validada y el alcance de su efecto. Formatos y criterios de elegibilidad pendientes de definir para cada modo |

```mermaid
sequenceDiagram
    actor P as Jugador
    participant C as Cliente (nuevo)
    participant S as Servidor (nuevo)
    participant W as Reglas de misión (nuevas)
    participant A as Estado e historial (nuevos)
    P->>C: Interactúa con el objetivo
    C->>S: Envía intención asociada a la sesión
    S->>W: Evalúa la acción y el estado actual
    W-->>S: Devuelve resultado de la evaluación
    alt Acción válida y guardado confirmado
        S->>A: Confirma estado y hecho juntos
        A-->>S: Devuelve resultado persistido
        S-->>C: Confirma consecuencia
    else Acción rechazada o guardado fallido
        S-->>C: Comunica el rechazo o el fallo
    end
    P->>C: Vuelve a entrar
    C->>S: Consulta el estado confirmado
    S->>A: Lee estado e historial
    S-->>C: Devuelve la vista persistida
```

Tras perder una respuesta, el cliente conserva el último estado confirmado y consulta el resultado al restablecer la conexión. El servidor devuelve el hecho previo si la acción ya quedó guardada.

### Decisiones abiertas y riesgos

| ID | Responsable y condición de resolución | Impacto |
| --- | --- | --- |
| Q-001 | Romy confirma primera misión, condición de éxito, consecuencia y quién puede verla. Propuesta para revisar en [el plan](plan.md) | Bloquea reglas, contenido de la misión y validación de la interfaz |
| Q-002 | Romy confirma plataforma y controles iniciales. El plan registra lenguajes, bibliotecas y alcance del motor tras compararlos en ese contexto | Bloquea cliente y servidor de la prueba |
| Q-003 | Romy define alcance del progreso colectivo, reloj narrativo y desenlace | Afecta el diseño de operación posterior. La primera misión solo necesita que su consecuencia sobreviva a la desconexión |
| Q-004 | Romy define el formato de PvP, el papel de la exploración y qué resultados de cada modo cuentan para la historia | Bloquea el diseño detallado de esos modos y sus efectos. La prueba de la baliza puede validar la base común |
| RISK-001 | El motor propio puede absorber el trabajo de preproducción | Limitar la prueba a una escena, movimiento, sprites, una interacción y la interfaz necesaria |
| RISK-002 | Revisiones de contenido pueden dejar ambiguo un hecho histórico | Guardar referencia a la versión publicada y verificar que se pueda interpretar tras una revisión |
| RISK-003 | Un reintento tras una desconexión puede aplicar dos veces el resultado | Confirmar el cambio y el registro de deduplicación juntos y probar la pérdida de respuesta posterior al guardado |

Quedan para decisiones posteriores la infraestructura de producción, cantidad de mundos, simulación en ausencia de jugadores, capacidad concurrente, política de operación a largo plazo y escala del contenido. La prueba planifica un entorno local con cliente y servidor separados. La plataforma de lanzamiento y los servicios externos siguen abiertos.
