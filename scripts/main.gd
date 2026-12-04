extends Node3D
## Lógica principal de Corra ñero, apúrele!!!
## Coordina el escenario de calle colombiana, la generación de vehículos/objetos/NPC,
## colisiones con altura (salto), reacciones de casi choque, combos, puntuación y menús.

enum State { MENU, PLAYING, PAUSED, GAME_OVER }

const VEHICLE_SCENE := preload("res://scenes/vehicle.tscn")
const STREET_PROP_SCENE := preload("res://scenes/street_prop.tscn")
const NPC_SCENE := preload("res://scenes/npc.tscn")

@export_group("Dificultad")
@export var obstacle_speed_start := 13.5
@export var obstacle_speed_max := 24.5
@export var obstacle_speed_increment := 0.35
@export var spawn_interval_start := 1.08
@export var spawn_interval_min := 0.64
@export var spawn_interval_decrement := 0.012
## Probabilidad de generar un grupo en varios carriles dejando siempre un hueco libre.
@export_range(0.0, 1.0) var group_chance := 0.36

@export_group("Distribución de Obstáculos")
@export_range(0.0, 1.0) var vehicle_weight := 0.45
@export_range(0.0, 1.0) var street_prop_weight := 0.35
@export_range(0.0, 1.0) var npc_weight := 0.20

@export_group("Puntuación y Combos")
@export var score_per_second := 10.0
## Tiempo máximo sin un casi choque antes de reiniciar la racha.
@export var combo_timeout := 5.5

@export_group("Escenario")
@export var obstacle_spawn_z := -90.0

@onready var frases: Frases = $Frases as Frases
@onready var street: Street = $Street as Street
@onready var player: Player = $Player as Player
@onready var spawn_timer: Timer = $SpawnTimer as Timer
@onready var hud: Control = $UI/HUD as Control
@onready var runner_label: Label = $UI/HUD/RunnerPanel/HBox/RunnerLabel as Label
@onready var combo_panel: PanelContainer = $UI/HUD/ComboPanel as PanelContainer
@onready var combo_label: Label = $UI/HUD/ComboPanel/ComboLabel as Label
@onready var combo_banner: Label = $UI/HUD/ComboBanner as Label
@onready var score_label: Label = $UI/HUD/ScorePanel/VBox/ScoreLabel as Label
@onready var hud_best_label: Label = $UI/HUD/BestPanel/HBox/BestLabel as Label
@onready var character_select: CharacterSelect = $UI/CharacterSelect as CharacterSelect
@onready var pause_menu: Control = $UI/PauseMenu as Control
@onready var resume_button: Button = $UI/PauseMenu/Center/PauseCard/VBox/ResumeButton as Button
@onready var pause_change_char_button: Button = $UI/PauseMenu/Center/PauseCard/VBox/ChangeCharButton as Button
@onready var pause_score_label: Label = $UI/PauseMenu/Center/PauseCard/VBox/PauseScoreLabel as Label
@onready var game_over_ui: Control = $UI/GameOver as Control
@onready var over_flavor_label: Label = $UI/GameOver/Center/OverCard/VBox/FlavorLabel as Label
@onready var final_score_label: Label = $UI/GameOver/Center/OverCard/VBox/FinalScoreLabel as Label
@onready var best_score_label: Label = $UI/GameOver/Center/OverCard/VBox/BestScoreLabel as Label
@onready var restart_button: Button = $UI/GameOver/Center/OverCard/VBox/RestartButton as Button
@onready var over_change_char_button: Button = $UI/GameOver/Center/OverCard/VBox/ChangeCharButton as Button

var state: State = State.MENU
var elapsed := 0.0
var score := 0.0
var obstacle_speed := 13.5
var spawn_interval := 1.08
var near_miss_combo := 0
var _combo_timer := 0.0
var _lane_positions: Array[float] = []
var _pending_near_misses: Array[Dictionary] = []
var _banner_tween: Tween


func _ready() -> void:
	randomize()
	$DirectionalLight3D.look_at(Vector3(0.0, 0.0, -8.0))

	_lane_positions = street.get_lane_positions()
	player.set_road_limits(street.get_player_limit_x())
	street.set_scroll_speed(obstacle_speed_start)

	_apply_selected_character(Session.selected_character_id)
	character_select.set_selected_character(Session.selected_character_id, false)

	player.area_entered.connect(_on_player_area_entered)
	player.near_miss_sensor.area_entered.connect(_on_near_miss_area_entered)
	spawn_timer.timeout.connect(_on_spawn_timer_timeout)
	character_select.character_changed.connect(_on_character_changed)
	character_select.play_confirmed.connect(_on_play_confirmed)
	resume_button.pressed.connect(_on_resume_pressed)
	pause_change_char_button.pressed.connect(_on_change_character_pressed)
	restart_button.pressed.connect(_on_restart_pressed)
	over_change_char_button.pressed.connect(_on_change_character_pressed)
	hud_best_label.text = str(Session.best_score)

	if Session.auto_start_next_run:
		Session.auto_start_next_run = false
		_start_run()
	else:
		_enter_state(State.MENU)


