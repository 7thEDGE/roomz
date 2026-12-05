# Assets (modelos y texturas)

## Texturas (PBR, CC0)
Descargadas de AmbientCG (https://ambientcg.com/) licencia CC0:
- `assets/textures/Concrete034/` - piso concreto
- `assets/textures/PaintedPlaster017/` - paredes/techo
- `assets/textures/Wood049/` - madera/puerta
- `assets/textures/Metal032/` - metal
- `assets/textures/Bricks066/` - ladrillo (extra)
- `assets/textures/Ground037/` - suelo/suciedad (extra)

Puedes reemplazar los JPG por tus propias texturas (mismo nombre) o cambiar las rutas en `texturas_sala.gd`.

## Modelos 3D (gratis)
- `assets/models/kenney/brick.glb` (Kenney, CC0)
- `assets/models/kenney/brick-particle.glb` (Kenney, CC0)
Fuente: https://github.com/KenneyNL/Starter-Kit-3D-Platformer (CC0)

## Donde poner tus modelos
Coloca tus modelos propios en `assets/models/` (GLB recomendado) y luego los reemplazas en escena/codigo.

Sugerencias de carpetas:
- `assets/models/props/` (sillas, mesas, lamparas, basura)
- `assets/models/items/` (linterna, caja musical, reloj)
- `assets/models/doors/` (puertas)

Nota: en este prototipo varios objetos se generan por codigo para facilitar pruebas; cuando tengas tus modelos, se pueden sustituir en:
- `mundo_principal.gd` (mesa de objetos y props)
- `texturas_sala.gd` (decoracion de sala)
- `escenas/MundoPrincipal.tscn` (nodos de escena)
