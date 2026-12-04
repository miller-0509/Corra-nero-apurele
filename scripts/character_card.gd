class_name CharacterCard
extends PanelContainer
## Tarjeta interactiva con pedestal 3D para seleccionar uno de los tres
## Chirreticos jugables. Muestra pose, descripción y estadísticas.

signal card_selected(character_id: int)

@export_enum("Chirretico 1 (Tricolor)", "Chirretico 2 (Estratega)", "Chirretico 3 (Carismático)") var character_id: int = CharacterData.Id.EL_PARCE

@onready var _name_label: Label = $Margin/VBox/Header/TitleBox/NameLabel as Label
@onready var _role_label: Label = $Margin/VBox/Header/TitleBox/RoleLabel as Label
@onready var _badge_panel: PanelContainer = $Margin/VBox/Header/StatusBadge as PanelContainer
@onready var _badge_label: Label = $Margin/VBox/Header/StatusBadge/BadgeLabel as Label
@onready var _attitude_label: Label = $Margin/VBox/AttitudeLabel as Label
@onready var _speed_bar: ProgressBar = $Margin/VBox/StatsBox/SpeedRow/Bar as ProgressBar
@onready var _speed_val: Label = $Margin/VBox/StatsBox/SpeedRow/Val as Label
@onready var _agility_bar: ProgressBar = $Margin/VBox/StatsBox/AgilityRow/Bar as ProgressBar
@onready var _agility_val: Label = $Margin/VBox/StatsBox/AgilityRow/Val as Label
@onready var _style_bar: ProgressBar = $Margin/VBox/StatsBox/StyleRow/Bar as ProgressBar
@onready var _style_val: Label = $Margin/VBox/StatsBox/StyleRow/Val as Label
@onready var _skill_label: Label = $Margin/VBox/SkillBox/SkillLabel as Label

@onready var _preview_player: Player = $Margin/VBox/PreviewFrame/ViewportContainer/SubViewport/Stage/PreviewPlayer as Player
@onready var _preview_camera: Camera3D = $Margin/VBox/PreviewFrame/ViewportContainer/SubViewport/Stage/Camera3D as Camera3D
@onready var _preview_viewport: SubViewport = $Margin/VBox/PreviewFrame/ViewportContainer/SubViewport as SubViewport
@onready var _pedestal_ring: MeshInstance3D = $Margin/VBox/PreviewFrame/ViewportContainer/SubViewport/Stage/PedestalRing as MeshInstance3D
@onready var _rim_light: OmniLight3D = $Margin/VBox/PreviewFrame/ViewportContainer/SubViewport/Stage/RimLight as OmniLight3D

var _profile: Dictionary = {}
var _is_selected := false
var _is_hovered := false
var _accent := Color(0.24, 0.72, 1.0)
var _ring_mat: StandardMaterial3D


func _ready() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	_preview_camera.look_at(Vector3(0.0, 1.0, 0.0))
	setup_card(character_id)


## Carga la ficha, estadísticas, colores y modelo 3D del personaje asignado.
func setup_card(id: int) -> void:
	character_id = clampi(id, 0, CharacterData.COUNT - 1)
	_profile = CharacterData.get_profile(character_id)
	_accent = _profile["accent_color"] as Color

	if not is_node_ready():
		return

	_name_label.text = str(_profile["name"])
	_role_label.text = "%s  ·  %s" % [str(_profile["role"]), str(_profile["quote"])]
	_attitude_label.text = str(_profile["attitude"])

	_apply_stat(_speed_bar, _speed_val, int(_profile["stat_speed"]))
	_apply_stat(_agility_bar, _agility_val, int(_profile["stat_agility"]))
	_apply_stat(_style_bar, _style_val, int(_profile["stat_style"]))

	_skill_label.text = "Habilidad: %s — %s" % [str(_profile["skill_name"]), str(_profile["skill_desc"])]

	# Configura el modelo 3D real en el pedestal interactivo.
	_preview_player.set_character(character_id)
	_preview_player.set_anim_mode(Player.AnimMode.SHOWCASE)

	# Configura el anillo luminoso del pedestal y la luz de contorno.
	var pedestal_color: Color = _profile["pedestal_color"] as Color
	_ring_mat = Obstacle.make_material(pedestal_color, 0.25, 0.1, false, 1.4)
	_pedestal_ring.material_override = _ring_mat
	_rim_light.light_color = pedestal_color

	_refresh_visual_state()


