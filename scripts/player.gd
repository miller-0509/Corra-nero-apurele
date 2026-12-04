class_name Player
extends Area3D
## Personaje corredor jugable de Corra ñero, apúrele!!!
## - Chirretico 1: camiseta tricolor genérica, gorra, tenis y carriel.
## - Chirretico 2: gorra blanca, rompevientos negro y jean azul claro.
## - Chirretico 3: gorra negra, buso blanco con cadena de cruz y jean roto.
## Incluye movimiento lateral fluido, salto con gravedad simple, coyote time,
## buffer de salto, animación aérea y squash & stretch al despegar y aterrizar.

signal jump_started(world_position: Vector3)
signal landed(world_position: Vector3)
signal lane_changed(world_position: Vector3, accent_color: Color)

enum AnimMode { IDLE, SHOWCASE, RUNNING, PAUSED, GAME_OVER }

@export_group("Personaje")
@export_enum("Chirretico 1 (Tricolor)", "Chirretico 2 (Estratega)", "Chirretico 3 (Carismático)") var character_id: int = CharacterData.Id.EL_PARCE

@export_group("Movimiento Lateral")
## Velocidad máxima lateral (unidades/segundo).
@export var max_speed := 10.0
## Suavidad de aceleración y frenado lateral.
@export var acceleration := 13.5
## Inclinación máxima del cuerpo al cambiar de carril (grados).
@export_range(0.0, 30.0) var max_tilt := 14.0

@export_group("Salto")
## Impulso vertical inicial del salto (unidades/segundo).
@export var jump_force := 12.6
## Gravedad simple aplicada en el aire (unidades/segundo²).
@export var jump_gravity := 34.0
## Altura máxima alcanzable al saltar (unidades).
@export var max_jump_height := 2.40
## Margen de tolerancia tras despegar/perder suelo (segundos).
@export_range(0.0, 0.3) var coyote_time := 0.12
## Margen de tolerancia si se pulsa saltar justo antes de aterrizar (segundos).
@export_range(0.0, 0.3) var jump_buffer_time := 0.14

@export_group("Límites de la calle")
@export var min_x := -4.4
@export var max_x := 4.4

@export_group("Animación")
@export var run_anim_speed := 12.8
@export var leg_swing := 0.86
@export var arm_swing := 0.74
@export var run_bounce := 0.11

@onready var _visual_root: Node3D = $VisualRoot as Node3D
@onready var near_miss_sensor: Area3D = $NearMissSensor as Area3D

var _body_pivot: Node3D
var _head_pivot: Node3D
var _left_arm_pivot: Node3D
var _left_forearm_pivot: Node3D
var _right_arm_pivot: Node3D
var _right_forearm_pivot: Node3D
var _left_leg_pivot: Node3D
var _right_leg_pivot: Node3D

var _base_body_y := 0.94
var _velocity_x := 0.0
var _velocity_y := 0.0
var _is_grounded := true
var _coyote_timer := 0.0
var _jump_buffer_timer := 0.0
var _anim_mode: AnimMode = AnimMode.IDLE
var _anim_time := 0.0
var _speed_factor := 1.0
var _showcase_highlight := false
var _game_over_tween: Tween
var _squash_tween: Tween
var _squash_factor := Vector3.ONE
var _last_lane_effect_x := 0.0


func _ready() -> void:
	_apply_character_stats()
	_build_character()
	_last_lane_effect_x = position.x
	set_anim_mode(_anim_mode)


func set_character(new_character_id: int) -> void:
	character_id = clampi(new_character_id, 0, CharacterData.COUNT - 1)
	_apply_character_stats()
	if is_inside_tree():
		_build_character()
		set_anim_mode(_anim_mode)


func set_road_limits(limit_x: float) -> void:
	min_x = -absf(limit_x)
	max_x = absf(limit_x)
	position.x = clampf(position.x, min_x, max_x)


func set_run_speed_factor(factor: float) -> void:
	_speed_factor = clampf(factor, 0.8, 1.8)


func set_showcase_highlight(highlighted: bool) -> void:
	_showcase_highlight = highlighted


func is_grounded() -> bool:
	return _is_grounded


func set_anim_mode(mode: AnimMode) -> void:
	_anim_mode = mode
	if mode == AnimMode.RUNNING:
		if _game_over_tween != null and _game_over_tween.is_valid():
			_game_over_tween.kill()
		if _visual_root != null:
			_visual_root.visible = true
			_visual_root.position = Vector3.ZERO
			_visual_root.rotation.x = 0.0
			_visual_root.scale = Vector3.ONE
		_squash_factor = Vector3.ONE
		if _body_pivot != null:
			_body_pivot.scale = Vector3.ONE
			_body_pivot.rotation = Vector3.ZERO
	elif mode == AnimMode.GAME_OVER:
		_velocity_x = 0.0
		_velocity_y = 0.0
		_play_game_over_animation()


## Restablece el estado vertical/horizontal al iniciar una carrera nueva.
func reset_for_run() -> void:
	position.y = 0.0
	_velocity_x = 0.0
	_last_lane_effect_x = position.x
	_velocity_y = 0.0
	_is_grounded = true
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0


