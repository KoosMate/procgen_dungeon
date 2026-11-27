extends CharacterBody3D


## The player scene supplies the inventory's potion heal amount.
@export var potion_heal_amount: int = CombatBalance.POTION_HEAL

@export_group("Melee")
@export_range(0.3, 3.0, 0.05) var melee_reach: float = 1.0
@export_range(30.0, 180.0, 5.0) var melee_arc: float = 150.0
@export_range(0.01, 0.3, 0.005) var melee_windup: float = 0.05625
@export_range(0.0, 0.1, 0.005) var melee_followup_windup: float = 0.0125
@export_range(0.03, 0.5, 0.005) var melee_active_time: float = 0.14375
@export_range(0.04, 0.5, 0.01) var melee_recovery: float = 0.175
## The combo cooldown persists through a dodge cancel.
@export_range(0.0, 1.0, 0.01) var melee_combo_recovery: float = 0.375
@export_range(0.0, 1.0, 0.05) var melee_move_multiplier: float = 0.6
@export_range(0.0, 10.0, 0.1) var melee_knockback: float = 3.0
@export_range(0.0, 100.0, 1.0, "or_greater") var melee_poise_damage: float = 10.0

@export_group("Target Lock")
@export_range(1.0, 50.0, 0.5, "suffix:m") var target_lock_range: float = 12.0
## Full width of the movement-facing lock cone.
@export_range(1.0, 180.0, 1.0, "degrees") var target_lock_angle: float = 120.0
## Use a wider limit for an acquired lock to prevent flicker.
@export_range(1.0, 60.0, 0.5, "suffix:m") var target_lock_break_range: float = 15.0

const IFRAME_TIME: float = 0.8
const ATTACK_BUFFER: float = 0.275
const COMBO_WINDOW: float = 0.3125
const HURT_TIME: float = 0.12
const MELEE_LIBRARY: AnimationLibrary = preload(
	"res://graphics/3d/KayKit - Character Animations 1.1/Rig_Medium/Rig_Medium_CombatMelee.glb"
)
const HEAL_FLASH_TIME: float = 0.18

const DODGE_SPEED: float = 4.95
## The roll starts fast so it covers ground as momentum decays.
const ROLL_SPEED: float = 9.9
const DODGE_TIME: float = 0.4  # matches the Dodge_Backward / Dodge_Forward clip length
const DODGE_COOLDOWN: float = 0.625  # normal cooldown after the dash chain is spent
const BASE_DODGES: int = 1  # consecutive dashes before the normal cooldown
const DODGE_CHAIN_COOLDOWN: float = 0.04 # brief lock between chained dashes
const DODGE_CHAIN_WINDOW: float = 0.75  # unused chained dashes reset after this idle time
const DODGE_BUFFER: float = 0.15

const ROT_RESPONSE: float = 16.0
const ROT_RESPONSE_TURN_BONUS: float = 12.0

# Exponential movement rates. Higher values respond faster.
const ACCEL_RESPONSE: float = 18.0
const ACCEL_RESPONSE_START: float = 4.0
## Held input ramps acceleration up. Released input winds it down.
const ACCEL_RAMP_TIME: float = 0.3
const DECEL_RESPONSE: float = 24.0
const TURN_RESPONSE_MULT: float = 1.4
## Speed retained during a full reversal.
const TURN_SPEED_KEEP: float = 0.5
const STOP_THRESHOLD: float = 0.15
const MOMENTUM_DECAY: float = 5.0

const BLEND_RESPONSE: float = 12.0
const LEAN_RESPONSE: float = 8.0
const MAX_RUN_LEAN: float = 0.12
const TURN_BANK: float = 0.05
const MAX_TURN_BANK: float = 0.2

var _move_speed: float
var last_direction: Vector3 = Vector3.FORWARD
var walk_blend: Vector2 = Vector2.ZERO
var _accel_ramp: float = 0.0
var previous_yaw: float = 0.0

