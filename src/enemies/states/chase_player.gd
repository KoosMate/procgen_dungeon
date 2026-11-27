extends State

@onready var enemy: BaseEnemy = $"../.."

var _moving: bool = false
var _orbit_sign: float = 1.0


func enter() -> void:
	_moving = false
	_orbit_sign = 1.0 if enemy.get_instance_id() % 2 == 0 else -1.0
	enemy.play_anim(enemy.idle_anim, 0.1, 1.0, true)


func physics_process(delta: float) -> void:
	var target: Node3D = enemy.target
	if target == null:
		transitioned.emit(self, enemy.lost_target_state())
		return

	var engagement_state: String = enemy.engagement_state()
	if engagement_state != "ChasePlayer":
		transitioned.emit(self, engagement_state)
		return

	var offset: Vector3 = target.global_position - enemy.global_position
	offset.y = 0.0
	var distance: float = offset.length()
	var reach: float = enemy.effective_melee_distance()
	if distance > reach:
		_set_moving()
		enemy.chase_player(target.global_position, delta)
		return
	var origin: Vector3 = enemy.global_position + Vector3.UP * 0.4
	var aim: Vector3 = target.global_position + Vector3.UP * 0.35
	if enemy.melee_cooldown_left <= 0.0 and MeleeSwing.has_clear_path(enemy, origin, aim):
		transitioned.emit(self, "MeleeAttack")
		return
	_set_moving()
	var radial: Vector3 = offset.normalized()
	var orbit: Vector3 = radial.cross(Vector3.UP) * _orbit_sign * 0.45
	if distance < reach * 0.7:
		orbit -= radial * 0.5
	enemy.strafe(orbit, delta)


func _set_moving() -> void:
	if not _moving:
		_moving = true
		enemy.play_anim(enemy.run_anim, 0.1, 1.0, true)
