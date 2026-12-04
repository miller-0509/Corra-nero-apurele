class_name FollowCamera
extends Camera3D
## Cámara en tercera persona situada detrás y por encima del personaje,
## con seguimiento suave y sutil en el eje X para ver bien los carriles.

@export_group("Seguimiento")
## Nodo objetivo a seguir (normalmente el jugador).
@export var target_path: NodePath = ^"../Player"
## Posición relativa detrás y por encima del personaje.
@export var offset := Vector3(0.0, 4.3, 7.2)
## Punto hacia delante en Z al que mira la cámara para anticipar obstáculos.
@export var look_ahead_z := -11.0
## Altura del punto de enfoque sobre la carretera.
@export var look_height := 1.0
## Proporción del desplazamiento lateral del jugador que acompaña la cámara.
@export_range(0.0, 1.0) var follow_x_factor := 0.42
## Suavidad del seguimiento lateral.
@export var follow_smoothness := 6.0

var _target: Node3D


func _ready() -> void:
	if not target_path.is_empty():
		_target = get_node_or_null(target_path) as Node3D
	position = offset
	look_at(Vector3(0.0, look_height, look_ahead_z))


func _process(delta: float) -> void:
	var desired_x := 0.0
	if _target != null:
		desired_x = _target.position.x * follow_x_factor
	var smooth := 1.0 - exp(-follow_smoothness * delta)
	position.x = lerpf(position.x, desired_x, smooth)
	position.y = offset.y
	position.z = offset.z
	look_at(Vector3(position.x * 0.55, look_height, look_ahead_z))