func _process(delta: float) -> void:
	if state != State.PLAYING:
		return

	elapsed += delta
	score += delta * score_per_second
	score_label.text = str(int(score))

	obstacle_speed = minf(obstacle_speed_start + elapsed * obstacle_speed_increment, obstacle_speed_max)
	spawn_interval = maxf(spawn_interval_start - elapsed * spawn_interval_decrement, spawn_interval_min)
	spawn_timer.wait_time = spawn_interval

	street.set_scroll_speed(obstacle_speed)
	player.set_run_speed_factor(obstacle_speed / maxf(obstacle_speed_start, 1.0))
	for obstacle in get_tree().get_nodes_in_group("obstacles"):
		(obstacle as Obstacle).speed = obstacle_speed

	_process_pending_near_misses(delta)
	_update_combo_timer(delta)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	match state:
		State.PLAYING:
			_enter_state(State.PAUSED)
		State.PAUSED:
			_enter_state(State.PLAYING)


func _apply_selected_character(character_id: int) -> void:
	player.set_character(character_id)
	var profile := CharacterData.get_profile(character_id)
	runner_label.text = str(profile["name"])
	runner_label.add_theme_color_override("font_color", profile["accent_color"] as Color)


func _enter_state(new_state: State) -> void:
	state = new_state
	character_select.visible = state == State.MENU
	pause_menu.visible = state == State.PAUSED
	game_over_ui.visible = state == State.GAME_OVER
	hud.visible = state != State.MENU
	if state == State.PAUSED:
		pause_score_label.text = "Puntos: %d" % int(score)

	var playing := state == State.PLAYING
	player.set_physics_process(playing)
	street.set_scrolling(playing)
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


func _start_run() -> void:
	elapsed = 0.0
	score = 0.0
	near_miss_combo = 0
	_combo_timer = 0.0
	_pending_near_misses.clear()
	frases.reset_cooldown()
	combo_panel.visible = false
	combo_banner.visible = false

	obstacle_speed = obstacle_speed_start
	spawn_interval = spawn_interval_start
	spawn_timer.wait_time = spawn_interval_start
	street.set_scroll_speed(obstacle_speed_start)
	player.reset_for_run()
	player.set_run_speed_factor(1.0)
	score_label.text = "0"
	_enter_state(State.PLAYING)

	# Pre-genera dos obstáculos iniciales para arrancar con acción inmediata.
	if not _lane_positions.is_empty():
		_spawn_obstacle_in_lane(_lane_positions.pick_random(), -46.0, true)
		_spawn_obstacle_in_lane(_lane_positions.pick_random(), -72.0, true)


func _set_obstacles_frozen(frozen: bool) -> void:
	for obstacle in get_tree().get_nodes_in_group("obstacles"):
		obstacle.set_physics_process(not frozen)


func _spawn_obstacle_in_lane(lane_x: float, spawn_z: float, allow_articulated: bool) -> void:
	var total := maxf(vehicle_weight + street_prop_weight + npc_weight, 0.001)
	var roll := randf() * total
	var obstacle: Obstacle

	if roll < vehicle_weight:
		var vehicle := VEHICLE_SCENE.instantiate() as VehicleObstacle
		var variant := randi() % 7
		if not allow_articulated and variant == VehicleObstacle.Variant.ARTICULADO:
			variant = VehicleObstacle.Variant.TAXI
		var color: Color = VehicleObstacle.BODY_PALETTE.pick_random()
		vehicle.setup_vehicle(variant, color, randf_range(0.96, 1.04))
		obstacle = vehicle
	elif roll < vehicle_weight + street_prop_weight:
		var prop := STREET_PROP_SCENE.instantiate() as StreetPropObstacle
		var ptype := randi() % 8
		prop.setup_prop(ptype, randf_range(0.94, 1.08))
		obstacle = prop
	else:
		var npc := NPC_SCENE.instantiate() as NpcObstacle
		var ntype := randi() % 5
		npc.setup_npc(ntype, randf_range(0.96, 1.06))
		obstacle = npc

	obstacle.speed = obstacle_speed
	obstacle.position = Vector3(lane_x, 0.0, spawn_z)
	$Obstacles.add_child(obstacle)


