class_name VehicleObstacle
extends Obstacle
## Obstáculos vehiculares colombianos (todos altos: hay que cambiar de carril).
## 7 variantes construidas con primitivas + Label3D para letreros de ruta:
## Chiva, Taxi amarillo, Buseta, Bus articulado rojo, Moto con parrillero,
## Camión con carga y Carro viejo clásico.

enum Variant { CHIVA, TAXI, BUSETA, ARTICULADO, MOTO, CAMION, CLASICO }

const TAXI_YELLOW := Color(0.98, 0.80, 0.08)
const BODY_PALETTE: Array[Color] = [
	Color(0.88, 0.20, 0.18), # Rojo vivo
	Color(0.16, 0.48, 0.88), # Azul carretera
	Color(0.18, 0.68, 0.42), # Verde
	Color(0.95, 0.50, 0.14), # Naranja
	Color(0.93, 0.91, 0.84), # Crema retro
	Color(0.58, 0.30, 0.78), # Morado
]
const BUSETA_ROUTES: Array[String] = [
	"CENTRO - NORTE",
	"LAURELES - SUR",
	"PATIO BONITO",
	"SUBA - CHAPINERO",
	"POBLADO - ENVIGADO",
]
const TRONCAL_ROUTES: Array[String] = [
	"EXPRESO B12",
	"TRONCAL A1",
	"RUTA F23",
	"EXPRESO C15",
]

@export_group("Vehículo")
@export_enum("Chiva", "Taxi", "Buseta", "Articulado", "Moto", "Camión", "Clásico") var variant: int = Variant.TAXI
@export var body_color := TAXI_YELLOW
@export var glass_color := Color(0.42, 0.74, 0.96, 0.60)
@export_range(0.8, 1.2) var size_scale := 1.0
## Apariencia genérica de patrulla; no añade un tipo de obstáculo ni insignias/logos.
@export var patrol_lights := false

@onready var _visual: Node3D = $Visual as Node3D
@onready var _collision: CollisionShape3D = $CollisionShape3D as CollisionShape3D

var _built := false
var _police_lights: Array[OmniLight3D] = []
var _police_time := 0.0


func _ready() -> void:
	is_low = false
	reaction_category = "vehicle"
	super._ready()
	if not _built:
		_rebuild()
	play_spawn_entrance(_visual)


## Configura variante, color y escala antes o después de entrar a la escena.
func setup_vehicle(new_variant: int, new_color: Color, new_scale: float = 1.0) -> void:
	variant = clampi(new_variant, 0, Variant.CLASICO)
	body_color = TAXI_YELLOW if variant == Variant.TAXI else new_color
	size_scale = new_scale
	if is_inside_tree():
		_rebuild()


## Luces genéricas roja/azul; EffectsManager limita a tres vehículos activos.
func activate_patrol_lights() -> void:
	if not patrol_lights or not _police_lights.is_empty():
		return
	var red_mat := make_material(Color(1.0, 0.08, 0.12), 0.2, 0.0, false, 1.4)
	var blue_mat := make_material(Color(0.08, 0.3, 1.0), 0.2, 0.0, false, 1.4)
	var bar := BoxMesh.new()
	bar.size = Vector3(0.68, 0.12, 0.22)
	var roof_y := minf(obstacle_height - 0.08, 2.45)
	add_mesh_part(_visual, bar, make_material(Color(0.12, 0.13, 0.16), 0.35), Vector3(0.0, roof_y, 0.0))
	var bulb := BoxMesh.new()
	bulb.size = Vector3(0.22, 0.1, 0.18)
	add_mesh_part(_visual, bulb, red_mat, Vector3(-0.2, roof_y + 0.06, 0.0))
	add_mesh_part(_visual, bulb, blue_mat, Vector3(0.2, roof_y + 0.06, 0.0))
	# Dos luces baratas, sin sombras, con alcance corto.
	for i in 2:
		var light := OmniLight3D.new()
		light.name = "PatrolLight_%d" % i
		light.light_color = Color(1.0, 0.06, 0.10) if i == 0 else Color(0.08, 0.28, 1.0)
		light.light_energy = 0.0
		light.omni_range = 4.0
		light.shadow_enabled = false
		light.position = Vector3(-0.34 if i == 0 else 0.34, minf(obstacle_height - 0.1, 2.5), 0.0)
		add_child(light)
		_police_lights.append(light)


