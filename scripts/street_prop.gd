class_name StreetPropObstacle
extends Obstacle
## Obstáculos típicos de calle colombiana diferenciados claramente por altura:
## - BAJOS (se saltan): Bache, Alcantarilla abierta, Cono, Barril, Escombros, Baranda de obra.
## - ALTOS (cambiar de carril): Carretilla de frutas con sombrilla, Puesto de empanadas con toldo.

enum PropType {
	BACHE,
	ALCANTARILLA,
	CONO,
	BARRIL,
	ESCOMBROS,
	BARANDA_OBRA,
	CARRETILLA_FRUTAS,
	PUESTO_EMPANADAS,
}

@export_group("Obstáculo de Calle")
@export_enum(
	"Bache",
	"Alcantarilla abierta",
	"Cono de tráfico",
	"Barril",
	"Escombros",
	"Baranda de obra",
	"Carretilla de frutas",
	"Puesto de empanadas"
) var prop_type: int = PropType.BACHE
@export_range(0.8, 1.3) var prop_scale := 1.0
@export var accent_color := Color(1.0, 0.44, 0.06)

@onready var _visual: Node3D = $Visual as Node3D
@onready var _collision: CollisionShape3D = $CollisionShape3D as CollisionShape3D

var _built := false


func _ready() -> void:
	reaction_category = "street"
	super._ready()
	if not _built:
		_rebuild()
	play_spawn_entrance(_visual)


## Configura tipo, escala y color de acento antes o después de entrar a la escena.
func setup_prop(new_type: int, new_scale: float = 1.0, new_accent: Color = Color(1.0, 0.44, 0.06)) -> void:
	prop_type = clampi(new_type, 0, PropType.PUESTO_EMPANADAS)
	prop_scale = new_scale
	accent_color = new_accent
	if is_inside_tree():
		_rebuild()


func _rebuild() -> void:
	_built = true
	for child in _visual.get_children():
		_visual.remove_child(child)
		child.queue_free()

	var col_size := Vector3(1.5, 0.5, 1.5)
	is_low = true

	match prop_type:
		PropType.BACHE:
			is_low = true
			col_size = _build_bache()
		PropType.ALCANTARILLA:
			is_low = true
			col_size = _build_alcantarilla()
		PropType.CONO:
			is_low = true
			col_size = _build_cono()
		PropType.BARRIL:
			is_low = true
			col_size = _build_barril()
		PropType.ESCOMBROS:
			is_low = true
			col_size = _build_escombros()
		PropType.BARANDA_OBRA:
			is_low = true
			col_size = _build_baranda_obra()
		PropType.CARRETILLA_FRUTAS:
			is_low = false
			col_size = _build_carretilla_frutas()
		PropType.PUESTO_EMPANADAS:
			is_low = false
			col_size = _build_puesto_empanadas()

	_visual.scale = Vector3.ONE * prop_scale
	var scaled_size := col_size * prop_scale
	obstacle_height = scaled_size.y

	var box := BoxShape3D.new()
	box.size = scaled_size
	_collision.shape = box
	_collision.position = Vector3(0.0, box.size.y * 0.5, 0.0)
	update_near_miss_zone(box.size, _collision.position.y)


func _build_bache() -> Vector3:
	var rim_mat := make_material(Color(0.30, 0.30, 0.34), 0.92)
	var hole_mat := make_material(Color(0.05, 0.05, 0.07), 0.95)
	var rim := CylinderMesh.new()
	rim.top_radius = 1.08
	rim.bottom_radius = 1.18
	rim.height = 0.08
	rim.radial_segments = 14
	add_mesh_part(_visual, rim, rim_mat, Vector3(0.0, 0.04, 0.0))

	var hole := CylinderMesh.new()
	hole.top_radius = 0.84
	hole.bottom_radius = 0.80
	hole.height = 0.09
	hole.radial_segments = 12
	add_mesh_part(_visual, hole, hole_mat, Vector3(0.0, 0.048, 0.0))
	return Vector3(1.65, 0.45, 1.65)


