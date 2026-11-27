extends State

@onready var enemy: BaseEnemy = $"../.."
@onready var waiting_timer: Timer = $"../WaitingTime"

# Use a separate RNG to keep dungeon generation reproducible.
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

var is_waiting: bool = false
var walk_duration: float
var walk_dir: Vector3


func _ready() -> void:
	_rng.randomize()


func enter() -> void:
	is_waiting = false
	walk_duration = randomize_walk_duration()
	walk_dir = randomize_walk_dir()
	enemy.play_anim(enemy.walk_anim, 0.2, 1.0, true)


func exit() -> void:
	waiting_timer.stop()


func randomize_walk_dir() -> Vector3:
	var direction: Vector3 = Vector3(_rng.randf_range(-1, 1), 0.0, _rng.randf_range(-1, 1))
	return direction.normalized()


func randomize_walk_duration() -> float:
	return _rng.randf_range(1, 4)


func process(delta: float) -> void:
	if enemy.target != null:
		transitioned.emit(self, enemy.alert_state())
		return
	if walk_duration > 0:
		walk_duration -= delta
	elif not is_waiting:
		is_waiting = true
		waiting_timer.wait_time = _rng.randf_range(1, 3)
		waiting_timer.start()
		enemy.play_anim(enemy.idle_anim, 0.2, 1.0, true)

		walk_dir = randomize_walk_dir()
		walk_duration = randomize_walk_duration()


func physics_process(delta: float) -> void:
	if enemy == null:
		return
	if is_waiting:
		enemy.stand_still(delta)
	else:
		enemy.random_walk(walk_dir, delta)


func _on_waiting_time_timeout() -> void:
	is_waiting = false
	enemy.play_anim(enemy.walk_anim, 0.2, 1.0, true)
	walk_dir = randomize_walk_dir()
	walk_duration = randomize_walk_duration()
