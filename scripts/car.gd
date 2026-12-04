class_name CarObstacle
extends Obstacle
## Obstáculo vehículo con 3 variantes construidas con cajas y cilindros:
## Compacto, Camioneta/Camión y Bus/Furgón.

enum Variant { COMPACT, TRUCK, BUS }

## Paleta de colores variados para la carrocería.
const BODY_PALETTE: Array[Color] = [
	Color(0.88, 0.20, 0.18), # Rojo vivo
	Color(0.96, 0.76, 0.14), # Amarillo taxi
	Color(0.16, 0.48, 0.88), # Azul carretera
	Color(0.93, 0.94, 0.96), # Blanco urbano
	Color(0.18, 0.70, 0.44), # Verde menta
	Color(0.95, 0.45, 0.14), # Naranja
]

@export_group("Vehículo")
## Variante de vehículo a construir.
@export_enum("Compacto", "Camioneta", "Bus") var variant: int = Variant.COMPACT
## Color principal de la carrocería.
@export var body_color := Color(0.88, 0.20, 0.18)
## Color del vidrio de la cabina (azul semitransparente).
@export var glass_color := Color(0.45, 0.76, 0.98, 0.58)
## Escala general del vehículo.
@export_range(0.7, 1.3) var size_scale := 1.0

@onready var _visual: Node3D = $Visual as Node3D
@onready var _collision: CollisionShape3D = $CollisionShape3D as CollisionShape3D

var _built := false


func _ready() -> void:
	super._ready()
	if not _built:
		_rebuild()


## Configura variante, color y escala antes o después de entrar al árbol.
func setup_car(new_variant: int, new_color: Color, new_scale: float = 1.0) -> void:
	variant = new_variant
	body_color = new_color
	size_scale = new_scale
	if is_inside_tree():
		_rebuild()


## Construye la geometría primitiva y ajusta la caja de colisión simple.
func _rebuild() -> void:
	_built = true
	for child in _visual.get_children():
		child.queue_free()

	var body_mat := make_material(body_color, 0.35, 0.15)
	var trim_mat := make_material(Color(0.16, 0.17, 0.20), 0.7)
	var glass_mat := make_material(glass_color, 0.12, 0.1, true)
	var tire_mat := make_material(Color(0.09, 0.09, 0.10), 0.85)
	var headlight_mat := make_material(Color(1.0, 0.96, 0.78), 0.2, 0.0, false, 1.4)
	var taillight_mat := make_material(Color(1.0, 0.16, 0.14), 0.2, 0.0, false, 1.1)

	var collision_size := Vector3(1.7, 1.3, 3.1)

	match variant:
		Variant.COMPACT:
			collision_size = _build_compact(body_mat, trim_mat, glass_mat, tire_mat, headlight_mat, taillight_mat)
		Variant.TRUCK:
			collision_size = _build_truck(body_mat, trim_mat, glass_mat, tire_mat, headlight_mat, taillight_mat)
		Variant.BUS:
			collision_size = _build_bus(body_mat, trim_mat, glass_mat, tire_mat, headlight_mat, taillight_mat)

	_visual.scale = Vector3.ONE * size_scale

	# Caja de colisión simple ajustada al tamaño real (con ligero margen justo).
	var box := BoxShape3D.new()
	box.size = (collision_size * size_scale) - Vector3(0.14, 0.0, 0.16)
	_collision.shape = box
	_collision.position = Vector3(0.0, box.size.y * 0.5, 0.0)


