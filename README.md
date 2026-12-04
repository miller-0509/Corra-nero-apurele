# Corra ñero, apúrele!!!

Runner 3D de escritorio ambientado en una calle colombiana. Hecho con Godot 4.7.2 y GDScript: personajes, vehículos, calle, partículas y sonidos se crean en tiempo de ejecución con primitivas y código propio.

> **Proyecto personal / distribución:** el juego incorpora referencias a marcas reales y representación visual de policía, junto con lenguaje callejero colombiano. No está pensado para publicarse tal cual, para uso comercial ni como producto oficial. Revisa permisos, marcas y derechos de terceros antes de compartirlo públicamente. Las formas y balizas policiales de esta versión son genéricas; no se incluyen logotipos ni assets oficiales externos.

## Requisitos

- **Para abrir el proyecto:** Godot 4.7.2 o posterior.
- **Para jugar la versión exportada:** Windows 10/11 de 64 bits; no requiere instalar Godot.
- **Gráficos:** renderizador `GL Compatibility` (OpenGL 3.3), apropiado para un 3D sencillo y compatible con gráficas integradas. Usa MSAA 2× para suavizar bordes sin elevar mucho el coste.
- **Plataformas exportables:** Windows Desktop, Linux/X11 y macOS. El preset de cada plataforma está en `export_presets.cfg`.
- **Sin dependencias externas:** no hay plugins, modelos, texturas ni audio descargados. Los efectos de sonido se sintetizan en GDScript o se pueden reemplazar con WAV propios.

## Controles

| Acción | Tecla |
|---|---|
| Cambiar de carril | `A` / `D` o `←` / `→` |
| Saltar | `Espacio`, `W` o `↑` |
| Pausar / reanudar | `ESC` |
| Alternar pantalla completa | `F11` |
| Silenciar / activar audio | `M` |
| Cambiar calidad de efectos (solo en pausa) | `Q` o botón en el menú |
| Seleccionar personaje | Clic o `←` / `→` |
| Confirmar selección | `Enter` |

`M` silencia o reactiva todos los efectos sonoros.

## Personajes jugables

| Nombre | Diseño |
|---|---|
| **Chirretico 1** | Camiseta tricolor, gorra, tenis llamativos y carriel. |
| **Chirretico 2** | Gorra blanca, chaqueta rompevientos negra y jean azul claro. |
| **Chirretico 3** | Gorra negra, buso blanco con cadena de cruz y jean roto. |

## Descargar y ejecutar

### Ejecutable Windows

