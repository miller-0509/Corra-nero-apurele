class_name EffectsManager
extends Node3D
## Efectos visuales ligeros y centralizados; los eventos los llama main.gd/player.gd.

@export_group("Calidad")
## 0 = baja, 1 = media, 2 = alta.
@export_range(0, 2, 1) var calidad_efectos := 1
@export_range(4, 24, 1) var max_particle_emitters := 14
@export_range(8, 48, 1) var max_crash_fragments := 28
@export_range(0, 3, 1) var max_active_patrol_lights := 3

@export_group("Impacto")
@export var crash_fragment_lifetime := 1.15
@export var crash_fragment_speed := 5.5
@export var vehicle_spark_color := Color(1.0, 0.72, 0.18)
@export var near_miss_flash_color := Color(1.0, 1.0, 1.0, 0.18)

@export_group("Polvo")
@export var running_dust_interval := 0.34
@export var lane_dust_amount := 8
@export var landing_dust_amount := 16

var player: Player
var camera: CameraShake
var _pool: Array[CPUParticles3D] = []
var _fragments: Array[Dictionary] = []
var _last_dust_time := 0.0
var _trail_parts: Array[MeshInstance3D] = []
var _trail_materials: Array[StandardMaterial3D] = []
var _ambient_emitters: Array[CPUParticles3D] = []
var _patrol_vehicles: Array[VehicleObstacle] = []
var _rng := RandomNumberGenerator.new()
var _time := 0.0
var _flash: ColorRect
var _combo_tween: Tween
var _combo_style_tween: Tween


func _ready() -> void:
	_rng.randomize()
	_create_particle_pool()
	_create_speed_trail()
	_create_ambient_particles()
	_apply_quality()


func setup(target_player: Player, target_camera: CameraShake, flash_overlay: ColorRect) -> void:
	player = target_player
	camera = target_camera
	_flash = flash_overlay


func set_quality(level: int) -> void:
	calidad_efectos = clampi(level, 0, 2)
	_apply_quality()


func cycle_quality() -> int:
	set_quality((calidad_efectos + 1) % 3)
	return calidad_efectos


func register_patrol_vehicle(vehicle: VehicleObstacle) -> bool:
	_prune_patrol_vehicles()
	if vehicle == null or _patrol_vehicles.size() >= max_active_patrol_lights:
		return false
	vehicle.activate_patrol_lights()
	_patrol_vehicles.append(vehicle)
	return true


func _apply_quality() -> void:
	var amount_scale: float = [0.45, 0.75, 1.0][calidad_efectos]
	for emitter in _pool:
		emitter.amount = maxi(int(emitter.get_meta("base_amount", 10) * amount_scale), 3)
	for emitter in _ambient_emitters:
		emitter.emitting = calidad_efectos == 2
		emitter.amount = 8 if calidad_efectos == 2 else 1


func emit_crash(world_position: Vector3, colors: Array[Color], vehicle_hit: bool) -> void:
	if camera != null:
		camera.request_crash_shake()
	var count: int = [8, 15, max_crash_fragments][calidad_efectos]
	_spawn_fragments(world_position + Vector3(0, 1.0, 0), colors, count)
	if player != null:
		var visual_root := player.get_node_or_null("VisualRoot") as Node3D
		if visual_root != null:
			var fade := create_tween()
			fade.tween_interval(0.52)
			fade.tween_callback(func() -> void: visual_root.visible = false)
	_emit_burst(world_position + Vector3(0, 0.12, 0), "dust", Color(0.55, 0.52, 0.48), 22)
	if vehicle_hit and calidad_efectos > 0:
		_emit_burst(world_position + Vector3(0, 0.8, 0), "sparks", vehicle_spark_color, 18)
		_spawn_fragments(world_position + Vector3(0, 0.75, 0), [Color(0.17, 0.18, 0.2), vehicle_spark_color], 6)
	_flash_screen(Color(1.0, 0.88, 0.72, 0.32), 0.12)