func _physics_process(delta: float) -> void:
	if _anim_mode != AnimMode.RUNNING:
		return

	# 1. Movimiento lateral suave con límites estrictos del asfalto.
	var axis := Input.get_axis("move_left", "move_right")
	var target_velocity := axis * max_speed
	var smooth := 1.0 - exp(-acceleration * delta)
	_velocity_x = lerpf(_velocity_x, target_velocity, smooth)

	position.x = clampf(position.x + _velocity_x * delta, min_x, max_x)
	if (position.x <= min_x and _velocity_x < 0.0) or (position.x >= max_x and _velocity_x > 0.0):
		_velocity_x = 0.0
	if absf(position.x - _last_lane_effect_x) >= 1.25:
		_last_lane_effect_x = position.x
		lane_changed.emit(global_position, _get_effect_accent())

	# Inclinación visual hacia el lado del desplazamiento.
	var tilt_ratio := _velocity_x / maxf(max_speed, 1.0)
	var target_tilt := -deg_to_rad(max_tilt) * tilt_ratio
	_visual_root.rotation.z = lerpf(_visual_root.rotation.z, target_tilt, smooth)

	# 2. Salto sencillo con gravedad, coyote time y buffer de salto.
	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = jump_buffer_time
	else:
		_jump_buffer_timer = maxf(_jump_buffer_timer - delta, 0.0)

	if _is_grounded:
		_coyote_timer = coyote_time
	else:
		_coyote_timer = maxf(_coyote_timer - delta, 0.0)

	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
		_perform_jump()

	if not _is_grounded:
		_velocity_y -= jump_gravity * delta
		position.y += _velocity_y * delta
		if position.y >= max_jump_height and _velocity_y > 0.0:
			position.y = max_jump_height
			_velocity_y = 0.0
		if position.y <= 0.0:
			position.y = 0.0
			_velocity_y = 0.0
			_is_grounded = true
			_play_squash_stretch(Vector3(1.035, 0.965, 1.035), 0.12)
			landed.emit(global_position)


func _perform_jump() -> void:
	_is_grounded = false
	_velocity_y = jump_force
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	_play_squash_stretch(Vector3(0.97, 1.04, 0.97), 0.12)
	jump_started.emit(global_position)


func get_fragment_colors() -> Array[Color]:
	match character_id:
		CharacterData.Id.EL_FRIO:
			return [Color(0.95, 0.95, 0.98), Color(0.10, 0.11, 0.14), Color(0.46, 0.67, 0.87), Color(0.94, 0.94, 0.96)]
		CharacterData.Id.EL_CHISPAS:
			return [Color(0.10, 0.11, 0.13), Color(0.95, 0.94, 0.90), Color(0.36, 0.52, 0.68), Color(0.86, 0.90, 0.95)]
		_:
			return [Color(0.99, 0.82, 0.09), Color(0.02, 0.26, 0.68), Color(0.86, 0.12, 0.16), Color(0.42, 0.24, 0.12)]


func _get_effect_accent() -> Color:
	var profile := CharacterData.get_profile(character_id)
	return profile["accent_color"] as Color


## Squash & stretch sutil solo en el torso, nunca escala el modelo completo.
func _play_squash_stretch(target_scale: Vector3, duration: float) -> void:
	if _body_pivot == null:
		return
	if _squash_tween != null and _squash_tween.is_valid():
		_squash_tween.kill()
	_squash_factor = target_scale
	_squash_tween = create_tween()
	_squash_tween.tween_property(self, "_squash_factor", Vector3.ONE, duration) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	if _body_pivot == null:
		return
	match _anim_mode:
		AnimMode.IDLE:
			_update_signature_pose(delta, deg_to_rad(152.0))
		AnimMode.SHOWCASE:
			var base_yaw := PI + (sin(_anim_time * 1.1) * 0.16 if _showcase_highlight else 0.0)
			_update_signature_pose(delta, base_yaw)
		AnimMode.RUNNING:
			if _is_grounded:
				_update_run_animation(delta)
			else:
				_update_jump_animation(delta)
		AnimMode.PAUSED, AnimMode.GAME_OVER:
			pass


func _apply_character_stats() -> void:
	var profile := CharacterData.get_profile(character_id)
	max_speed = float(profile["max_speed"])
	acceleration = float(profile["acceleration"])


