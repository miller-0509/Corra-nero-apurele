extends Node3D
## Lógica principal de Chirretico Runner.
## Gestiona los estados (menú, juego, pausa, game over), la dificultad
## progresiva, la generación de autos/baches/conos por carriles,
## la carretera en movimiento, la puntuación y los menús.

enum State { MENU, PLAYING, PAUSED, GAME_OVER }

const CAR_SCENE := preload("res://scenes/car.tscn")
const POTHOLE_SCENE := preload("res://scenes/pothole.tscn")
const CONE_SCENE := preload("res://scenes/cone.tscn")

@export_group("Dificultad")
## Velocidad inicial del juego y los obstáculos (unidades/segundo).
@export var obstacle_speed_start := 13.0
## Velocidad máxima alcanzable.
@export var obstacle_speed_max := 24.0
## Aumento de velocidad por segundo jugado.
@export var obstacle_speed_increment := 0.35
## Intervalo inicial entre apariciones (segundos).
@export var spawn_interval_start := 1.05
## Intervalo mínimo entre apariciones (segundos).
@export var spawn_interval_min := 0.62
## Reducción del intervalo por segundo jugado.
@export var spawn_interval_decrement := 0.012
## Probabilidad de generar un grupo en varios carriles (siempre dejando un hueco libre).
@export_range(0.0, 1.0) var group_chance := 0.35

@export_group("Obstáculos")
## Peso relativo de aparición de autos.
@export_range(0.0, 1.0) var car_weight := 0.55
## Peso relativo de aparición de baches.
@export_range(0.0, 1.0) var pothole_weight := 0.25
## Peso relativo de aparición de conos de tráfico.
@export_range(0.0, 1.0) var cone_weight := 0.20

@export_group("Puntuación")
## Puntos ganados por segundo de supervivencia.
@export var score_per_second := 10.0

@export_group("Escenario")
## Coordenada Z donde aparecen los obstáculos (oculta en la niebla lejana).
@export var obstacle_spawn_z := -105.0

@onready var road: Road = $Road as Road
@onready var player: Player = $Player as Player
@onready var spawn_timer: Timer = $SpawnTimer as Timer
@onready var hud: Control = $UI/HUD as Control
@onready var score_label: Label = $UI/HUD/ScorePanel/VBox/ScoreLabel as Label
@onready var hud_best_label: Label = $UI/HUD/BestPanel/HBox/BestLabel as Label
@onready var game_over_ui: Control = $UI/GameOver as Control
@onready var final_score_label: Label = $UI/GameOver/Center/OverCard/VBox/FinalScoreLabel as Label
@onready var best_score_label: Label = $UI/GameOver/Center/OverCard/VBox/BestScoreLabel as Label
@onready var restart_button: Button = $UI/GameOver/Center/OverCard/VBox/RestartButton as Button
@onready var start_menu: Control = $UI/StartMenu as Control
@onready var play_button: Button = $UI/StartMenu/Center/MenuCard/VBox/PlayButton as Button
@onready var pause_menu: Control = $UI/PauseMenu as Control
@onready var resume_button: Button = $UI/PauseMenu/Center/PauseCard/VBox/ResumeButton as Button
@onready var pause_score_label: Label = $UI/PauseMenu/Center/PauseCard/VBox/PauseScoreLabel as Label

## Estado actual del juego.
var state: State = State.MENU
## Tiempo jugado en la partida actual (segundos).
var elapsed := 0.0
## Puntuación acumulada en la partida actual.
var score := 0.0
## Velocidad e intervalo actuales según la dificultad.
var obstacle_speed := 13.0
var spawn_interval := 1.05
## Centros X de los carriles obtenidos dinámicamente desde Road.
var _lane_positions: Array[float] = []


func _ready() -> void:
	randomize()
	# Orienta la luz direccional para proyectar sombras suaves sobre la carretera.
	$DirectionalLight3D.look_at(Vector3(0.0, 0.0, -8.0))

	# Sincroniza carriles y límites del jugador con la carretera configurada.
	_lane_positions = road.get_lane_positions()
	player.set_road_limits(road.get_player_limit_x())
	road.set_scroll_speed(obstacle_speed_start)

	player.area_entered.connect(_on_player_area_entered)
	spawn_timer.timeout.connect(_on_spawn_timer_timeout)
	play_button.pressed.connect(_on_play_pressed)
	resume_button.pressed.connect(_on_resume_pressed)
	restart_button.pressed.connect(_on_restart_pressed)
	hud_best_label.text = str(Session.best_score)
	_enter_state(State.MENU)