var _invincible_left: float = 0.0
var _dead: bool = false
var _dodging: bool = false
var _dodge_time_left: float = 0.0
var _dodges_used: int = 0
var _max_dodges: int = BASE_DODGES  # BASE_DODGES + the skill tree's bonus
var _last_dodge_end_msec: int = 0
var _dodge_buffered_msec: int = -1
var _dodge_cooldown_left: float = 0.0
var _dodge_cooldown_total: float = 0.0

var _hurtbox: Hurtbox
var _hit_flash: HitFlash
var _locked_target: BaseEnemy
var _melee: MeleeSwing
var _melee_animation: MeleeAnimation = MeleeAnimation.new()
var _melee_skeleton: Skeleton3D
var _attacking: bool = false
var _attack_elapsed: float = 0.0
var _attack_speed: float = 1.0
var _attack_windup: float = 0.0
var _attack_buffer_left: float = 0.0
var _combo_left: float = 0.0
var _combo_cooldown_left: float = 0.0
var _reverse_slash: bool = false
var _attack_direction: Vector3 = Vector3.FORWARD
var _hurt_left: float = 0.0

@onready var camera_pivot: Node3D = $CameraHandler/CameraPivot
@onready var _dodge_meter: DodgeMeter = $DodgeMeter
@onready var _dodge_dust: CPUParticles3D = $DodgeDust
@onready var direction_node: Node3D = $Direction
@onready var rig: Node3D = $Direction/Rig

@onready var animation_tree: AnimationTree = $Direction/AnimationPlayer/AnimationTree
@onready var animation_state_machine: AnimationNodeStateMachinePlayback = animation_tree.get("parameters/playback")


func _ready() -> void:
	_refresh_skill_stats()
	PlayerInventory.potion_heal_amount = potion_heal_amount
	Globals.player_speed_changed.connect(_refresh_skill_stats.unbind(1))
	SkillTree.skills_changed.connect(_refresh_skill_stats)
	_setup_combat_nodes()
	_setup_melee()


func _refresh_skill_stats() -> void:
	_move_speed = Globals.player_speed + SkillTree.bonus("speed")
	_max_dodges = BASE_DODGES + SkillTree.bonus("dodge_charges")


func _setup_combat_nodes() -> void:
	_hurtbox = Hurtbox.new()
	_hurtbox.name = "Hurtbox"
	_hurtbox.collision_layer = Layers.PLAYER_HURTBOX
	_hurtbox.collision_mask = 0
	var hurtbox_shape: CollisionShape3D = CollisionShape3D.new()
	hurtbox_shape.shape = $CollisionShape3D.shape
	hurtbox_shape.transform = $CollisionShape3D.transform
	_hurtbox.add_child(hurtbox_shape)
	add_child(_hurtbox)
	_hurtbox.hit_received.connect(take_hit)

	_hit_flash = HitFlash.new()
	_hit_flash.name = "HitFlash"
	add_child(_hit_flash)


func _setup_melee() -> void:
	_melee = MeleeSwing.new()
	_melee.name = "MeleeSwing"
	_melee.detailed_trail = true
	add_child(_melee)
	_melee_animation.player = $Direction/AnimationPlayer
	_melee_animation.player.add_animation_library("melee", MELEE_LIBRARY)
	_melee_animation.clip = &"melee/Melee_1H_Attack_Slice_Horizontal"
	_melee_skeleton = $Direction/Rig/CharacterModel/Rig_Medium/Skeleton3D


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		_attack_buffer_left = 0.0
		_combo_left = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if _dead or Globals.pause_menu_active:
		return
	if event.is_action_pressed("attack"):
		_attack_buffer_left = ATTACK_BUFFER
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("target_lock"):
		_toggle_target_lock()
	elif event.is_action_pressed("dodge"):
		_dodge_buffered_msec = Time.get_ticks_msec()
		_start_dodge()
	elif event.is_action_pressed("use_potion"):
		_drink_potion()


