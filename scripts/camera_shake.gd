class_name CameraShake
extends FollowCamera
## Seguimiento de cámara existente con sacudida amortiguada y FOV dinámico.

@export_group("Sacudida")
@export var crash_shake_intensity := 0.42
@export var crash_shake_duration := 0.42
@export var near_miss_shake_intensity := 0.075
@export var near_miss_shake_duration := 0.16
@export var landing_shake_intensity := 0.055
@export var landing_shake_duration := 0.13
@export var shake_decay := 3.8

@export_group("Velocidad")
@export var base_fov := 52.0
@export var max_fov := 61.0
@export var fov_smoothness := 3.5

var _shake_time_left := 0.0
var _shake_duration := 0.0
var _shake_strength := 0.0
var _speed_ratio := 0.0
var _shake_offset := Vector3.ZERO
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	fov = base_fov
	super._ready()


func request_crash_shake() -> void:
	request_shake(crash_shake_intensity, crash_shake_duration)


func request_near_miss_shake() -> void:
	request_shake(near_miss_shake_intensity, near_miss_shake_duration)


func request_landing_shake() -> void:
	request_shake(landing_shake_intensity, landing_shake_duration)


func request_shake(intensity: float, duration: float) -> void:
	_shake_strength = maxf(_shake_strength, maxf(intensity, 0.0))
	_shake_duration = maxf(duration, 0.01)
	_shake_time_left = _shake_duration


func set_speed_ratio(ratio: float) -> void:
	_speed_ratio = clampf(ratio, 0.0, 1.0)


func get_speed_ratio() -> float:
	return _speed_ratio


func _process(delta: float) -> void:
	# Quita la sacudida del frame anterior antes de recalcular el seguimiento base.
	position -= _shake_offset
	super._process(delta)

	var target_fov := lerpf(base_fov, max_fov, _speed_ratio)
	fov = lerpf(fov, target_fov, 1.0 - exp(-fov_smoothness * delta))

	if _shake_time_left > 0.0:
		_shake_time_left = maxf(_shake_time_left - delta, 0.0)
		var remaining := _shake_time_left / maxf(_shake_duration, 0.001)
		var decay := pow(remaining, maxf(shake_decay, 0.1))
		var amplitude := _shake_strength * decay
		_shake_offset = Vector3(
			_rng.randf_range(-amplitude, amplitude),
			_rng.randf_range(-amplitude, amplitude) * 0.7,
			_rng.randf_range(-amplitude, amplitude) * 0.35
		)
	else:
		_shake_offset = _shake_offset.lerp(Vector3.ZERO, 1.0 - exp(-14.0 * delta))
		if _shake_offset.length_squared() < 0.00001:
			_shake_strength = 0.0

	position += _shake_offset
