class_name Obstacle
extends Area3D
## Clase base para todos los obstáculos de la carretera.
## Avanza hacia el jugador a la velocidad asignada y se elimina
## automáticamente al quedar detrás para no acumular memoria.

@export_group("Movimiento")
## Velocidad de desplazamiento hacia el jugador (unidades/segundo).
@export var speed := 12.0
## Coordenada Z a partir de la cual el obstáculo ya pasó al jugador.
@export var despawn_z := 14.0


func _ready() -> void:
	add_to_group("obstacles")
	# Solo el jugador detecta colisiones; los obstáculos no se chequean entre sí.
	monitoring = false
	monitorable = true


func _physics_process(delta: float) -> void:
	position.z += speed * delta
	if position.z > despawn_z:
		queue_free()


## Utilidad compartida para crear materiales simples de color sólido.
static func make_material(
	color: Color,
	roughness: float = 0.55,
	metallic: float = 0.0,
	transparent: bool = false,
	emission_energy: float = 0.0
) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	if transparent:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = emission_energy
	return mat


## Utilidad compartida para añadir una malla primitiva como hija de un nodo.
static func add_mesh_part(
	parent: Node3D,
	mesh: Mesh,
	material: Material,
	pos: Vector3,
	rot: Vector3 = Vector3.ZERO
) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = pos
	instance.rotation = rot
	parent.add_child(instance)
	return instance