func _build_alcantarilla() -> Vector3:
	var iron_mat := make_material(Color(0.28, 0.30, 0.34), 0.6, 0.45)
	var deep_mat := make_material(Color(0.03, 0.03, 0.05), 0.95)
	var warn_mat := make_material(Color(0.98, 0.78, 0.08), 0.45)

	# Boca abierta oscura + aro metálico.
	var ring := CylinderMesh.new()
	ring.top_radius = 0.86
	ring.bottom_radius = 0.90
	ring.height = 0.08
	ring.radial_segments = 14
	add_mesh_part(_visual, ring, iron_mat, Vector3(0.0, 0.04, 0.0))

	var pit := CylinderMesh.new()
	pit.top_radius = 0.72
	pit.bottom_radius = 0.72
	pit.height = 0.09
	pit.radial_segments = 14
	add_mesh_part(_visual, pit, deep_mat, Vector3(0.0, 0.048, 0.0))

	# Tapa metálica corrida a un lado y palo con banderita amarilla de aviso.
	var lid := CylinderMesh.new()
	lid.top_radius = 0.68
	lid.bottom_radius = 0.68
	lid.height = 0.07
	lid.radial_segments = 14
	add_mesh_part(_visual, lid, iron_mat, Vector3(0.75, 0.07, -0.35), Vector3(0.0, 0.0, 0.14))

	var stick := CylinderMesh.new()
	stick.top_radius = 0.03
	stick.bottom_radius = 0.035
	stick.height = 0.80
	add_mesh_part(_visual, stick, iron_mat, Vector3(-0.65, 0.40, 0.0))
	var flag := BoxMesh.new()
	flag.size = Vector3(0.32, 0.18, 0.03)
	add_mesh_part(_visual, flag, warn_mat, Vector3(-0.48, 0.70, 0.0))
	return Vector3(1.65, 0.55, 1.50)


func _build_cono() -> Vector3:
	var orange_mat := make_material(accent_color, 0.45)
	var white_mat := make_material(Color(0.96, 0.97, 0.98), 0.35, 0.0, false, 0.2)
	var base_mat := make_material(Color(0.14, 0.14, 0.16), 0.85)

	var base := BoxMesh.new()
	base.size = Vector3(0.70, 0.08, 0.70)
	var body := CylinderMesh.new()
	body.top_radius = 0.07
	body.bottom_radius = 0.32
	body.height = 0.84
	body.radial_segments = 12
	var stripe := CylinderMesh.new()
	stripe.top_radius = 0.155
	stripe.bottom_radius = 0.22
	stripe.height = 0.20
	stripe.radial_segments = 12

	for x: float in [-0.52, 0.52]:
		add_mesh_part(_visual, base, base_mat, Vector3(x, 0.04, 0.0))
		add_mesh_part(_visual, body, orange_mat, Vector3(x, 0.50, 0.0))
		add_mesh_part(_visual, stripe, white_mat, Vector3(x, 0.54, 0.0))
	return Vector3(1.70, 0.88, 0.70)


func _build_barril() -> Vector3:
	var drum_mat := make_material(Color(0.12, 0.44, 0.84), 0.42, 0.25)
	var band_mat := make_material(Color(0.96, 0.82, 0.12), 0.4)

	var drum := CylinderMesh.new()
	drum.top_radius = 0.42
	drum.bottom_radius = 0.42
	drum.height = 0.94
	drum.radial_segments = 14
	var band := CylinderMesh.new()
	band.top_radius = 0.44
	band.bottom_radius = 0.44
	band.height = 0.14
	band.radial_segments = 14

	add_mesh_part(_visual, drum, drum_mat, Vector3(0.0, 0.47, 0.0))
	add_mesh_part(_visual, band, band_mat, Vector3(0.0, 0.50, 0.0))
	return Vector3(0.95, 0.92, 0.95)


