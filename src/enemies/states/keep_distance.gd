extends State

## Stop farther away than the retreat threshold to avoid rapid switching.
const STOP_HYSTERESIS: float = 1.15
const DRIFT_WEIGHT: float = 0.35

@onready var enemy: KitingEnemy = $"../.."

# Use a separate RNG to keep dungeon generation reproducible.
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _drift_sign: float = 1.0
var _drift_flip_in: float = 0.0
var _retreating: bool = false


func _ready() -> void:
	_rng.randomize()


func enter() -> void:
	_drift_sign = 1.0 if _rng.randf() < 0.5 else -1.0
	_drift_flip_in = _rng.randf_range(1.0, 2.5)
	_retreating = false
	enemy.play_anim(enemy.idle_anim, 0.2, 1.0, true)


func physics_process(delta: float) -> void:
	var target: Node3D = enemy.target
	if target == null:
		transitioned.emit(self, enemy.lost_target_state())
		return

	var engagement_state: String = enemy.engagement_state()
	if engagement_state != "KeepDistance":
		transitioned.emit(self, engagement_state)
		return

	var distance: float = enemy.global_position.distance_to(target.global_position)
	var keep_away: float = enemy.keep_away_distance * enemy.scale.x
	if _retreating and distance > keep_away * STOP_HYSTERESIS:
		_retreating = false
		enemy.play_anim(enemy.idle_anim, 0.2, 1.0, true)
	elif not _retreating and distance < keep_away:
		_retreating = true
		enemy.play_anim(enemy.walk_anim, 0.2, 1.0, true)

	if not _retreating:
		enemy.stand_still(delta)
		enemy.face_target(delta)
		return

	_drift_flip_in -= delta
	if _drift_flip_in <= 0.0:
		_drift_flip_in = _rng.randf_range(1.0, 2.5)
		if _rng.randf() < 0.5:
			_drift_sign = -_drift_sign

	var away: Vector3 = target.global_position.direction_to(enemy.global_position)
	away.y = 0.0
	if away == Vector3.ZERO:
		return
	away = away.normalized()
	var drift: Vector3 = away.cross(Vector3.UP) * _drift_sign * DRIFT_WEIGHT
	enemy.strafe((away + drift).normalized(), delta)