func set_patrol_lights_active(active: bool) -> void:
	for light in _police_lights:
		light.visible = active


func _process(delta: float) -> void:
	if _police_lights.is_empty():
		return
	_police_time += delta
	for i in _police_lights.size():
		var pulse := maxf(sin(_police_time * 15.0 + float(i) * PI), 0.0)
		_police_lights[i].light_energy = pulse * 1.2


func _rebuild() -> void:
	_built = true
	for child in _visual.get_children():
		_visual.remove_child(child)
		child.queue_free()

	var body_mat := make_material(body_color, 0.36, 0.14)
	var trim_mat := make_material(Color(0.14, 0.15, 0.18), 0.7)
	var glass_mat := make_material(glass_color, 0.12, 0.1, true)
	var tire_mat := make_material(Color(0.08, 0.08, 0.10), 0.86)
	var headlight_mat := make_material(Color(1.0, 0.96, 0.76), 0.2, 0.0, false, 1.4)
	var taillight_mat := make_material(Color(1.0, 0.16, 0.14), 0.2, 0.0, false, 1.1)

	var col_size := Vector3(1.8, 1.5, 3.3)

	match variant:
		Variant.CHIVA:
			col_size = _build_chiva(trim_mat, glass_mat, tire_mat, headlight_mat, taillight_mat)
		Variant.TAXI:
			col_size = _build_taxi(trim_mat, glass_mat, tire_mat, headlight_mat, taillight_mat)
		Variant.BUSETA:
			col_size = _build_buseta(body_mat, trim_mat, glass_mat, tire_mat, headlight_mat, taillight_mat)
		Variant.ARTICULADO:
			col_size = _build_articulado(trim_mat, glass_mat, tire_mat, headlight_mat, taillight_mat)
		Variant.MOTO:
			col_size = _build_moto(body_mat, trim_mat, tire_mat, headlight_mat, taillight_mat)
		Variant.CAMION:
			col_size = _build_camion(body_mat, trim_mat, glass_mat, tire_mat, headlight_mat, taillight_mat)
		Variant.CLASICO:
			col_size = _build_clasico(body_mat, trim_mat, glass_mat, tire_mat, headlight_mat, taillight_mat)

	_visual.scale = Vector3.ONE * size_scale

	var scaled_size := col_size * size_scale
	obstacle_height = scaled_size.y
	var box := BoxShape3D.new()
	box.size = Vector3(maxf(scaled_size.x - 0.16, 0.7), scaled_size.y, maxf(scaled_size.z - 0.18, 1.4))
	_collision.shape = box
	_collision.position = Vector3(0.0, box.size.y * 0.5, 0.0)
	update_near_miss_zone(box.size, _collision.position.y)


