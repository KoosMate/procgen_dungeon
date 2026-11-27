extends Light3D


@export_range(0.0, 0.5, 0.01) var flicker_amount: float = 0.08
@export_range(0.1, 20.0, 0.1) var flicker_speed: float = 7.0
@export_range(0.0, TAU, 0.01) var phase_offset: float = 0.0

var _base_energy: float
var _time: float


func _ready() -> void:
	_base_energy = light_energy
	# Offset each torch's phase using its position.
	_time = fposmod(
		phase_offset + global_position.x * 1.618 + global_position.z * 0.73,
		TAU
	)
	set_process(flicker_amount > 0.0)


func _process(delta: float) -> void:
	_time += delta * flicker_speed
	var layered_wave: float = (
		sin(_time)
		+ sin(_time * 2.17 + 1.3) * 0.5
		+ sin(_time * 0.47 + 2.0) * 0.25
	) / 1.75
	light_energy = _base_energy * (1.0 + layered_wave * flicker_amount)
