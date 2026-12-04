class_name Obstacle
extends Area3D
## Clase base para todos los obstáculos de la calle colombiana (vehículos,
## objetos de calle y NPC). Maneja desplazamiento, limpieza automática,
## diferenciación de altura (bajo/alto) y zona de detección de "casi choque".

@export_group("Movimiento")
## Velocidad de desplazamiento hacia el jugador (unidades/segundo).
@export var speed := 13.0
## Coordenada Z a partir de la cual el obstáculo se elimina de memoria.
@export var despawn_z := 16.0

@export_group("Colisión y Reacción")
## Si es true, el jugador puede saltar por encima; si es false, debe cambiar de carril.
@export var is_low := false
## Altura efectiva del obstáculo para comprobar si el jugador lo supera saltando.
@export var obstacle_height := 1.6
## Categoría usada para elegir el tipo de reacción ("vehicle", "npc", "street").
@export var reaction_category := "vehicle"
## Duración de la animación breve al entrar en escena.
@export_range(0.05, 0.5) var spawn_entrance_duration := 0.18

## Evita disparar más de una reacción de casi choque por obstáculo.
var near_miss_reacted := false

var _near_miss_area: Area3D
var _near_miss_shape: CollisionShape3D


func _ready() -> void:
	add_to_group("obstacles")
	# Capa 1 reservada a colisiones reales de choque.
	collision_layer = 1
	collision_mask = 0
	monitoring = false
	monitorable = true


func _physics_process(delta: float) -> void:
	position.z += speed * delta
	if position.z > despawn_z:
		queue_free()


## Escala visual de entrada; no altera el volumen de colisión.
func play_spawn_entrance(visual: Node3D) -> void:
	if visual == null:
		return
	var target_scale := visual.scale
	visual.scale = target_scale * 0.12
	var tween := create_tween()
	tween.tween_property(visual, "scale", target_scale, spawn_entrance_duration) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Crea o actualiza el Area3D más ancho (Capa 2) para detectar "casi choques"
## al pasar a menos de ~1 metro lateralmente o al saltar por encima.
func update_near_miss_zone(hitbox_size: Vector3, hitbox_center_y: float) -> void:
	if _near_miss_area == null:
		_near_miss_area = Area3D.new()
		_near_miss_area.name = "NearMissArea"
		_near_miss_area.collision_layer = 2
		_near_miss_area.collision_mask = 0
		_near_miss_area.monitoring = false
		_near_miss_area.monitorable = true
		_near_miss_area.add_to_group("near_miss")
		_near_miss_area.set_meta("obstacle", self)
		add_child(_near_miss_area)

		_near_miss_shape = CollisionShape3D.new()
		_near_miss_area.add_child(_near_miss_shape)

	var shape := BoxShape3D.new()
	# ~1.05 m extra a cada lado en X y margen vertical extra para saltos cercanos.
	shape.size = hitbox_size + Vector3(2.1, 1.55, 1.0)
	_near_miss_shape.shape = shape
	_near_miss_shape.position = Vector3(0.0, hitbox_center_y + 0.55, 0.0)


## Muestra una burbuja flotante en 3D con la frase de reacción y dispara
## efectos visuales propios (pito vibrante en vehículos o susto en NPC).
func trigger_near_miss_reaction(phrase: String, honk_text: String = "") -> void:
	if near_miss_reacted:
		return
	near_miss_reacted = true

	var bubble_color := Color(1.0, 0.94, 0.32)
	if reaction_category == "npc":
		bubble_color = Color(0.55, 0.96, 1.0)
	elif reaction_category == "street":
		bubble_color = Color(0.70, 1.0, 0.55)

	_spawn_floating_label(phrase, Vector3(0.0, obstacle_height + 0.85, 0.0), bubble_color, 52)

	if reaction_category == "vehicle" and not honk_text.is_empty():
		_spawn_honk_label(honk_text, Vector3(0.0, obstacle_height + 0.25, 0.4))

	_on_near_miss_custom()


## Método virtual para reacciones específicas en subclases (por ejemplo, susto de NPC).
func _on_near_miss_custom() -> void:
	pass


func _spawn_floating_label(text_value: String, start_pos: Vector3, color: Color, font_px: int) -> void:
	var lbl := Label3D.new()
	lbl.text = text_value
	lbl.font_size = font_px
	lbl.outline_size = 12
	lbl.outline_modulate = Color(0.05, 0.06, 0.09, 0.95)
	lbl.modulate = color
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.position = start_pos
	lbl.scale = Vector3.ONE * 0.2
	add_child(lbl)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "position:y", start_pos.y + 1.05, 0.95).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.35).set_delay(0.65)
	tw.chain().tween_callback(lbl.queue_free)


func _spawn_honk_label(honk_text: String, start_pos: Vector3) -> void:
	var lbl := Label3D.new()
	lbl.text = honk_text
	lbl.font_size = 56
	lbl.outline_size = 14
	lbl.outline_modulate = Color(0.55, 0.05, 0.05, 0.95)
	lbl.modulate = Color(1.0, 0.85, 0.12)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.position = start_pos
	add_child(lbl)

	# Vibración rápida simulando el pito del vehículo.
	var tw := create_tween()
	for i in 5:
		var dir := 0.24 if i % 2 == 0 else -0.24
		tw.tween_property(lbl, "position:x", start_pos.x + dir, 0.055)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.20)
	tw.tween_callback(lbl.queue_free)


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