## 1. Chiva multicolor con franjas tricolor, escalera trasera y bultos en el techo.
func _build_chiva(trim_mat: Material, glass_mat: Material, tire_mat: Material, head_mat: Material, tail_mat: Material) -> Vector3:
	var yellow_mat := make_material(Color(0.99, 0.82, 0.09), 0.4)
	var blue_mat := make_material(Color(0.05, 0.28, 0.72), 0.4)
	var red_mat := make_material(Color(0.84, 0.12, 0.18), 0.4)
	var wood_mat := make_material(Color(0.54, 0.34, 0.16), 0.75)
	var sack_a := make_material(Color(0.76, 0.64, 0.46), 0.9)
	var sack_b := make_material(Color(0.24, 0.62, 0.32), 0.85)
	var metal_mat := make_material(Color(0.72, 0.74, 0.78), 0.35, 0.5)

	# Chasis y trompa delantera (+Z).
	_add_box(Vector3(2.10, 0.24, 5.2), Vector3(0.0, 0.38, 0.0), trim_mat)
	_add_box(Vector3(1.88, 0.72, 1.15), Vector3(0.0, 0.84, 2.08), red_mat)
	# Carrocería artesanal con bandas tricolor (rojo, azul, amarillo).
	_add_box(Vector3(2.12, 0.42, 4.10), Vector3(0.0, 0.68, -0.45), red_mat)
	_add_box(Vector3(2.12, 0.26, 4.10), Vector3(0.0, 1.02, -0.45), blue_mat)
	_add_box(Vector3(2.12, 0.30, 4.10), Vector3(0.0, 1.30, -0.45), yellow_mat)
	# Parabrisas y columnas abiertas con bancas interiores.
	_add_box(Vector3(1.94, 0.68, 0.14), Vector3(0.0, 1.68, 1.50), glass_mat)
	for z_post: float in [1.45, 0.2, -1.0, -2.4]:
		_add_box(Vector3(0.10, 0.68, 0.10), Vector3(-0.98, 1.76, z_post), wood_mat)
		_add_box(Vector3(0.10, 0.68, 0.10), Vector3(0.98, 1.76, z_post), wood_mat)
	# Techo + parrilla portaequipajes (capacete) con bultos encima.
	_add_box(Vector3(2.16, 0.18, 4.25), Vector3(0.0, 2.18, -0.45), yellow_mat)
	_add_box(Vector3(2.04, 0.24, 3.85), Vector3(0.0, 2.38, -0.55), metal_mat)
	# Bultos y costalillos de mercado en el techo.
	var sack_mesh := SphereMesh.new()
	sack_mesh.radius = 0.42
	sack_mesh.height = 0.56
	add_mesh_part(_visual, sack_mesh, sack_a, Vector3(-0.42, 2.55, 0.35))
	add_mesh_part(_visual, sack_mesh, sack_b, Vector3(0.40, 2.58, -0.25))
	_add_box(Vector3(0.85, 0.52, 0.90), Vector3(-0.22, 2.62, -1.25), wood_mat)
	_add_box(Vector3(0.65, 0.46, 0.72), Vector3(0.45, 2.58, 0.65), sack_a)

	# Escalera trasera (-Z) característica del "bus escalera".
	_add_box(Vector3(0.06, 1.95, 0.06), Vector3(-0.32, 1.40, -2.60), metal_mat)
	_add_box(Vector3(0.06, 1.95, 0.06), Vector3(0.32, 1.40, -2.60), metal_mat)
	for step_y: float in [0.75, 1.15, 1.55, 1.95]:
		_add_box(Vector3(0.66, 0.05, 0.05), Vector3(0.0, step_y, -2.60), metal_mat)

	_add_wheels(1.04, 1.55, 0.40, 0.28, tire_mat)
	_add_lights(0.68, 0.80, 2.66, -2.55, head_mat, tail_mat)
	return Vector3(2.16, 2.80, 5.30)


## 2. Taxi amarillo "zapatico" con franja lateral y aviso luminoso en el techo.
func _build_taxi(trim_mat: Material, glass_mat: Material, tire_mat: Material, head_mat: Material, tail_mat: Material) -> Vector3:
	var yellow_mat := make_material(TAXI_YELLOW, 0.34, 0.15)
	var sign_mat := make_material(Color(1.0, 0.98, 0.88), 0.25, 0.0, false, 1.25)

	_add_box(Vector3(1.76, 0.58, 3.25), Vector3(0.0, 0.54, 0.0), yellow_mat)
	_add_box(Vector3(1.80, 0.18, 3.35), Vector3(0.0, 0.30, 0.0), trim_mat)
	_add_box(Vector3(1.80, 0.08, 2.20), Vector3(0.0, 0.64, 0.0), trim_mat)
	_add_box(Vector3(1.48, 0.48, 1.68), Vector3(0.0, 1.06, -0.08), glass_mat)
	_add_box(Vector3(1.52, 0.10, 1.62), Vector3(0.0, 1.33, -0.08), yellow_mat)
	_add_box(Vector3(0.58, 0.18, 0.24), Vector3(0.0, 1.47, -0.05), sign_mat)

	_add_wheels(0.86, 1.02, 0.32, 0.24, tire_mat)
	_add_lights(0.58, 0.56, 1.64, -1.64, head_mat, tail_mat)
	return Vector3(1.80, 1.56, 3.35)


