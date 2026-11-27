extends State
## The minion's hurtbox stays off until the spawn animation ends.

const FALLBACK_SPAWN_TIME: float = 1.0

@onready var enemy: SkeletonMinion = $"../.."

var _time_left: float = 0.0


func enter() -> void:
	enemy.hurtbox.set_deferred("monitorable", false)
	var playback_speed: float = maxf(enemy.spawn_speed, 0.01)
	var animation_length: float = enemy.anim_length(enemy.spawn_anim)
	_time_left = animation_length if animation_length > 0.0 else FALLBACK_SPAWN_TIME
	_time_left /= playback_speed
	enemy.play_anim(enemy.spawn_anim, 0.0, playback_speed)


func exit() -> void:
	if not enemy.is_dead:
		enemy.hurtbox.set_deferred("monitorable", true)


func physics_process(delta: float) -> void:
	enemy.stand_still(delta)
	enemy.face_target(delta)
	_time_left -= delta
	if _time_left <= 0.0:
		transitioned.emit(
			self,
			enemy.engagement_state() if enemy.target != null else enemy.lost_target_state()
		)