## Poses características en el selector y pantalla de espera.
func _update_signature_pose(delta: float, target_yaw: float) -> void:
	_anim_time += delta
	var smooth := 1.0 - exp(-9.0 * delta)
	var breath := sin(_anim_time * 2.6)

	_visual_root.rotation.y = lerpf(_visual_root.rotation.y, target_yaw, smooth)
	_visual_root.rotation.z = lerpf(_visual_root.rotation.z, 0.0, smooth)
	_visual_root.position = _visual_root.position.lerp(Vector3.ZERO, smooth)

	var squash := 1.0 + breath * 0.018
	_body_pivot.scale = Vector3(1.0 / sqrt(squash), squash, 1.0 / sqrt(squash)) * _squash_factor

	if character_id == CharacterData.Id.EL_FRIO:
		# Pose relajada con mano derecha cerca de la boca/mentón.
		_body_pivot.position.y = _base_body_y + breath * 0.025
		_body_pivot.rotation.x = lerpf(_body_pivot.rotation.x, 0.03, smooth)
		_body_pivot.rotation.y = lerpf(_body_pivot.rotation.y, 0.14 + sin(_anim_time * 1.2) * 0.04, smooth)
		_head_pivot.rotation.z = lerpf(_head_pivot.rotation.z, 0.11 + sin(_anim_time * 1.6) * 0.03, smooth)
		_head_pivot.rotation.y = lerpf(_head_pivot.rotation.y, -0.14, smooth)
		_head_pivot.rotation.x = lerpf(_head_pivot.rotation.x, 0.04, smooth)
		_right_arm_pivot.rotation = _right_arm_pivot.rotation.lerp(Vector3(1.02 + breath * 0.04, 0.0, -0.32), smooth)
		_right_forearm_pivot.rotation = _right_forearm_pivot.rotation.lerp(Vector3(1.52, 0.0, -0.46), smooth)
		_left_arm_pivot.rotation = _left_arm_pivot.rotation.lerp(Vector3(0.10, 0.0, -0.16), smooth)
		_left_forearm_pivot.rotation = _left_forearm_pivot.rotation.lerp(Vector3(0.22, 0.0, 0.05), smooth)
		_left_leg_pivot.rotation.x = lerpf(_left_leg_pivot.rotation.x, 0.08, smooth)
		_right_leg_pivot.rotation.x = lerpf(_right_leg_pivot.rotation.x, -0.06, smooth)
	elif character_id == CharacterData.Id.EL_CHISPAS:
		# Pose eufórica apuntando hacia delante con ambas manos.
		var hype := sin(_anim_time * 4.4) * (0.07 if _showcase_highlight else 0.035)
		_body_pivot.position.y = _base_body_y + absf(sin(_anim_time * 2.2)) * 0.045
		_body_pivot.rotation.x = lerpf(_body_pivot.rotation.x, -0.12, smooth)
		_body_pivot.rotation.y = lerpf(_body_pivot.rotation.y, -0.10 + sin(_anim_time * 1.8) * 0.05, smooth)
		_head_pivot.rotation.z = lerpf(_head_pivot.rotation.z, -0.08 + sin(_anim_time * 2.2) * 0.04, smooth)
		_head_pivot.rotation.y = lerpf(_head_pivot.rotation.y, 0.10, smooth)
		_head_pivot.rotation.x = lerpf(_head_pivot.rotation.x, 0.08, smooth)
		_left_arm_pivot.rotation = _left_arm_pivot.rotation.lerp(Vector3(1.42 + hype, 0.12, -0.26), smooth)
		_left_forearm_pivot.rotation = _left_forearm_pivot.rotation.lerp(Vector3(0.22, 0.0, 0.0), smooth)
		_right_arm_pivot.rotation = _right_arm_pivot.rotation.lerp(Vector3(0.92 - hype, -0.18, -0.18), smooth)
		_right_forearm_pivot.rotation = _right_forearm_pivot.rotation.lerp(Vector3(0.86, 0.0, -0.24), smooth)
		_left_leg_pivot.rotation.x = lerpf(_left_leg_pivot.rotation.x, -0.10, smooth)
		_right_leg_pivot.rotation.x = lerpf(_right_leg_pivot.rotation.x, 0.12, smooth)
	else:
		# Chirretico 1 Tricolor: saludo alegre levantando el brazo derecho con energía.
		_body_pivot.position.y = _base_body_y + absf(sin(_anim_time * 2.0)) * 0.035
		_body_pivot.rotation.x = lerpf(_body_pivot.rotation.x, -0.04, smooth)
		_body_pivot.rotation.y = lerpf(_body_pivot.rotation.y, sin(_anim_time * 1.4) * 0.08, smooth)
		_head_pivot.rotation.z = lerpf(_head_pivot.rotation.z, sin(_anim_time * 2.1) * 0.06, smooth)
		_head_pivot.rotation.y = lerpf(_head_pivot.rotation.y, 0.0, smooth)
		_head_pivot.rotation.x = lerpf(_head_pivot.rotation.x, 0.02, smooth)
		_left_arm_pivot.rotation = _left_arm_pivot.rotation.lerp(Vector3(0.22, 0.0, -0.24), smooth)
		_left_forearm_pivot.rotation = _left_forearm_pivot.rotation.lerp(Vector3(0.55, 0.0, 0.12), smooth)
		_right_arm_pivot.rotation = _right_arm_pivot.rotation.lerp(Vector3(0.35, 0.0, 2.35 + sin(_anim_time * 6.0) * 0.25), smooth)
		_right_forearm_pivot.rotation = _right_forearm_pivot.rotation.lerp(Vector3(0.25, 0.0, 0.0), smooth)
		_left_leg_pivot.rotation.x = lerpf(_left_leg_pivot.rotation.x, 0.06, smooth)
		_right_leg_pivot.rotation.x = lerpf(_right_leg_pivot.rotation.x, -0.06, smooth)


