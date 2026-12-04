class_name FollowCamera
extends Camera3D
## Cámara en tercera persona detrás y por encima del personaje,
## con seguimiento suave en X y un leve acompañamiento vertical al saltar.

@export_group("Seguimiento")
@export var target_path: NodePath = ^"../Player"
## Posición base detrás y arriba del personaje para ver bien los 3 carriles.
@export var offset := Vector3(0.0, 4.4, 7.3)
## Punto hacia delante en Z al que mira la cámara para anticipar obstáculos.
@export var look_ahead_z := -11.5
## Altura base del punto de enfoque.
@export var look_height := 1.05
## Seguimiento suave lateral.
@export_range(0.0, 1.0) var follow_x_factor := 0.42
## Seguimiento vertical sutil al saltar.
@export_range(0.0, 1.0) var follow_y_factor := 0.34
## Suavidad del desplazamiento en X.
@export var follow_smoothness := 6.0
## Suavidad del desplazamiento en Y al saltar.
@export var follow_y_smoothness := 7.0

var _target: Node3D


func _ready() -> void:
	if not target_path.is_empty():
		_target = get_node_or_null(target_path) as Node3D
	position = offset
	look_at(Vector3(0.0, look_height, look_ahead_z))


func _process(delta: float) -> void:
	var desired_x := 0.0
	var desired_y := offset.y
	var look_y := look_height
	if _target != null:
		desired_x = _target.position.x * follow_x_factor
		desired_y = offset.y + _target.position.y * follow_y_factor
		look_y = look_height + _target.position.y * (follow_y_factor * 0.65)

	var smooth_x := 1.0 - exp(-follow_smoothness * delta)
	var smooth_y := 1.0 - exp(-follow_y_smoothness * delta)
	position.x = lerpf(position.x, desired_x, smooth_x)
	position.y = lerpf(position.y, desired_y, smooth_y)
	position.z = offset.z
	look_at(Vector3(position.x * 0.55, look_y, look_ahead_z))
