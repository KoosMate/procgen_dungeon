extends State
## Breaking the mage's poise during windup interrupts the volley.

enum Phase { WINDUP, RECOVERY }

const CAST_GLOW: Color = Color(1.0, 0.45, 0.12, 1.0)

@onready var enemy: SkeletonMage = $"../.."

var _phase: Phase = Phase.WINDUP
var _time_left: float = 0.0


func enter() -> void:
	_phase = Phase.WINDUP
	_time_left = enemy.shoot_windup
	enemy.show_danger_glow(CAST_GLOW)
	var cast_duration: float = enemy.shoot_windup + enemy.shoot_recovery
	var length: float = enemy.anim_length(enemy.shoot_anim)
	var speed: float = length / cast_duration if length > 0.0 and cast_duration > 0.0 else 1.0
	enemy.play_anim(enemy.shoot_anim, 0.1, speed)


func exit() -> void:
	enemy.hide_danger_feedback()


func physics_process(delta: float) -> void:
	enemy.stand_still(delta)
	if _phase == Phase.WINDUP:
		enemy.face_target(delta)
		var windup_progress: float = 1.0 - _time_left / maxf(enemy.shoot_windup, 0.001)
		enemy.update_danger_feedback(windup_progress)

	_time_left -= delta
	if _time_left > 0.0:
		return
	match _phase:
		Phase.WINDUP:
			_phase = Phase.RECOVERY
			_time_left = enemy.shoot_recovery
			enemy.fire_volley()
			enemy.hide_danger_feedback()
		Phase.RECOVERY:
			enemy.start_shoot_cooldown()
			transitioned.emit(self, "KeepDistance")