func _build_escombros() -> Vector3:
	var concrete_mat := make_material(Color(0.56, 0.55, 0.52), 0.92)
	var brick_mat := make_material(Color(0.72, 0.34, 0.22), 0.88)

	var mound := SphereMesh.new()
	mound.radius = 0.95
	mound.height = 0.95
	mound.radial_segments = 10
	mound.rings = 5
	add_mesh_part(_visual, mound, concrete_mat, Vector3(0.0, 0.24, 0.0))

	var chunk := BoxMesh.new()
	chunk.size = Vector3(0.45, 0.34, 0.42)
	add_mesh_part(_visual, chunk, brick_mat, Vector3(-0.42, 0.38, 0.22), Vector3(0.2, 0.5, 0.3))
	add_mesh_part(_visual, chunk, concrete_mat, Vector3(0.44, 0.34, -0.18), Vector3(-0.3, 0.9, 0.2))
	add_mesh_part(_visual, chunk, brick_mat, Vector3(0.08, 0.62, 0.05), Vector3(0.4, 0.3, -0.2))
	return Vector3(1.75, 0.80, 1.45)


func _build_baranda_obra() -> Vector3:
	var yellow_mat := make_material(Color(0.98, 0.78, 0.08), 0.45)
	var black_mat := make_material(Color(0.12, 0.12, 0.14), 0.7)

	# Dos patas laterales y tablero horizontal bajo rayado amarillo/negro (saltable).
	var leg := BoxMesh.new()
	leg.size = Vector3(0.12, 0.88, 0.56)
	add_mesh_part(_visual, leg, black_mat, Vector3(-1.05, 0.44, 0.0))
	add_mesh_part(_visual, leg, black_mat, Vector3(1.05, 0.44, 0.0))

	var board := BoxMesh.new()
	board.size = Vector3(2.35, 0.32, 0.10)
	add_mesh_part(_visual, board, yellow_mat, Vector3(0.0, 0.68, 0.0))

	var stripe := BoxMesh.new()
	stripe.size = Vector3(0.26, 0.33, 0.12)
	for sx: float in [-0.72, 0.0, 0.72]:
		add_mesh_part(_visual, stripe, black_mat, Vector3(sx, 0.68, 0.0), Vector3(0.0, 0.0, 0.35))
	return Vector3(2.35, 0.90, 0.65)


## Obstáculo ALTO: carretilla de madera llena de frutas + sombrilla tricolor.
func _build_carretilla_frutas() -> Vector3:
	var wood_mat := make_material(Color(0.56, 0.36, 0.18), 0.78)
	var tire_mat := make_material(Color(0.10, 0.10, 0.12), 0.85)
	var pole_mat := make_material(Color(0.75, 0.77, 0.80), 0.4, 0.5)
	var umbrella_mat := make_material(Color(0.92, 0.18, 0.22), 0.55)
	var fruit_orange := make_material(Color(1.0, 0.54, 0.08), 0.45)
	var fruit_green := make_material(Color(0.24, 0.68, 0.22), 0.48)
	var fruit_yellow := make_material(Color(0.98, 0.84, 0.14), 0.45)

	# Plataforma de madera + ruedas.
	var bed := BoxMesh.new()
	bed.size = Vector3(1.70, 0.45, 2.15)
	add_mesh_part(_visual, bed, wood_mat, Vector3(0.0, 0.74, 0.0))

	var wheel := CylinderMesh.new()
	wheel.top_radius = 0.36
	wheel.bottom_radius = 0.36
	wheel.height = 0.12
	wheel.radial_segments = 12
	var wrot := Vector3(0.0, 0.0, PI * 0.5)
	add_mesh_part(_visual, wheel, tire_mat, Vector3(-0.88, 0.36, 0.0), wrot)
	add_mesh_part(_visual, wheel, tire_mat, Vector3(0.88, 0.36, 0.0), wrot)

	# Montones de frutas coloridas (naranjas, aguacates, bananos/mangos).
	var fruit := SphereMesh.new()
	fruit.radius = 0.32
	fruit.height = 0.52
	add_mesh_part(_visual, fruit, fruit_orange, Vector3(-0.42, 1.08, 0.45))
	add_mesh_part(_visual, fruit, fruit_yellow, Vector3(0.38, 1.08, 0.40))
	add_mesh_part(_visual, fruit, fruit_green, Vector3(-0.35, 1.08, -0.45))
	add_mesh_part(_visual, fruit, fruit_orange, Vector3(0.40, 1.08, -0.40))

	# Sombrilla alta (deja muy claro que es un obstáculo ALTO).
	var pole := CylinderMesh.new()
	pole.top_radius = 0.045
	pole.bottom_radius = 0.05
	pole.height = 1.85
	add_mesh_part(_visual, pole, pole_mat, Vector3(0.0, 1.65, 0.0))

	var canopy := CylinderMesh.new()
	canopy.top_radius = 0.18
	canopy.bottom_radius = 1.25
	canopy.height = 0.42
	canopy.radial_segments = 8
	add_mesh_part(_visual, canopy, umbrella_mat, Vector3(0.0, 2.52, 0.0))
	return Vector3(1.85, 2.45, 2.20)


