class_name Frases
extends Node
## Banco configurable de frases callejeras colombianas (tono cariñoso y familiar)
## y tiempo de enfriamiento para reacciones de casi choque, combos y Game Over.

@export_group("Enfriamiento")
## Tiempo mínimo en segundos entre dos mensajes de reacción para no saturar la pantalla.
@export_range(0.1, 3.0) var reaction_cooldown := 0.70

@export_group("Reacciones de Vehículos")
@export var vehicle_phrases: Array[String] = [
	"¡Pilas, parce!",
	"¡Qué susto, home!",
	"¡Uy, por poquito!",
	"¡Ey, mire por dónde va!",
	"¡Qué pecado!",
	"¡En la juega, hermano!",
]
## Texto visual del pito cuando pasas cerca de un vehículo.
@export var honk_text := "¡PIIIII!"

@export_group("Reacciones de NPC Callejeros")
@export var npc_phrases: Array[String] = [
	"¡Quieto, mijo!",
	"¡Ay, mi vida!",
	"¡Qué chimba!",
	"¡Venga le doy un tinto!",
	"¡A la orden, parce!",
	"¡Ave María, qué afán!",
]

@export_group("Reacciones de Obstáculos de Calle")
@export var street_phrases: Array[String] = [
	"¡Cuidado con el hueco!",
	"¡Uy, qué saltote!",
	"¡Por un pelito, parce!",
	"¡Pura agilidad!",
]

@export_group("Combos de Esquives Seguidos")
@export var combo_phrases: Array[String] = [
	"¡Qué berraquera!",
	"¡Eso es, mijo!",
	"¡Parce, usted sí es bueno!",
	"¡Qué nota, hermano!",
	"¡A toda mecha!",
]

@export_group("Frases de Game Over")
@export var game_over_phrases: Array[String] = [
	"¡Eso le pasa por andar de despistado!",
	"¡Se le acabó el tinto!",
	"¡Uy, qué pecado!",
	"¡Paila, lo cogió el trancón!",
	"¡A levantarse pues, parce!",
]

var _last_reaction_time_ms := -100000


## Reinicia el enfriamiento al comenzar una partida nueva.
func reset_cooldown() -> void:
	_last_reaction_time_ms = -100000


## Indica si ya pasó el tiempo de enfriamiento para mostrar otra reacción.
func can_trigger_reaction() -> bool:
	var now := Time.get_ticks_msec()
	return float(now - _last_reaction_time_ms) >= reaction_cooldown * 1000.0


## Registra el instante en que se mostró una reacción.
func mark_reaction_triggered() -> void:
	_last_reaction_time_ms = Time.get_ticks_msec()


func pick_for_category(category: String) -> String:
	match category:
		"npc":
			return _pick(npc_phrases, "¡Quieto, mijo!")
		"street":
			return _pick(street_phrases, "¡Uy, por poquito!")
		_:
			return _pick(vehicle_phrases, "¡Pilas, parce!")


func pick_combo() -> String:
	return _pick(combo_phrases, "¡Qué berraquera!")


func pick_game_over() -> String:
	return _pick(game_over_phrases, "¡Se le acabó el tinto!")


static func _pick(pool: Array[String], fallback: String) -> String:
	if pool.is_empty():
		return fallback
	return pool.pick_random()