func _process(delta: float) -> void:
	if state != State.PLAYING:
		return
	# Puntuación y dificultad progresiva.
	elapsed += delta
	score += delta * score_per_second
	score_label.text = str(int(score))

	obstacle_speed = minf(obstacle_speed_start + elapsed * obstacle_speed_increment, obstacle_speed_max)
	spawn_interval = maxf(spawn_interval_start - elapsed * spawn_interval_decrement, spawn_interval_min)
	spawn_timer.wait_time = spawn_interval

	# Mantiene sincronizadas la velocidad de las líneas, decoración, obstáculos y paso del corredor.
	road.set_scroll_speed(obstacle_speed)
	player.set_run_speed_factor(obstacle_speed / maxf(obstacle_speed_start, 1.0))
	for obstacle in get_tree().get_nodes_in_group("obstacles"):
		(obstacle as Obstacle).speed = obstacle_speed


func _unhandled_input(event: InputEvent) -> void:
	# Escape pausa o reanuda la partida.
	if not event.is_action_pressed("ui_cancel"):
		return
	match state:
		State.PLAYING:
			_enter_state(State.PAUSED)
		State.PAUSED:
			_enter_state(State.PLAYING)


## Aplica el cambio de estado: menús, animaciones del personaje, carretera y obstáculos.
func _enter_state(new_state: State) -> void:
	state = new_state
	start_menu.visible = state == State.MENU
	pause_menu.visible = state == State.PAUSED
	game_over_ui.visible = state == State.GAME_OVER
	hud.visible = state != State.MENU
	if state == State.PAUSED:
		pause_score_label.text = "Puntos: %d" % int(score)

	var playing := state == State.PLAYING
	player.set_physics_process(playing)
	road.set_scrolling(playing)
	_set_obstacles_frozen(not playing)

	if playing:
		spawn_timer.start()
	else:
		spawn_timer.stop()

	match state:
		State.MENU:
			player.set_anim_mode(Player.AnimMode.IDLE)
		State.PLAYING:
			player.set_anim_mode(Player.AnimMode.RUNNING)
		State.PAUSED:
			player.set_anim_mode(Player.AnimMode.PAUSED)
		State.GAME_OVER:
			player.set_anim_mode(Player.AnimMode.GAME_OVER)


## Congela o reanuda todos los obstáculos activos.
func _set_obstacles_frozen(frozen: bool) -> void:
	for obstacle in get_tree().get_nodes_in_group("obstacles"):
		obstacle.set_physics_process(not frozen)


## Instancia un auto, bache o cono en la coordenada X del carril indicado.
func _spawn_obstacle_in_lane(lane_x: float) -> void:
	var total := maxf(car_weight + pothole_weight + cone_weight, 0.001)
	var roll := randf() * total
	var obstacle: Obstacle

	if roll < car_weight:
		var car := CAR_SCENE.instantiate() as CarObstacle
		var variant := randi() % 3
		var color: Color = CarObstacle.BODY_PALETTE.pick_random()
		car.setup_car(variant, color, randf_range(0.95, 1.05))
		obstacle = car
	elif roll < car_weight + pothole_weight:
		var pothole := POTHOLE_SCENE.instantiate() as PotholeObstacle
		pothole.setup_pothole(randf_range(0.78, 1.18))
		obstacle = pothole
	else:
		var cone := CONE_SCENE.instantiate() as ConeObstacle
		var count := 2 if randf() < 0.45 else 1
		cone.setup_cone(count, randf_range(0.95, 1.15))
		obstacle = cone

	obstacle.speed = obstacle_speed
	obstacle.position = Vector3(lane_x, 0.0, obstacle_spawn_z)
	$Obstacles.add_child(obstacle)


func _on_spawn_timer_timeout() -> void:
	if state != State.PLAYING or _lane_positions.is_empty():
		return
	if randf() < group_chance and _lane_positions.size() >= 2:
		# Grupo por carriles: siempre deja al menos un carril libre como hueco.
		var gap_index := randi() % _lane_positions.size()
		for i in _lane_positions.size():
			if i != gap_index:
				_spawn_obstacle_in_lane(_lane_positions[i])
	else:
		var lane_x: float = _lane_positions.pick_random()
		_spawn_obstacle_in_lane(lane_x)


func _on_play_pressed() -> void:
	if state != State.MENU:
		return
	elapsed = 0.0
	score = 0.0
	obstacle_speed = obstacle_speed_start
	spawn_interval = spawn_interval_start
	spawn_timer.wait_time = spawn_interval_start
	road.set_scroll_speed(obstacle_speed_start)
	player.set_run_speed_factor(1.0)
	score_label.text = "0"
	_enter_state(State.PLAYING)


func _on_resume_pressed() -> void:
	if state == State.PAUSED:
		_enter_state(State.PLAYING)


func _on_player_area_entered(_area: Area3D) -> void:
	if state != State.PLAYING:
		return
	Session.submit_score(int(score))
	final_score_label.text = "Puntuación: %d" % int(score)
	best_score_label.text = "Máximo: %d" % Session.best_score
	hud_best_label.text = str(Session.best_score)
	_enter_state(State.GAME_OVER)


func _on_restart_pressed() -> void:
	if state != State.GAME_OVER:
		return
	get_tree().reload_current_scene()