Descarga [`CorraNero-Windows.zip` — v1.2](https://github.com/miller-0509/Corra-nero-apurele/releases/download/chirreticos-v1.2/CorraNero-Windows.zip), extráelo y ejecuta `CorraNero.exe`. El paquete está exportado para Windows x86_64 y lleva los recursos integrados. Windows SmartScreen puede avisar que no está firmado; es esperable para un ejecutable personal sin certificado.

### Desde Godot

Clona o descarga el repositorio, abre `project.godot` en Godot 4.7.2+ y pulsa **F5**.

## Efectos visuales y audio

- **Choque / Game Over:** sacudida intensa, fragmentos de los colores del personaje, polvo y piezas/chispas adicionales al chocar con vehículo.
- **Casi choque:** sacudida suave, pulso blanco breve, onda expansiva y frase/pito existentes.
- **Salto y aterrizaje:** polvo al despegar y aterrizar, animación aérea/squash-and-stretch y leve sacudida al tocar el suelo.
- **Cambio de carril y carrera:** polvo reutilizado bajo los tenis y estela sutil que aumenta con la velocidad.
- **Velocidad:** FOV aumenta suavemente hasta su límite configurable.
- **Combos:** pulso tricolor alrededor de la racha.
- **Patrullas:** una parte de los taxis, motos o carros clásicos recibe baliza genérica roja/azul; máximo tres vehículos activos con luces. No tienen emblemas oficiales.
- **Entrada de obstáculos y UI:** escala breve al aparecer; fundidos y animación de entrada de los menús; textos flotantes con pop y desvanecimiento.
- **Ambiente:** pocos papeles volando, activos solo en calidad alta.
- **Calidad de efectos:** baja, media y alta. `Q` o el botón de pausa. Baja reduce partículas, apaga destellos/ondas/estela y desactiva el ambiente.
- **Audio procedural:** efectos sintetizados por GDScript si no se colocan WAV opcionales.
- **Ajustes en el Inspector:** `CameraShake` expone intensidades/duración/decaimiento, FOV base/máximo y suavidad. `EffectsManager` expone nivel, límites del pool y cantidades. `AudioFeedback` expone silencio, volumen y ruta de audio.
- **Optimización:** los tres pedestales 3D dejan de renderizar y animarse durante la carrera; la decoración lejana no proyecta sombras; las partículas usan un pool reducido.
- **Selector adaptable:** las tres tarjetas se escalan para caber en la resolución disponible y la cámara de previsualización aleja el tercer modelo para mostrarlo completo.
- **Pantalla completa:** F11 alterna ventana/pantalla completa. La UI conserva el aspecto 16:9 al cambiar resolución; en monitores con otra proporción puede dejar bandas para no estirar ni desordenar los elementos.

### Audio opcional (`audio_propio/`)

La carpeta existe y se exporta junto con todos los recursos. Puedes añadir WAV con estos nombres; si un archivo falta o no es válido, se usa el sonido procedural:

| Archivo | Evento |
|---|---|
| `salto.wav` | Despegue |
| `aterrizaje.wav` | Aterrizaje |
| `casi_choque.wav` | Casi choque |
| `choque.wav` | Colisión / Game Over |
| `pito.wav` | Vehículo cercano |
| `combo.wav` | Racha de esquives |

La carpeta `audio_propio/` puede permanecer vacía: siempre se usan los sonidos sintetizados incluidos en el código.

## Estructura

```text
project.godot
export_presets.cfg
icon.svg
audio_propio/
scenes/
  main.tscn, player.tscn, street.tscn
  vehicle.tscn, street_prop.tscn, npc.tscn
  character_select.tscn, character_card.tscn
scripts/
  main.gd, player.gd, obstacle.gd
  vehicle.gd, street_prop.gd, npc.gd, street.gd, scenery.gd
  follow_camera.gd, camera_shake.gd, frases.gd
  audio_feedback.gd, effects/effects_manager.gd
  character_data.gd, character_select.gd, character_card.gd, session.gd
shaders/
  backdrop_blur.gdshader
```

`audio_propio/` se reserva para los WAV del usuario. `export_filter="all_resources"` en los tres presets incluye esos archivos cuando existan; la carpeta vacía no provoca errores.

## Instalar plantillas de exportación (Export Templates)

Las plantillas son los binarios de exportación específicos de cada plataforma; son distintas del editor Godot.

1. Instala y abre Godot **4.7.2**.
2. En el editor, abre **Editor → Manage Export Templates** (en algunas traducciones, **Editor → Administrar plantillas de exportación**).
3. Pulsa **Download and Install** para instalar la versión que coincida exactamente con el editor.
4. Si el equipo no tiene conexión, descarga el paquete de plantillas de la misma versión desde la web oficial de Godot. En la ventana de plantillas selecciona **Install From File** y elige el archivo descargado.
5. Abre **Proyecto → Exportar**; los presets Windows Desktop, Linux/X11 y macOS ya están definidos. Exportar requiere las plantillas correspondientes.

## Exportar para escritorio

En **Proyecto → Exportar**, elige el preset, confirma la ruta y pulsa **Export Project** (usa **Export With Debug** solo para diagnosticar).

| Plataforma | Archivo de salida predeterminado | Ejecución |
|---|---|---|
| Windows Desktop | `export/CorraNero.exe` | Doble clic al `.exe`; recursos integrados. |
| Linux/X11 | `export/CorraNero.x86_64` | `chmod +x CorraNero.x86_64 && ./CorraNero.x86_64`. |
| macOS | `export/CorraNero-macOS.zip` (app universal) | Descomprime y abre `CorraNero.app`. |

El preset **macOS** produce un build de prueba sin firma de Developer ID ni notarización. Para distribución pública se necesita una identidad/certificado Apple Developer, firma de código, un perfil adecuado y notarización desde macOS; esos secretos se configuran localmente en el preset, no se guardan en Git.

### Abrir la app macOS sin firmar (prueba local)

1. Descomprime el ZIP.
2. Haz clic derecho en `CorraNero.app` → **Abrir** → confirma **Abrir** en Gatekeeper.
3. Si macOS la bloquea igualmente, en **Ajustes del Sistema → Privacidad y seguridad** pulsa **Abrir igualmente** después del primer intento. También se puede quitar la cuarentena localmente con `xattr -dr com.apple.quarantine CorraNero.app`.

No omitas esta advertencia para software de procedencia desconocida; aplica solo al build que tú mismo exportaste.

## Probar el build exportado

- Ejecuta cada build en una máquina/VM del sistema de destino; no basta con que abra en el editor.
- Comprueba selector, movimiento, salto, pausa, Game Over, resolución redimensionada y pantalla completa con F11.
- Fuerza un choque con vehículo para ver fragmentos/chispas y sacudida; pasa rozando vehículos/NPC para probar pulso, onda y mensajes; salta un bache y aterriza para comprobar polvo/sacudida.
- Cambia de carril y sobrevive unos segundos para revisar el polvo de carrera, la estela y el aumento del FOV; busca patrullas para comprobar las balizas (máximo tres activas).
- En pausa, cambia con `Q` entre baja/media/alta y observa el pool, el ambiente y los destellos. Prueba las transiciones del selector, la pausa y Game Over.
- Prueba audio normal y `M`; confirma que el juego también funciona con `audio_propio/` vacío.
- Si un WAV opcional no suena, confirma que está dentro de `audio_propio/`, tiene el nombre exacto de la tabla y es un WAV legible por Godot. Reexporta después de añadirlo.
- Si el juego se comporta distinto del editor, prueba con **Export With Debug**, mira la consola, confirma que `export_filter` incluye todos los recursos y que usas las plantillas de la misma versión.

## Lista antes de compartir con amigos

- [ ] Exportar desde una versión estable de Godot 4.7.2+ con las plantillas instaladas.
- [ ] Probar el paquete en un equipo limpio del sistema operativo de destino.
- [ ] Confirmar que audio, controles, pausa, F11, salto y niveles de efectos se comportan bien.
- [ ] Si se usan WAV, verificar que se incluyan en la exportación; no son necesarios para una carpeta vacía.
- [ ] No compartir `.godot/`, credenciales de firma ni claves privadas.
- [ ] Revisar derechos de marcas, nombres, uniformes, referencias y contenido antes de publicar o monetizar. Este repositorio es un proyecto personal y no representa a entidades oficiales.
