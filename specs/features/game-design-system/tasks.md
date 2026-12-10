# Tareas del design system

[Especificación](spec.md) · [Plan](plan.md)

## Resumen

| Tarea | Depende de | Situación |
| --- | --- | --- |
| Dibujar el recorrido de interfaz de la primera misión | Misión y perfil inicial de pantalla | En espera |
| Aprobar los tokens y las variantes de facción | Recorrido de interfaz | En espera |
| Construir y verificar los componentes en el motor propio | Tokens, escena y contrato de misión | En espera |
| Validar la interfaz con el mundo persistente | Misión integrada | En espera |

---

## Detalles técnicos

| ID y tarea | Depende de | Bloqueos y condiciones de entrada | Área, límites y salida | Conclusión y validación futura |
| --- | --- | --- | --- | --- |
| T-DS-001. Dibujar el recorrido de interfaz de la primera misión | [] | Q-DS-001 y Q-DS-002. Requiere T-001 y T-002 de la [fundación](../../foundation/online-world/tasks.md) | Diseño de interfaz. Recorrido esquemático con HUD, aviso, estados y registro. Usa una escena representativa y el control acordado | Revisar éxito, rechazo, reconexión y retorno. Habilita AC-DS-001 a AC-DS-004 |
| T-DS-002. Aprobar los tokens y las variantes de facción | [T-DS-001] | Dirección visual Q-DS-003, aprobada al comparar ambas variantes | Diseño visual. Valores de tokens, reglas y dos muestras de una misma pieza. Mantener el comportamiento definido en el recorrido | Revisar estado, jerarquía y tema común en ambas muestras. Cubre el diseño de AC-DS-004 y AC-DS-005 |
| T-DS-003. Construir y verificar los componentes en el motor propio | [T-DS-002] | Motor y escena en T-003 de la fundación y contrato de misión en T-004 | Interfaz del cliente. Componentes, traducción de la vista de misión y temas. Usar estados preparados para validar legibilidad y comportamiento | Ejecutar los componentes en la escena de prueba. Demostrar AC-DS-001, AC-DS-004 y AC-DS-005 y preparar casos para AC-DS-002 y AC-DS-003 |
| T-DS-004. Validar la interfaz con el mundo persistente | [T-DS-003] | Requiere T-005 de la fundación, que integra la escena, el servidor y los componentes | Verificación del recorrido online. Registrar diferencias entre el resultado guardado y lo que se muestra | Verificar AC-DS-001 a AC-DS-005 en el recorrido integrado, con atención a pérdida de respuesta y reentrada |

Orden base. T-DS-001 → T-DS-002 → T-DS-003 → T-DS-004, con las dependencias cruzadas en la tabla. Las muestras visuales se pueden discutir durante la definición de la misión. El orden de implementación reserva la integración para cuando el motor, los componentes y el contrato se puedan probar juntos.

Para una eventual delegación, entregar la ficha de misión, la especificación, la vista de misión y el perfil inicial de pantalla. Pedir los cambios dentro del área asignada, una muestra por estado, evidencia de verificación y bloqueos.

Borrador de planificación concluido con decisiones abiertas. Implementación pendiente.