func emit_near_miss(world_position: Vector3, category: String) -> void:
	if camera != null:
		camera.request_near_miss_shake()
	var color := Color(1.0, 0.83, 0.22)
	if category == "npc":
		color = Color(0.33, 0.88, 1.0)
	elif category == "street":
		color = Color(0.55, 1.0, 0.48)
	_emit_burst(world_position + Vector3(0, 0.18, 0), "dust", color, 8)
	_spawn_wave(world_position + Vector3(0, 0.07, 0), color)
	_flash_screen(near_miss_flash_color, 0.085)


func emit_landing(world_position: Vector3) -> void:
	if camera != null:
		camera.request_landing_shake()
	_emit_burst(world_position + Vector3(0, 0.08, 0), "dust", Color(0.62, 0.58, 0.50), landing_dust_amount)


func emit_lane_change(world_position: Vector3, character_color: Color) -> void:
	_emit_burst(world_position + Vector3(0, 0.12, 0), "dust", character_color.lightened(0.25), lane_dust_amount)


func emit_jump_start(world_position: Vector3, character_color: Color) -> void:
	_emit_burst(world_position + Vector3(0, 0.1, 0.28), "dust", character_color.lightened(0.3), lane_dust_amount)


func emit_running_dust(world_position: Vector3) -> void:
	if calidad_efectos == 0:
		return
	if _time - _last_dust_time < running_dust_interval:
		return
	_last_dust_time = _time
	_emit_burst(world_position + Vector3(0, 0.08, 0.28), "dust", Color(0.63, 0.59, 0.51), 4)


func set_trail_color(color: Color) -> void:
	for material in _trail_materials:
		material.albedo_color = Color(color.r, color.g, color.b, material.get_meta("base_alpha", 0.1))


func set_trail_strength(speed_ratio: float, visible: bool) -> void:
	var ratio := clampf(speed_ratio, 0.0, 1.0)
	for i in _trail_parts.size():
		_trail_parts[i].visible = visible and calidad_efectos > 0
		var alpha := (0.045 + ratio * 0.22) * (1.0 - float(i) * 0.22)
		_trail_materials[i].albedo_color.a = alpha
		_trail_parts[i].scale.z = 0.7 + ratio * (1.2 + float(i) * 0.25)