## Animación de carrera con brazos/piernas en oposición y squash & stretch sutil.
func _update_run_animation(delta: float) -> void:
	_anim_time += delta * run_anim_speed * _speed_factor
	var smooth := 1.0 - exp(-12.0 * delta)

	_visual_root.rotation.y = lerpf(_visual_root.rotation.y, 0.0, smooth)

	var stride := sin(_anim_time)
	var lift := absf(stride)

	_left_leg_pivot.rotation.x = stride * leg_swing
	_right_leg_pivot.rotation.x = -stride * leg_swing

	_left_arm_pivot.rotation.x = -stride * arm_swing
	_right_arm_pivot.rotation.x = stride * arm_swing
	_left_arm_pivot.rotation.y = lerpf(_left_arm_pivot.rotation.y, 0.0, smooth)
	_right_arm_pivot.rotation.y = lerpf(_right_arm_pivot.rotation.y, 0.0, smooth)
	_left_arm_pivot.rotation.z = lerpf(_left_arm_pivot.rotation.z, -0.14, smooth)
	_right_arm_pivot.rotation.z = lerpf(_right_arm_pivot.rotation.z, 0.14, smooth)
	_left_forearm_pivot.rotation = _left_forearm_pivot.rotation.lerp(Vector3(0.82, 0.0, 0.0), smooth)
	_right_forearm_pivot.rotation = _right_forearm_pivot.rotation.lerp(Vector3(0.82, 0.0, 0.0), smooth)

	_body_pivot.position.y = _base_body_y + lift * run_bounce
	_body_pivot.rotation.x = lerpf(_body_pivot.rotation.x, -0.09, smooth)
	_body_pivot.rotation.y = stride * 0.09
	var stretch := 1.0 + (lift - 0.5) * 0.075
	_body_pivot.scale = Vector3(1.0 / sqrt(stretch), stretch, 1.0 / sqrt(stretch)) * _squash_factor

	_head_pivot.rotation.z = -stride * 0.04
	_head_pivot.rotation.y = lerpf(_head_pivot.rotation.y, 0.0, smooth)
	_head_pivot.rotation.x = 0.05 + lift * 0.04


## Animación aérea del salto: brazos arriba y piernas recogidas.
func _update_jump_animation(delta: float) -> void:
	var smooth := 1.0 - exp(-14.0 * delta)
	_visual_root.rotation.y = lerpf(_visual_root.rotation.y, 0.0, smooth)

	# Brazos arriba con actitud energética.
	_left_arm_pivot.rotation = _left_arm_pivot.rotation.lerp(Vector3(2.25, 0.0, -0.45), smooth)
	_right_arm_pivot.rotation = _right_arm_pivot.rotation.lerp(Vector3(2.25, 0.0, 0.45), smooth)
	_left_forearm_pivot.rotation = _left_forearm_pivot.rotation.lerp(Vector3(0.35, 0.0, 0.0), smooth)
	_right_forearm_pivot.rotation = _right_forearm_pivot.rotation.lerp(Vector3(0.35, 0.0, 0.0), smooth)

	# Piernas recogidas en postura de salto.
	_left_leg_pivot.rotation.x = lerpf(_left_leg_pivot.rotation.x, 0.78, smooth)
	_right_leg_pivot.rotation.x = lerpf(_right_leg_pivot.rotation.x, -0.42, smooth)

	_body_pivot.position.y = lerpf(_body_pivot.position.y, _base_body_y + 0.08, smooth)
	_body_pivot.rotation.x = lerpf(_body_pivot.rotation.x, -0.14 if _velocity_y > 0.0 else 0.08, smooth)
	_body_pivot.rotation.y = lerpf(_body_pivot.rotation.y, 0.0, smooth)
	_body_pivot.scale = _body_pivot.scale.lerp(_squash_factor, smooth)


func _play_game_over_animation() -> void:
	if _game_over_tween != null and _game_over_tween.is_valid():
		_game_over_tween.kill()

	_game_over_tween = create_tween()
	_game_over_tween.set_parallel(true)

	_game_over_tween.tween_property(_visual_root, "position:z", 1.85, 0.55) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_game_over_tween.tween_property(_visual_root, "rotation:x", deg_to_rad(86.0), 0.52) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_game_over_tween.tween_property(_visual_root, "rotation:z", deg_to_rad(18.0), 0.52) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	_game_over_tween.tween_property(_left_arm_pivot, "rotation:z", -1.45, 0.35)
	_game_over_tween.tween_property(_right_arm_pivot, "rotation:z", 1.45, 0.35)
	_game_over_tween.tween_property(_left_leg_pivot, "rotation:x", -0.5, 0.35)
	_game_over_tween.tween_property(_right_leg_pivot, "rotation:x", 0.35, 0.35)

	var arc := create_tween()
	arc.tween_property(_visual_root, "position:y", 0.82, 0.22) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	arc.tween_property(_visual_root, "position:y", 0.26, 0.34) \
		.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


