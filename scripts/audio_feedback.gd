class_name AudioFeedback
extends Node
## Efectos sonoros sintetizados por GDScript; WAV opcionales pueden reemplazarlos.

@export_group("Audio")
@export var muted := false
@export var master_volume_db := -5.0
@export var external_audio_folder := "res://audio_propio/"

const SAMPLE_RATE := 22050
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


func _ready() -> void:
	_build_procedural_streams()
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
	return muted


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