func _on_spawn_timer_timeout() -> void:
	if state != State.PLAYING or _lane_positions.is_empty():
		return
	if randf() < group_chance and _lane_positions.size() >= 2:
		# Grupo en varios carriles: siempre deja al menos un carril completamente libre.
		var gap_index := randi() % _lane_positions.size()
		for i in _lane_positions.size():
			if i != gap_index:
				_spawn_obstacle_in_lane(_lane_positions[i], obstacle_spawn_z, false)
	else:
		_spawn_obstacle_in_lane(_lane_positions.pick_random(), obstacle_spawn_z, true)


## Detecta choques teniendo en cuenta la altura: si el jugador salta por encima
## de un obstáculo bajo, lo esquiva; contra obstáculos altos, choca.
func _on_player_area_entered(area: Area3D) -> void:
	if state != State.PLAYING:
		return
	var obstacle := area as Obstacle
	if obstacle != null and obstacle.is_low and player.position.y >= obstacle.obstacle_height - 0.14:
		return

	_pending_near_misses.clear()
	var current_score := int(score)
	var is_new_record := current_score > Session.best_score and current_score > 0
	Session.submit_score(current_score)
	over_flavor_label.text = "¡Qué berraquera, parce! Nuevo récord" if is_new_record \
		else frases.pick_game_over()
	final_score_label.text = "Puntuación: %d" % current_score
	best_score_label.text = "Récord: %d" % Session.best_score
	hud_best_label.text = str(Session.best_score)
	_enter_state(State.GAME_OVER)
	restart_button.grab_focus()


## Registra un posible casi choque en la zona amplia (Capa 2) con un pequeño margen
## para confirmar que el jugador sobrevivió al cruce o salto.
func _on_near_miss_area_entered(area: Area3D) -> void:
	if state != State.PLAYING or not area.has_meta("obstacle"):
		return
	var obstacle := area.get_meta("obstacle") as Obstacle
	if obstacle == null or obstacle.near_miss_reacted:
		return
	for item in _pending_near_misses:
		if item["obstacle"] == obstacle:
			return
	_pending_near_misses.append({"obstacle": obstacle, "timer": 0.10})


func _process_pending_near_misses(delta: float) -> void:
	var i := _pending_near_misses.size() - 1
	while i >= 0:
		var item := _pending_near_misses[i]
		var obs: Variant = item["obstacle"]
		if not is_instance_valid(obs):
			_pending_near_misses.remove_at(i)
			i -= 1
			continue
		item["timer"] = float(item["timer"]) - delta
		if float(item["timer"]) <= 0.0:
			_pending_near_misses.remove_at(i)
			_trigger_near_miss(obs as Obstacle)
		i -= 1


func _trigger_near_miss(obstacle: Obstacle) -> void:
	if state != State.PLAYING or obstacle == null or obstacle.near_miss_reacted:
		return

	near_miss_combo += 1
	_combo_timer = combo_timeout
	combo_panel.visible = true
	combo_label.text = "RACHA x%d" % near_miss_combo

	if not frases.can_trigger_reaction():
		return
	frases.mark_reaction_triggered()

	var phrase := frases.pick_for_category(obstacle.reaction_category)
	obstacle.trigger_near_miss_reaction(phrase, frases.honk_text)

	if near_miss_combo >= 2:
		_show_combo_banner("%s  x%d" % [frases.pick_combo(), near_miss_combo])


func _update_combo_timer(delta: float) -> void:
	if near_miss_combo <= 0:
		return
	_combo_timer -= delta
	if _combo_timer <= 0.0:
		near_miss_combo = 0
		combo_panel.visible = false


func _show_combo_banner(text_value: String) -> void:
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	combo_banner.text = text_value
	combo_banner.visible = true
	combo_banner.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_banner_tween = create_tween()
	_banner_tween.tween_interval(0.75)
	_banner_tween.tween_property(combo_banner, "modulate:a", 0.0, 0.35)
	_banner_tween.tween_callback(func() -> void: combo_banner.visible = false)


func _on_character_changed(character_id: int) -> void:
	_apply_selected_character(character_id)


func _on_play_confirmed(character_id: int) -> void:
	if state != State.MENU:
		return
	Session.set_selected_character(character_id)
	_apply_selected_character(character_id)
	_start_run()


func _on_resume_pressed() -> void:
	if state == State.PAUSED:
		_enter_state(State.PLAYING)


func _on_restart_pressed() -> void:
	if state != State.GAME_OVER:
		return
	Session.auto_start_next_run = true
	get_tree().reload_current_scene()


func _on_change_character_pressed() -> void:
	Session.auto_start_next_run = false
	get_tree().reload_current_scene()
