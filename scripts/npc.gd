class_name NpcObstacle
extends Obstacle
## Personajes NPC callejeros colombianos en tono simpático y cariñoso
## (todos son obstáculos altos: hay que cambiar de carril).
## Al pasar cerca, muestran una frase colombiana y hacen una breve animación de susto.

enum NpcType {
	VENDEDOR,
	PARCERO_PARLANTE,
	SENORA_MERCADO,
	MOTOTAXISTA,
	CHIRRETE,
}

@export_group("NPC Callejero")
@export_enum(
	"Vendedor ambulante",
	"Parcero con parlante",
	"Señora con mercado",
	"Mototaxista",
	"Chirrete urbano"
) var npc_type: int = NpcType.VENDEDOR
@export_range(0.85, 1.2) var npc_scale := 1.0

@onready var _visual: Node3D = $Visual as Node3D
@onready var _collision: CollisionShape3D = $CollisionShape3D as CollisionShape3D

var _char_root: Node3D
var _left_arm: Node3D
var _right_arm: Node3D
var _built := false


func _ready() -> void:
	is_low = false
	reaction_category = "npc"
	super._ready()
	if not _built:
		_rebuild()
	play_spawn_entrance(_visual)


func setup_npc(new_type: int, new_scale: float = 1.0) -> void:
	npc_type = clampi(new_type, 0, NpcType.CHIRRETE)
	npc_scale = new_scale
	if is_inside_tree():
		_rebuild()


