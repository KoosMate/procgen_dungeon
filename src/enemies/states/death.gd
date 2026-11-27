extends State

const FALLBACK_DESPAWN: float = 1.2

@onready var enemy: BaseEnemy = $"../.."


func enter() -> void:
	enemy.hide_danger_feedback()
	enemy.hurtbox.set_deferred("monitorable", false)
	enemy.get_node("CollisionShape3D").set_deferred("disabled", true)
	enemy.get_node("DetectionArea/CollisionShape3D").set_deferred("disabled", true)
	enemy.velocity = Vector3.ZERO
	enemy.play_anim(enemy.death_anim, 0.1)

	GoldPickup.drop(enemy, enemy.gold_reward)
	enemy.died.emit(enemy)

	var wait: float = enemy.anim_length(enemy.death_anim)
	if wait <= 0.0:
		wait = FALLBACK_DESPAWN

	var despawn_tween: Tween = enemy.create_tween()
	despawn_tween.set_trans(Tween.TRANS_QUAD)
	despawn_tween.set_ease(Tween.EASE_IN)
	despawn_tween.tween_interval(wait + enemy.corpse_lifetime)
	if enemy.corpse_sink_duration > 0.0 and enemy.corpse_sink_distance > 0.0:
		var sink_distance: float = enemy.corpse_sink_distance * enemy.scale.y
		var sink_position: Vector3 = enemy.position + Vector3.DOWN * sink_distance
		despawn_tween.tween_property(enemy, "position", sink_position, enemy.corpse_sink_duration)
	despawn_tween.tween_callback(enemy.queue_free)