## Construye el modelo 3D estilizado del personaje seleccionado con primitivas.
func _build_character() -> void:
	for child in _visual_root.get_children():
		_visual_root.remove_child(child)
		child.queue_free()

	var is_parce := character_id == CharacterData.Id.EL_PARCE
	var is_chispas := character_id == CharacterData.Id.EL_CHISPAS

	var skin_mat := Obstacle.make_material(Color(0.93, 0.73, 0.56), 0.62)
	var hair_mat := Obstacle.make_material(Color(0.10, 0.08, 0.08), 0.80)
	var white_mat := Obstacle.make_material(Color(0.96, 0.96, 0.98), 0.48)
	var black_mat := Obstacle.make_material(Color(0.10, 0.11, 0.13), 0.55)
	var silver_mat := Obstacle.make_material(Color(0.86, 0.90, 0.95), 0.18, 0.85)
	var eye_dark_mat := Obstacle.make_material(Color(0.09, 0.07, 0.07), 0.12)
	var mouth_dark_mat := Obstacle.make_material(Color(0.32, 0.08, 0.10), 0.6)
	var yellow_mat := Obstacle.make_material(Color(0.99, 0.82, 0.09), 0.48)
	var blue_mat := Obstacle.make_material(Color(0.02, 0.26, 0.68), 0.48)
	var red_mat := Obstacle.make_material(Color(0.86, 0.12, 0.16), 0.48)
	var leather_mat := Obstacle.make_material(Color(0.42, 0.24, 0.12), 0.72)

	var top_mat := yellow_mat if is_parce else (
		Obstacle.make_material(Color(0.95, 0.94, 0.90), 0.68) if is_chispas
		else Obstacle.make_material(Color(0.11, 0.12, 0.15), 0.45)
	)
	var jeans_mat := Obstacle.make_material(Color(0.16, 0.28, 0.48), 0.75) if is_parce else (
		Obstacle.make_material(Color(0.36, 0.52, 0.68), 0.78) if is_chispas
		else Obstacle.make_material(Color(0.46, 0.67, 0.87), 0.75)
	)
	var shoe_upper_mat := red_mat if is_parce else (
		Obstacle.make_material(Color(0.95, 0.95, 0.96), 0.5) if is_chispas
		else Obstacle.make_material(Color(0.14, 0.15, 0.18), 0.5)
	)
	var shoe_sole_mat := white_mat if not is_chispas else Obstacle.make_material(Color(0.18, 0.20, 0.24), 0.7)
	var shoe_accent_mat := yellow_mat if is_parce else (
		Obstacle.make_material(Color(1.0, 0.52, 0.14), 0.45) if is_chispas else white_mat
	)

	# 1. Cuerpo principal.
	_body_pivot = Node3D.new()
	_body_pivot.name = "BodyPivot"
	_body_pivot.position = Vector3(0.0, _base_body_y, 0.0)
	_visual_root.add_child(_body_pivot)

	var torso_mesh := CapsuleMesh.new()
	torso_mesh.radius = 0.275 if is_chispas else 0.258
	torso_mesh.height = 0.74
	Obstacle.add_mesh_part(_body_pivot, torso_mesh, top_mat, Vector3.ZERO)

	if is_parce:
		# Camiseta genérica tricolor (amarillo arriba, franja azul al medio y roja abajo) + carriel pequeño.
		var blue_band := CylinderMesh.new()
		blue_band.top_radius = 0.265
		blue_band.bottom_radius = 0.265
		blue_band.height = 0.15
		Obstacle.add_mesh_part(_body_pivot, blue_band, blue_mat, Vector3(0.0, -0.06, 0.0))

		var red_band := CylinderMesh.new()
		red_band.top_radius = 0.264
		red_band.bottom_radius = 0.255
		red_band.height = 0.14
		Obstacle.add_mesh_part(_body_pivot, red_band, red_mat, Vector3(0.0, -0.20, 0.0))

		# Carriel paisa pequeño colgado atrás/costado con correa cruzada.
		var strap := BoxMesh.new()
		strap.size = Vector3(0.06, 0.62, 0.54)
		Obstacle.add_mesh_part(_body_pivot, strap, leather_mat, Vector3(0.0, 0.04, 0.0), Vector3(0.0, 0.0, 0.58))

		var carriel := BoxMesh.new()
		carriel.size = Vector3(0.24, 0.28, 0.14)
		var carriel_flap := BoxMesh.new()
		carriel_flap.size = Vector3(0.25, 0.12, 0.16)
		Obstacle.add_mesh_part(_body_pivot, carriel, leather_mat, Vector3(0.22, -0.18, 0.18))
		Obstacle.add_mesh_part(_body_pivot, carriel_flap, white_mat, Vector3(0.22, -0.11, 0.18))
	elif is_chispas:
		var collar_mesh := CylinderMesh.new()
		collar_mesh.top_radius = 0.18
		collar_mesh.bottom_radius = 0.21
		collar_mesh.height = 0.08
		Obstacle.add_mesh_part(_body_pivot, collar_mesh, top_mat, Vector3(0.0, 0.34, 0.0))

		var chain_side := BoxMesh.new()
		chain_side.size = Vector3(0.025, 0.30, 0.025)
		Obstacle.add_mesh_part(_body_pivot, chain_side, silver_mat, Vector3(-0.075, 0.17, -0.255), Vector3(0.10, 0.0, 0.44))
		Obstacle.add_mesh_part(_body_pivot, chain_side, silver_mat, Vector3(0.075, 0.17, -0.255), Vector3(0.10, 0.0, -0.44))

		var cross_v := BoxMesh.new()
		cross_v.size = Vector3(0.032, 0.16, 0.026)
		var cross_h := BoxMesh.new()
		cross_h.size = Vector3(0.11, 0.032, 0.026)
		Obstacle.add_mesh_part(_body_pivot, cross_v, silver_mat, Vector3(0.0, -0.02, -0.285))
		Obstacle.add_mesh_part(_body_pivot, cross_h, silver_mat, Vector3(0.0, 0.015, -0.285))
	else:
		var collar_mesh := CylinderMesh.new()
		collar_mesh.top_radius = 0.19
		collar_mesh.bottom_radius = 0.22
		collar_mesh.height = 0.15
		Obstacle.add_mesh_part(_body_pivot, collar_mesh, top_mat, Vector3(0.0, 0.34, 0.0))

		var zipper_mesh := BoxMesh.new()
		zipper_mesh.size = Vector3(0.036, 0.64, 0.035)
		Obstacle.add_mesh_part(_body_pivot, zipper_mesh, white_mat, Vector3(0.0, 0.03, -0.252))

		var shirt_hem := CylinderMesh.new()
		shirt_hem.top_radius = 0.248
		shirt_hem.bottom_radius = 0.252
		shirt_hem.height = 0.09
		Obstacle.add_mesh_part(_body_pivot, shirt_hem, white_mat, Vector3(0.0, -0.31, 0.0))

	# 2. Cabeza y accesorios.
	_head_pivot = Node3D.new()
	_head_pivot.name = "HeadPivot"
	_head_pivot.position = Vector3(0.0, 0.57, 0.0)
	_body_pivot.add_child(_head_pivot)

	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.335
	head_mesh.height = 0.66
	head_mesh.radial_segments = 16
	head_mesh.rings = 10
	Obstacle.add_mesh_part(_head_pivot, head_mesh, skin_mat, Vector3.ZERO)

	var ear_mesh := SphereMesh.new()
	ear_mesh.radius = 0.082
	ear_mesh.height = 0.15
	var earring_mesh := SphereMesh.new()
	earring_mesh.radius = 0.025
	earring_mesh.height = 0.05
	for side: float in [-1.0, 1.0]:
		Obstacle.add_mesh_part(_head_pivot, ear_mesh, skin_mat, Vector3(side * 0.33, -0.02, 0.02))
		if not is_parce:
			Obstacle.add_mesh_part(_head_pivot, earring_mesh, silver_mat, Vector3(side * 0.345, -0.09, 0.02))

	var nose_mesh := SphereMesh.new()
	nose_mesh.radius = 0.048
	nose_mesh.height = 0.08
	Obstacle.add_mesh_part(_head_pivot, nose_mesh, skin_mat, Vector3(0.0, -0.02, -0.33))

	var eye_white := SphereMesh.new()
	eye_white.radius = 0.075
	eye_white.height = 0.15
	var pupil_mesh := SphereMesh.new()
	pupil_mesh.radius = 0.042
	pupil_mesh.height = 0.085
	var shine_mesh := SphereMesh.new()
	shine_mesh.radius = 0.015
	shine_mesh.height = 0.03

	for side: float in [-1.0, 1.0]:
		var ex := side * 0.115
		Obstacle.add_mesh_part(_head_pivot, eye_white, white_mat, Vector3(ex, 0.04, -0.285))
		Obstacle.add_mesh_part(_head_pivot, pupil_mesh, eye_dark_mat, Vector3(ex, 0.04, -0.332))
		Obstacle.add_mesh_part(_head_pivot, shine_mesh, white_mat, Vector3(ex - 0.018, 0.062, -0.365))

	var brow_mesh := BoxMesh.new()
	brow_mesh.size = Vector3(0.135, 0.038, 0.04)
	if is_parce or is_chispas:
		Obstacle.add_mesh_part(_head_pivot, brow_mesh, hair_mat, Vector3(-0.12, 0.162, -0.305), Vector3(0.0, 0.0, 0.14))
		Obstacle.add_mesh_part(_head_pivot, brow_mesh, hair_mat, Vector3(0.12, 0.162, -0.305), Vector3(0.0, 0.0, -0.14))
		var mouth_open := BoxMesh.new()
		mouth_open.size = Vector3(0.18, 0.095, 0.04)
		var teeth := BoxMesh.new()
		teeth.size = Vector3(0.155, 0.04, 0.045)
		Obstacle.add_mesh_part(_head_pivot, mouth_open, mouth_dark_mat, Vector3(0.0, -0.135, -0.302))
		Obstacle.add_mesh_part(_head_pivot, teeth, white_mat, Vector3(0.0, -0.108, -0.312))
	else:
		Obstacle.add_mesh_part(_head_pivot, brow_mesh, hair_mat, Vector3(-0.12, 0.148, -0.31), Vector3(0.0, 0.0, -0.10))
		Obstacle.add_mesh_part(_head_pivot, brow_mesh, hair_mat, Vector3(0.12, 0.162, -0.31), Vector3(0.0, 0.0, 0.18))
		var smirk := BoxMesh.new()
		smirk.size = Vector3(0.14, 0.032, 0.035)
		Obstacle.add_mesh_part(_head_pivot, smirk, mouth_dark_mat, Vector3(0.02, -0.135, -0.31), Vector3(0.0, 0.0, -0.16))

	# Gorra específica de cada personaje.
	if is_parce:
		var cap_dome := SphereMesh.new()
		cap_dome.radius = 0.355
		cap_dome.height = 0.46
		Obstacle.add_mesh_part(_head_pivot, cap_dome, blue_mat, Vector3(0.0, 0.16, 0.01))
		var cap_visor := BoxMesh.new()
		cap_visor.size = Vector3(0.46, 0.045, 0.34)
		Obstacle.add_mesh_part(_head_pivot, cap_visor, yellow_mat, Vector3(0.0, 0.125, -0.34), Vector3(0.12, 0.0, 0.0))
		var cap_btn := SphereMesh.new()
		cap_btn.radius = 0.055
		cap_btn.height = 0.08
		Obstacle.add_mesh_part(_head_pivot, cap_btn, red_mat, Vector3(0.0, 0.39, 0.01))
	elif is_chispas:
		var cap_crown := CylinderMesh.new()
		cap_crown.top_radius = 0.34
		cap_crown.bottom_radius = 0.355
		cap_crown.height = 0.24
		Obstacle.add_mesh_part(_head_pivot, cap_crown, black_mat, Vector3(0.0, 0.24, 0.01))
		var cap_top := SphereMesh.new()
		cap_top.radius = 0.34
		cap_top.height = 0.20
		Obstacle.add_mesh_part(_head_pivot, cap_top, black_mat, Vector3(0.0, 0.33, 0.01))
		var flat_visor := BoxMesh.new()
		flat_visor.size = Vector3(0.56, 0.042, 0.36)
		Obstacle.add_mesh_part(_head_pivot, flat_visor, black_mat, Vector3(0.0, 0.145, -0.34))
		var emb_bar := BoxMesh.new()
		emb_bar.size = Vector3(0.032, 0.13, 0.025)
		Obstacle.add_mesh_part(_head_pivot, emb_bar, white_mat, Vector3(-0.028, 0.245, -0.348), Vector3(0.0, 0.0, -0.28))
		Obstacle.add_mesh_part(_head_pivot, emb_bar, white_mat, Vector3(0.028, 0.245, -0.348), Vector3(0.0, 0.0, 0.28))
		var tuft := SphereMesh.new()
		tuft.radius = 0.085
		tuft.height = 0.14
		Obstacle.add_mesh_part(_head_pivot, tuft, hair_mat, Vector3(-0.30, 0.10, -0.05))
		Obstacle.add_mesh_part(_head_pivot, tuft, hair_mat, Vector3(0.30, 0.10, -0.05))
	else:
		var cap_dome := SphereMesh.new()
		cap_dome.radius = 0.355
		cap_dome.height = 0.46
		Obstacle.add_mesh_part(_head_pivot, cap_dome, white_mat, Vector3(0.0, 0.16, 0.01))
		var curved_visor := BoxMesh.new()
		curved_visor.size = Vector3(0.44, 0.042, 0.33)
		Obstacle.add_mesh_part(_head_pivot, curved_visor, white_mat, Vector3(0.0, 0.125, -0.34), Vector3(0.16, 0.0, 0.0))
		var logo_long := BoxMesh.new()
		logo_long.size = Vector3(0.12, 0.028, 0.025)
		Obstacle.add_mesh_part(_head_pivot, logo_long, black_mat, Vector3(0.01, 0.245, -0.34), Vector3(0.0, 0.0, 0.22))

	# 3. Brazos y antebrazos.
	var upper_arm := CapsuleMesh.new()
	upper_arm.radius = 0.095 if is_chispas else 0.085
	upper_arm.height = 0.30
	var forearm_mesh := CapsuleMesh.new()
	forearm_mesh.radius = 0.085 if is_chispas else 0.075
	forearm_mesh.height = 0.28
	var forearm_mat := skin_mat if is_parce else top_mat
	var hand_mesh := SphereMesh.new()
	hand_mesh.radius = 0.105
	hand_mesh.height = 0.20
	var stripe_mesh := BoxMesh.new()
	stripe_mesh.size = Vector3(0.028, 0.24, 0.036)

	_left_arm_pivot = Node3D.new()
	_left_arm_pivot.name = "LeftArmPivot"
	_left_arm_pivot.position = Vector3(-0.34, 0.22, 0.0)
	_body_pivot.add_child(_left_arm_pivot)
	Obstacle.add_mesh_part(_left_arm_pivot, upper_arm, top_mat, Vector3(0.0, -0.12, 0.0))
	if character_id == CharacterData.Id.EL_FRIO:
		Obstacle.add_mesh_part(_left_arm_pivot, stripe_mesh, white_mat, Vector3(-0.082, -0.12, 0.0))

	_left_forearm_pivot = Node3D.new()
	_left_forearm_pivot.name = "LeftForearmPivot"
	_left_forearm_pivot.position = Vector3(0.0, -0.24, 0.0)
	_left_arm_pivot.add_child(_left_forearm_pivot)
	Obstacle.add_mesh_part(_left_forearm_pivot, forearm_mesh, forearm_mat, Vector3(0.0, -0.11, 0.0))
	Obstacle.add_mesh_part(_left_forearm_pivot, hand_mesh, skin_mat, Vector3(0.0, -0.27, 0.0))

	_right_arm_pivot = Node3D.new()
	_right_arm_pivot.name = "RightArmPivot"
	_right_arm_pivot.position = Vector3(0.34, 0.22, 0.0)
	_body_pivot.add_child(_right_arm_pivot)
	Obstacle.add_mesh_part(_right_arm_pivot, upper_arm, top_mat, Vector3(0.0, -0.12, 0.0))
	if character_id == CharacterData.Id.EL_FRIO:
		Obstacle.add_mesh_part(_right_arm_pivot, stripe_mesh, white_mat, Vector3(0.082, -0.12, 0.0))

	_right_forearm_pivot = Node3D.new()
	_right_forearm_pivot.name = "RightForearmPivot"
	_right_forearm_pivot.position = Vector3(0.0, -0.24, 0.0)
	_right_arm_pivot.add_child(_right_forearm_pivot)
	Obstacle.add_mesh_part(_right_forearm_pivot, forearm_mesh, forearm_mat, Vector3(0.0, -0.11, 0.0))
	Obstacle.add_mesh_part(_right_forearm_pivot, hand_mesh, skin_mat, Vector3(0.0, -0.27, 0.0))

	# 4. Piernas y tenis llamativos.
	var leg_mesh := CapsuleMesh.new()
	leg_mesh.radius = 0.115
	leg_mesh.height = 0.50
	var shoe_upper := BoxMesh.new()
	shoe_upper.size = Vector3(0.25, 0.16, 0.44)
	var shoe_sole := BoxMesh.new()
	shoe_sole.size = Vector3(0.27, 0.08, 0.48)
	var shoe_stripe := BoxMesh.new()
	shoe_stripe.size = Vector3(0.26, 0.045, 0.18)

	_left_leg_pivot = Node3D.new()
	_left_leg_pivot.name = "LeftLegPivot"
	_left_leg_pivot.position = Vector3(-0.145, -0.28, 0.0)
	_body_pivot.add_child(_left_leg_pivot)
	_populate_leg(_left_leg_pivot, leg_mesh, jeans_mat, skin_mat, white_mat, is_chispas, shoe_upper, shoe_sole, shoe_stripe, shoe_upper_mat, shoe_sole_mat, shoe_accent_mat)

	_right_leg_pivot = Node3D.new()
	_right_leg_pivot.name = "RightLegPivot"
	_right_leg_pivot.position = Vector3(0.145, -0.28, 0.0)
	_body_pivot.add_child(_right_leg_pivot)
	_populate_leg(_right_leg_pivot, leg_mesh, jeans_mat, skin_mat, white_mat, is_chispas, shoe_upper, shoe_sole, shoe_stripe, shoe_upper_mat, shoe_sole_mat, shoe_accent_mat)


