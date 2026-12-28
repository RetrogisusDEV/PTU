# PTU

  PalaTankUtility es una utilidad ligera para Paladín Tanque en World of Warcraft (WotLK 3.3.5a), diseñada como un complemento en lugar de un reemplazo de marcos de banda o medidores completos. Su propósito es concentrar en una matriz compacta las acciones seguras y las alertas contextuales más sensibles al tiempo de reacción, control de visibilidad desde el menú contextual o comandos (/ptu, /tm).

## Situaciones de uso
  Encuentros de grupo y mazmorras (modo normal): facilita responder a caídas críticas de salud con Mano de sacrificio (incluyendo aviso CRITICO cuando hay objetivo en rango y sin reutilización), sostener mitigación con Defensa recta y frenar picos de amenaza con Mano de salvación (con toast PERDIDA cuando corresponde).

  Campos de batalla (modo BG): reorienta la matriz hacia la supervivencia y la movilidad del grupo combinando sacrificio, libertad ante restricciones de movimiento y protección, manteniendo el mismo ancho de ventana para no alterar el espacio visual.

  Gestión de interfaz y combate: permite bloquear o habilitar el arrastre, centrar la matriz y ocultar o mostrar tanto el panel como las alertas (hide/show o clic derecho fuera de combate), respetando las restricciones de InCombatLockdown().

## ¿Por qué acompaña a Omen?
  Omen resuelve la lectura macro y comparativa de amenaza frente a objetivos, pero no condensa por sí solo la ejecución dirigida sobre cada integrante del grupo ni el cruce inmediato entre amenaza, rango, reutilización y respuesta defensiva. PalaTankUtility actúa en ese tramo final: toma el contexto de amenaza (junto con salud y restricciones en BG) para priorizar qué mano lanzar y a quién, conservando una huella ligera para no duplicar paneles ni sobrecargar el rendimiento en encuentros exigentes.
