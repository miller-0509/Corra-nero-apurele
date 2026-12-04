extends Node
## Datos que se mantienen durante la sesión de juego
## (sobreviven al reiniciar la escena de la partida).

## Puntuación máxima alcanzada en la sesión actual.
var best_score := 0


## Guarda la puntuación si supera el máximo actual.
func submit_score(score: int) -> void:
	if score > best_score:
		best_score = score