func _populate_leg(
	pivot: Node3D,
	leg_mesh: Mesh,
	jeans_mat: Material,
	skin_mat: Material,
	thread_mat: Material,
	ripped: bool,
	shoe_upper: Mesh,
	shoe_sole: Mesh,
	shoe_stripe: Mesh,
	shoe_upper_mat: Material,
	shoe_sole_mat: Material,
	shoe_accent_mat: Material
) -> void:
	Obstacle.add_mesh_part(pivot, leg_mesh, jeans_mat, Vector3(0.0, -0.25, 0.0))

	if ripped:
		var rip_skin := BoxMesh.new()
		rip_skin.size = Vector3(0.16, 0.14, 0.045)
		Obstacle.add_mesh_part(pivot, rip_skin, skin_mat, Vector3(0.0, -0.26, -0.098))
		var thread := BoxMesh.new()
		thread.size = Vector3(0.175, 0.016, 0.025)
		Obstacle.add_mesh_part(pivot, thread, thread_mat, Vector3(0.0, -0.21, -0.115))
		Obstacle.add_mesh_part(pivot, thread, thread_mat, Vector3(0.0, -0.26, -0.118))
		Obstacle.add_mesh_part(pivot, thread, thread_mat, Vector3(0.0, -0.31, -0.115))

	Obstacle.add_mesh_part(pivot, shoe_upper, shoe_upper_mat, Vector3(0.0, -0.52, -0.08))
	Obstacle.add_mesh_part(pivot, shoe_stripe, shoe_accent_mat, Vector3(0.0, -0.50, -0.05))
	Obstacle.add_mesh_part(pivot, shoe_sole, shoe_sole_mat, Vector3(0.0, -0.62, -0.08))