func update_combo_effect(combo_label: Control) -> void:
	if calidad_efectos == 0:
		return
	if _combo_tween != null and _combo_tween.is_valid():
		_combo_tween.kill()
	var original := combo_label.scale
	combo_label.scale = original * 1.35
	_combo_tween = create_tween()
	_combo_tween.tween_property(combo_label, "scale", original, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var style := combo_label.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	combo_label.add_theme_stylebox_override("panel", style)
	if _combo_style_tween != null and _combo_style_tween.is_valid():
		_combo_style_tween.kill()
	var tricolor := [Color(1.0, 0.82, 0.1), Color(0.12, 0.35, 1.0), Color(0.9, 0.12, 0.18), Color(1.0, 0.82, 0.1)]
	_combo_style_tween = create_tween()
	for color: Color in tricolor:
		_combo_style_tween.tween_property(style, "border_color", color, 0.075)
	var colors := [Color(1.0, 0.82, 0.1), Color(0.12, 0.35, 1.0), Color(0.9, 0.12, 0.18)]
	combo_label.add_theme_color_override("font_color", colors[(_time as int) % colors.size()])


func _process(delta: float) -> void:
	_time += delta
	_update_fragments(delta)
	_update_speed_trail()
	_prune_particle_pool()
	_update_patrol_lights()


func _create_particle_pool() -> void:
	for i in max_particle_emitters:
		var emitter := CPUParticles3D.new()
		emitter.name = "BurstPool_%02d" % i
		emitter.one_shot = true
		emitter.emitting = false
		emitter.explosiveness = 0.92
		emitter.lifetime = 0.62
		emitter.amount = 10
		emitter.direction = Vector3(0.0, 1.0, 0.0)
		emitter.spread = 85.0
		emitter.gravity = Vector3(0.0, -5.0, 0.0)
		emitter.initial_velocity_min = 1.1
		emitter.initial_velocity_max = 4.0
		emitter.scale_amount_min = 0.035
		emitter.scale_amount_max = 0.12
		emitter.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		emitter.emission_sphere_radius = 0.12
		var particle_mesh := BoxMesh.new()
		particle_mesh.size = Vector3.ONE
		var dust_mat := StandardMaterial3D.new()
		dust_mat.albedo_color = Color(0.7, 0.66, 0.58)
		particle_mesh.material = dust_mat
		emitter.mesh = particle_mesh
		emitter.add_to_group("pooled_effects")
		emitter.set_meta("busy_until", 0.0)
		emitter.set_meta("base_amount", 10)
		add_child(emitter)
		_pool.append(emitter)


func _emit_burst(position_world: Vector3, kind: String, tint: Color, amount: int) -> void:
	if calidad_efectos == 0 and kind == "sparks":
		return
	var emitter: CPUParticles3D
	for candidate in _pool:
		if not candidate.emitting and float(candidate.get_meta("busy_until", 0.0)) <= _time:
			emitter = candidate
			break
	if emitter == null:
		return
	var scale_factor: float = [0.45, 0.75, 1.0][calidad_efectos]
	emitter.amount = maxi(int(amount * scale_factor), 3)
	emitter.position = position_world
	emitter.lifetime = 0.42 if kind == "sparks" else 0.62
	emitter.gravity = Vector3(0.0, -7.0 if kind == "sparks" else -4.5, 0.0)
	emitter.initial_velocity_min = 1.8 if kind == "sparks" else 0.8
	emitter.initial_velocity_max = 6.0 if kind == "sparks" else 3.2
	emitter.scale_amount_min = 0.025 if kind == "sparks" else 0.045
	emitter.scale_amount_max = 0.075 if kind == "sparks" else 0.14
	emitter.color = tint
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.emission_enabled = kind == "sparks"
	mat.emission = tint
	mat.emission_energy_multiplier = 1.6 if kind == "sparks" else 0.0
	if emitter.mesh != null:
		emitter.mesh.surface_set_material(0, mat)
	emitter.set_meta("busy_until", _time + emitter.lifetime + 0.08)
	emitter.restart()
	emitter.emitting = true


func _spawn_fragments(origin: Vector3, colors: Array[Color], count: int) -> void:
	var limit := maxi(max_crash_fragments * 2, 24)
	for i in count:
		if _fragments.size() >= limit:
			break
		var color: Color = colors[i % colors.size()] if not colors.is_empty() else Color.WHITE
		var mesh := BoxMesh.new()
		var size := _rng.randf_range(0.08, 0.2)
		mesh.size = Vector3.ONE * size
		var piece := MeshInstance3D.new()
		piece.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.72
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		piece.material_override = mat
		piece.position = origin + Vector3(
			_rng.randf_range(-0.3, 0.3),
			_rng.randf_range(-0.15, 0.35),
			_rng.randf_range(-0.25, 0.25)
		)
		add_child(piece)
		var velocity := Vector3(
			_rng.randf_range(-crash_fragment_speed, crash_fragment_speed),
			_rng.randf_range(1.4, crash_fragment_speed),
			_rng.randf_range(-crash_fragment_speed, crash_fragment_speed)
		)
		_fragments.append({
			"node": piece,
			"velocity": velocity,
			"age": 0.0,
			"life": crash_fragment_lifetime * _rng.randf_range(0.72, 1.18),
			"spin": Vector3(
				_rng.randf_range(-8.0, 8.0),
				_rng.randf_range(-8.0, 8.0),
				_rng.randf_range(-8.0, 8.0)
			),
			"material": mat,
		})


func _update_fragments(delta: float) -> void:
	var i := _fragments.size() - 1
	while i >= 0:
		var item := _fragments[i]
		var node: MeshInstance3D = item["node"]
		if not is_instance_valid(node):
			_fragments.remove_at(i)
			i -= 1
			continue
		var age := float(item["age"]) + delta
		item["age"] = age
		var velocity: Vector3 = item["velocity"]
		velocity.y -= 9.8 * delta
		item["velocity"] = velocity
		node.position += velocity * delta
		node.rotation += item["spin"] * delta
		var life := float(item["life"])
		var alpha := clampf(1.0 - age / life, 0.0, 1.0)
		(item["material"] as StandardMaterial3D).albedo_color.a = alpha
		if node.position.y < 0.07:
			node.position.y = 0.07
			velocity.y = absf(velocity.y) * 0.22
			velocity.x *= 0.65
			velocity.z *= 0.65
			item["velocity"] = velocity
		if age >= life:
			node.queue_free()
			_fragments.remove_at(i)
		i -= 1


func _spawn_wave(position_world: Vector3, color: Color) -> void:
	if calidad_efectos == 0:
		return
	var wave := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.22
	mesh.bottom_radius = 0.22
	mesh.height = 0.035
	mesh.radial_segments = 24
	wave.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wave.material_override = mat
	wave.position = position_world
	add_child(wave)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(wave, "scale", Vector3(5.5, 1.0, 5.5), 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.34)
	tween.chain().tween_callback(wave.queue_free)


func _flash_screen(color: Color, duration: float) -> void:
	if _flash == null or calidad_efectos == 0:
		return
	_flash.visible = true
	_flash.color = color
	_flash.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_property(_flash, "modulate:a", 0.0, duration)
	tween.tween_callback(func() -> void: _flash.visible = false)


func _create_speed_trail() -> void:
	for i in 3:
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.035 + float(i) * 0.018, 0.025, 1.5)
		var instance := MeshInstance3D.new()
		instance.mesh = mesh
		instance.visible = false
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(0.99, 0.82, 0.09, 0.1)
		mat.set_meta("base_alpha", 0.1)
		instance.material_override = mat
		add_child(instance)
		_trail_parts.append(instance)
		_trail_materials.append(mat)


