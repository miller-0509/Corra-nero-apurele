class_name Player
extends Area3D
## Personaje corredor original construido con primitivas 3D y animado por código.
## Mantiene una caja de colisión simple (Area3D + BoxShape3D) independiente
## de la inclinación, el rebote y la caída de Game Over.

enum AnimMode { IDLE, RUNNING, PAUSED, GAME_OVER }

@export_group("Movimiento")
## Velocidad máxima lateral (unidades/segundo).
@export var max_speed := 9.5
## Suavidad de aceleración y frenado lateral.
@export var acceleration := 12.0
## Inclinación máxima del cuerpo al cambiar de carril (grados).
@export_range(0.0, 30.0) var max_tilt := 14.0

@export_group("Límites de la carretera")
## Posición mínima en el eje X (se sincroniza automáticamente con Road).
@export var min_x := -4.4
## Posición máxima en el eje X (se sincroniza automáticamente con Road).
@export var max_x := 4.4

@export_group("Animación")
## Frecuencia base del ciclo de carrera (rad/s).
@export var run_anim_speed := 12.5
## Amplitud del balanceo de piernas (radianes).
@export var leg_swing := 0.85
## Amplitud del balanceo de brazos (radianes).
@export var arm_swing := 0.72
## Altura del rebote vertical al correr.
@export var run_bounce := 0.11

@export_group("Paleta del personaje")
## Color principal de la sudadera / cuerpo.
@export var suit_color := Color(0.08, 0.72, 0.96)
## Color vivo para gorra al revés y zapatillas.
@export var accent_color := Color(1.0, 0.34, 0.20)
## Color de la mochila y detalles de la gorra.
@export var pack_color := Color(1.0, 0.82, 0.14)
## Color del pantalón / piernas.
@export var pants_color := Color(0.12, 0.19, 0.32)

@onready var _visual_root: Node3D = $VisualRoot as Node3D

var _body_pivot: Node3D
var _head_pivot: Node3D
var _left_arm_pivot: Node3D
var _right_arm_pivot: Node3D
var _left_leg_pivot: Node3D
var _right_leg_pivot: Node3D

var _base_body_y := 0.92
var _velocity_x := 0.0
var _anim_mode: AnimMode = AnimMode.IDLE
var _anim_time := 0.0
var _speed_factor := 1.0
var _game_over_tween: Tween


func _ready() -> void:
	_build_character()
	set_anim_mode(AnimMode.IDLE)


## Sincroniza los límites laterales con el ancho real de la carretera.
func set_road_limits(limit_x: float) -> void:
	min_x = -absf(limit_x)
	max_x = absf(limit_x)
	position.x = clampf(position.x, min_x, max_x)


## Ajusta el ritmo de la animación de carrera según la velocidad del juego.
func set_run_speed_factor(factor: float) -> void:
	_speed_factor = clampf(factor, 0.8, 1.8)


## Cambia el modo de animación (menú, carrera, pausa o caída de Game Over).
func set_anim_mode(mode: AnimMode) -> void:
	_anim_mode = mode
	if mode == AnimMode.RUNNING:
		# Al empezar a correr, cancela cualquier tween previo y limpia poses.
		if _game_over_tween != null and _game_over_tween.is_valid():
			_game_over_tween.kill()
		_visual_root.position = Vector3.ZERO
		_visual_root.rotation.x = 0.0
	elif mode == AnimMode.GAME_OVER:
		_velocity_x = 0.0
		_play_game_over_animation()


func _physics_process(delta: float) -> void:
	if _anim_mode != AnimMode.RUNNING:
		return

	var axis := Input.get_axis("move_left", "move_right")
	var target_velocity := axis * max_speed
	var smooth := 1.0 - exp(-acceleration * delta)
	_velocity_x = lerpf(_velocity_x, target_velocity, smooth)

	# Límite en X coincidente con los bordes de la carretera.
	position.x = clampf(position.x + _velocity_x * delta, min_x, max_x)
	if (position.x <= min_x and _velocity_x < 0.0) or (position.x >= max_x and _velocity_x > 0.0):
		_velocity_x = 0.0

	# Inclinación suave hacia el lado del cambio de carril.
	var tilt_ratio := _velocity_x / maxf(max_speed, 1.0)
	var target_tilt := -deg_to_rad(max_tilt) * tilt_ratio
	_visual_root.rotation.z = lerpf(_visual_root.rotation.z, target_tilt, smooth)


