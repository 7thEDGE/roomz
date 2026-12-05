# Log de cambios (resumen)

Fecha de este log: 2026-12-05 (sesión de trabajo en Codex/OpenCode)

## Nota importante (incidente)
- Durante la sesión se truncó por error `mundo_principal.gd` al usar un script de shell/patch mal manejado.
- También se truncó `modo_grafico.gd` en un intento de parche.
- Ambos se restauraron desde `HEAD` (`git show HEAD:<archivo> > archivo`) y luego se reaplicaron cambios.
- **Consecuencia:** se pudieron perder cambios no commiteados que existían solo en `mundo_principal.gd` y/o `modo_grafico.gd` antes de esa restauración.

## Cambios realizados (resumen)

### Menú / flujo
- `menu_inicio.gd`: botón **Continuar** (si existe `user://partida.cfg`) y carga con flag `user://continuar.flag`.
- `menu_inicio.gd`: “Jugar” inicia partida nueva (limpia flag de continuar).

### Guardado / carga
- `mundo_principal.gd`: guardado automático en `user://partida.cfg` al pasar la puerta de la sala y al activar salida/checkpoint.
- Guarda: salas sobrevividas, checkpoint, instrucciones leídas, objeto/criatura actual.
- Carga al iniciar si existe `user://continuar.flag`.
- Mensaje HUD: “Guardado automático”.

### Lobby / puerta / instrucciones
- Nota/instrucciones en pared en lobby (texto 3D).
- **Último ajuste pedido:** se quitó el papel/luz flotante; quedan solo las palabras pegadas en la pared.
- Texto dinámico de instrucciones según controles/glifos actuales.
- Se eliminó la interacción de lectura obligatoria (ya no hay que mantener clic para leer ni animación de quemado).
- Puerta: se puede abrir con `E` si ya se eligió objeto (sin requisito de lectura).

### Objetos / HUD / inicio de sala
- Objeto (linterna/caja) oculto en lobby; aparece al entrar a la sala.
- Mensaje grande al entrar: `ESCAPA MM:SS` (desaparece después).
- Osciloscopio agregado en HUD (también visible en lobby) y ajustado a contenedor anclado.
- `LblSalud` anclado para mejor adaptación a resolución.
- Física fija a 60 Hz (`Engine.physics_ticks_per_second = 60`).

### Controles / opciones
- `ajustes_juego.gd`: detección de mando (Xbox/PlayStation/Switch/genérico), glifos dinámicos, remapeo básico de acciones, guardado/carga de remapeos.
- `control_graficos.gd`: pestañas de ajustes, sección Controles (remapeo), botones/textos más centrados.
- `modo_grafico.gd`: límite FPS/Hz configurable (30,45,60,75,90,100,120,144,180,240, sin límite), VSync, mostrar FPS, opciones de sombras/reflejos (guardado).

### Eventos / objetivo (versión ligera)
- `mundo_principal.gd`: evento aleatorio al iniciar sala (luces/ruido/tv/fusible).
- Evento `fusible`: requiere recoger fusible antes de activar salida.
- Pista de criatura en pared (texto 3D) según tipo.

### Correcciones de bugs aplicadas
- Evita golpes extra al morir y bloquea estado al llegar a muerte.
- Reintento tras morir: resetea selección de objeto en lobby para poder elegir de nuevo.
- Se quitó el forzado de ajustes de iluminación/calidad al iniciar (estaba causando bugs de luz).

## Archivos modificados en esta sesión (según git status en el momento)
- `ajustes_juego.gd`
- `audio_dinamico.gd`
- `caja_musical.gd`
- `camara_visor.gd`
- `control_graficos.gd`
- `control_sensibilidad.gd`
- `entidad.gd`
- `escenas/MenuInicio.tscn`
- `escenas/MundoPrincipal.tscn`
- `game_over.gd`
- `jugador.gd`
- `linterna.gd`
- `menu_inicio.gd`
- `modo_grafico.gd`
- `mundo_principal.gd`
- `pista_escaneable.gd`
- `portal_salida.gd`
- `project.godot`
- `texturas_sala.gd`
- `perfil_graficos.gd` (eliminado)
- `perfil_graficos.gd.uid` (eliminado)
- `assets/` (sin seguimiento, agregado en repo/workspace)

## Backups creados manualmente
- `mundo_principal.gd.bak_20261205_104119` (antes de quitar papel flotante y dejar solo texto en pared)

## Validación
- Se validó varias veces con Godot 4.7.2 headless:
  - `res://escenas/MundoPrincipal.tscn`
  - `res://escenas/MenuInicio.tscn`
- Resultado de esas validaciones: sin `SCRIPT ERROR` / `Parse Error` visibles en la salida filtrada.

## Política de respaldo (desde ahora)
- Antes de editar cualquier archivo: crear copia `*.bak_YYYYMMDD_HHMMSS`.
- **Rotación:** mantener máximo 3 backups por archivo; al crear el 4to, borrar el más viejo.
- Si el cambio es grande: copiar también a una carpeta `backups/` con fecha.
- Anotar en este log qué archivo se tocó y por qué.

## Ajuste posterior
- Se quitó papel/luz flotante de instrucciones (solo texto en pared).
- Se normalizó layout HUD con anclajes (ruido/salud/tiempo/fondo superior/barra caja) y se reactivó setup de reflejos/ReflectionProbe de forma segura.
- Backups creados: mundo_principal.gd.bak_20261205_104523, mundo_principal.gd.bak_20261205_104554, CAMBIOS_LOG.md.bak_20261205_104710.