func _physics_process(delta: float) -> void:
	_validate_locked_target()

	if not is_on_floor():
		velocity += get_gravity() * delta

	# Tick the cooldown first so buffered dodges fire as soon as it expires.
	_tick_dodge_cooldown(delta)
	_consume_buffered_dodge()
	_invincible_left = maxf(0.0, _invincible_left - delta)
	_combo_left = maxf(0.0, _combo_left - delta)
	_combo_cooldown_left = maxf(0.0, _combo_cooldown_left - delta)
	_consume_buffered_attack()
	_attack_buffer_left = maxf(0.0, _attack_buffer_left - delta)

	if _dead:
		_decay_horizontal_velocity(delta)
		move_and_slide()
	elif _dodging:
		_update_dodge(delta)
	elif _hurt_left > 0.0:
		_hurt_left = maxf(0.0, _hurt_left - delta)
		_decay_horizontal_velocity(delta)
		move_and_slide()
	elif _attacking:
		_update_melee(delta)
	else:
		handle_input(delta)


func _consume_buffered_attack() -> bool:
	if _attack_buffer_left <= 0.0 or _dead or _dodging or _hurt_left > 0.0:
		return false
	if not is_on_floor() or Globals.pause_menu_active:
		return false
	if _combo_cooldown_left > 0.0:
		return false
	# The first sweep can chain as soon as its active window ends.
	if _attacking and (
		_reverse_slash or _attack_elapsed < _attack_windup + melee_active_time
	):
		return false
	var continuing: bool = _attacking
	_reverse_slash = continuing or _combo_left > 0.0
	_combo_left = 0.0
	_attack_buffer_left = 0.0
	_attack_elapsed = 0.0
	_attack_speed = clampf(PlayerInventory.weapon_attack_speed(), 0.25, 4.0)
	_attack_windup = melee_followup_windup if _reverse_slash else melee_windup
	if _reverse_slash:
		_combo_cooldown_left = (_attack_windup + melee_active_time) / _attack_speed \
			+ maxf(melee_combo_recovery, melee_recovery / _attack_speed)
	_attacking = true
	_attack_direction = _locked_target_direction()
	if _attack_direction.is_zero_approx():
		_attack_direction = _input_movement_direction().normalized()
	if _attack_direction.is_zero_approx():
		_attack_direction = last_direction.normalized()
	last_direction = _attack_direction
	direction_node.rotation.y = Vector3.FORWARD.signed_angle_to(_attack_direction, Vector3.UP)
	previous_yaw = direction_node.rotation.y
	rig.rotation.x = 0.0
	rig.rotation.z = 0.0
	animation_tree.active = false
	# Strafe clips carry a root yaw that the imported melee clip may omit.
	var root_bone: int = _melee_skeleton.find_bone("root")
	if root_bone >= 0:
		_melee_skeleton.reset_bone_pose(root_bone)
	_melee_animation.begin(continuing)
	_melee_animation.sample(0.0, _attack_windup, melee_active_time, melee_recovery, _reverse_slash)
	_melee.clear()
	_melee.reach = melee_reach
	_melee.arc_degrees = melee_arc
	var hit: HitData = HitData.new()
	hit.damage = PlayerInventory.total_damage()
	hit.poise_damage = melee_poise_damage
	hit.armor_pierce = PlayerInventory.weapon_armor_pierce()
	hit.bleed_damage = SkillTree.bonus("bleed_damage")
	hit.bleed_duration = 5.0 if hit.bleed_damage > 0 else 0.0
	hit.knockback_strength = melee_knockback
	_melee.begin(self, _attack_direction, _reverse_slash, hit, Layers.ENEMY_HURTBOX)
	return true


func _update_melee(delta: float) -> void:
	_attack_elapsed += delta * _attack_speed
	var movement: Vector3 = _input_movement_direction() * _move_speed * melee_move_multiplier
	velocity.x = movement.x
	velocity.z = movement.z
	move_and_slide()
	_melee_animation.sample(_attack_elapsed, _attack_windup, melee_active_time,
		melee_recovery, _reverse_slash)
	var active_end: float = _attack_windup + melee_active_time
	if _attack_elapsed >= _attack_windup and _melee.active:
		_melee.advance((_attack_elapsed - _attack_windup) / melee_active_time)
	if _attack_elapsed >= active_end:
		_melee.active = false
		# Accept the follow-up before entering the first swing's recovery.
		if not _reverse_slash and _consume_buffered_attack():
			return
		_melee.fade((_attack_elapsed - active_end) / melee_recovery)
	if _attack_elapsed >= active_end + melee_recovery:
		_end_melee()
		_combo_left = 0.0 if _reverse_slash else COMBO_WINDOW