## 3. Buseta de servicio público con franjas de color y letrero de ruta en Label3D.
func _build_buseta(body_mat: Material, trim_mat: Material, glass_mat: Material, tire_mat: Material, head_mat: Material, tail_mat: Material) -> Vector3:
	var cream_mat := make_material(Color(0.96, 0.95, 0.91), 0.48)
	var accent_mat := make_material(Color(0.98, 0.78, 0.14), 0.4)

	_add_box(Vector3(2.04, 0.58, 4.95), Vector3(0.0, 0.66, 0.0), body_mat)
	_add_box(Vector3(2.08, 0.14, 4.98), Vector3(0.0, 1.00, 0.0), accent_mat)
	_add_box(Vector3(2.06, 0.22, 4.96), Vector3(0.0, 1.18, 0.0), cream_mat)
	_add_box(Vector3(2.08, 0.20, 5.05), Vector3(0.0, 0.32, 0.0), trim_mat)
	_add_box(Vector3(1.98, 0.70, 4.72), Vector3(0.0, 1.62, 0.0), glass_mat)
	_add_box(Vector3(2.06, 0.24, 4.95), Vector3(0.0, 2.06, 0.0), cream_mat)

	# Letrero de ruta en Label3D al frente (+Z) para que el jugador lo lea al acercarse.
	_add_route_label(BUSETA_ROUTES.pick_random(), Vector3(0.0, 2.04, 2.50))

	_add_wheels(1.00, 1.58, 0.38, 0.28, tire_mat)
	_add_lights(0.72, 0.64, 2.50, -2.50, head_mat, tail_mat)
	return Vector3(2.08, 2.18, 5.05)


## 4. Bus articulado rojo de transporte masivo (dos cuerpos + fuelle central oscuro).
func _build_articulado(trim_mat: Material, glass_mat: Material, tire_mat: Material, head_mat: Material, tail_mat: Material) -> Vector3:
	var red_mat := make_material(Color(0.84, 0.10, 0.14), 0.36, 0.12)
	var bellows_mat := make_material(Color(0.12, 0.13, 0.15), 0.88)
	var white_mat := make_material(Color(0.95, 0.95, 0.97), 0.45)

	# Vagón delantero (+Z).
	_add_box(Vector3(2.18, 0.92, 4.10), Vector3(0.0, 0.82, 2.35), red_mat)
	_add_box(Vector3(2.12, 0.78, 3.92), Vector3(0.0, 1.66, 2.35), glass_mat)
	_add_box(Vector3(2.18, 0.22, 4.10), Vector3(0.0, 2.15, 2.35), white_mat)
	# Fuelle flexible central.
	_add_box(Vector3(2.02, 1.85, 0.72), Vector3(0.0, 1.30, -0.05), bellows_mat)
	# Vagón trasero (-Z).
	_add_box(Vector3(2.18, 0.92, 3.90), Vector3(0.0, 0.82, -2.35), red_mat)
	_add_box(Vector3(2.12, 0.78, 3.72), Vector3(0.0, 1.66, -2.35), glass_mat)
	_add_box(Vector3(2.18, 0.22, 3.90), Vector3(0.0, 2.15, -2.35), white_mat)

	_add_route_label(TRONCAL_ROUTES.pick_random(), Vector3(0.0, 2.14, 4.44))

	# 6 ruedas (3 ejes).
	var wheel_mesh := CylinderMesh.new()
	wheel_mesh.top_radius = 0.40
	wheel_mesh.bottom_radius = 0.40
	wheel_mesh.height = 0.28
	wheel_mesh.radial_segments = 12
	var rot := Vector3(0.0, 0.0, PI * 0.5)
	for wz: float in [3.4, 1.0, -3.2]:
		add_mesh_part(_visual, wheel_mesh, tire_mat, Vector3(-1.08, 0.40, wz), rot)
		add_mesh_part(_visual, wheel_mesh, tire_mat, Vector3(1.08, 0.40, wz), rot)

	_add_lights(0.76, 0.66, 4.42, -4.32, head_mat, tail_mat)
	return Vector3(2.18, 2.28, 8.75)