func _process(delta: float) -> void:
	match _anim_mode:
		AnimMode.IDLE:
			_update_idle_animation(delta)
		AnimMode.RUNNING:
			_update_run_animation(delta)
		AnimMode.PAUSED, AnimMode.GAME_OVER:
			pass


## Animación de espera en la pantalla de inicio: se gira hacia la cámara,
## respira suavemente y saluda con el brazo derecho.
func _update_idle_animation(delta: float) -> void:
	_anim_time += delta
	var smooth := 1.0 - exp(-8.0 * delta)

	# Gira 3/4 hacia la cámara para mostrar las gafas, la gorra y el saludo.
	_visual_root.rotation.y = lerpf(_visual_root.rotation.y, deg_to_rad(148.0), smooth)
	_visual_root.rotation.z = lerpf(_visual_root.rotation.z, 0.0, smooth)

	# Respiración suave del cuerpo y ligero cabeceo.
	_body_pivot.position.y = _base_body_y + sin(_anim_time * 2.6) * 0.035
	_body_pivot.rotation.y = sin(_anim_time * 1.4) * 0.05
	_head_pivot.rotation.z = sin(_anim_time * 2.0) * 0.06
	_head_pivot.rotation.x = sin(_anim_time * 2.6) * 0.03

	# Piernas firmes y brazo izquierdo relajado.
	_left_leg_pivot.rotation.x = lerpf(_left_leg_pivot.rotation.x, 0.0, smooth)
	_right_leg_pivot.rotation.x = lerpf(_right_leg_pivot.rotation.x, 0.0, smooth)
	_left_arm_pivot.rotation.x = lerpf(_left_arm_pivot.rotation.x, 0.08, smooth)
	_left_arm_pivot.rotation.z = lerpf(_left_arm_pivot.rotation.z, -0.14, smooth)

	# Brazo derecho levantado saludando amigablemente.
	_right_arm_pivot.rotation.x = lerpf(_right_arm_pivot.rotation.x, -0.25, smooth)
	_right_arm_pivot.rotation.z = 2.45 + sin(_anim_time * 6.5) * 0.28


## Animación de carrera: brazos y piernas en oposición + rebote vertical.
func _update_run_animation(delta: float) -> void:
	_anim_time += delta * run_anim_speed * _speed_factor
	var smooth := 1.0 - exp(-12.0 * delta)

	# Mira hacia adelante (-Z) a lo largo de la carretera.
	_visual_root.rotation.y = lerpf(_visual_root.rotation.y, 0.0, smooth)

	var stride := sin(_anim_time)
	_left_leg_pivot.rotation.x = stride * leg_swing
	_right_leg_pivot.rotation.x = -stride * leg_swing
	_left_arm_pivot.rotation.x = -stride * arm_swing
	_right_arm_pivot.rotation.x = stride * arm_swing
	_left_arm_pivot.rotation.z = lerpf(_left_arm_pivot.rotation.z, -0.12, smooth)
	_right_arm_pivot.rotation.z = lerpf(_right_arm_pivot.rotation.z, 0.12, smooth)

	# Rebote vertical con cada zancada y leve torsión dinámica del torso.
	_body_pivot.position.y = _base_body_y + absf(stride) * run_bounce
	_body_pivot.rotation.y = stride * 0.09
	_head_pivot.rotation.z = -stride * 0.04
	_head_pivot.rotation.x = -0.05 + absf(stride) * 0.04


## Animación de Game Over con Tween: el personaje sale despedido hacia atrás
## dando un pequeño vuelco y queda tendido en el suelo.
func _play_game_over_animation() -> void:
	if _game_over_tween != null and _game_over_tween.is_valid():
		_game_over_tween.kill()

	_game_over_tween = create_tween()
	_game_over_tween.set_parallel(true)

	# Retroceso hacia atrás (+Z) y giro de caída.
	_game_over_tween.tween_property(_visual_root, "position:z", 1.85, 0.55) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_game_over_tween.tween_property(_visual_root, "rotation:x", deg_to_rad(86.0), 0.52) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_game_over_tween.tween_property(_visual_root, "rotation:z", deg_to_rad(18.0), 0.52) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Brazos y piernas se abren por el impacto.
	_game_over_tween.tween_property(_left_arm_pivot, "rotation:z", -1.4, 0.35)
	_game_over_tween.tween_property(_right_arm_pivot, "rotation:z", 1.4, 0.35)
	_game_over_tween.tween_property(_left_leg_pivot, "rotation:x", -0.5, 0.35)
	_game_over_tween.tween_property(_right_leg_pivot, "rotation:x", 0.35, 0.35)

	# Pequeño arco vertical: sube por el golpe y cae sobre el asfalto.
	var arc := create_tween()
	arc.tween_property(_visual_root, "position:y", 0.82, 0.22) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	arc.tween_property(_visual_root, "position:y", 0.26, 0.34) \
		.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


