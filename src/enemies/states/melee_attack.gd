extends State

## Lock the swing direction partway through the windup.
const COMMIT_FRACTION: float = 0.6

@onready var enemy: BaseEnemy = $"../.."

var _elapsed: float = 0.0
var _direction: Vector3 = Vector3.BACK
var _released: bool = false
var _animation: MeleeAnimation = MeleeAnimation.new()


func enter() -> void:
	_elapsed = 0.0
	_released = false
	_direction = enemy.global_basis.z.normalized()
	var size: float = enemy.global_basis.get_scale().x
	enemy.melee.clear()
	enemy.melee.reach = enemy.melee_reach * size
	enemy.melee.arc_degrees = enemy.melee_arc
	enemy.melee.height = 0.4 * size
	enemy.clear_animation_root_pose()
	_animation.player = enemy.anim_player
	_animation.clip = StringName("melee/" + enemy.melee_anim)
	_animation.strike_start = enemy.melee_clip_start
	_animation.strike_end = enemy.melee_clip_end
	_animation.settle_end = enemy.melee_clip_settle
	_animation.begin()
	enemy.show_danger_glow(Color(1.0, 0.3, 0.08))


func exit() -> void:
	enemy.melee.clear()
	enemy.hide_danger_feedback()
	enemy.melee_cooldown_left = enemy.melee_cooldown
	if enemy.anim_player != null:
		enemy.anim_player.stop()


func physics_process(delta: float) -> void:
	if _elapsed < enemy.melee_windup * COMMIT_FRACTION:
		if enemy.target == null:
			transitioned.emit(self, enemy.lost_target_state())
			return
		var offset: Vector3 = enemy.target.global_position - enemy.global_position
		offset.y = 0.0
		if not offset.is_zero_approx():
			_direction = offset.normalized()
			enemy.face_direction(_direction, delta)
	_elapsed += delta
	var active_end: float = enemy.melee_windup + enemy.melee_active_time
	if _elapsed < enemy.melee_windup:
		enemy.stand_still(delta)
		var progress: float = _elapsed / enemy.melee_windup
		var step_distance: float = enemy.melee_step_speed * enemy.global_basis.get_scale().x \
			* enemy.melee_active_time
		enemy.melee.telegraph(enemy, _direction, progress, step_distance)
		enemy.update_danger_feedback(progress)
	else:
		if not _released:
			_released = true
			enemy.hide_danger_feedback()
			enemy.rotation.y = Vector3.BACK.signed_angle_to(_direction, Vector3.UP)
			var hit: HitData = HitData.new()
			hit.damage = enemy.melee_damage
			hit.knockback_strength = enemy.melee_knockback
			enemy.melee.begin(enemy, _direction, false, hit, Layers.PLAYER_HURTBOX)
		if _elapsed < active_end:
			enemy.melee_step(_direction, delta)
		else:
			enemy.stand_still(delta)
		enemy.melee.advance((_elapsed - enemy.melee_windup) / enemy.melee_active_time)
		if _elapsed >= active_end:
			enemy.melee.active = false
			enemy.melee.fade((_elapsed - active_end) / enemy.melee_recovery)
	_animation.sample(_elapsed, enemy.melee_windup, enemy.melee_active_time,
		enemy.melee_recovery, false)
	if _elapsed >= active_end + enemy.melee_recovery:
		transitioned.emit(self,
			enemy.engagement_state() if enemy.target != null else enemy.lost_target_state())
