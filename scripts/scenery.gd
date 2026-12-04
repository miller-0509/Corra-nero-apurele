class_name Scenery
extends Node3D
## Decoración reciclada de barrio colombiano:
## - Casas coloridas (Guatapé/Cartagena) y ladrillo a la vista (Medellín/Bogotá)
## - Techos de teja o zinc con PrismMesh, balcones, rejas, ropa colgada y ladera apilada
## - Tiendas de barrio con letreros Label3D (nombres inventados), puestos callejeros,
##   carteles de "Se arrienda", grafitis/murales, postes con transformadores, palmeras y banderas.

const TIENDA_NAMES: Array[String] = [
	"Tienda Doña Rosa",
	"Miscelánea El Parcero",
	"Panadería La Esquina",
	"Fritanga Donde Chucho",
	"Cafetería El Tinto",
	"Frutería La Cosecha",
]
const GRAFFITI_TEXTS: Array[String] = [
	"PAZ Y BARRIO",
	"¡QUÉ CHIMBA!",
	"PURA VIDA",
	"COLOMBIA",
]

@export_group("Decoración")
@export_range(0.5, 1.5) var decor_density := 1.0
@export var base_spacing := 15.0
@export var z_far := -118.0
@export var z_near := 20.0

@export_group("Colores de Barrio")
@export var building_colors: Array[Color] = [
	Color(0.71, 0.34, 0.21), # Ladrillo a la vista
	Color(0.98, 0.80, 0.16), # Amarillo Guatapé
	Color(0.16, 0.48, 0.84), # Azul vivo
	Color(0.86, 0.22, 0.22), # Rojo fachada
	Color(0.94, 0.48, 0.14), # Naranja cálido
	Color(0.20, 0.66, 0.42), # Verde vivo
]
@export var tile_roof_color := Color(0.68, 0.28, 0.16)
@export var zinc_roof_color := Color(0.62, 0.65, 0.68)
@export var pole_color := Color(0.28, 0.30, 0.34)

var _slices: Array[Node3D] = []
var _total_span := 140.0
var _scroll_speed := 13.0
var _scrolling := false

# Recursos compartidos para bajo costo de memoria y dibujo.
var _pole_mesh: CylinderMesh
var _transformer_mesh: CylinderMesh
var _arm_mesh: BoxMesh
var _lamp_mesh: BoxMesh
var _trunk_mesh: CylinderMesh
var _palm_trunk_mesh: CylinderMesh
var _palm_frond_mesh: BoxMesh
var _crown_mesh: SphereMesh
var _rebar_mesh: CylinderMesh
var _awning_mesh: BoxMesh
var _clothes_wire_mesh: BoxMesh
var _clothes_piece_mesh: BoxMesh

var _pole_mat: StandardMaterial3D
var _lamp_mat: StandardMaterial3D
var _trunk_mat: StandardMaterial3D
var _foliage_mat: StandardMaterial3D
var _palm_mat: StandardMaterial3D
var _window_mat: StandardMaterial3D
var _railing_mat: StandardMaterial3D
var _tile_roof_mat: StandardMaterial3D
var _zinc_roof_mat: StandardMaterial3D
var _yellow_mat: StandardMaterial3D
var _blue_mat: StandardMaterial3D
var _red_mat: StandardMaterial3D
var _white_mat: StandardMaterial3D
var _building_mats: Array[StandardMaterial3D] = []


func build(road_half_width: float, sidewalk_width: float) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_slices.clear()

	_init_shared_resources()

	var spacing := clampf(base_spacing / maxf(decor_density, 0.5), 9.0, 26.0)
	var span := z_near - z_far
	var slice_count := maxi(int(ceil(span / spacing)), 4)
	_total_span = slice_count * spacing

	var sidewalk_x := road_half_width + sidewalk_width * 0.58
	var house_x := road_half_width + sidewalk_width + 4.4
	var hill_x := road_half_width + sidewalk_width + 13.5

	for i in slice_count:
		var slice := Node3D.new()
		slice.position = Vector3(0.0, 0.0, z_far + i * spacing)
		add_child(slice)
		_slices.append(slice)

		_populate_side(slice, -1.0, i, sidewalk_x, house_x, hill_x)
		_populate_side(slice, 1.0, i + 5, sidewalk_x, house_x, hill_x)


