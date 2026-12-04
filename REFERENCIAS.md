# Referencias Culturales y Visuales — ¡Corre, Parce!

Documento de investigación previa sobre la identidad visual, arquitectura, transporte y humor callejero de Colombia, utilizado exclusivamente como inspiración de diseño para construir todo el juego con mallas primitivas (`BoxMesh`, `CylinderMesh`, `SphereMesh`, `CapsuleMesh`, `PlaneMesh`, `PrismMesh`), `StandardMaterial3D` y `Label3D`.

---

## 1. Paleta de colores (Bandera y fachadas colombianas)

- **Bandera nacional (tricolor)**:
  - Amarillo oro: `#FCD116` (`Color(0.99, 0.82, 0.09)`)
  - Azul intenso: `#003893` (`Color(0.00, 0.22, 0.58)`)
  - Rojo carmesí: `#CE1126` (`Color(0.81, 0.07, 0.15)`)
  - *Uso en el juego*: banderines callejeros colgados entre postes, banderas en fachadas, camiseta genérica del personaje *El Parcero*, detalles de las chivas y barra/acentos tricolor de la interfaz.
- **Guatapé (Antioquia)**: famoso por sus fachadas multicolores de tonos primarios muy saturados (amarillo vivo, turquesa, rojo, verde esmeralda, naranja) y sus característicos **zócalos** de color contrastante en la base de cada vivienda.
  - *Uso*: casas con bandas de zócalo contrastante en la planta baja y marcos de color vivo.
- **Cartagena (Caribe)**: fachadas coloniales cálidas en ocre, amarillo mostaza, coral, azul cielo y teja de barro, con balcones salientes y ventanas con rejas.
  - *Uso*: combinación de tonos cálidos con balcones de madera/baranda oscura y palmeras en andenes.
- **Comunas de Medellín (Comuna 13 / ladera) y barrios populares de Bogotá y Cali**: casas en **ladrillo terracota a la vista** (`#B35938`), construcciones progresivas con plancha y varillas para pisos futuros, viviendas apiladas en ladera, techos de **teja de barro** o **lámina de zinc**, y muros llenos de murales y grafitis coloridos.
  - *Uso*: casas escalonadas de fondo simulando ladera, fachadas de ladrillo a la vista, techos con `PrismMesh` (teja/zinc), terrazas con ropa colgada y murales geométricos con `Label3D`.

---

## 2. Vehículos típicos colombianos

- **Chiva (Bus escalera)**: patrimonio cultural originario de Antioquia. Carrocería artesanal pintada en tonos vivos (amarillo, azul y rojo), bancas abiertas, parrilla superior (*capacete*) llena de bultos de mercado y **escalera trasera** para subir la carga.
- **Taxi amarillo ("zapatico")**: automóvil compacto amarillo intenso con franja lateral oscura y aviso luminoso en el techo.
- **Buseta de servicio público**: microbús urbano con franjas laterales de colores vivos y **tablero de ruta** visible en el parabrisas (`Label3D` con rutas inventadas como *"CENTRO - NORTE"* o *"LAURELES - SUR"*).
- **Bus articulado rojo**: autobús largo de transporte masivo de color rojo vivo dividido en dos cuerpos unidos por un **fuelle flexible oscuro** en el centro.
- **Moto con parrillero**: motocicleta urbana ágil con conductor y acompañante (*parrillero*), ambos con casco.
- **Camión de carga**: cabina de color y platón/carrocería trasera con bultos y cajas apiladas.
- **Carro viejo clásico**: automóvil compacto retro de líneas cuadradas y compuerta inclinada, inspirado en clásicos populares de los años 80 (sin marcas ni escudos reales).

---

## 3. Arquitectura y vida callejera

- **Tiendas de barrio**: locales de planta baja con toldos inclinados de colores y letreros llamativos con nombres cercanos e inventados (*"Tienda Doña Rosa"*, *"Miscelánea El Parcero"*, *"Panadería La Esquina"*, *"Fritanga Donde Chucho"*).
- **Mobiliario y detalles de calle**: andenes de concreto, asfalto con remiendos y parches, huecos/baches, alcantarillas, postes de luz con transformadores cilíndricos, cables eléctricos cruzando la calle, carteles de *"Se arrienda"*, puestos de frutas y de empanadas, sillas plásticas de colores, palmeras y árboles.
- **Personajes callejeros cotidianos** (representados con cariño y humor sano): vendedor ambulante con carrito, parcero en la esquina con parlante, señora con bolsas del mercado, mototaxista con chaleco reflectivo y personaje urbano con ropa suelta y gorra ladeada.

---

## 4. Jerga, frases típicas y humor callejero (tono familiar)

Todas las frases fueron seleccionadas en un tono cariñoso, cotidiano y divertido, evitando groserías fuertes y cualquier referencia a violencia, crimen o drogas:

- **Alertas de tráfico / casi choque**: *"¡Pilas, parce!"*, *"¡Qué susto, home!"*, *"¡Uy, por poquito!"*, *"¡Ey, mire por dónde va!"*, *"¡Qué pecado!"*, *"¡En la juega!"* y pitido visual *"¡PIIIII!"*.
- **Reacciones de vecinos y NPC**: *"¡Quieto, mijo!"*, *"¡Ay, mi vida!"*, *"¡Qué chimba!"*, *"¡Venga le doy un tinto!"*, *"¡A la orden, parce!"*, *"¡Ave María, qué afán!"*.
- **Rachas y combos**: *"¡Qué berraquera!"*, *"¡Eso es, mijo!"*, *"¡Parce, usted sí es bueno!"*, *"¡Qué nota, hermano!"*, *"¡A toda mecha!"*.
- **Game Over**: *"¡Eso le pasa por andar de despistado!"*, *"¡Se le acabó el tinto!"*, *"¡Uy, qué pecado!"*, *"¡Paila, lo cogió el trancón!"*.
- *Uso*: centralizadas en `scripts/frases.gd` mediante arrays `@export` y tiempo de enfriamiento configurable (`reaction_cooldown`).
