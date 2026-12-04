class_name ConeObstacle
extends Obstacle
## Obstáculo cono de tráfico: puede aparecer solo o en pareja,
## construido con conos/cilindros naranja y banda reflectante blanca.

@export_group("Cono")
## Color naranja del cono.
@export var cone_color := Color(1.0, 0.40, 0.05)
## Color de la franja reflectante.
@export var stripe_color := Color(0.96, 0.97, 0.98)
## Escala del cono.
@export_range(0.8, 1.4) var cone_scale := 1.0
## Cantidad de conos en fila lateral (1 o 2).
@export_range(1, 2) var cone_count := 1

@onready var _visual: Node3D = $Visual as Node3D
@onready var _collision: CollisionShape3D = $CollisionShape3D as CollisionShape3D

var _built := false


func _ready() -> void:
	super._ready()
	if not _built:
		_rebuild()


## Configura cantidad y tamaño de los conos.
func setup_cone(new_count: int = 1, new_scale: float = 1.0) -> void:
	cone_count = clampi(new_count, 1, 2)
	cone_scale = new_scale
	if is_inside_tree():
		_rebuild()


func _rebuild() -> void:
	_built = true
	for child in _visual.get_children():
		child.queue_free()

	var orange_mat := make_material(cone_color, 0.45)
	var white_mat := make_material(stripe_color, 0.35, 0.0, false, 0.2)
	var base_mat := make_material(Color(0.14, 0.14, 0.16), 0.85)

	var base_mesh := BoxMesh.new()
	base_mesh.size = Vector3(0.72, 0.08, 0.72)

	var body_mesh := CylinderMesh.new()
	body_mesh.top_radius = 0.07
	body_mesh.bottom_radius = 0.32
	body_mesh.height = 0.88
	body_mesh.radial_segments = 12

	var stripe_mesh := CylinderMesh.new()
	stripe_mesh.top_radius = 0.155
	stripe_mesh.bottom_radius = 0.22
	stripe_mesh.height = 0.22
	stripe_mesh.radial_segments = 12

	var offsets: Array[float] = []
	if cone_count == 1:
		offsets.append(0.0)
	else:
		offsets.append(-0.52)
		offsets.append(0.52)
	for x: float in offsets:
		add_mesh_part(_visual, base_mesh, base_mat, Vector3(x, 0.04, 0.0))
		add_mesh_part(_visual, body_mesh, orange_mat, Vector3(x, 0.52, 0.0))
		add_mesh_part(_visual, stripe_mesh, white_mat, Vector3(x, 0.56, 0.0))

	_visual.scale = Vector3.ONE * cone_scale

	var width := (0.68 if cone_count == 1 else 1.72) * cone_scale
	var box := BoxShape3D.new()
	box.size = Vector3(width, 0.92 * cone_scale, 0.68 * cone_scale)
	_collision.shape = box
	_collision.position = Vector3(0.0, box.size.y * 0.5, 0.0)