func set_scroll_speed(speed: float) -> void:
	_scroll_speed = speed


func set_scrolling(enabled: bool) -> void:
	_scrolling = enabled


func _physics_process(delta: float) -> void:
	if not _scrolling or _slices.is_empty():
		return
	var step := _scroll_speed * delta
	for slice in _slices:
		slice.position.z += step
		if slice.position.z > z_near:
			slice.position.z -= _total_span


func _init_shared_resources() -> void:
	_pole_mesh = CylinderMesh.new()
	_pole_mesh.top_radius = 0.09
	_pole_mesh.bottom_radius = 0.12
	_pole_mesh.height = 6.2
	_pole_mesh.radial_segments = 8

	_transformer_mesh = CylinderMesh.new()
	_transformer_mesh.top_radius = 0.28
	_transformer_mesh.bottom_radius = 0.28
	_transformer_mesh.height = 0.78
	_transformer_mesh.radial_segments = 10

	_arm_mesh = BoxMesh.new()
	_arm_mesh.size = Vector3(1.4, 0.12, 0.12)

	_lamp_mesh = BoxMesh.new()
	_lamp_mesh.size = Vector3(0.55, 0.14, 0.28)

	_trunk_mesh = CylinderMesh.new()
	_trunk_mesh.top_radius = 0.18
	_trunk_mesh.bottom_radius = 0.26
	_trunk_mesh.height = 2.1
	_trunk_mesh.radial_segments = 8

	_palm_trunk_mesh = CylinderMesh.new()
	_palm_trunk_mesh.top_radius = 0.13
	_palm_trunk_mesh.bottom_radius = 0.22
	_palm_trunk_mesh.height = 5.2
	_palm_trunk_mesh.radial_segments = 8

	_palm_frond_mesh = BoxMesh.new()
	_palm_frond_mesh.size = Vector3(2.2, 0.08, 0.42)

	_crown_mesh = SphereMesh.new()
	_crown_mesh.radius = 1.25
	_crown_mesh.height = 2.2
	_crown_mesh.radial_segments = 10
	_crown_mesh.rings = 6

	_rebar_mesh = CylinderMesh.new()
	_rebar_mesh.top_radius = 0.04
	_rebar_mesh.bottom_radius = 0.04
	_rebar_mesh.height = 1.1
	_rebar_mesh.radial_segments = 5

	_awning_mesh = BoxMesh.new()
	_awning_mesh.size = Vector3(1.75, 0.12, 4.6)

	_clothes_wire_mesh = BoxMesh.new()
	_clothes_wire_mesh.size = Vector3(0.03, 0.03, 3.6)

	_clothes_piece_mesh = BoxMesh.new()
	_clothes_piece_mesh.size = Vector3(0.08, 0.56, 0.42)

	_pole_mat = Obstacle.make_material(pole_color, 0.55, 0.35)
	_lamp_mat = Obstacle.make_material(Color(1.0, 0.92, 0.66), 0.2, 0.0, false, 1.3)
	_trunk_mat = Obstacle.make_material(Color(0.44, 0.28, 0.16), 0.85)
	_foliage_mat = Obstacle.make_material(Color(0.20, 0.58, 0.24), 0.85)
	_palm_mat = Obstacle.make_material(Color(0.24, 0.66, 0.26), 0.8)
	_window_mat = Obstacle.make_material(Color(0.22, 0.32, 0.42), 0.25, 0.15)
	_railing_mat = Obstacle.make_material(Color(0.14, 0.15, 0.18), 0.5, 0.25)
	_tile_roof_mat = Obstacle.make_material(tile_roof_color, 0.82)
	_zinc_roof_mat = Obstacle.make_material(zinc_roof_color, 0.42, 0.45)
	_yellow_mat = Obstacle.make_material(Color(0.99, 0.82, 0.09), 0.45)
	_blue_mat = Obstacle.make_material(Color(0.02, 0.25, 0.66), 0.45)
	_red_mat = Obstacle.make_material(Color(0.84, 0.10, 0.16), 0.45)
	_white_mat = Obstacle.make_material(Color(0.96, 0.96, 0.96), 0.5)

	_building_mats.clear()
	for c in building_colors:
		_building_mats.append(Obstacle.make_material(c, 0.78))


