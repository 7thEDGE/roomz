# ROOMZ 
> **8 minutos. 1 herramienta. 0 margen de error.**

Prototipo de terror y sigilo en primera persona desarrollado en **Godot 4.7**.  
En **ROOMZ**, el silencio es tu única armadura y el conocimiento tu única salida. Atrapado en una cámara sellada (`Sala_0`), debes localizar y reparar **3 terminales reales** ocultas entre señuelos para energizar el portal de escape antes de que el reloj llegue a cero.

---

## 🎯 Bucle de Juego (Gameplay Loop)
1. **Preparación:** Entras al lobby, abres la compuerta hacia `Sala_0` y recibes **1 de 3 herramientas al azar**.
2. **Exploración y Sigilo:** Tienes **08:00 minutos** para encontrar y reparar las **3 terminales reales** (evitando los 3 señuelos).
3. **Escaneo:** Usa el visor nocturno con sonar para identificar qué entidad patrulla la sala.
4. **Escape:** Una vez reparadas las 3 terminales, activa el portal y crúzalo para sobrevivir.

---

## 🛠️ Mecánicas Principales

### 🎒 Herramientas (1 aleatoria por partida)
* **Caja Musical:** Mantén `Clic Derecho` para darle cuerda y suelta para lanzarla. A mayor carga, más tiempo suena atrayendo a las criaturas. Si la destruyen, puede repararse.
* **Linterna Táctica:** Mantén `Clic Derecho` para apuntar. Ciega y aturde a la criatura solo si te está mirando (sus ojos se tornan verdes). Entra en enfriamiento de **30-50s** tras su uso.
* **Reloj:** Con `Clic Derecho` despliega un croquis parcial de la sala con la ubicación de los casilleros y la salida (no muestra terminales).

### 📟 Visor Nocturno y Escaneo (`Q`)
* Otorga visión nocturna verde y un pulso de sonar, pero **impide correr** y genera un **nivel de ruido medio**.
* **Escaneo progresivo:** Sube únicamente al mantener línea de visión directa con la criatura. Al llegar al **100%**, revela su identidad y comportamiento.
* A mayor porcentaje de escaneo, mayor es la interferencia y estática visual del visor.

### 👁️ Entidades (1 aleatoria por partida)
* **Guardia:** Persecución inteligente.
* **Tímido:** Huye de los ruidos fuertes.
* **Ciego:** No depende de la línea de visión.
* **Sordo:** Inmune a las distracciones sonoras.
* **Espectro:** Puede teletransportarse a puntos alejados del jugador para cortar rutas.

### 🚪 Escondites
* Los casilleros permiten ocultarse (`Espacio`) con vista en tercera persona y giro horizontal limitado.
* El visor no funciona dentro y la criatura no puede dañarte, aunque puede que si.

---

## 🎮 Controles

| Tecla / Acción | Función |
| :--- | :--- |
| `W` `A` `S` `D` / Flechas | Moverse |
| `Shift` | Correr (genera ruido alto) |
| `Ctrl` | Agacharse (reduce el ruido) |
| `Q` (Mantener) | Activar visor nocturno / escanear |
| `Clic Izquierdo` (Mantener) | Reparar terminal / Activar portal |
| `Clic Derecho` | Usar herramienta equipada / Recoger caja |
| `Espacio` | Entrar o salir de un casillero |
| `E` | Recoger o reparar caja musical cercana |

---

## ⚙️ Arquitectura y Notas Técnicas
* **Motor:** Godot 4.7 (`GDScript`).
* **Soporte Dual de Gráficos:** Configurado en *Forward+* con respaldo automático y selector manual a *Compatibility (OpenGL 3)* para funcionar en gráficas integradas antiguas (ej. Intel HD Graphics 4000).
* **Audio 100% Procedural:** Todos los efectos sonoros (pasos, estática, sonar, caja musical) se generan por código en tiempo real sin archivos de audio externos.
* **HUD Minimalista:** Salud, medidor de ruido (Bajo/Medio/Alto), herramienta actual, temporizador, contador de terminales y recarga de linterna.
