class_name Scenery
extends Node3D
## Decoración lateral reciclada para la carretera:
## postes de luz, árboles, señales de tránsito y edificios simples de cajas.
## Reutiliza un número fijo de bloques para mantener el rendimiento estable.

@export_group("Decoración")
## Densidad de decoración: valores mayores acercan los bloques laterales.
@export_range(0.4, 1.6) var decor_density := 1.0
## Distancia base entre bloques de decoración (unidades).
@export var base_spacing := 15.0
## Profundidad máxima donde reaparecen los bloques (oculta tras la niebla).
@export var z_far := -120.0
## Límite cercano donde los bloques se reciclan al fondo.
@export var z_near := 20.0

@export_group("Colores")
## Color del tronco de los árboles.
@export var trunk_color := Color(0.44, 0.28, 0.16)
## Tonos de verde para el follaje de los árboles.
@export var foliage_colors: Array[Color] = [
	Color(0.22, 0.56, 0.24),
	Color(0.28, 0.64, 0.28),
	Color(0.18, 0.48, 0.22),
]
## Colores suaves para los edificios de fondo.
@export var building_colors: Array[Color] = [
	Color(0.86, 0.80, 0.72), # Crema cálido
	Color(0.84, 0.64, 0.58), # Coral suave
	Color(0.62, 0.76, 0.78), # Turquesa pastel
	Color(0.68, 0.74, 0.84), # Azul grisáceo
	Color(0.86, 0.78, 0.58), # Ocre claro
]
## Color metálico para postes y señales.
@export var pole_color := Color(0.32, 0.34, 0.38)
## Color cálido del foco de las farolas.
@export var lamp_color := Color(1.0, 0.94, 0.74)

var _slices: Array[Node3D] = []
var _total_span := 140.0
var _scroll_speed := 12.0
var _scrolling := false

# Recursos compartidos entre todos los bloques para reducir llamadas de dibujo.
var _pole_mesh: CylinderMesh
var _arm_mesh: BoxMesh
var _lamp_mesh: BoxMesh
var _trunk_mesh: CylinderMesh
var _crown_big_mesh: SphereMesh
var _crown_small_mesh: SphereMesh
var _sign_post_mesh: CylinderMesh
var _sign_board_mesh: BoxMesh
var _pole_mat: StandardMaterial3D
var _lamp_mat: StandardMaterial3D
var _trunk_mat: StandardMaterial3D
var _window_mat: StandardMaterial3D
var _sign_yellow_mat: StandardMaterial3D
var _sign_red_mat: StandardMaterial3D
var _foliage_mats: Array[StandardMaterial3D] = []
var _building_mats: Array[StandardMaterial3D] = []


## Construye todos los bloques laterales según el ancho real de la carretera.
func build(road_half_width: float, sidewalk_width: float) -> void:
	for child in get_children():
		child.queue_free()
	_slices.clear()

	_init_shared_resources()

	var spacing := clampf(base_spacing / maxf(decor_density, 0.4), 7.5, 28.0)
	var span := z_near - z_far
	var slice_count := maxi(int(ceil(span / spacing)), 4)
	_total_span = slice_count * spacing

	var sidewalk_x := road_half_width + sidewalk_width * 0.55
	var grass_x := road_half_width + sidewalk_width + 2.4
	var building_x := road_half_width + sidewalk_width + 9.2

	for i in slice_count:
		var slice := Node3D.new()
		slice.position = Vector3(0.0, 0.0, z_far + i * spacing)
		add_child(slice)
		_slices.append(slice)

		# Lado izquierdo (-1) y lado derecho (+1) con variedad alternada.
		_populate_side(slice, -1.0, i, sidewalk_x, grass_x, building_x)
		_populate_side(slice, 1.0, i + 3, sidewalk_x, grass_x, building_x)


func set_scroll_speed(speed: float) -> void:
	_scroll_speed = speed


func set_scrolling(enabled: bool) -> void:
	_scrolling = enabled


func _physics_process(delta: float) -> void:
	if not _scrolling or _slices.is_empty():
		return
	var step := _scroll_speed * delta
	for slice in _slices:
		slice.position.z += step
		if slice.position.z > z_near:
			slice.position.z -= _total_span


