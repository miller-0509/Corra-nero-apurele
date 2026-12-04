class_name Street
extends Node3D
## Calle colombiana de 3 carriles con asfalto parcheado (remiendos),
## líneas amarillas/blancas gastadas, andenes, banderines tricolor,
## cables aéreos y decoración de barrio reciclada en movimiento.

@export_group("Calle")
## Ancho total del asfalto (coincide con los 3 carriles y los límites del jugador).
@export_range(8.5, 16.0) var road_width := 10.5
## Número de carriles (3 por defecto).
@export_range(3, 4) var lane_count := 3
## Longitud visible de la calle.
@export var road_length := 145.0
## Separación entre segmentos de línea discontinua.
@export var dash_spacing := 6.0
## Largo de cada trazo discontinuo.
@export var dash_length := 2.4
## Ancho de cada andén lateral.
@export var sidewalk_width := 2.3
## Margen interior para limitar al jugador dentro del asfalto.
@export var player_edge_margin := 0.85

@export_group("Colores de Asfalto y Líneas")
@export var asphalt_color := Color(0.19, 0.20, 0.22)
@export var patch_dark_color := Color(0.13, 0.14, 0.16)
@export var patch_light_color := Color(0.27, 0.27, 0.29)
@export var lane_line_color := Color(0.86, 0.86, 0.84)
@export var edge_line_color := Color(0.90, 0.72, 0.18)
@export var sidewalk_color := Color(0.60, 0.59, 0.57)
@export var curb_color := Color(0.46, 0.45, 0.44)
@export var ground_color := Color(0.32, 0.54, 0.28)

@onready var _static_root: Node3D = $StaticGeometry as Node3D
@onready var _dashes_root: Node3D = $MovingDashes as Node3D
@onready var _overhead_root: Node3D = $MovingOverhead as Node3D
@onready var _scenery: Scenery = $Scenery as Scenery

var _dash_segments: Array[Node3D] = []
var _overhead_segments: Array[Node3D] = []
var _dash_total_span := 144.0
var _overhead_total_span := 140.0
var _z_near := 20.0
var _z_far := -125.0
var _scroll_speed := 13.0
var _scrolling := false


func _ready() -> void:
	_z_near = 20.0
	_z_far = _z_near - road_length
	_build_static_street()
	_build_dash_and_patch_segments()
	_build_overhead_cables_and_bunting()
	_scenery.z_far = _z_far + 6.0
	_scenery.z_near = _z_near
	_scenery.build(road_width * 0.5, sidewalk_width)


func _physics_process(delta: float) -> void:
	if not _scrolling:
		return
	var step := _scroll_speed * delta
	for seg in _dash_segments:
		seg.position.z += step
		if seg.position.z > _z_near:
			seg.position.z -= _dash_total_span
	for over in _overhead_segments:
		over.position.z += step
		if over.position.z > _z_near:
			over.position.z -= _overhead_total_span


func set_scroll_speed(speed: float) -> void:
	_scroll_speed = speed
	if _scenery != null:
		_scenery.set_scroll_speed(speed)


func set_scrolling(enabled: bool) -> void:
	_scrolling = enabled
	if _scenery != null:
		_scenery.set_scrolling(enabled)


## Devuelve las coordenadas X centrales de cada carril.
func get_lane_positions() -> Array[float]:
	var lanes: Array[float] = []
	var lane_width := road_width / float(lane_count)
	var start_x := -road_width * 0.5 + lane_width * 0.5
	for i in lane_count:
		lanes.append(start_x + lane_width * float(i))
	return lanes


## Devuelve el límite lateral máximo (±X) dentro del asfalto.
func get_player_limit_x() -> float:
	return maxf(road_width * 0.5 - player_edge_margin, 1.5)


func _build_static_street() -> void:
	for child in _static_root.get_children():
		_static_root.remove_child(child)
		child.queue_free()

	var center_z := (_z_near + _z_far) * 0.5
	var half_w := road_width * 0.5

	# Asfalto gris principal.
	var asphalt_mat := Obstacle.make_material(asphalt_color, 0.92)
	var asphalt_mesh := BoxMesh.new()
	asphalt_mesh.size = Vector3(road_width, 0.2, road_length)
	Obstacle.add_mesh_part(_static_root, asphalt_mesh, asphalt_mat, Vector3(0.0, -0.1, center_z))

	# Líneas amarillas gastadas en ambos bordes.
	var edge_mat := Obstacle.make_material(edge_line_color, 0.72)
	var edge_mesh := BoxMesh.new()
	edge_mesh.size = Vector3(0.17, 0.02, road_length)
	var edge_x := half_w - 0.24
	Obstacle.add_mesh_part(_static_root, edge_mesh, edge_mat, Vector3(-edge_x, 0.01, center_z))
	Obstacle.add_mesh_part(_static_root, edge_mesh, edge_mat, Vector3(edge_x, 0.01, center_z))

	# Bordillos, andenes y suelo base de ladera a ambos lados.
	var curb_mat := Obstacle.make_material(curb_color, 0.88)
	var curb_mesh := BoxMesh.new()
	curb_mesh.size = Vector3(0.28, 0.24, road_length)

	var sidewalk_mat := Obstacle.make_material(sidewalk_color, 0.88)
	var sidewalk_mesh := BoxMesh.new()
	sidewalk_mesh.size = Vector3(sidewalk_width, 0.20, road_length)

	var ground_mat := Obstacle.make_material(ground_color, 0.96)
	var ground_width := 64.0
	var ground_mesh := PlaneMesh.new()
	ground_mesh.size = Vector2(ground_width, road_length)

	for side: float in [-1.0, 1.0]:
		var curb_x := side * (half_w + 0.14)
		var sidewalk_x := side * (half_w + sidewalk_width * 0.5)
		var ground_x := side * (half_w + sidewalk_width + ground_width * 0.5)
		Obstacle.add_mesh_part(_static_root, curb_mesh, curb_mat, Vector3(curb_x, 0.11, center_z))
		Obstacle.add_mesh_part(_static_root, sidewalk_mesh, sidewalk_mat, Vector3(sidewalk_x, 0.10, center_z))
		Obstacle.add_mesh_part(_static_root, ground_mesh, ground_mat, Vector3(ground_x, 0.02, center_z))