## 5. Moto urbana con conductor y parrillero hechos con primitivas.
func _build_moto(body_mat: Material, trim_mat: Material, tire_mat: Material, head_mat: Material, tail_mat: Material) -> Vector3:
	var vest_mat := make_material(Color(0.86, 0.96, 0.14), 0.4)
	var jeans_mat := make_material(Color(0.22, 0.36, 0.58), 0.78)
	var jacket_mat := make_material(Color(0.16, 0.18, 0.22), 0.6)
	var helmet_a := make_material(Color(0.12, 0.13, 0.16), 0.28, 0.2)
	var helmet_b := make_material(Color(0.88, 0.20, 0.20), 0.28, 0.2)

	# Ruedas delantera (+Z) y trasera (-Z).
	var wheel_mesh := CylinderMesh.new()
	wheel_mesh.top_radius = 0.34
	wheel_mesh.bottom_radius = 0.34
	wheel_mesh.height = 0.14
	wheel_mesh.radial_segments = 12
	var rot := Vector3(0.0, 0.0, PI * 0.5)
	add_mesh_part(_visual, wheel_mesh, tire_mat, Vector3(0.0, 0.34, 0.78), rot)
	add_mesh_part(_visual, wheel_mesh, tire_mat, Vector3(0.0, 0.34, -0.78), rot)

	# Chasis, tanque, manubrio y faro delantero.
	_add_box(Vector3(0.32, 0.42, 1.55), Vector3(0.0, 0.58, 0.0), body_mat)
	_add_box(Vector3(0.36, 0.26, 0.55), Vector3(0.0, 0.84, 0.32), body_mat)
	_add_box(Vector3(0.78, 0.07, 0.08), Vector3(0.0, 1.02, 0.62), trim_mat)
	_add_box(Vector3(0.22, 0.18, 0.12), Vector3(0.0, 0.88, 0.90), head_mat)
	_add_box(Vector3(0.20, 0.12, 0.10), Vector3(0.0, 0.74, -0.94), tail_mat)

	# Conductor (delante, con chaleco reflectivo) + Parrillero (detrás).
	var torso_mesh := CapsuleMesh.new()
	torso_mesh.radius = 0.20
	torso_mesh.height = 0.60
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.21
	head_mesh.height = 0.40
	var leg_mesh := CapsuleMesh.new()
	leg_mesh.radius = 0.09
	leg_mesh.height = 0.46

	# Conductor.
	add_mesh_part(_visual, torso_mesh, vest_mat, Vector3(0.0, 1.15, 0.14), Vector3(0.22, 0.0, 0.0))
	add_mesh_part(_visual, head_mesh, helmet_a, Vector3(0.0, 1.58, 0.22))
	add_mesh_part(_visual, leg_mesh, jeans_mat, Vector3(-0.20, 0.72, 0.18), Vector3(-0.3, 0.0, 0.0))
	add_mesh_part(_visual, leg_mesh, jeans_mat, Vector3(0.20, 0.72, 0.18), Vector3(-0.3, 0.0, 0.0))

	# Parrillero.
	add_mesh_part(_visual, torso_mesh, jacket_mat, Vector3(0.0, 1.20, -0.44), Vector3(0.14, 0.0, 0.0))
	add_mesh_part(_visual, head_mesh, helmet_b, Vector3(0.0, 1.64, -0.40))
	add_mesh_part(_visual, leg_mesh, jeans_mat, Vector3(-0.22, 0.74, -0.42), Vector3(-0.2, 0.0, 0.0))
	add_mesh_part(_visual, leg_mesh, jeans_mat, Vector3(0.22, 0.74, -0.42), Vector3(-0.2, 0.0, 0.0))

	return Vector3(1.10, 1.85, 2.25)


## 6. Camión de carga con platón de estacas y bultos apilados.
func _build_camion(body_mat: Material, trim_mat: Material, glass_mat: Material, tire_mat: Material, head_mat: Material, tail_mat: Material) -> Vector3:
	var wood_mat := make_material(Color(0.56, 0.36, 0.18), 0.78)
	var tarp_mat := make_material(Color(0.24, 0.56, 0.34), 0.85)
	var crate_mat := make_material(Color(0.80, 0.64, 0.38), 0.8)

	_add_box(Vector3(1.96, 0.40, 4.65), Vector3(0.0, 0.52, 0.0), trim_mat)
	# Cabina delantera (+Z).
	_add_box(Vector3(1.90, 0.82, 1.50), Vector3(0.0, 1.08, 1.50), body_mat)
	_add_box(Vector3(1.76, 0.54, 1.22), Vector3(0.0, 1.66, 1.40), glass_mat)
	_add_box(Vector3(1.80, 0.12, 1.26), Vector3(0.0, 1.96, 1.40), body_mat)
	# Platón trasero con estacas y carga variada (cajas + lona verde).
	_add_box(Vector3(2.06, 0.92, 2.95), Vector3(0.0, 1.16, -0.82), wood_mat)
	_add_box(Vector3(1.78, 0.68, 1.35), Vector3(-0.04, 1.88, -0.25), tarp_mat)
	_add_box(Vector3(0.86, 0.62, 1.10), Vector3(-0.42, 1.86, -1.55), crate_mat)
	_add_box(Vector3(0.82, 0.74, 0.95), Vector3(0.45, 1.92, -1.50), crate_mat)

	_add_wheels(0.98, 1.48, 0.38, 0.28, tire_mat)
	_add_lights(0.68, 0.80, 2.28, -2.35, head_mat, tail_mat)
	return Vector3(2.06, 2.34, 4.68)