func _init_shared_resources() -> void:
	_pole_mesh = CylinderMesh.new()
	_pole_mesh.top_radius = 0.08
	_pole_mesh.bottom_radius = 0.11
	_pole_mesh.height = 5.4
	_pole_mesh.radial_segments = 8

	_arm_mesh = BoxMesh.new()
	_arm_mesh.size = Vector3(1.5, 0.12, 0.12)

	_lamp_mesh = BoxMesh.new()
	_lamp_mesh.size = Vector3(0.55, 0.14, 0.28)

	_trunk_mesh = CylinderMesh.new()
	_trunk_mesh.top_radius = 0.18
	_trunk_mesh.bottom_radius = 0.28
	_trunk_mesh.height = 2.0
	_trunk_mesh.radial_segments = 8

	_crown_big_mesh = SphereMesh.new()
	_crown_big_mesh.radius = 1.25
	_crown_big_mesh.height = 2.3
	_crown_big_mesh.radial_segments = 10
	_crown_big_mesh.rings = 6

	_crown_small_mesh = SphereMesh.new()
	_crown_small_mesh.radius = 0.85
	_crown_small_mesh.height = 1.6
	_crown_small_mesh.radial_segments = 8
	_crown_small_mesh.rings = 5

	_sign_post_mesh = CylinderMesh.new()
	_sign_post_mesh.top_radius = 0.05
	_sign_post_mesh.bottom_radius = 0.06
	_sign_post_mesh.height = 2.4
	_sign_post_mesh.radial_segments = 6

	_sign_board_mesh = BoxMesh.new()
	_sign_board_mesh.size = Vector3(0.75, 0.75, 0.08)

	_pole_mat = Obstacle.make_material(pole_color, 0.5, 0.35)
	_lamp_mat = Obstacle.make_material(lamp_color, 0.2, 0.0, false, 1.2)
	_trunk_mat = Obstacle.make_material(trunk_color, 0.85)
	_window_mat = Obstacle.make_material(Color(0.32, 0.44, 0.56), 0.25, 0.15)
	_sign_yellow_mat = Obstacle.make_material(Color(0.98, 0.78, 0.12), 0.45)
	_sign_red_mat = Obstacle.make_material(Color(0.88, 0.20, 0.18), 0.45)

	_foliage_mats.clear()
	for c in foliage_colors:
		_foliage_mats.append(Obstacle.make_material(c, 0.85))
	if _foliage_mats.is_empty():
		_foliage_mats.append(Obstacle.make_material(Color(0.24, 0.58, 0.25), 0.85))

	_building_mats.clear()
	for c in building_colors:
		_building_mats.append(Obstacle.make_material(c, 0.75))
	if _building_mats.is_empty():
		_building_mats.append(Obstacle.make_material(Color(0.82, 0.78, 0.72), 0.75))


func _populate_side(
	slice: Node3D,
	side: float,
	pattern: int,
	sidewalk_x: float,
	grass_x: float,
	building_x: float
) -> void:
	# Poste de luz alternado cada dos bloques sobre la acera.
	if pattern % 2 == 0:
		_add_streetlamp(slice, side * sidewalk_x, side)
	elif pattern % 4 == 1:
		# Señal de tránsito en bloques intermedios.
		_add_traffic_sign(slice, side * (sidewalk_x - 0.15), pattern)

	# Árbol sobre el césped (variando distancia y altura ligeramente).
	var tree_z := 2.4 if pattern % 2 == 0 else -2.2
	var tree_scale := 0.88 + float(pattern % 3) * 0.16
	var foliage_mat := _foliage_mats[pattern % _foliage_mats.size()]
	_add_tree(slice, side * (grass_x + float(pattern % 2) * 1.1), tree_z, tree_scale, foliage_mat)

	# Edificio de fondo (cajas de colores suaves con bandas simples de ventanas).
	if pattern % 3 != 2:
		var width := 5.2 + float(pattern % 3) * 1.4
		var height := 6.5 + float((pattern * 2) % 5) * 2.2
		var depth := 6.0 + float(pattern % 2) * 2.2
		var b_mat := _building_mats[pattern % _building_mats.size()]
		_add_building(slice, side * (building_x + width * 0.35), width, height, depth, b_mat)


func _add_streetlamp(parent: Node3D, x: float, side: float) -> void:
	Obstacle.add_mesh_part(parent, _pole_mesh, _pole_mat, Vector3(x, 2.7, 0.0))
	# El brazo apunta hacia la carretera.
	var inward := -side
	Obstacle.add_mesh_part(parent, _arm_mesh, _pole_mat, Vector3(x + inward * 0.7, 5.35, 0.0))
	Obstacle.add_mesh_part(parent, _lamp_mesh, _lamp_mat, Vector3(x + inward * 1.25, 5.24, 0.0))


func _add_traffic_sign(parent: Node3D, x: float, pattern: int) -> void:
	Obstacle.add_mesh_part(parent, _sign_post_mesh, _pole_mat, Vector3(x, 1.2, 0.0))
	var is_warning := (pattern % 8) < 4
	var mat := _sign_yellow_mat if is_warning else _sign_red_mat
	var rot := Vector3(0.0, 0.0, PI * 0.25 if is_warning else 0.0)
	Obstacle.add_mesh_part(parent, _sign_board_mesh, mat, Vector3(x, 2.45, 0.0), rot)


func _add_tree(parent: Node3D, x: float, z: float, scale_factor: float, foliage_mat: Material) -> void:
	var tree := Node3D.new()
	tree.position = Vector3(x, 0.0, z)
	tree.scale = Vector3.ONE * scale_factor
	parent.add_child(tree)

	Obstacle.add_mesh_part(tree, _trunk_mesh, _trunk_mat, Vector3(0.0, 1.0, 0.0))
	Obstacle.add_mesh_part(tree, _crown_big_mesh, foliage_mat, Vector3(0.0, 2.55, 0.0))
	Obstacle.add_mesh_part(tree, _crown_small_mesh, foliage_mat, Vector3(0.55, 3.35, -0.2))


func _add_building(
	parent: Node3D,
	x: float,
	width: float,
	height: float,
	depth: float,
	mat: Material
) -> void:
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(width, height, depth)
	Obstacle.add_mesh_part(parent, body_mesh, mat, Vector3(x, height * 0.5, 0.0))

	# Dos bandas horizontales que sugieren pisos de ventanas con muy pocos nodos.
	var band_mesh := BoxMesh.new()
	band_mesh.size = Vector3(width + 0.08, 0.75, depth - 0.8)
	Obstacle.add_mesh_part(parent, band_mesh, _window_mat, Vector3(x, height * 0.42, 0.0))
	Obstacle.add_mesh_part(parent, band_mesh, _window_mat, Vector3(x, height * 0.72, 0.0))
