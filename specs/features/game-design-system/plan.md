# Plan del design system

[Especificación](spec.md) · [Tareas](tasks.md)

## Visión general

Primero se prueba el mismo HUD en las dos direcciones de facción. Después se implementan los componentes que necesita la misión y se comprueba su lectura en una escena del motor propio. La escena integrada consume el resultado que confirma el servidor.

```mermaid
sequenceDiagram
    actor P as Jugador
    participant U as Interfaz de misión (nueva)
    participant C as Cliente (nuevo)
    participant S as Servidor (nuevo)
    U-->>P: Muestra objetivo y control
    P->>C: Activa el control indicado
    C-->>U: Actualiza la vista a pendiente
    C->>S: Envía la intención de interacción
    alt Resultado confirmado
        S-->>C: Devuelve estado y hecho persistidos
        C-->>U: Presenta confirmación e historial
    else Rechazo o respuesta desconocida
        C-->>U: Presenta motivo o conexión interrumpida
    end
    P->>C: Vuelve a entrar
    C->>S: Solicita estado de misión e historial
    S-->>C: Devuelve estado e historial confirmados
    C-->>U: Restaura la vista
```

El cliente traduce la interacción de la escena al contrato de red y ofrece a la interfaz el estado que puede presentar. Los componentes usan los mismos tokens en los avisos y en el registro.

---

## Detalles técnicos

### Implementación propuesta

| Área | Contrato y responsabilidad | Ubicación lógica nueva |
| --- | --- | --- |
| Tokens y temas | Los componentes consultan roles semánticos. El tema de facción aporta la identificación y el acento. Un contenido sin facción usa la base común | Interfaz del cliente |
| Vista de misión | El cliente proporciona objetivo, control aplicable, estado de conexión, resultado confirmado e historial. Una confirmación sin respuesta queda pendiente hasta reconciliarse | Cliente del juego |
| Renderizado de interfaz | El motor expone dibujo, texto y entrada para la interfaz. La técnica concreta se elige y prueba en la plataforma inicial | Motor propio |
| Texto de misión | La versión de contenido determina las etiquetas y los textos del caso. La interfaz conserva una presentación legible del hecho que devuelve el servidor | Contenido del juego e interfaz del cliente |

El cliente prepara la vista de misión y la actualiza con información del servidor. La interfaz utiliza esa vista en todos sus componentes y aplica el tema al renderizar. La persistencia de hechos pertenece a la [fundación](../../foundation/online-world/architecture.md). La salida del design system se integra por el contrato de la vista y se compara contra una escena de prueba con estados preparados antes de enlazar el entorno online.

### Validación futura

| Criterio | Caso | Evidencia esperada |
| --- | --- | --- |
| AC-DS-001 | Aproximarse al objetivo, alejarse y volver al alcance | El objetivo y el control se identifican sobre la escena. El aviso contextual aparece y desaparece según el estado |
| AC-DS-002 | Enviar una acción válida, rechazar una acción y perder la respuesta tras el guardado | La confirmación corresponde al resultado guardado. El rechazo y la desconexión tienen mensajes distinguibles |
| AC-DS-003 | Consultar el registro tras volver a entrar y recibir el mismo hecho otra vez | Persiste una entrada con la misma consecuencia |
| AC-DS-004 | Revisar escenas con fondos claros y oscuros y una captura en escala de grises | Los estados siguen siendo distinguibles y la interfaz deja visible la interacción en el perfil de pantalla acordado |
| AC-DS-005 | Comparar la misma tarjeta en ambos temas y revisar los estilos | Identidades diferentes con los mismos roles y orden de lectura. Los estilos se resuelven mediante sus tokens |

La entrega visual futura registra las condiciones de revisión y un ejemplo por estado. Todavía quedan abiertos el formato de los tokens, las capacidades de texto del motor en la plataforma elegida y los recursos de identidad. Si falla la lectura sobre la escena, se revisan fondo, tipografía y ubicación antes de extender componentes.
