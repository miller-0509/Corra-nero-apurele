# Corra ñero, apúrele!!!

**Corra ñero, apúrele!!!** — Endless runner 3D colombiano creado con Godot 4 y GDScript.

Corre por una calle de barrio esquivando chivas, taxis, busetas, bus articulado, motos, camiones, carros clásicos, baches, alcantarillas, conos, barriles, escombros, carretillas de frutas, puestos de empanadas y vecinos simpáticos. Salta los obstáculos bajos con Espacio, W o ↑, cambia de carril con A/D o ←/→ y aguanta la racha más larga posible.

## Descargar y jugar (Windows)

1. Descarga el archivo **`CorraNero-Windows.zip`** de la sección **Releases** de este repositorio.
2. Extrae el ZIP en una carpeta (por ejemplo, `C:\Juegos\CorraNero`).
3. Ejecuta **`CorraNero.exe`**. No necesitas instalar Godot; es un ejecutable independiente de 64 bits para Windows 10/11.
4. Si Windows SmartScreen muestra una advertencia, pulsa **Más información → Ejecutar de todos modos** (el archivo no está firmado digitalmente).

### ¿Prefieres jugar desde el código fuente?

Descarga el repositorio como ZIP (**Code → Download ZIP**), abre `project.godot` con **Godot 4.7.2 o superior** y pulsa **F5**. El proyecto usa el renderizador `GL Compatibility`, así que funciona con gráficas integradas como Intel Iris Xe.

## Controles

| Acción | Teclas / Ratón |
|---|---|
| Cambiar de carril | `A` / `D` o `←` / `→` |
| Saltar | `Espacio`, `W` o `↑` |
| Seleccionar personaje | Clic en la tarjeta o `←` / `→` |
| Confirmar / Jugar | Botón **¡A CORRER CON...!** o `Enter` |
| Pausar / Reanudar | `ESC` |

## Personajes seleccionables

| Personaje | Estilo | Habilidad base |
|---|---|---|
| **El Parce** | Camiseta tricolor genérica, gorra, tenis llamativos y carriel paisa | Equilibrio: velocidad 92 / agilidad 92 / estilo 96 |
| **El Frío** | Gorra blanca, rompevientos negro con cremallera y jean azul claro | Corte Fino: aceleración lateral reactiva |
| **El Chispas** | Gorra negra plana, buso blanco con cruz plateada y jean roto | Pura Candela: mayor velocidad lateral punta |

Tu elección queda guardada en `user://player_prefs.cfg` y se carga de nuevo al iniciar.

## Qué hay dentro

- **Calle colombiana reciclada**: 3 carriles con asfalto remendado, líneas gastadas, andenes, banderines tricolores, cables eléctricos, casas de ladrillo y colores vivos, tiendas de barrio con letreros `Label3D`, palmeras, ropa tendida y carteles de "Se arrienda".
- **Obstáculos altos y bajos**: los bajos se saltan; los altos obligan a cambiar de carril. Incluye 7 vehículos, 8 objetos de calle y 5 NPC.
- **Salto con tolerancia**: gravedad sencilla, *coyote time* y *buffer de salto*, con animación aérea y squash & stretch.
- **Humor callejero**: casi choques con frases como "¡Pilas, parce!", pitidos visuales "¡PIIIII!", sustos de NPC, rachas de esquives ("¡Qué berraquera!") y frases graciosas de Game Over.
- **Interfaz**: HUD tricolor, puntuación, récord de sesión, selector de personajes, pausa y Game Over con desenfoque de fondo uniforme.

## Estructura del proyecto

```
Juego 3D/
├── project.godot            ← configuración y action "jump"
├── export_presets.cfg       ← preset "Windows Desktop" para exportar
├── REFERENCIAS.md           ← investigación cultural usada como inspiración
├── icon.svg
├── scenes/
│   ├── main.tscn            ← escena principal y menús
│   ├── street.tscn          ← calle + decoración reciclada
│   ├── player.tscn          ← corredor y sensor de casi choque
│   ├── vehicle.tscn         ← 7 vehículos configurables
│   ├── street_prop.tscn     ← 8 obstáculos de calle configurables
│   ├── npc.tscn             ← 5 NPC configurables
│   ├── character_card.tscn  ← tarjeta con pedestal 3D en vivo
│   └── character_select.tscn← selector con desenfoque de fondo
├── scripts/                 ← lógica separada por responsabilidad
│   ├── main.gd, player.gd, street.gd, scenery.gd, vehicle.gd,
│   ├── street_prop.gd, npc.gd, obstacle.gd, frases.gd,
│   ├── character_data.gd, character_card.gd, character_select.gd,
│   ├── follow_camera.gd, session.gd
└── shaders/backdrop_blur.gdshader
```

## Desarrollo y exportación

- Probado con **Godot 4.7.2**, sin plugins, sin modelos, texturas ni audio externos: todo son mallas primitivas, materiales de color, `Label3D` y GDScript.
- Desde el editor: **Proyecto → Exportar → Windows Desktop → Export Project**. El preset ya está configurado en `export_presets.cfg` y genera `export/CorraNero.exe`.
- Desde línea de comandos:
  ```powershell
  godot --headless --path . --export-release "Windows Desktop" export/CorraNero.exe
  ```
- Referencias visuales y de jerga: [REFERENCIAS.md](REFERENCIAS.md).