func _update_speed_trail() -> void:
	if player == null:
		return
	var ratio := camera.get_speed_ratio() if camera != null else 0.0
	for i in _trail_parts.size():
		var trail := _trail_parts[i]
		if not trail.visible:
			continue
		var side := -1.0 if i % 2 == 0 else 1.0
		trail.global_position = player.global_position + Vector3(side * (0.55 + float(i) * 0.22), 0.35, 1.1 + float(i) * 0.34)
		trail.rotation = Vector3.ZERO
		trail.scale.z = 0.7 + ratio * (1.2 + float(i) * 0.25)


func _create_ambient_particles() -> void:
	for side in [-1.0, 1.0]:
		var emitter := CPUParticles3D.new()
		emitter.name = "AmbientPaper"
		emitter.amount = 8
		emitter.lifetime = 4.0
		emitter.emitting = false
		emitter.direction = Vector3(0.7 * -side, 0.3, 0.0)
		emitter.spread = 30.0
		emitter.gravity = Vector3(0.0, -0.15, 0.0)
		emitter.initial_velocity_min = 0.25
		emitter.initial_velocity_max = 0.8
		emitter.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		emitter.emission_box_extents = Vector3(0.8, 1.2, 42.0)
		var paper := BoxMesh.new()
		paper.size = Vector3(0.14, 0.025, 0.12)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.92, 0.85, 0.64, 0.7)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paper.material = mat
		emitter.mesh = paper
		emitter.position.x = side * 7.5
		emitter.position.y = 1.4
		emitter.position.z = -26.0
		add_child(emitter)
		_ambient_emitters.append(emitter)


func _prune_particle_pool() -> void:
	for emitter in _pool:
		if emitter.emitting and float(emitter.get_meta("busy_until", 0.0)) <= _time:
			emitter.emitting = false


func _prune_patrol_vehicles() -> void:
	var i := _patrol_vehicles.size() - 1
	while i >= 0:
		if not is_instance_valid(_patrol_vehicles[i]) or _patrol_vehicles[i].is_queued_for_deletion():
			_patrol_vehicles.remove_at(i)
		i -= 1


func _update_patrol_lights() -> void:
	_prune_patrol_vehicles()
	for vehicle in _patrol_vehicles:
		# La animación de luces está en cada vehículo; este gestor solo limita el total activo.
		vehicle.set_patrol_lights_active(true)
