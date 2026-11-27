extends State
## Enemies with no alert delay skip this state.

@onready var enemy: BaseEnemy = $"../.."

var _time_left: float = 0.0


func enter() -> void:
	_time_left = enemy.alert_duration
	enemy.play_anim(enemy.idle_anim, 0.15, 1.0, true)
	enemy.show_alert_marker()


func exit() -> void:
	enemy.hide_head_marker()


func physics_process(delta: float) -> void:
	if enemy.target == null:
		transitioned.emit(self, enemy.lost_target_state())
		return
	enemy.stand_still(delta)
	enemy.face_target(delta)
	_time_left -= delta
	if _time_left <= 0.0:
		transitioned.emit(self, enemy.engagement_state())
