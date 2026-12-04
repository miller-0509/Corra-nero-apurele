class_name PotholeObstacle
extends Obstacle
## Obstáculo bache: disco plano muy oscuro a nivel del asfalto
## con borde ligeramente elevado y fragmentos de asfalto roto.

@export_group("Bache")
## Radio base del bache (unidades).
@export_range(0.6, 1.5) var radius := 0.95
## Color del interior profundo del bache.
@export var hole_color := Color(0.05, 0.05, 0.07)
## Color del borde de asfalto roto.
@export var rim_color := Color(0.30, 0.30, 0.34)

@onready var _visual: Node3D = $Visual as Node3D
@onready var _collision: CollisionShape3D = $CollisionShape3D as CollisionShape3D

var _built := false


func _ready() -> void:
	super._ready()
	if not _built:
		_rebuild()


## Ajusta el radio del bache y reconstruye su geometría.
func setup_pothole(new_radius: float) -> void:
	radius = new_radius
	if is_inside_tree():
		_rebuild()


func _rebuild() -> void:
	_built = true
	for child in _visual.get_children():
		child.queue_free()

	var rim_mat := make_material(rim_color, 0.92)
	var hole_mat := make_material(hole_color, 0.95)
	var inner_mat := make_material(Color(0.11, 0.11, 0.14), 0.9)

	# Borde exterior ligeramente elevado de asfalto levantado.
	var rim_mesh := CylinderMesh.new()
	rim_mesh.top_radius = radius * 1.14
	rim_mesh.bottom_radius = radius * 1.24
	rim_mesh.height = 0.08
	rim_mesh.radial_segments = 14
	add_mesh_part(_visual, rim_mesh, rim_mat, Vector3(0.0, 0.04, 0.0))

	# Anillo intermedio para dar profundidad visual al cráter.
	var mid_mesh := CylinderMesh.new()
	mid_mesh.top_radius = radius * 0.98
	mid_mesh.bottom_radius = radius * 0.96
	mid_mesh.height = 0.085
	mid_mesh.radial_segments = 14
	add_mesh_part(_visual, mid_mesh, inner_mat, Vector3(0.0, 0.043, 0.0))

	# Centro oscuro del bache.
	var hole_mesh := CylinderMesh.new()
	hole_mesh.top_radius = radius * 0.80
	hole_mesh.bottom_radius = radius * 0.78
	hole_mesh.height = 0.09
	hole_mesh.radial_segments = 12
	add_mesh_part(_visual, hole_mesh, hole_mat, Vector3(0.0, 0.046, 0.0))

	# Pequeños trozos de asfalto sueltos alrededor del borde (solo 3 nodos).
	var chunk_mesh := BoxMesh.new()
	chunk_mesh.size = Vector3(0.24, 0.09, 0.18)
	var angles := [0.4, 2.3, 4.4]
	for a: float in angles:
		var offset := Vector3(cos(a) * radius * 1.05, 0.055, sin(a) * radius * 1.05)
		add_mesh_part(_visual, chunk_mesh, rim_mat, offset, Vector3(0.0, a, 0.0))

	# Caja de colisión simple ajustada al agujero principal.
	var box := BoxShape3D.new()
	box.size = Vector3(radius * 1.55, 0.55, radius * 1.55)
	_collision.shape = box
	_collision.position = Vector3(0.0, 0.28, 0.0)
