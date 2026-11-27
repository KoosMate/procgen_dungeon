extends State
## Finding the target again skips the alert state.

const INITIAL_PAUSE: float = 2.0
const MIN_LEG: float = 1.0
const MAX_LEG: float = 2.5
const MIN_PAUSE: float = 0.5
const MAX_PAUSE: float = 1.2

@onready var enemy: BaseEnemy = $"../.."

# Use a separate RNG to keep dungeon generation reproducible.
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _time_left: float = 0.0
var _leg_left: float = 0.0
var _pause_left: float = 0.0
var _direction: Vector3 = Vector3.ZERO


func _ready() -> void:
	_rng.randomize()


func enter() -> void:
	_time_left = enemy.search_duration
	_leg_left = 0.0
	# The initial pause counts toward the total search time.
	_pause_left = minf(INITIAL_PAUSE, _time_left)
	enemy.play_anim(enemy.idle_anim, 0.2, 1.0, true)
	enemy.show_search_marker()


func exit() -> void:
	enemy.hide_head_marker()


func physics_process(delta: float) -> void:
	if enemy.target != null:
		transitioned.emit(self, enemy.engagement_state())
		return

	_time_left -= delta
	if _time_left <= 0.0:
		transitioned.emit(self, "Idle")
		return

	if _pause_left > 0.0:
		_pause_left -= delta
		enemy.stand_still(delta)
		if _pause_left <= 0.0:
			_start_leg()
		return

	_leg_left -= delta
	if _leg_left <= 0.0:
		_start_pause()
		return
	enemy.random_walk(_direction, delta)


func _start_leg() -> void:
	var direction: Vector3 = Vector3(_rng.randf_range(-1.0, 1.0), 0.0, _rng.randf_range(-1.0, 1.0))
	_direction = direction.normalized()
	_leg_left = _rng.randf_range(MIN_LEG, MAX_LEG)
	enemy.play_anim(enemy.walk_anim, 0.2, 1.0, true)


func _start_pause() -> void:
	_pause_left = _rng.randf_range(MIN_PAUSE, MAX_PAUSE)
	enemy.play_anim(enemy.idle_anim, 0.2, 1.0, true)