## Obstáculo ALTO: puesto callejero de empanadas con vitrina y toldo.
func _build_puesto_empanadas() -> Vector3:
	var cart_mat := make_material(Color(0.95, 0.78, 0.12), 0.48)
	var red_mat := make_material(Color(0.86, 0.16, 0.18), 0.52)
	var glass_mat := make_material(Color(0.75, 0.90, 0.98, 0.45), 0.15, 0.0, true)
	var emp_mat := make_material(Color(0.88, 0.56, 0.14), 0.6)
	var pole_mat := make_material(Color(0.74, 0.76, 0.80), 0.35, 0.5)

	# Mostrador amarillo + vitrina con empanadas doradas.
	var body := BoxMesh.new()
	body.size = Vector3(1.75, 0.96, 1.35)
	add_mesh_part(_visual, body, cart_mat, Vector3(0.0, 0.54, 0.0))

	var showcase := BoxMesh.new()
	showcase.size = Vector3(1.45, 0.46, 0.95)
	add_mesh_part(_visual, showcase, glass_mat, Vector3(0.0, 1.24, 0.0))

	var emp := SphereMesh.new()
	emp.radius = 0.16
	emp.height = 0.18
	for ex: float in [-0.40, 0.0, 0.40]:
		add_mesh_part(_visual, emp, emp_mat, Vector3(ex, 1.12, 0.0))

	# Postes y techo/toldo rojo con letrero "EMPANADAS".
	var post := CylinderMesh.new()
	post.top_radius = 0.035
	post.bottom_radius = 0.035
	post.height = 1.45
	for sx: float in [-0.78, 0.78]:
		for sz: float in [-0.58, 0.58]:
			add_mesh_part(_visual, post, pole_mat, Vector3(sx, 1.65, sz))

	var roof := PrismMesh.new()
	roof.size = Vector3(2.05, 0.44, 1.65)
	add_mesh_part(_visual, roof, red_mat, Vector3(0.0, 2.52, 0.0))

	var lbl := Label3D.new()
	lbl.text = "EMPANADAS"
	lbl.font_size = 34
	lbl.pixel_size = 0.0045
	lbl.modulate = Color(1.0, 0.95, 0.4)
	lbl.outline_size = 8
	lbl.outline_modulate = Color(0.4, 0.05, 0.05)
	lbl.position = Vector3(0.0, 2.34, 0.86)
	_visual.add_child(lbl)
	return Vector3(1.85, 2.55, 1.50)
