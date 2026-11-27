extends State
## Suspends steering while knockback wears off.

@onready var enemy: BaseEnemy = $"../.."

var _time_left: float = 0.0


func enter() -> void:
	_time_left = maxf(0.05, enemy.stagger_duration)
	enemy.play_anim(enemy.hurt_anim, 0.05)


func physics_process(delta: float) -> void:
	enemy.stand_still(delta)
	_time_left -= delta
	if _time_left <= 0.0:
		transitioned.emit(
			self,
			enemy.engagement_state() if enemy.target != null else enemy.lost_target_state()
		)
