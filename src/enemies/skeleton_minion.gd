class_name SkeletonMinion
extends BaseEnemy

@export_group("Summoned Spawn")
@export var spawn_anim: String = "special/Skeletons_Spawn_Ground"
## Playback speed also sets how long the minion is invulnerable.
@export_range(0.1, 10.0, 0.1, "or_greater") var spawn_speed: float = 1.6


## Call after adding a summoned minion to the scene tree.
func begin_summoned_spawn() -> void:
	state_machine.force_transition("Spawn")
