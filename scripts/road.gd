class_name Road
extends Node3D
## Escenario de carretera con 3 o 4 carriles, líneas blancas discontinuas
## recicladas en movimiento, líneas amarillas en los bordes, aceras y césped.

@export_group("Carretera")
## Ancho total del asfalto (coincide con los carriles y los límites del jugador).
@export_range(8.5, 16.0) var road_width := 10.5
## Número de carriles de la carretera (3 o 4).
@export_range(3, 4) var lane_count := 3
## Largo visible de la carretera desde detrás de la cámara hasta el horizonte.
@export var road_length := 145.0
## Separación entre segmentos de línea discontinua.
@export var dash_spacing := 6.0
## Largo de cada trazo blanco discontinuo.
@export var dash_length := 2.6
## Ancho de cada acera lateral.
@export var sidewalk_width := 2.2
## Margen interior para limitar al jugador dentro del asfalto.
@export var player_edge_margin := 0.85

@export_group("Colores")
@export var asphalt_color := Color(0.18, 0.19, 0.22)
@export var lane_line_color := Color(0.95, 0.96, 0.98)
@export var edge_line_color := Color(0.96, 0.78, 0.16)
@export var sidewalk_color := Color(0.62, 0.63, 0.66)
@export var curb_color := Color(0.46, 0.47, 0.50)
@export var grass_color := Color(0.32, 0.62, 0.30)

@onready var _static_root: Node3D = $StaticGeometry as Node3D
@onready var _dashes_root: Node3D = $MovingDashes as Node3D
@onready var _scenery: Scenery = $Scenery as Scenery

var _dash_segments: Array[Node3D] = []
var _dash_total_span := 144.0
var _z_near := 20.0
var _z_far := -125.0
var _scroll_speed := 12.0
var _scrolling := false


func _ready() -> void:
	_z_near = 20.0
	_z_far = _z_near - road_length
	_build_static_road()
	_build_dash_segments()
	_scenery.z_far = _z_far + 5.0
	_scenery.z_near = _z_near
	_scenery.build(road_width * 0.5, sidewalk_width)


func _physics_process(delta: float) -> void:
	if not _scrolling or _dash_segments.is_empty():
		return
	var step := _scroll_speed * delta
	for seg in _dash_segments:
		seg.position.z += step
		if seg.position.z > _z_near:
			seg.position.z -= _dash_total_span


## Actualiza la velocidad de avance de las líneas y de la decoración lateral.
func set_scroll_speed(speed: float) -> void:
	_scroll_speed = speed
	if _scenery != null:
		_scenery.set_scroll_speed(speed)


## Activa o congela el desplazamiento visual del escenario.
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


## Devuelve el límite lateral máximo (±X) para que el jugador no salga del asfalto.
func get_player_limit_x() -> float:
	return maxf(road_width * 0.5 - player_edge_margin, 1.5)


func _build_static_road() -> void:
	for child in _static_root.get_children():
		child.queue_free()

	var center_z := (_z_near + _z_far) * 0.5
	var half_w := road_width * 0.5

	# Asfalto gris oscuro principal.
	var asphalt_mat := Obstacle.make_material(asphalt_color, 0.9)
	var asphalt_mesh := BoxMesh.new()
	asphalt_mesh.size = Vector3(road_width, 0.2, road_length)
	Obstacle.add_mesh_part(_static_root, asphalt_mesh, asphalt_mat, Vector3(0.0, -0.1, center_z))

	# Líneas amarillas continuas en ambos bordes.
	var edge_mat := Obstacle.make_material(edge_line_color, 0.6)
	var edge_mesh := BoxMesh.new()
	edge_mesh.size = Vector3(0.18, 0.02, road_length)
	var edge_x := half_w - 0.24
	Obstacle.add_mesh_part(_static_root, edge_mesh, edge_mat, Vector3(-edge_x, 0.01, center_z))
	Obstacle.add_mesh_part(_static_root, edge_mesh, edge_mat, Vector3(edge_x, 0.01, center_z))

	# Bordillos y aceras a izquierda y derecha.
	var curb_mat := Obstacle.make_material(curb_color, 0.85)
	var curb_mesh := BoxMesh.new()
	curb_mesh.size = Vector3(0.28, 0.24, road_length)

	var sidewalk_mat := Obstacle.make_material(sidewalk_color, 0.85)
	var sidewalk_mesh := BoxMesh.new()
	sidewalk_mesh.size = Vector3(sidewalk_width, 0.20, road_length)

	# Césped extenso a ambos lados de las aceras.
	var grass_mat := Obstacle.make_material(grass_color, 0.95)
	var grass_width := 56.0
	var grass_mesh := PlaneMesh.new()
	grass_mesh.size = Vector2(grass_width, road_length)

	for side: float in [-1.0, 1.0]:
		var curb_x := side * (half_w + 0.14)
		var sidewalk_x := side * (half_w + sidewalk_width * 0.5)
		var grass_x := side * (half_w + sidewalk_width + grass_width * 0.5)
		Obstacle.add_mesh_part(_static_root, curb_mesh, curb_mat, Vector3(curb_x, 0.11, center_z))
		Obstacle.add_mesh_part(_static_root, sidewalk_mesh, sidewalk_mat, Vector3(sidewalk_x, 0.10, center_z))
		Obstacle.add_mesh_part(_static_root, grass_mesh, grass_mat, Vector3(grass_x, 0.02, center_z))


## Crea el conjunto fijo de segmentos de líneas blancas discontinuas que se reciclan.
func _build_dash_segments() -> void:
	for child in _dashes_root.get_children():
		child.queue_free()
	_dash_segments.clear()

	var dash_mat := Obstacle.make_material(lane_line_color, 0.55)
	var dash_mesh := BoxMesh.new()
	dash_mesh.size = Vector3(0.16, 0.02, dash_length)

	# Posiciones X de las líneas divisorias entre carriles (lane_count - 1 líneas).
	var divider_xs: Array[float] = []
	var lane_width := road_width / float(lane_count)
	for i in range(1, lane_count):
		divider_xs.append(-road_width * 0.5 + lane_width * float(i))

	var segment_count := maxi(int(ceil(road_length / dash_spacing)), 6)
	_dash_total_span = segment_count * dash_spacing

	for s in segment_count:
		var seg := Node3D.new()
		seg.position = Vector3(0.0, 0.012, _z_far + s * dash_spacing)
		_dashes_root.add_child(seg)
		_dash_segments.append(seg)
		for div_x in divider_xs:
			Obstacle.add_mesh_part(seg, dash_mesh, dash_mat, Vector3(div_x, 0.0, 0.0))