func _end_melee() -> void:
	_attacking = false
	_melee.clear()
	_melee_animation.player.stop()
	animation_tree.active = true
	animation_state_machine.start("IWR")


func _cancel_melee() -> void:
	if _attacking:
		_end_melee()
	_attack_buffer_left = 0.0
	_combo_left = 0.0


## Convert a per-second response to a frame-independent weight.
static func _smoothing(rate: float, delta: float) -> float:
	return 1.0 - exp(-rate * delta)


func handle_input(delta: float) -> void:
	var vy: float = velocity.y
	velocity.y = 0
	var relative_dir: Vector3 = _input_movement_direction()

	var ramp_step: float = delta / ACCEL_RAMP_TIME
	_accel_ramp = clampf(_accel_ramp + (ramp_step if not relative_dir.is_zero_approx() else -ramp_step), 0.0, 1.0)

	var response: float = DECEL_RESPONSE
	var target_speed: float = _move_speed
	if not relative_dir.is_zero_approx():
		# Turn weight goes from 0 for straight ahead to 1 for a reversal.
		var turn: float = 0.0
		if velocity.length() > 0.1:
			turn = clampf(1.0 - velocity.normalized().dot(relative_dir.normalized()), 0.0, 2.0) * 0.5
		# Keep the acceleration ramp through direction changes.
		var accel: float = lerpf(ACCEL_RESPONSE_START, ACCEL_RESPONSE, _accel_ramp)
		response = lerpf(accel, accel * TURN_RESPONSE_MULT, turn)
		target_speed *= lerpf(1.0, TURN_SPEED_KEEP, turn)

	velocity = velocity.lerp(relative_dir * target_speed, _smoothing(response, delta))
	if relative_dir.is_zero_approx() and velocity.length() < STOP_THRESHOLD:
		velocity = Vector3.ZERO

	update_walk_animation(delta)
	velocity.y = vy
	move_and_slide()

	if relative_dir.length() > 0.3:
		last_direction = relative_dir

	var facing_direction: Vector3 = _locked_target_direction()
	if facing_direction.is_zero_approx():
		facing_direction = last_direction
	turn_player_to_direction(facing_direction, delta)


## Lock changes the facing while movement stays camera-relative.
func _toggle_target_lock() -> void:
	if _dead:
		return
	if _locked_target != null:
		_clear_target_lock()
		return
	var nearest: BaseEnemy
	var nearest_distance_squared: float = target_lock_range * target_lock_range
	var facing: Vector3 = _input_movement_direction()
	if facing.is_zero_approx():
		facing = last_direction
	facing = facing.normalized()
	var minimum_facing_dot: float = cos(deg_to_rad(target_lock_angle * 0.5))
	for node: Node in get_tree().get_nodes_in_group("Enemy"):
		var enemy: BaseEnemy = node as BaseEnemy
		if enemy == null or enemy.is_dead:
			continue
		var offset: Vector3 = enemy.global_position - global_position
		offset.y = 0.0
		var distance_squared: float = offset.length_squared()
		if (
			distance_squared <= nearest_distance_squared
			and not offset.is_zero_approx()
			and facing.dot(offset.normalized()) >= minimum_facing_dot
		):
			nearest = enemy
			nearest_distance_squared = distance_squared
	if nearest != null:
		_set_locked_target(nearest)


## Read live input so pressing a direction and lock together uses the new heading.
func _input_movement_direction() -> Vector3:
	var input_direction: Vector2 = Input.get_vector("left", "right", "up", "down")
	return Vector3(-input_direction.x, 0.0, -input_direction.y).rotated(
		Vector3.UP, camera_pivot.rotation.y
	)


func _set_locked_target(enemy: BaseEnemy) -> void:
	_clear_target_lock()
	_locked_target = enemy
	_locked_target.set_targeted(true)
	_locked_target.died.connect(_on_locked_target_died)