func _build_compact(
	body_mat: Material,
	trim_mat: Material,
	glass_mat: Material,
	tire_mat: Material,
	headlight_mat: Material,
	taillight_mat: Material
) -> Vector3:
	# Carrocería inferior y parachoques.
	_add_box(Vector3(1.75, 0.58, 3.2), Vector3(0.0, 0.54, 0.0), body_mat)
	_add_box(Vector3(1.80, 0.18, 3.32), Vector3(0.0, 0.30, 0.0), trim_mat)
	# Cabina acristalada + techo.
	_add_box(Vector3(1.48, 0.48, 1.65), Vector3(0.0, 1.05, -0.10), glass_mat)
	_add_box(Vector3(1.52, 0.10, 1.60), Vector3(0.0, 1.32, -0.10), body_mat)

	_add_wheels(0.86, 1.0, 0.32, 0.24, tire_mat)
	_add_lights(0.58, 0.56, 1.62, -1.62, headlight_mat, taillight_mat)
	return Vector3(1.80, 1.38, 3.30)


func _build_truck(
	body_mat: Material,
	trim_mat: Material,
	glass_mat: Material,
	tire_mat: Material,
	headlight_mat: Material,
	taillight_mat: Material
) -> Vector3:
	var cargo_mat := make_material(Color(0.90, 0.91, 0.93), 0.55)
	# Chasis y cabina delantera (orientada hacia +Z, el frente del vehículo).
	_add_box(Vector3(1.92, 0.42, 4.3), Vector3(0.0, 0.52, 0.0), trim_mat)
	_add_box(Vector3(1.88, 0.82, 1.55), Vector3(0.0, 1.08, 1.32), body_mat)
	_add_box(Vector3(1.74, 0.54, 1.25), Vector3(0.0, 1.66, 1.22), glass_mat)
	_add_box(Vector3(1.78, 0.12, 1.30), Vector3(0.0, 1.96, 1.22), body_mat)
	# Caja de carga trasera.
	_add_box(Vector3(2.02, 1.60, 2.75), Vector3(0.0, 1.54, -0.82), cargo_mat)

	_add_wheels(0.96, 1.35, 0.38, 0.28, tire_mat)
	_add_lights(0.68, 0.80, 2.12, -2.18, headlight_mat, taillight_mat)
	return Vector3(2.02, 2.34, 4.35)


func _build_bus(
	body_mat: Material,
	trim_mat: Material,
	glass_mat: Material,
	tire_mat: Material,
	headlight_mat: Material,
	taillight_mat: Material
) -> Vector3:
	# Cuerpo principal alto y alargado.
	_add_box(Vector3(2.06, 0.88, 5.10), Vector3(0.0, 0.80, 0.0), body_mat)
	_add_box(Vector3(2.10, 0.20, 5.20), Vector3(0.0, 0.34, 0.0), trim_mat)
	# Banda de ventanas panorámicas y techo.
	_add_box(Vector3(2.00, 0.72, 4.86), Vector3(0.0, 1.58, 0.0), glass_mat)
	_add_box(Vector3(2.08, 0.24, 5.10), Vector3(0.0, 2.04, 0.0), body_mat)

	_add_wheels(1.02, 1.65, 0.38, 0.28, tire_mat)
	_add_lights(0.74, 0.66, 2.57, -2.57, headlight_mat, taillight_mat)
	return Vector3(2.10, 2.16, 5.20)


func _add_box(size: Vector3, pos: Vector3, mat: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	add_mesh_part(_visual, mesh, mat, pos)


## Crea 4 ruedas negras con cilindros compartidos para ahorrar memoria.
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


## Añade 2 faros delanteros (+Z) y 2 luces traseras (-Z).
func _add_lights(
	x_offset: float,
	y_pos: float,
	front_z: float,
	back_z: float,
	front_mat: Material,
	back_mat: Material
) -> void:
	var light_mesh := BoxMesh.new()
	light_mesh.size = Vector3(0.32, 0.16, 0.08)

	add_mesh_part(_visual, light_mesh, front_mat, Vector3(-x_offset, y_pos, front_z))
	add_mesh_part(_visual, light_mesh, front_mat, Vector3(x_offset, y_pos, front_z))
	add_mesh_part(_visual, light_mesh, back_mat, Vector3(-x_offset, y_pos, back_z))
	add_mesh_part(_visual, light_mesh, back_mat, Vector3(x_offset, y_pos, back_z))