## Animación graciosa de susto al casi chocar: el NPC da un brinquito y levanta los brazos.
func _on_near_miss_custom() -> void:
	if _char_root == null:
		return
	var tw := create_tween()
	tw.set_parallel(true)
	if _left_arm != null:
		tw.tween_property(_left_arm, "rotation:z", -2.5, 0.14).set_trans(Tween.TRANS_BACK)
		tw.tween_property(_left_arm, "rotation:z", -0.15, 0.25).set_delay(0.45)
	if _right_arm != null:
		tw.tween_property(_right_arm, "rotation:z", 2.5, 0.14).set_trans(Tween.TRANS_BACK)
		tw.tween_property(_right_arm, "rotation:z", 0.15, 0.25).set_delay(0.45)

	var hop := create_tween()
	hop.tween_property(_char_root, "position:y", 0.48, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	hop.tween_property(_char_root, "position:y", 0.0, 0.20).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _rebuild() -> void:
	_built = true
	for child in _visual.get_children():
		_visual.remove_child(child)
		child.queue_free()

	_char_root = Node3D.new()
	_visual.add_child(_char_root)

	var skin_mat := make_material(Color(0.92, 0.72, 0.55), 0.62)
	var shoe_mat := make_material(Color(0.14, 0.15, 0.18), 0.6)
	var shirt_color := Color(0.20, 0.58, 0.88)
	var pants_color := Color(0.24, 0.34, 0.52)
	var col_size := Vector3(1.15, 1.85, 1.05)

	match npc_type:
		NpcType.VENDEDOR:
			shirt_color = Color(0.95, 0.94, 0.90)
			pants_color = Color(0.22, 0.32, 0.46)
			_build_human(shirt_color, pants_color, skin_mat, shoe_mat)
			_add_vendedor_accessories()
			col_size = Vector3(1.65, 1.85, 1.45)
		NpcType.PARCERO_PARLANTE:
			shirt_color = Color(0.95, 0.45, 0.14)
			pants_color = Color(0.16, 0.20, 0.30)
			_build_human(shirt_color, pants_color, skin_mat, shoe_mat)
			_add_parcero_parlante_accessories()
			col_size = Vector3(1.30, 1.88, 1.05)
		NpcType.SENORA_MERCADO:
			shirt_color = Color(0.86, 0.24, 0.46)
			pants_color = Color(0.28, 0.22, 0.42)
			_build_human(shirt_color, pants_color, skin_mat, shoe_mat)
			_add_senora_mercado_accessories()
			col_size = Vector3(1.35, 1.82, 1.05)
		NpcType.MOTOTAXISTA:
			shirt_color = Color(0.82, 0.94, 0.14) # Chaleco reflectivo
			pants_color = Color(0.20, 0.32, 0.52)
			_build_human(shirt_color, pants_color, skin_mat, shoe_mat)
			_add_mototaxista_accessories()
			col_size = Vector3(1.20, 1.90, 1.05)
		NpcType.CHIRRETE:
			shirt_color = Color(0.16, 0.68, 0.52) # Buso oversize suelto
			pants_color = Color(0.38, 0.54, 0.72)
			_build_human(shirt_color, pants_color, skin_mat, shoe_mat, 1.12)
			_add_chirrete_accessories()
			col_size = Vector3(1.25, 1.88, 1.05)

	_visual.scale = Vector3.ONE * npc_scale
	var scaled_size := col_size * npc_scale
	obstacle_height = scaled_size.y

	var box := BoxShape3D.new()
	box.size = scaled_size
	_collision.shape = box
	_collision.position = Vector3(0.0, box.size.y * 0.5, 0.0)
	update_near_miss_zone(box.size, _collision.position.y)


## Construye el cuerpo base del NPC mirando hacia el jugador (+Z).
func _build_human(
	shirt_color: Color,
	pants_color: Color,
	skin_mat: Material,
	shoe_mat: Material,
	torso_width_scale: float = 1.0
) -> void:
	var shirt_mat := make_material(shirt_color, 0.6)
	var pants_mat := make_material(pants_color, 0.75)
	var eye_mat := make_material(Color(0.08, 0.08, 0.10), 0.15)
	var white_mat := make_material(Color(0.96, 0.96, 0.98), 0.45)

	# Piernas y zapatos.
	var leg := CapsuleMesh.new()
	leg.radius = 0.105
	leg.height = 0.54
	var shoe := BoxMesh.new()
	shoe.size = Vector3(0.22, 0.14, 0.36)
	for sx: float in [-0.14, 0.14]:
		add_mesh_part(_char_root, leg, pants_mat, Vector3(sx, 0.36, 0.0))
		add_mesh_part(_char_root, shoe, shoe_mat, Vector3(sx, 0.08, 0.06))

	# Torso cápsula.
	var torso := CapsuleMesh.new()
	torso.radius = 0.25 * torso_width_scale
	torso.height = 0.74
	add_mesh_part(_char_root, torso, shirt_mat, Vector3(0.0, 0.96, 0.0))

	# Cabeza grande y ojos amigables mirando hacia +Z.
	var head := SphereMesh.new()
	head.radius = 0.30
	head.height = 0.58
	add_mesh_part(_char_root, head, skin_mat, Vector3(0.0, 1.54, 0.0))

	var eye := SphereMesh.new()
	eye.radius = 0.048
	eye.height = 0.09
	for sx: float in [-0.10, 0.10]:
		add_mesh_part(_char_root, eye, white_mat, Vector3(sx, 1.58, 0.26))
		add_mesh_part(_char_root, eye, eye_mat, Vector3(sx, 1.58, 0.29))

	# Pivotes de brazos para animar el susto.
	var arm := CapsuleMesh.new()
	arm.radius = 0.082
	arm.height = 0.46
	var hand := SphereMesh.new()
	hand.radius = 0.09
	hand.height = 0.17

	_left_arm = Node3D.new()
	_left_arm.position = Vector3(-0.31 * torso_width_scale, 1.18, 0.0)
	_left_arm.rotation.z = -0.15
	_char_root.add_child(_left_arm)
	add_mesh_part(_left_arm, arm, shirt_mat, Vector3(0.0, -0.20, 0.0))
	add_mesh_part(_left_arm, hand, skin_mat, Vector3(0.0, -0.44, 0.0))

	_right_arm = Node3D.new()
	_right_arm.position = Vector3(0.31 * torso_width_scale, 1.18, 0.0)
	_right_arm.rotation.z = 0.15
	_char_root.add_child(_right_arm)
	add_mesh_part(_right_arm, arm, shirt_mat, Vector3(0.0, -0.20, 0.0))
	add_mesh_part(_right_arm, hand, skin_mat, Vector3(0.0, -0.44, 0.0))


func _add_vendedor_accessories() -> void:
	# Sombrero claro + carrito pequeño de tintos/dulces a un costado.
	var hat_mat := make_material(Color(0.92, 0.84, 0.64), 0.7)
	var cart_mat := make_material(Color(0.16, 0.56, 0.88), 0.45)
	var thermo_mat := make_material(Color(0.88, 0.18, 0.20), 0.35)
	var brim := CylinderMesh.new()
	brim.top_radius = 0.40
	brim.bottom_radius = 0.42
	brim.height = 0.05
	add_mesh_part(_char_root, brim, hat_mat, Vector3(0.0, 1.78, 0.0))
	var crown := CylinderMesh.new()
	crown.top_radius = 0.24
	crown.bottom_radius = 0.27
	crown.height = 0.16
	add_mesh_part(_char_root, crown, hat_mat, Vector3(0.0, 1.88, 0.0))

	# Carrito ambulante con termos de tinto.
	var cart := BoxMesh.new()
	cart.size = Vector3(0.75, 0.72, 0.88)
	add_mesh_part(_visual, cart, cart_mat, Vector3(0.68, 0.42, 0.22))
	var thermo := CylinderMesh.new()
	thermo.top_radius = 0.13
	thermo.bottom_radius = 0.13
	thermo.height = 0.42
	add_mesh_part(_visual, thermo, thermo_mat, Vector3(0.66, 0.98, 0.22))


func _add_parcero_parlante_accessories() -> void:
	# Gorra roja + gafas oscuras + parlante negro portátil con aro azul brillante.
	var cap_mat := make_material(Color(0.88, 0.18, 0.20), 0.45)
	var dark_mat := make_material(Color(0.10, 0.11, 0.14), 0.4)
	var neon_mat := make_material(Color(0.20, 0.80, 1.0), 0.2, 0.0, false, 1.4)

	var cap := SphereMesh.new()
	cap.radius = 0.31
	cap.height = 0.36
	add_mesh_part(_char_root, cap, cap_mat, Vector3(0.0, 1.68, 0.0))
	var visor := BoxMesh.new()
	visor.size = Vector3(0.36, 0.04, 0.24)
	add_mesh_part(_char_root, visor, cap_mat, Vector3(0.0, 1.64, 0.28))

	var speaker := BoxMesh.new()
	speaker.size = Vector3(0.42, 0.56, 0.32)
	add_mesh_part(_visual, speaker, dark_mat, Vector3(-0.62, 0.30, 0.10))
	var woofer := CylinderMesh.new()
	woofer.top_radius = 0.14
	woofer.bottom_radius = 0.14
	woofer.height = 0.04
	add_mesh_part(_visual, woofer, neon_mat, Vector3(-0.62, 0.34, 0.27), Vector3(PI * 0.5, 0.0, 0.0))


func _add_senora_mercado_accessories() -> void:
	# Moño recogido + delantal blanco + dos bolsas llenas del mercado.
	var hair_mat := make_material(Color(0.22, 0.16, 0.14), 0.82)
	var apron_mat := make_material(Color(0.96, 0.96, 0.94), 0.65)
	var bag_a := make_material(Color(0.24, 0.72, 0.36), 0.55)
	var bag_b := make_material(Color(0.96, 0.76, 0.14), 0.55)

	var bun := SphereMesh.new()
	bun.radius = 0.16
	bun.height = 0.26
	add_mesh_part(_char_root, bun, hair_mat, Vector3(0.0, 1.82, -0.14))

	var apron := BoxMesh.new()
	apron.size = Vector3(0.38, 0.56, 0.06)
	add_mesh_part(_char_root, apron, apron_mat, Vector3(0.0, 0.82, 0.24))

	var bag := BoxMesh.new()
	bag.size = Vector3(0.28, 0.38, 0.24)
	add_mesh_part(_left_arm, bag, bag_a, Vector3(-0.08, -0.60, 0.0))
	add_mesh_part(_right_arm, bag, bag_b, Vector3(0.08, -0.60, 0.0))


func _add_mototaxista_accessories() -> void:
	# Casco grande negro con visor claro + banda reflectiva en el pecho.
	var helmet_mat := make_material(Color(0.14, 0.15, 0.19), 0.25, 0.25)
	var visor_mat := make_material(Color(0.45, 0.76, 0.96, 0.65), 0.15, 0.0, true)
	var stripe_mat := make_material(Color(0.95, 0.96, 0.98), 0.25, 0.0, false, 0.6)

	var helmet := SphereMesh.new()
	helmet.radius = 0.34
	helmet.height = 0.64
	add_mesh_part(_char_root, helmet, helmet_mat, Vector3(0.0, 1.58, 0.0))
	var visor := BoxMesh.new()
	visor.size = Vector3(0.44, 0.18, 0.12)
	add_mesh_part(_char_root, visor, visor_mat, Vector3(0.0, 1.60, 0.30))

	var stripe := BoxMesh.new()
	stripe.size = Vector3(0.50, 0.08, 0.52)
	add_mesh_part(_char_root, stripe, stripe_mat, Vector3(0.0, 0.98, 0.0))


func _add_chirrete_accessories() -> void:
	# Gorra negra ladeada con visera al costado + cadena plateada.
	var cap_mat := make_material(Color(0.12, 0.13, 0.16), 0.5)
	var silver_mat := make_material(Color(0.86, 0.90, 0.95), 0.2, 0.85)

	var cap := SphereMesh.new()
	cap.radius = 0.32
	cap.height = 0.36
	add_mesh_part(_char_root, cap, cap_mat, Vector3(0.02, 1.70, 0.0), Vector3(0.0, 0.0, -0.22))
	var visor := BoxMesh.new()
	visor.size = Vector3(0.36, 0.04, 0.26)
	add_mesh_part(_char_root, visor, cap_mat, Vector3(0.24, 1.64, 0.18), Vector3(0.0, 0.65, -0.22))

	var chain := BoxMesh.new()
	chain.size = Vector3(0.22, 0.16, 0.04)
	add_mesh_part(_char_root, chain, silver_mat, Vector3(0.0, 1.08, 0.26))