func _clear_target_lock() -> void:
	var previous_target: BaseEnemy = _locked_target
	_locked_target = null
	if not is_instance_valid(previous_target):
		return
	if previous_target.died.is_connected(_on_locked_target_died):
		previous_target.died.disconnect(_on_locked_target_died)
	previous_target.set_targeted(false)


func _validate_locked_target() -> void:
	if _locked_target == null:
		return
	if not is_instance_valid(_locked_target):
		_locked_target = null
		return
	var offset: Vector3 = _locked_target.global_position - global_position
	var break_range: float = maxf(target_lock_break_range, target_lock_range)
	if _locked_target.is_dead or Vector2(offset.x, offset.z).length() > break_range:
		_clear_target_lock()


func _locked_target_direction() -> Vector3:
	if _locked_target == null or not is_instance_valid(_locked_target):
		return Vector3.ZERO
	var direction: Vector3 = global_position.direction_to(_locked_target.global_position)
	direction.y = 0.0
	return direction.normalized()


func _on_locked_target_died(enemy: BaseEnemy) -> void:
	if enemy == _locked_target:
		_clear_target_lock()


func update_walk_animation(delta: float) -> void:
	# Blend in rig space so strafing and backpedaling match the facing.
	var local_velocity: Vector3 = velocity * direction_node.transform.basis
	var target_blend: Vector2 = Vector2(local_velocity.x, -local_velocity.z) / _move_speed
	walk_blend = walk_blend.lerp(target_blend, _smoothing(BLEND_RESPONSE, delta))
	animation_tree.set("parameters/IWR/Locomotion/blend_position", walk_blend)

	# Match stride frequency to actual ground speed to reduce foot sliding
	var speed_ratio: float = clampf(velocity.length() / _move_speed, 0.0, 1.0)
	var stride: float = 1.0 if speed_ratio < 0.05 else clampf(0.7 + 0.55 * speed_ratio, 0.75, 1.25)
	animation_tree.set("parameters/IWR/StrideScale/scale", stride * 0.8)

	var yaw: float = direction_node.rotation.y
	var yaw_rate: float = wrapf(yaw - previous_yaw, -PI, PI) / delta
	previous_yaw = yaw
	var target_pitch: float = -MAX_RUN_LEAN * speed_ratio
	var target_roll: float = clampf(yaw_rate * TURN_BANK, -MAX_TURN_BANK, MAX_TURN_BANK) * speed_ratio
	var lean_weight: float = _smoothing(LEAN_RESPONSE, delta)
	rig.rotation.x = lerp_angle(rig.rotation.x, target_pitch, lean_weight)
	rig.rotation.z = lerp_angle(rig.rotation.z, target_roll, lean_weight)


func turn_player_to_direction(direction: Vector3, delta: float) -> void:
	var new_angle: float = Vector3.FORWARD.signed_angle_to(direction, Vector3.UP)
	var turn: float = absf(wrapf(new_angle - direction_node.rotation.y, -PI, PI)) / PI
	var response: float = ROT_RESPONSE + ROT_RESPONSE_TURN_BONUS * turn
	direction_node.rotation.y = lerp_angle(direction_node.rotation.y, new_angle, _smoothing(response, delta))


func _consume_buffered_dodge() -> void:
	if _dodge_buffered_msec < 0 or _dodging:
		return
	if Time.get_ticks_msec() - _dodge_buffered_msec > int(DODGE_BUFFER * 1000.0):
		_dodge_buffered_msec = -1
		return
	_start_dodge()


