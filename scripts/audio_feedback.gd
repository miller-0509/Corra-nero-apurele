class_name AudioFeedback
extends Node
## Audio breve sintetizado por código; WAV opcionales pueden reemplazarlo.
## TTS usa las voces del sistema solo si existen y si se activa con V.

@export_group("Audio")
@export var muted := false
@export var voice_enabled := false
@export_range(0, 2, 1) var voice_level := 1
@export var master_volume_db := -5.0
@export var external_audio_folder := "res://audio_propio/"

const SAMPLE_RATE := 22050
const VOICE_LEVEL_NAMES: Array[String] = ["Suave", "De barrio", "Entusiasta"]
const AUDIO_FILES := {
	"jump": "salto.wav",
	"landing": "aterrizaje.wav",
	"near_miss": "casi_choque.wav",
	"crash": "choque.wav",
	"honk": "pito.wav",
	"combo": "combo.wav",
}

var _players: Dictionary = {}
var _streams: Dictionary = {}
var _voice_id := ""
var _tts_available := false


func _ready() -> void:
	_build_procedural_streams()
	_find_voice()
	for cue: String in AUDIO_FILES:
		var audio_player := AudioStreamPlayer.new()
		audio_player.name = "Audio_" + cue
		audio_player.volume_db = master_volume_db
		add_child(audio_player)
		_players[cue] = audio_player


func play_cue(cue: String) -> void:
	if muted or not _players.has(cue):
		return
	var player := _players[cue] as AudioStreamPlayer
	var external_path: String = external_audio_folder.path_join(AUDIO_FILES.get(cue, ""))
	var stream: AudioStream = null
	if ResourceLoader.exists(external_path):
		stream = load(external_path) as AudioStream
	if stream == null:
		stream = _streams.get(cue) as AudioStream
	if stream == null:
		return
	player.stop()
	player.stream = stream
	player.play()


func toggle_mute() -> bool:
	muted = not muted
	var master_bus := AudioServer.get_bus_index("Master")
	if master_bus >= 0:
		AudioServer.set_bus_mute(master_bus, muted)
	if muted and _tts_available and DisplayServer.tts_is_speaking():
		DisplayServer.tts_stop()
	return muted


func toggle_voice() -> bool:
	voice_enabled = not voice_enabled
	if voice_enabled:
		_find_voice()
		if not _tts_available:
			voice_enabled = false
	return voice_enabled


func cycle_voice_level() -> String:
	voice_level = (voice_level + 1) % VOICE_LEVEL_NAMES.size()
	return VOICE_LEVEL_NAMES[voice_level]


func get_voice_level_name() -> String:
	return VOICE_LEVEL_NAMES[voice_level]


func speak_phrase(text: String) -> void:
	if muted or not voice_enabled:
		return
	_find_voice()
	if not _tts_available:
		voice_enabled = false
		return
	var rate: float = [0.88, 1.0, 1.12][voice_level]
	var pitch: float = [0.94, 1.0, 1.06][voice_level]
	DisplayServer.tts_speak(_apply_language_level(text), _voice_id, 72, pitch, rate, 0, true)


func _apply_language_level(text: String) -> String:
	# Solo ajusta el registro de la voz; el texto visible y las mecánicas no cambian.
	var spoken := text
	if voice_level == 0:
		spoken = spoken.replace("parce", "amigo")
		spoken = spoken.replace("home", "oye")
		spoken = spoken.replace("chimba", "chévere")
		spoken = spoken.replace("berraquera", "muy bien")
	elif voice_level == 2:
		spoken = spoken.replace("amigo", "parce")
		spoken = spoken.replace("Cuidado", "Pilas")
		spoken = spoken.replace("por un pelito", "uy, por poquito")
	return spoken


func _find_voice() -> void:
	_tts_available = false
	_voice_id = ""
	# TTS depende del sistema operativo; si no hay voz en español,
	# el resto del juego sigue usando audio procedural sin errores.
	var voices := DisplayServer.tts_get_voices_for_language("es")
	if voices.is_empty():
		return
	_voice_id = voices[0]
	_tts_available = true


func _build_procedural_streams() -> void:
	_streams["jump"] = _make_tone(520.0, 760.0, 0.12, 0.24)
	_streams["landing"] = _make_tone(110.0, 62.0, 0.16, 0.32)
	_streams["near_miss"] = _make_tone(780.0, 420.0, 0.10, 0.18)
	_streams["crash"] = _make_tone(95.0, 44.0, 0.36, 0.48, true)
	_streams["honk"] = _make_tone(460.0, 360.0, 0.24, 0.3)
	_streams["combo"] = _make_tone(640.0, 980.0, 0.18, 0.2)


func _make_tone(
	start_hz: float,
	end_hz: float,
	duration: float,
	amplitude: float,
	add_noise: bool = false
) -> AudioStreamWAV:
	var sample_count := maxi(int(SAMPLE_RATE * duration), 1)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	var phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in sample_count:
		var t := float(i) / float(sample_count)
		var envelope := pow(maxf(1.0 - t, 0.0), 1.7)
		var frequency := lerpf(start_hz, end_hz, t)
		phase += TAU * frequency / float(SAMPLE_RATE)
		var sample := sin(phase) * amplitude * envelope
		if add_noise:
			sample += rng.randf_range(-0.3, 0.3) * envelope
		data.encode_s16(i * 2, int(clampf(sample, -1.0, 1.0) * 32767.0))

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = data
	return stream
