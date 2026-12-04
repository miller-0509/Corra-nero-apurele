# Chirretico Runner

Videojuego 3D de corredor en carretera desarrollado exclusivamente con **Godot 4** y **GDScript**, sin plugins, modelos externos ni texturas externas. Toda la escena, los vehículos, los obstáculos y el personaje están construidos con mallas primitivas (`BoxMesh`, `CylinderMesh`, `SphereMesh`, `CapsuleMesh`, `PlaneMesh`) y materiales `StandardMaterial3D`.

## Características

- **Carretera infinita reciclada**: 3 o 4 carriles configurables (`@export`), líneas discontinuas en movimiento, aceras, césped y decoración lateral reciclada (farolas, árboles, señales y edificios) con cielo procedural y niebla suave.
- **Obstáculos variados**: 3 tipos de autos (compacto, camioneta/camión y bus) en varios colores, baches de asfalto roto y conos de tráfico, generados por carriles y en grupos con hueco garantizado.
- **Personaje corredor animado por código**: diseño original con gorra al revés, gafas de sol, mochila y zapatillas; animaciones de espera/saludo, carrera con rebote, inclinación lateral y caída de Game Over con `Tween`.
- **Jugabilidad progresiva**: dificultad creciente con tope máximo, menú de inicio, pausa con `ESC`, HUD y récord de puntuación por sesión.

## Controles (Escritorio)

- **Moverse**: `A` / `D` o `←` / `→`
- **Pausar / Reanudar**: `ESC`
- **Menús**: ratón

## Cómo ejecutar

1. Abre **Godot 4** (desarrollado y probado en Godot 4.7.2 con renderizador `GL Compatibility`).
2. Selecciona **Importar** y elige el archivo `project.godot`.
3. Pulsa **F5** para ejecutar el juego.