# Movement input selects a roll; standing still selects a backstep.
func _start_dodge() -> void:
	if _dead or _dodging or _dodge_cooldown_left > 0.0 or not is_on_floor():
		return
	_cancel_melee()
	_hurt_left = 0.0
	_dodge_buffered_msec = -1
	if Time.get_ticks_msec() - _last_dodge_end_msec > int(DODGE_CHAIN_WINDOW * 1000.0):
		_dodges_used = 0
	_dodging = true
	_dodge_time_left = DODGE_TIME
	# Cooldown includes the dodge; show the meter only on the final charge.
	var chains: bool = _dodges_used + 1 < _max_dodges
	var tail: float = DODGE_CHAIN_COOLDOWN if chains else DODGE_COOLDOWN
	_begin_dodge_cooldown(DODGE_TIME + tail, not chains)
	var input_dir: Vector3 = _input_movement_direction()
	var rolling: bool = input_dir.length() > 0.3
	last_direction = (input_dir if rolling else last_direction).normalized()
	var facing_direction: Vector3 = _locked_target_direction()
	if facing_direction.is_zero_approx():
		facing_direction = last_direction
	var travel_direction: Vector3 = last_direction if rolling else -facing_direction
	# Turn toward the combat target, even on a backstep.
	direction_node.rotation.y = Vector3.FORWARD.signed_angle_to(facing_direction, Vector3.UP)
	animation_state_machine.start("Dodge_Forward" if rolling else "Dodge_Backward")
	var hop: Vector3 = travel_direction * (ROLL_SPEED if rolling else DODGE_SPEED)
	velocity.x = hop.x
	velocity.z = hop.z
	_dodge_dust.emitting = true


func _update_dodge(delta: float) -> void:
	_decay_horizontal_velocity(delta)
	move_and_slide()
	var facing_direction: Vector3 = _locked_target_direction()
	if not facing_direction.is_zero_approx():
		turn_player_to_direction(facing_direction, delta)
	_dodge_time_left -= delta
	if _dodge_time_left <= 0.0:
		_dodging = false
		_dodge_dust.emitting = false
		_dodges_used += 1
		_last_dodge_end_msec = Time.get_ticks_msec()
		if _dodges_used >= _max_dodges:
			_dodges_used = 0


func _begin_dodge_cooldown(duration: float, with_meter: bool) -> void:
	_dodge_cooldown_total = duration
	_dodge_cooldown_left = duration
	if with_meter:
		_dodge_meter.begin()


func _tick_dodge_cooldown(delta: float) -> void:
	if _dodge_cooldown_left <= 0.0:
		return
	_dodge_cooldown_left -= delta
	if _dodge_cooldown_left <= 0.0:
		_dodge_cooldown_left = 0.0
		_dodge_meter.finish()
	else:
		_dodge_meter.set_progress(1.0 - _dodge_cooldown_left / _dodge_cooldown_total)


func _decay_horizontal_velocity(delta: float) -> void:
	var remaining: float = exp(-MOMENTUM_DECAY * delta)
	velocity.x *= remaining
	velocity.z *= remaining


func _drink_potion() -> void:
	if _dead:
		return
	var before: int = Globals.player_health
	if PlayerInventory.use_potion():
		DamageNumber.spawn(self, "+%d" % (Globals.player_health - before), Color.LIME_GREEN)
		_hit_flash.flash(HEAL_FLASH_TIME, HitFlash.HEAL_MATERIAL)


func take_hit(hit: HitData) -> void:
	if _dead:
		return
	if _invincible_left > 0.0 or _dodging:
		return
	var mitigated: int = CombatBalance.damage_after_armor(
			hit.damage, PlayerInventory.total_armor(), hit.armor_pierce)
	Globals.player_health -= mitigated
	DamageNumber.spawn(self, str(mitigated), Color.CRIMSON, 0.9)
	if Globals.player_health <= 0:
		_die()
		return
	_cancel_melee()
	_hurt_left = HURT_TIME
	velocity += hit.knockback
	_invincible_left = IFRAME_TIME
	_hit_flash.blink(IFRAME_TIME)


func _die() -> void:
	if _dead:
		return
	_dead = true
	_cancel_melee()
	_clear_target_lock()
	_dodge_dust.emitting = false
	_invincible_left = 0.0
	_dodge_cooldown_left = 0.0
	_dodge_meter.cancel()
	animation_state_machine.start("Death_A")
	var death_length: float = $Direction/AnimationPlayer.get_animation("general/Death_A").length
	await get_tree().create_timer(death_length + 0.4).timeout
	Globals.player_died.emit()
