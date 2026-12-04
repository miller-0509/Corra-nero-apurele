extends Node
## Estado global persistente de Corra ñero, apúrele!!!
## Conserva el récord de sesión y guarda en disco el personaje seleccionado.

const PREFS_PATH := "user://player_prefs.cfg"

var best_score := 0
var selected_character_id: int = CharacterData.Id.EL_PARCE
var auto_start_next_run := false


func _ready() -> void:
	_load_preferences()


func submit_score(score: int) -> void:
	if score > best_score:
		best_score = score


func set_selected_character(character_id: int) -> void:
	selected_character_id = clampi(character_id, 0, CharacterData.COUNT - 1)
	_save_preferences()


func _load_preferences() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PREFS_PATH) == OK:
		var saved := int(cfg.get_value("player", "character_id", CharacterData.Id.EL_PARCE))
		selected_character_id = clampi(saved, 0, CharacterData.COUNT - 1)


func _save_preferences() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("player", "character_id", selected_character_id)
	cfg.save(PREFS_PATH)