func _populate_side(
	slice: Node3D,
	side: float,
	pattern: int,
	sidewalk_x: float,
	house_x: float,
	hill_x: float
) -> void:
	# Poste de luz (con transformador cilíndrico cada cierto tramo).
	if pattern % 2 == 0:
		_add_pole(slice, side * sidewalk_x, side, pattern % 4 == 0)

	# Palmera o árbol tropical en el andén/borde.
	if pattern % 3 == 0:
		_add_palm(slice, side * (sidewalk_x + 0.9), -4.2)
	elif pattern % 3 == 2:
		_add_tree(slice, side * (sidewalk_x + 0.8), 4.0)

	# Casa principal de barrio en primera línea.
	var width := 5.6
	var height := 5.4 + float(pattern % 3) * 1.9
	var depth := 8.8
	var color_idx := pattern % _building_mats.size()
	var zocalo_idx := (pattern + 2) % _building_mats.size()
	_add_colombian_house(
		slice,
		side,
		side * house_x,
		width,
		height,
		depth,
		_building_mats[color_idx],
		_building_mats[zocalo_idx],
		color_idx == 0,
		pattern
	)

	# Casas apiladas en ladera (estilo comuna de Medellín) elevadas en segundo plano.
	var hill_y := 3.2 + float(pattern % 3) * 1.6
	var hill_h := 5.2 + float((pattern + 1) % 3) * 1.5
	var hill_mat := _building_mats[(pattern + 3) % _building_mats.size()]
	var hill_box := BoxMesh.new()
	hill_box.size = Vector3(6.2, hill_h, 7.6)
	Obstacle.add_mesh_part(slice, hill_box, hill_mat, Vector3(side * hill_x, hill_y + hill_h * 0.5, 1.5))
	var hill_roof := PrismMesh.new()
	hill_roof.size = Vector3(6.6, 1.3, 8.0)
	var h_roof_mat := _tile_roof_mat if pattern % 2 == 0 else _zinc_roof_mat
	Obstacle.add_mesh_part(slice, hill_roof, h_roof_mat, Vector3(side * hill_x, hill_y + hill_h + 0.65, 1.5))

	# La decoración lejana no proyecta sombras: reduce mucho el coste de los shadow maps.
	for decoration_mesh in slice.find_children("*", "MeshInstance3D", true, false):
		(decoration_mesh as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _add_pole(parent: Node3D, x: float, side: float, with_transformer: bool) -> void:
	Obstacle.add_mesh_part(parent, _pole_mesh, _pole_mat, Vector3(x, 3.1, 0.0))
	var inward := -side
	Obstacle.add_mesh_part(parent, _arm_mesh, _pole_mat, Vector3(x + inward * 0.65, 6.0, 0.0))
	Obstacle.add_mesh_part(parent, _lamp_mesh, _lamp_mat, Vector3(x + inward * 1.18, 5.88, 0.0))
	if with_transformer:
		Obstacle.add_mesh_part(parent, _transformer_mesh, _pole_mat, Vector3(x - inward * 0.32, 4.95, 0.0))


func _add_palm(parent: Node3D, x: float, z: float) -> void:
	Obstacle.add_mesh_part(parent, _palm_trunk_mesh, _trunk_mat, Vector3(x, 2.6, z))
	for i in 4:
		var angle := float(i) * (PI * 0.5) + 0.35
		Obstacle.add_mesh_part(parent, _palm_frond_mesh, _palm_mat, Vector3(x, 5.15, z), Vector3(0.0, angle, 0.28))


func _add_tree(parent: Node3D, x: float, z: float) -> void:
	Obstacle.add_mesh_part(parent, _trunk_mesh, _trunk_mat, Vector3(x, 1.05, z))
	Obstacle.add_mesh_part(parent, _crown_mesh, _foliage_mat, Vector3(x, 2.75, z))


func _add_colombian_house(
	parent: Node3D,
	side: float,
	x: float,
	width: float,
	height: float,
	depth: float,
	wall_mat: Material,
	zocalo_mat: Material,
	is_brick: bool,
	pattern: int
) -> void:
	var inward := -side
	var front_x := x + inward * (width * 0.5)
	var face_rot_y := -PI * 0.5 if side > 0.0 else PI * 0.5

	# Cuerpo principal + zócalo colorido en la base (estilo Guatapé).
	var body := BoxMesh.new()
	body.size = Vector3(width, height, depth)
	Obstacle.add_mesh_part(parent, body, wall_mat, Vector3(x, height * 0.5, 0.0))

	var zocalo := BoxMesh.new()
	zocalo.size = Vector3(width + 0.08, 1.25, depth + 0.08)
	Obstacle.add_mesh_part(parent, zocalo, zocalo_mat, Vector3(x, 0.63, 0.0))

	# Ventanas con rejas (barras oscuras).
	var win_mesh := BoxMesh.new()
	win_mesh.size = Vector3(0.12, 1.15, 1.45)
	var grille_mesh := BoxMesh.new()
	grille_mesh.size = Vector3(0.15, 1.15, 0.06)
	for wz: float in [-2.2, 2.2]:
		var wy := height - 1.55
		Obstacle.add_mesh_part(parent, win_mesh, _window_mat, Vector3(front_x + inward * 0.03, wy, wz))
		Obstacle.add_mesh_part(parent, grille_mesh, _railing_mat, Vector3(front_x + inward * 0.06, wy, wz - 0.32))
		Obstacle.add_mesh_part(parent, grille_mesh, _railing_mat, Vector3(front_x + inward * 0.06, wy, wz + 0.32))

	# Techo: teja de barro (PrismMesh), lámina de zinc, o terraza con ropa colgada y varillas.
	if pattern % 3 == 0:
		# Terraza abierta con tendedero de ropa colorida (+ varillas si es de ladrillo).
		Obstacle.add_mesh_part(parent, _clothes_wire_mesh, _railing_mat, Vector3(front_x + inward * -0.9, height + 1.15, 0.0))
		var shirt_mats := [_yellow_mat, _blue_mat, _red_mat, _white_mat]
		for c in 4:
			var cz := -1.35 + float(c) * 0.90
			Obstacle.add_mesh_part(parent, _clothes_piece_mesh, shirt_mats[c], Vector3(front_x + inward * -0.9, height + 0.82, cz))
		if is_brick:
			for cz: float in [-depth * 0.42, depth * 0.42]:
				Obstacle.add_mesh_part(parent, _rebar_mesh, _pole_mat, Vector3(front_x - inward * 0.3, height + 0.55, cz))
	else:
		var roof := PrismMesh.new()
		roof.size = Vector3(width + 0.5, 1.45, depth + 0.4)
		var roof_mat := _tile_roof_mat if pattern % 2 == 0 else _zinc_roof_mat
		Obstacle.add_mesh_part(parent, roof, roof_mat, Vector3(x, height + 0.72, 0.0))

	# Planta baja alterna entre Tienda de Barrio (con Label3D), Mural/Grafiti o Balcón con bandera.
	if pattern % 3 == 1:
		# Tienda de barrio con toldo y letrero Label3D de nombre inventado.
		var awning_mat := _red_mat if pattern % 2 == 0 else _blue_mat
		Obstacle.add_mesh_part(parent, _awning_mesh, awning_mat, Vector3(front_x + inward * 0.85, 2.85, 0.0), Vector3(0.0, 0.0, 0.26 * side))

		var sign_board := BoxMesh.new()
		sign_board.size = Vector3(0.12, 0.72, 4.4)
		Obstacle.add_mesh_part(parent, sign_board, _yellow_mat, Vector3(front_x + inward * 0.14, 3.55, 0.0))

		var lbl := Label3D.new()
		lbl.text = TIENDA_NAMES[pattern % TIENDA_NAMES.size()]
		lbl.font_size = 38
		lbl.pixel_size = 0.0065
		lbl.modulate = Color(0.06, 0.12, 0.32)
		lbl.outline_size = 6
		lbl.outline_modulate = Color(1.0, 0.98, 0.90)
		lbl.position = Vector3(front_x + inward * 0.24, 3.55, 0.0)
		lbl.rotation.y = face_rot_y
		parent.add_child(lbl)
	elif pattern % 3 == 2:
		# Mural colorido geométrico + grafiti en Label3D + cartel de "SE ARRIENDA".
		var mural := BoxMesh.new()
		mural.size = Vector3(0.08, 1.85, 3.8)
		Obstacle.add_mesh_part(parent, mural, _blue_mat, Vector3(front_x + inward * 0.06, 1.85, -0.5))

		var graf := Label3D.new()
		graf.text = GRAFFITI_TEXTS[pattern % GRAFFITI_TEXTS.size()]
		graf.font_size = 44
		graf.pixel_size = 0.0065
		graf.modulate = Color(1.0, 0.88, 0.18)
		graf.outline_size = 10
		graf.outline_modulate = Color(0.84, 0.10, 0.16)
		graf.position = Vector3(front_x + inward * 0.14, 1.95, -0.5)
		graf.rotation.y = face_rot_y
		parent.add_child(graf)

		# Cartel pequeño "SE ARRIENDA".
		var rent_bg := BoxMesh.new()
		rent_bg.size = Vector3(0.08, 0.56, 1.25)
		Obstacle.add_mesh_part(parent, rent_bg, _white_mat, Vector3(front_x + inward * 0.08, 2.35, 2.7))
		var rent_lbl := Label3D.new()
		rent_lbl.text = "SE ARRIENDA"
		rent_lbl.font_size = 24
		rent_lbl.pixel_size = 0.005
		rent_lbl.modulate = Color(0.84, 0.10, 0.14)
		rent_lbl.position = Vector3(front_x + inward * 0.15, 2.35, 2.7)
		rent_lbl.rotation.y = face_rot_y
		parent.add_child(rent_lbl)
	else:
		# Balcón con baranda oscura y bandera de Colombia colgando.
		var balcony := BoxMesh.new()
		balcony.size = Vector3(0.85, 0.72, 3.6)
		Obstacle.add_mesh_part(parent, balcony, _railing_mat, Vector3(front_x + inward * 0.40, 3.55, 0.0))

		# Bandera tricolor (amarillo 50%, azul 25%, rojo 25%).
		var flag_x := front_x + inward * 0.88
		var f_y := BoxMesh.new()
		f_y.size = Vector3(0.06, 0.44, 1.55)
		var f_b := BoxMesh.new()
		f_b.size = Vector3(0.06, 0.22, 1.55)
		var f_r := BoxMesh.new()
		f_r.size = Vector3(0.06, 0.22, 1.55)
		Obstacle.add_mesh_part(parent, f_y, _yellow_mat, Vector3(flag_x, 3.72, 0.0))
		Obstacle.add_mesh_part(parent, f_b, _blue_mat, Vector3(flag_x, 3.39, 0.0))
		Obstacle.add_mesh_part(parent, f_r, _red_mat, Vector3(flag_x, 3.17, 0.0))