## Recicla líneas blancas discontinuas gastadas + parches y remiendos del asfalto.
func _build_dash_and_patch_segments() -> void:
	for child in _dashes_root.get_children():
		_dashes_root.remove_child(child)
		child.queue_free()
	_dash_segments.clear()

	var dash_mat := Obstacle.make_material(lane_line_color, 0.72)
	var dash_mesh := BoxMesh.new()
	dash_mesh.size = Vector3(0.15, 0.02, dash_length)

	var patch_dark_mat := Obstacle.make_material(patch_dark_color, 0.94)
	var patch_light_mat := Obstacle.make_material(patch_light_color, 0.92)
	var patch_mesh := BoxMesh.new()
	patch_mesh.size = Vector3(1.85, 0.014, 2.35)

	var divider_xs: Array[float] = []
	var lane_width := road_width / float(lane_count)
	for i in range(1, lane_count):
		divider_xs.append(-road_width * 0.5 + lane_width * float(i))

	var segment_count := maxi(int(ceil(road_length / dash_spacing)), 6)
	_dash_total_span = segment_count * dash_spacing
	var lanes := get_lane_positions()

	for s in segment_count:
		var seg := Node3D.new()
		seg.position = Vector3(0.0, 0.012, _z_far + s * dash_spacing)
		_dashes_root.add_child(seg)
		_dash_segments.append(seg)

		for div_x in divider_xs:
			Obstacle.add_mesh_part(seg, dash_mesh, dash_mat, Vector3(div_x, 0.0, 0.0))

		# Remiendos de asfalto alternados para sensación auténtica de calle urbana.
		if s % 3 == 0 and not lanes.is_empty():
			var px: float = lanes[s % lanes.size()] + (0.35 if s % 2 == 0 else -0.35)
			var pmat := patch_dark_mat if s % 6 == 0 else patch_light_mat
			Obstacle.add_mesh_part(seg, patch_mesh, pmat, Vector3(px, -0.004, 1.2), Vector3(0.0, 0.06, 0.0))


## Recicla cables eléctricos cruzando la calle y banderines tricolor colgados entre postes.
func _build_overhead_cables_and_bunting() -> void:
	for child in _overhead_root.get_children():
		_overhead_root.remove_child(child)
		child.queue_free()
	_overhead_segments.clear()

	var span_x := road_width + sidewalk_width * 1.15
	var spacing := 28.0
	var count := maxi(int(ceil(road_length / spacing)), 4)
	_overhead_total_span = count * spacing

	var cable_mat := Obstacle.make_material(Color(0.08, 0.09, 0.11), 0.7)
	var cable_mesh := BoxMesh.new()
	cable_mesh.size = Vector3(span_x, 0.04, 0.04)

	var bunting_colors := [
		Obstacle.make_material(Color(0.99, 0.82, 0.09), 0.5), # Amarillo
		Obstacle.make_material(Color(0.02, 0.25, 0.66), 0.5), # Azul
		Obstacle.make_material(Color(0.84, 0.10, 0.16), 0.5), # Rojo
	]
	var flag_mesh := PrismMesh.new()
	flag_mesh.size = Vector3(0.55, 0.52, 0.05)

	for i in count:
		var seg := Node3D.new()
		seg.position = Vector3(0.0, 0.0, _z_far + i * spacing)
		_overhead_root.add_child(seg)
		_overhead_segments.append(seg)

		# Cables eléctricos cruzados a distintas alturas (enredados).
		Obstacle.add_mesh_part(seg, cable_mesh, cable_mat, Vector3(0.0, 6.2, 0.0), Vector3(0.0, 0.06, 0.02))
		Obstacle.add_mesh_part(seg, cable_mesh, cable_mat, Vector3(0.0, 5.85, 1.1), Vector3(0.0, -0.08, -0.015))

		# Banderines tricolor colgando de lado a lado.
		var flag_count := 9
		for f in flag_count:
			var t := float(f) / float(flag_count - 1)
			var fx := lerpf(-span_x * 0.44, span_x * 0.44, t)
			# Curvatura suave tipo guirnalda colgante.
			var sag := sin(t * PI) * 0.65
			var mat: Material = bunting_colors[f % bunting_colors.size()]
			Obstacle.add_mesh_part(seg, flag_mesh, mat, Vector3(fx, 5.55 - sag, 0.0), Vector3(0.0, 0.0, PI))
