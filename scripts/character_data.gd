class_name CharacterData
extends RefCounted
## Catálogo de personajes jugables de Corra ñero, apúrele!!!
## - Chirretico 1: camiseta tricolor, gorra, tenis llamativos y carriel pequeño.
## - Chirretico 2: gorra blanca, chaqueta rompevientos negra, jean azul claro.
## - Chirretico 3: gorra negra plana, buso blanco hueso con cadena de cruz, jean roto.

enum Id { EL_PARCE = 0, EL_FRIO = 1, EL_CHISPAS = 2 }

const COUNT := 3


static func get_profile(character_id: int) -> Dictionary:
	match clampi(character_id, 0, COUNT - 1):
		Id.EL_FRIO:
			return {
				"id": Id.EL_FRIO,
				"name": "CHIRRETICO 2",
				"role": "Estratega / Serio",
				"quote": "«Tranquilo, parce, todo calculado»",
				"attitude": "Mirada pícara, mente fría y cero afán. Lee el trancón antes que nadie y hace quiebres al milímetro.",
				"skill_name": "Corte Fino",
				"skill_desc": "Aceleración y frenado ultra reactivo al cambiar de carril.",
				"accent_color": Color(0.24, 0.72, 1.0),
				"pedestal_color": Color(0.20, 0.68, 1.0),
				"stat_speed": 88,
				"stat_agility": 96,
				"stat_style": 92,
				"max_speed": 9.5,
				"acceleration": 15.0,
			}
		Id.EL_CHISPAS:
			return {
				"id": Id.EL_CHISPAS,
				"name": "CHIRRETICO 3",
				"role": "Carismático / Extrovertido",
				"quote": "«¡Hágale pues, a toda mecha!»",
				"attitude": "Sonrisa imparable y pura energía de cuadra. Cruza entre taxis amarillos y busetas con todo el flow.",
				"skill_name": "Pura Candela",
				"skill_desc": "Mayor velocidad lateral punta para cruzar la calle volando.",
				"accent_color": Color(1.0, 0.48, 0.16),
				"pedestal_color": Color(1.0, 0.44, 0.14),
				"stat_speed": 96,
				"stat_agility": 86,
				"stat_style": 98,
				"max_speed": 10.6,
				"acceleration": 12.0,
			}
		_:
			return {
				"id": Id.EL_PARCE,
				"name": "CHIRRETICO 1",
				"role": "Tricolor / Todoterreno",
				"quote": "«¡De una, con toda la berraquera!»",
				"attitude": "Camiseta tricolor, carriel al hombro y tenis listos para saltar huecos, barandas y chivas por toda la cuadra.",
				"skill_name": "Salto Bacano",
				"skill_desc": "Equilibrio total entre velocidad lateral, agilidad y estilo.",
				"accent_color": Color(0.99, 0.82, 0.09),
				"pedestal_color": Color(0.99, 0.78, 0.08),
				"stat_speed": 92,
				"stat_agility": 92,
				"stat_style": 96,
				"max_speed": 10.0,
				"acceleration": 13.5,
			}
