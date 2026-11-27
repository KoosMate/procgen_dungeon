extends State

const FALLBACK_CAST_TIME: float = 1.0

@onready var enemy: Necromancer = $"../.."

var _time_left: float = 0.0
var _cast_duration: float = 0.0


func enter() -> void:
	var playback_speed: float = maxf(enemy.summon_speed, 0.01)
	var animation_length: float = enemy.anim_length(enemy.summon_anim)
	_time_left = animation_length if animation_length > 0.0 else FALLBACK_CAST_TIME
	_time_left /= playback_speed
	_cast_duration = _time_left
	enemy.show_danger_glow(Color(0.62, 0.28, 1.0, 1.0))
	enemy.play_anim(enemy.summon_anim, 0.1, playback_speed)


func exit() -> void:
	enemy.hide_danger_feedback()


func physics_process(delta: float) -> void:
	enemy.stand_still(delta)
	enemy.face_target(delta)
	var cast_progress: float = 1.0 - _time_left / maxf(_cast_duration, 0.001)
	enemy.update_danger_feedback(cast_progress)
	_time_left -= delta
	if _time_left <= 0.0:
		enemy.summon_minions()
		transitioned.emit(
			self,
			enemy.engagement_state() if enemy.target != null else enemy.lost_target_state()
		)
