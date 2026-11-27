class_name SkeletonMage
extends KitingEnemy

@export_group("Fireball")
## Damage per fireball. The player's brief invulnerability limits close volleys.
@export var fireball_damage: int = 6
@export_range(1, 9, 1, "or_greater") var fireball_count: int = 3
## Angle between adjacent fireballs.
@export_range(0.0, 45.0, 0.5) var fireball_spread_degrees: float = 14.0
## Flight speed and distance at scale 1.
@export_range(0.5, 20.0, 0.1, "or_greater") var fireball_speed: float = 3.6
@export_range(0.5, 30.0, 0.5, "or_greater") var fireball_travel: float = 7.0
@export var fireball_knockback: float = 2.0
@export var muzzle_height: float = 0.5
@export var muzzle_forward: float = 0.3

@export_group("Casting")
## Set this to the detection radius so the mage can fire at visible targets.
@export_range(1.0, 20.0, 0.5, "or_greater") var shoot_range: float = 5.5
@export var shoot_anim: String = "combat_ranged/Ranged_Magic_Shoot"
@export_range(0.0, 5.0, 0.05, "or_greater") var shoot_windup: float = 0.875
@export_range(0.0, 5.0, 0.05, "or_greater") var shoot_recovery: float = 0.625
@export_range(0.0, 60.0, 0.1, "or_greater") var shoot_cooldown: float = 3.125

var _shoot_cooldown_left: float = 0.0
## Cache the physics ray result for state checks made between physics frames.
var _shot_is_clear: bool = false


func apply_run_balance(config: DungeonRunConfig) -> void:
	super.apply_run_balance(config)
	fireball_damage = roundi(fireball_damage * config.enemy_damage_multiplier())


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_shoot_cooldown_left = maxf(0.0, _shoot_cooldown_left - delta)
	_refresh_shot_is_clear()


func engagement_state() -> String:
	return "RangedAttack" if _shoot_cooldown_left <= 0.0 and _shot_is_clear else "KeepDistance"


func start_shoot_cooldown() -> void:
	_shoot_cooldown_left = shoot_cooldown


func fire_volley() -> void:
	if target == null:
		return
	var muzzle: Vector3 = _muzzle_position()
	var forward: Vector3 = muzzle.direction_to(_aim_point(muzzle))
	if forward.is_zero_approx():
		return

	var count: int = maxi(1, fireball_count)
	var gap: float = deg_to_rad(fireball_spread_degrees)
	var center_index: float = (count - 1) * 0.5
	for index: int in count:
		var offset: float = (index - center_index) * gap
		# Each impact writes its own knockback to this hit.
		var hit: HitData = HitData.new()
		hit.damage = fireball_damage
		hit.knockback_strength = fireball_knockback
		hit.source = self
		Fireball.launch(
			self,
			muzzle,
			forward.rotated(Vector3.UP, offset),
			hit,
			fireball_speed * scale.x,
			fireball_travel * scale.x,
			scale.x
		)


func _refresh_shot_is_clear() -> void:
	_shot_is_clear = false
	if target == null or global_position.distance_to(target.global_position) > shoot_range * scale.x:
		return
	var muzzle: Vector3 = _muzzle_position()
	# A wall can cover the muzzle even when the mage's body is clear.
	_shot_is_clear = _ray_is_clear(muzzle, _aim_point(muzzle), Fireball.BLOCKING_MASK)


func _muzzle_position() -> Vector3:
	return to_global(Vector3(0.0, muzzle_height, muzzle_forward))


## Aim at muzzle height so the fireballs fly level.
func _aim_point(muzzle: Vector3) -> Vector3:
	return Vector3(target.global_position.x, muzzle.y, target.global_position.z)