## 7. Carro viejo clásico ochentero (compuerta cuadrada trasera, faros redondos).
func _build_clasico(body_mat: Material, trim_mat: Material, glass_mat: Material, tire_mat: Material, head_mat: Material, tail_mat: Material) -> Vector3:
	var chrome_mat := make_material(Color(0.80, 0.82, 0.86), 0.25, 0.75)

	# Capó cuadrado + compuerta hatchback inclinada hacia atrás.
	_add_box(Vector3(1.62, 0.52, 3.15), Vector3(0.0, 0.50, 0.0), body_mat)
	_add_box(Vector3(1.66, 0.12, 0.14), Vector3(0.0, 0.34, 1.62), chrome_mat)
	_add_box(Vector3(1.66, 0.12, 0.14), Vector3(0.0, 0.34, -1.62), chrome_mat)
	# Cabina alta y cuadrada muy reconocible.
	_add_box(Vector3(1.42, 0.58, 1.85), Vector3(0.0, 1.02, -0.35), glass_mat)
	_add_box(Vector3(1.46, 0.10, 1.72), Vector3(0.0, 1.34, -0.30), body_mat)
	# Parrilla frontal oscura retro.
	_add_box(Vector3(1.18, 0.24, 0.08), Vector3(0.0, 0.54, 1.59), trim_mat)

	_add_wheels(0.80, 0.98, 0.30, 0.22, tire_mat)
	_add_lights(0.56, 0.54, 1.61, -1.61, head_mat, tail_mat)
	return Vector3(1.66, 1.42, 3.25)


func _add_route_label(route_text: String, pos: Vector3) -> void:
	var bg := BoxMesh.new()
	bg.size = Vector3(1.48, 0.24, 0.06)
	add_mesh_part(_visual, bg, make_material(Color(0.08, 0.09, 0.12), 0.4), pos)

	var lbl := Label3D.new()
	lbl.text = route_text
	lbl.font_size = 28
	lbl.pixel_size = 0.0045
	lbl.modulate = Color(1.0, 0.90, 0.22)
	lbl.outline_size = 6
	lbl.outline_modulate = Color(0.05, 0.05, 0.08)
	lbl.position = pos + Vector3(0.0, 0.0, 0.045)
	_visual.add_child(lbl)


func _add_box(size: Vector3, pos: Vector3, mat: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	add_mesh_part(_visual, mesh, mat, pos)


func _add_wheels(x_offset: float, z_offset: float, radius: float, width: float, mat: Material) -> void:
	var wheel_mesh := CylinderMesh.new()
	wheel_mesh.top_radius = radius
	wheel_mesh.bottom_radius = radius
	wheel_mesh.height = width
	wheel_mesh.radial_segments = 12
	var rot := Vector3(0.0, 0.0, PI * 0.5)
	var positions := [
		Vector3(-x_offset, radius, z_offset),
		Vector3(x_offset, radius, z_offset),
		Vector3(-x_offset, radius, -z_offset),
		Vector3(x_offset, radius, -z_offset),
	]
	for p: Vector3 in positions:
		add_mesh_part(_visual, wheel_mesh, mat, p, rot)


func _add_lights(x_offset: float, y_pos: float, front_z: float, back_z: float, front_mat: Material, back_mat: Material) -> void:
	var light_mesh := BoxMesh.new()
	light_mesh.size = Vector3(0.32, 0.16, 0.08)
	add_mesh_part(_visual, light_mesh, front_mat, Vector3(-x_offset, y_pos, front_z))
	add_mesh_part(_visual, light_mesh, front_mat, Vector3(x_offset, y_pos, front_z))
	add_mesh_part(_visual, light_mesh, back_mat, Vector3(-x_offset, y_pos, back_z))
	add_mesh_part(_visual, light_mesh, back_mat, Vector3(x_offset, y_pos, back_z))
