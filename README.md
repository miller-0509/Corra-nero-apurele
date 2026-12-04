# ¡Corre, Parce!

Endless runner 3D ambientado en una calle colombiana, hecho con **Godot 4** y **GDScript**. Sin plugins, sin modelos ni texturas externas: todo se construye con mallas primitivas (`BoxMesh`, `CylinderMesh`, `SphereMesh`, `CapsuleMesh`, `PlaneMesh`, `PrismMesh`), `StandardMaterial3D` y `Label3D` para los letreros.

## Características

- **Calle reciclada**: 3 carriles con remiendos, líneas gastadas, andenes, banderines tricolor, cables eléctricos y decoración de barrio (casas de colores, ladrillo a la vista, tiendas con letreros, palmeras, carteles de "Se arrienda") que se mueven y reaparecen sin crear nodos nuevos.
- **Obstáculos colombianos**: 7 vehículos (chiva, taxi, buseta, bus articulado, moto con parrillero, camión y carro clásico), 8 objetos de calle (bajos y altos) y 5 NPC callejeros.
- **Salto**: con Espacio, W o ↑, con gravedad simple, coyote time y buffer de salto.
- **Reacciones**: casi choques con frases colombianas, pito visual en vehículos, susto de NPC, rachas de esquives y frases de Game Over.
- **Personajes**: El Parce, El Frío y El Chispas, con selector, persistencia y menú de pausa.

## Controles (escritorio)

| Acción | Teclas |
|---|---|
| Moverse | `A` / `D` o `←` / `→` |
| Saltar | `Espacio`, `W` o `↑` |
| Pausar / reanudar | `ESC` |
| Confirmar en menús | `Enter` o clic |

## Cómo ejecutar

1. Abre **Godot 4** (probado con Godot 4.7.2, renderizador `GL Compatibility`).
2. Importa `project.godot`.
3. Pulsa **F5**.

Referencias culturales usadas como inspiración: ver [REFERENCIAS.md](REFERENCIAS.md).