## Construye el personaje con primitivas y pivotes separados para animarlo.
func _build_character() -> void:
	for child in _visual_root.get_children():
		child.queue_free()

	var suit_mat := Obstacle.make_material(suit_color, 0.52)
	var accent_mat := Obstacle.make_material(accent_color, 0.45)
	var pack_mat := Obstacle.make_material(pack_color, 0.48)
	var pants_mat := Obstacle.make_material(pants_color, 0.65)
	var skin_mat := Obstacle.make_material(Color(0.98, 0.80, 0.66), 0.62)
	var sole_mat := Obstacle.make_material(Color(0.97, 0.97, 0.98), 0.5)
	var shades_mat := Obstacle.make_material(Color(0.08, 0.09, 0.12), 0.15, 0.2)

	# 1. Pivote principal del cuerpo (controla el rebote vertical).
	_body_pivot = Node3D.new()
	_body_pivot.name = "BodyPivot"
	_body_pivot.position = Vector3(0.0, _base_body_y, 0.0)
	_visual_root.add_child(_body_pivot)

	# Torso redondeado (cápsula simpática).
	var torso_mesh := CapsuleMesh.new()
	torso_mesh.radius = 0.26
	torso_mesh.height = 0.72
	Obstacle.add_mesh_part(_body_pivot, torso_mesh, suit_mat, Vector3.ZERO)

	# Mochila pequeña en la espalda (+Z) con bolsillo de contraste.
	var pack_mesh := BoxMesh.new()
	pack_mesh.size = Vector3(0.38, 0.42, 0.22)
	Obstacle.add_mesh_part(_body_pivot, pack_mesh, pack_mat, Vector3(0.0, 0.04, 0.27))

	var pocket_mesh := BoxMesh.new()
	pocket_mesh.size = Vector3(0.28, 0.18, 0.07)
	Obstacle.add_mesh_part(_body_pivot, pocket_mesh, accent_mat, Vector3(0.0, -0.04, 0.39))

	# 2. Pivote de cabeza (proporcionalmente grande y carismática).
	_head_pivot = Node3D.new()
	_head_pivot.name = "HeadPivot"
	_head_pivot.position = Vector3(0.0, 0.54, 0.0)
	_body_pivot.add_child(_head_pivot)

	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.34
	head_mesh.height = 0.66
	head_mesh.radial_segments = 14
	head_mesh.rings = 8
	Obstacle.add_mesh_part(_head_pivot, head_mesh, skin_mat, Vector3.ZERO)

	# Gorra llamativa puesta al revés (visera apuntando hacia atrás +Z).
	var cap_dome := SphereMesh.new()
	cap_dome.radius = 0.355
	cap_dome.height = 0.46
	cap_dome.radial_segments = 14
	cap_dome.rings = 7
	Obstacle.add_mesh_part(_head_pivot, cap_dome, accent_mat, Vector3(0.0, 0.14, 0.0))

	var cap_brim := BoxMesh.new()
	cap_brim.size = Vector3(0.38, 0.055, 0.30)
	Obstacle.add_mesh_part(_head_pivot, cap_brim, accent_mat, Vector3(0.0, 0.08, 0.34), Vector3(0.12, 0.0, 0.0))

	var cap_button := SphereMesh.new()
	cap_button.radius = 0.06
	cap_button.height = 0.09
	Obstacle.add_mesh_part(_head_pivot, cap_button, pack_mat, Vector3(0.0, 0.37, 0.0))

	# Gafas de sol hechas con cajas oscuras (frente -Z y patillas laterales).
	var lens_mesh := BoxMesh.new()
	lens_mesh.size = Vector3(0.21, 0.13, 0.06)
	Obstacle.add_mesh_part(_head_pivot, lens_mesh, shades_mat, Vector3(-0.13, 0.02, -0.32))
	Obstacle.add_mesh_part(_head_pivot, lens_mesh, shades_mat, Vector3(0.13, 0.02, -0.32))

	var bridge_mesh := BoxMesh.new()
	bridge_mesh.size = Vector3(0.12, 0.045, 0.05)
	Obstacle.add_mesh_part(_head_pivot, bridge_mesh, shades_mat, Vector3(0.0, 0.04, -0.33))

	var temple_mesh := BoxMesh.new()
	temple_mesh.size = Vector3(0.04, 0.045, 0.34)
	Obstacle.add_mesh_part(_head_pivot, temple_mesh, shades_mat, Vector3(-0.33, 0.04, -0.15))
	Obstacle.add_mesh_part(_head_pivot, temple_mesh, shades_mat, Vector3(0.33, 0.04, -0.15))

	# 3. Pivotes de brazos (hombros izquierdo y derecho).
	var arm_mesh := CapsuleMesh.new()
	arm_mesh.radius = 0.085
	arm_mesh.height = 0.44
	var hand_mesh := SphereMesh.new()
	hand_mesh.radius = 0.095
	hand_mesh.height = 0.19

	_left_arm_pivot = Node3D.new()
	_left_arm_pivot.name = "LeftArmPivot"
	_left_arm_pivot.position = Vector3(-0.33, 0.20, 0.0)
	_body_pivot.add_child(_left_arm_pivot)
	Obstacle.add_mesh_part(_left_arm_pivot, arm_mesh, suit_mat, Vector3(0.0, -0.20, 0.0))
	Obstacle.add_mesh_part(_left_arm_pivot, hand_mesh, skin_mat, Vector3(0.0, -0.42, 0.0))

	_right_arm_pivot = Node3D.new()
	_right_arm_pivot.name = "RightArmPivot"
	_right_arm_pivot.position = Vector3(0.33, 0.20, 0.0)
	_body_pivot.add_child(_right_arm_pivot)
	Obstacle.add_mesh_part(_right_arm_pivot, arm_mesh, suit_mat, Vector3(0.0, -0.20, 0.0))
	Obstacle.add_mesh_part(_right_arm_pivot, hand_mesh, skin_mat, Vector3(0.0, -0.42, 0.0))

	# 4. Pivotes de piernas y zapatillas grandes con suela blanca.
	var leg_mesh := CapsuleMesh.new()
	leg_mesh.radius = 0.10
	leg_mesh.height = 0.46
	var shoe_upper := BoxMesh.new()
	shoe_upper.size = Vector3(0.24, 0.16, 0.42)
	var shoe_sole := BoxMesh.new()
	shoe_sole.size = Vector3(0.26, 0.075, 0.46)

	_left_leg_pivot = Node3D.new()
	_left_leg_pivot.name = "LeftLegPivot"
	_left_leg_pivot.position = Vector3(-0.14, -0.28, 0.0)
	_body_pivot.add_child(_left_leg_pivot)
	Obstacle.add_mesh_part(_left_leg_pivot, leg_mesh, pants_mat, Vector3(0.0, -0.24, 0.0))
	Obstacle.add_mesh_part(_left_leg_pivot, shoe_upper, accent_mat, Vector3(0.0, -0.50, -0.08))
	Obstacle.add_mesh_part(_left_leg_pivot, shoe_sole, sole_mat, Vector3(0.0, -0.60, -0.08))

	_right_leg_pivot = Node3D.new()
	_right_leg_pivot.name = "RightLegPivot"
	_right_leg_pivot.position = Vector3(0.14, -0.28, 0.0)
	_body_pivot.add_child(_right_leg_pivot)
	Obstacle.add_mesh_part(_right_leg_pivot, leg_mesh, pants_mat, Vector3(0.0, -0.24, 0.0))
	Obstacle.add_mesh_part(_right_leg_pivot, shoe_upper, accent_mat, Vector3(0.0, -0.50, -0.08))
	Obstacle.add_mesh_part(_right_leg_pivot, shoe_sole, sole_mat, Vector3(0.0, -0.60, -0.08))