## Activa o desactiva el resaltado visual de tarjeta seleccionada.
func set_selected(selected: bool) -> void:
	_is_selected = selected
	if is_node_ready():
		_preview_player.set_showcase_highlight(selected)
		_refresh_visual_state()


## Detiene la animación/render 3D del pedestal cuando el selector no está en pantalla.
func set_preview_active(active: bool) -> void:
	if not is_node_ready():
		return
	_preview_player.set_process(active)
	_preview_player.set_physics_process(false)
	_preview_viewport.render_target_update_mode = \
		SubViewport.UPDATE_WHEN_PARENT_VISIBLE if active else SubViewport.UPDATE_DISABLED


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			card_selected.emit(character_id)


func _on_mouse_entered() -> void:
	_is_hovered = true
	_refresh_visual_state()


func _on_mouse_exited() -> void:
	_is_hovered = false
	_refresh_visual_state()


func _apply_stat(bar: ProgressBar, label: Label, value: int) -> void:
	bar.value = value
	label.text = str(value)

	var fill := StyleBoxFlat.new()
	fill.bg_color = _accent
	fill.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("fill", fill)


func _refresh_visual_state() -> void:
	var card_style := StyleBoxFlat.new()
	card_style.set_corner_radius_all(18)
	card_style.set_border_width_all(3 if _is_selected else 2)
	card_style.shadow_size = 24 if _is_selected else 12
	card_style.shadow_offset = Vector2(0.0, 6.0)

	if _is_selected:
		card_style.bg_color = Color(0.09, 0.11, 0.16, 0.90)
		card_style.border_color = _accent
		card_style.shadow_color = Color(_accent.r, _accent.g, _accent.b, 0.38)
	elif _is_hovered:
		card_style.bg_color = Color(0.10, 0.12, 0.17, 0.84)
		card_style.border_color = Color(_accent.r, _accent.g, _accent.b, 0.55)
		card_style.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	else:
		card_style.bg_color = Color(0.07, 0.08, 0.12, 0.74)
		card_style.border_color = Color(1.0, 1.0, 1.0, 0.16)
		card_style.shadow_color = Color(0.0, 0.0, 0.0, 0.35)

	add_theme_stylebox_override("panel", card_style)

	# Actualiza la etiqueta de estado y brillo del pedestal 3D.
	var badge_style := StyleBoxFlat.new()
	badge_style.set_corner_radius_all(9)
	badge_style.content_margin_left = 10.0
	badge_style.content_margin_right = 10.0
	badge_style.content_margin_top = 4.0
	badge_style.content_margin_bottom = 4.0

	if _is_selected:
		badge_style.bg_color = _accent
		_badge_label.text = "SELECCIONADO"
		_badge_label.add_theme_color_override("font_color", Color(0.05, 0.07, 0.10, 1.0))
		_name_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
		if _ring_mat != null:
			_ring_mat.emission_energy_multiplier = 2.0
		_rim_light.light_energy = 2.4
	else:
		badge_style.bg_color = Color(1.0, 1.0, 1.0, 0.10)
		_badge_label.text = "ELEGIR"
		_badge_label.add_theme_color_override("font_color", Color(0.82, 0.86, 0.92, 0.85))
		_name_label.add_theme_color_override("font_color", Color(0.88, 0.91, 0.96, 0.90))
		if _ring_mat != null:
			_ring_mat.emission_energy_multiplier = 0.7
		_rim_light.light_energy = 1.1

	_badge_panel.add_theme_stylebox_override("panel", badge_style)
