class_name CharacterSelect
extends Control
## Pantalla de inicio y selección de personajes de Corra ñero, apúrele!!!
## con paleta tricolor, desenfoque uniforme, pedestales 3D y navegación por clic/teclado.

signal character_changed(character_id: int)
signal play_confirmed(character_id: int)

@onready var _card_parce: CharacterCard = $Center/Layout/CardsRow/CardElParce as CharacterCard
@onready var _card_frio: CharacterCard = $Center/Layout/CardsRow/CardElFrio as CharacterCard
@onready var _card_chispas: CharacterCard = $Center/Layout/CardsRow/CardElChispas as CharacterCard
@onready var _confirm_button: Button = $Center/Layout/Footer/ConfirmButton as Button
@onready var _layout: VBoxContainer = $Center/Layout as VBoxContainer

var _cards: Array[CharacterCard] = []
var _selected_id: int = CharacterData.Id.EL_PARCE


func _ready() -> void:
	get_viewport().size_changed.connect(_fit_layout_to_viewport)
	_cards = [_card_parce, _card_frio, _card_chispas]
	for i in _cards.size():
		_cards[i].setup_card(i)
		_cards[i].card_selected.connect(_on_card_selected)
	_confirm_button.pressed.connect(_on_confirm_pressed)
	set_selected_character(Session.selected_character_id, false)
	set_preview_active(true)
	call_deferred("_fit_layout_to_viewport")


## Reduce la tarjeta completa si la resolución disponible no permite mostrar
## título, las tres fichas y los botones. El pivote central evita desplazarla.
func _fit_layout_to_viewport() -> void:
	if not is_node_ready():
		return
	# Containers calculan el tamaño mínimo con el layout sin transformar.
	_layout.scale = Vector2.ONE
	var content_size := _layout.get_combined_minimum_size()
	if content_size.x <= 0.0 or content_size.y <= 0.0:
		return
	var fit := calculate_layout_scale(get_viewport_rect().size, content_size)
	_layout.pivot_offset = content_size * 0.5
	_layout.scale = Vector2.ONE * fit


func calculate_layout_scale(view_size: Vector2, content_size: Vector2) -> float:
	var available := view_size - Vector2(40.0, 36.0)
	if content_size.x <= 0.0 or content_size.y <= 0.0:
		return 1.0
	var fit := minf(1.0, minf(available.x / content_size.x, available.y / content_size.y))
	return clampf(fit, 0.45, 1.0)


func set_selected_character(character_id: int, emit_signal_change: bool = true) -> void:
	_selected_id = clampi(character_id, 0, CharacterData.COUNT - 1)
	if is_node_ready():
		for i in _cards.size():
			_cards[i].set_selected(i == _selected_id)
		var profile := CharacterData.get_profile(_selected_id)
		_confirm_button.text = "¡CORRA %s!" % str(profile["name"])
	if emit_signal_change:
		character_changed.emit(_selected_id)


func get_selected_character() -> int:
	return _selected_id


## Congela los tres personajes de muestra al salir del menú para ahorrar GPU/CPU.
func set_preview_active(active: bool) -> void:
	for card in _cards:
		card.set_preview_active(active)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("move_left") or event.is_action_pressed("ui_left"):
		select_previous()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("move_right") or event.is_action_pressed("ui_right"):
		select_next()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_accept"):
		_on_confirm_pressed()
		get_viewport().set_input_as_handled()


func select_previous() -> void:
	var next_id := (_selected_id - 1 + CharacterData.COUNT) % CharacterData.COUNT
	_on_card_selected(next_id)


func select_next() -> void:
	var next_id := (_selected_id + 1) % CharacterData.COUNT
	_on_card_selected(next_id)


func _on_card_selected(character_id: int) -> void:
	Session.set_selected_character(character_id)
	set_selected_character(character_id, true)


func _on_confirm_pressed() -> void:
	Session.set_selected_character(_selected_id)
	play_confirmed.emit(_selected_id)
