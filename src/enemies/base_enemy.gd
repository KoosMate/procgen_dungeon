class_name BaseEnemy
extends CharacterBody3D
## Shared stats, movement, and damage handling for enemy variants.

@warning_ignore("unused_signal")
signal died(enemy: BaseEnemy)

const ROT_SPEED: float = 20.0
const FALL_ACCELERATION: float = 5.0
const KNOCKBACK_DECAY: float = 8.0
const BLEED_TICK_INTERVAL: float = 1.0
const DETECTION_INTERVAL: float = 0.1
const BLEED_DAMAGE_COLOR: Color = Color(0.85, 0.12, 0.16)

const HEAD_MARKER_CLEARANCE: float = 0.22

@export_group("Stats")
@export var max_health: int = 30
@export var gold_reward: int = 2
@export var armor: int = 0
@export var walk_speed: float = 0.8
@export var chase_speed: float = 2.0

@export_group("Poise")
## Poise damage needed to trigger a stagger.
@export_range(1.0, 100.0, 1.0, "or_greater") var max_poise: float = 30.0
@export_range(0.05, 2.0, 0.05, "or_greater") var stagger_duration: float = 0.25

@export_group("Behaviour")
@export var strafe_speed: float = 1.12
## Seconds to pause after spotting a target. Zero engages immediately.
@export_range(0.0, 5.0, 0.05, "or_greater") var alert_duration: float = 1.0
## Seconds to search for a lost target. Zero returns to Idle immediately.
@export_range(0.0, 60.0, 0.5, "or_greater") var search_duration: float = 10.0

@export_group("Size")
## Applied on top of the placed instance's scale.
@export_range(0.1, 3.0, 0.05, "or_greater") var size_multiplier: float = 1.0

@export_group("Engagement")
@export var melee_damage: int = 8
@export_range(0.3, 3.0, 0.05) var melee_reach: float = 0.85
@export_range(30.0, 180.0, 5.0) var melee_arc: float = 130.0
@export_range(0.15, 2.0, 0.05) var melee_windup: float = 0.5625
@export_range(0.05, 0.5, 0.01) var melee_active_time: float = 0.175
@export_range(0.1, 2.0, 0.05) var melee_recovery: float = 0.5
@export_range(0.1, 3.0, 0.05) var melee_cooldown: float = 0.5625
@export_range(0.0, 5.0, 0.1) var melee_step_speed: float = 0.56
@export var melee_knockback: float = 3.0
@export var melee_library: AnimationLibrary = preload(
	"res://graphics/3d/KayKit - Character Animations 1.1/Rig_Medium/Rig_Medium_CombatMelee.glb"
)
@export var melee_anim: StringName = &"Melee_1H_Attack_Slice_Horizontal"
## Clip times in seconds for the blade sweep and the end of recovery.
@export var melee_clip_start: float = 0.2
@export var melee_clip_end: float = 0.4
@export var melee_clip_settle: float = 1.1

@export_group("Death")
## Seconds the corpse remains after the death animation finishes.
@export_range(0.0, 300.0, 0.5, "or_greater") var corpse_lifetime: float = 5.0
@export_range(0.0, 10.0, 0.1, "or_greater") var corpse_sink_duration: float = 2.0
## Sink distance at scale 1.
@export_range(0.0, 10.0, 0.1, "or_greater") var corpse_sink_distance: float = 1.5

@export_group("Animations")
## Use library/clip names from the variant's AnimationPlayer.
@export var idle_anim: String = "general/Idle_A"
@export var walk_anim: String = "movement_basic/Walking_A"
@export var run_anim: String = "movement_basic/Running_A"
@export var hurt_anim: String = "general/Hit_A"
@export var death_anim: String = "general/Death_A"

var health: int
## Passed to summoned minions so they use the same difficulty.
var run_config: DungeonRunConfig
var poise_buildup: float = 0.0
var target: Node3D = null
var _detection_time_left: float = 0.0
var is_dead: bool = false
var _knockback_velocity: Vector3 = Vector3.ZERO
var _readability_visuals: ReadabilityVisuals
var _animation_skeleton: Skeleton3D = null
var _animation_root_bone: int = -1
var _bleed_damage: int = 0
var _bleed_time_left: float = 0.0
var _bleed_tick_left: float = 0.0
var melee: MeleeSwing
var melee_cooldown_left: float = 0.0

@onready var state_machine: StateMachine = $StateMachine
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var hit_flash: HitFlash = $HitFlash
@onready var detection_area: Area3D = $DetectionArea
@onready var _body_shape: CollisionShape3D = $CollisionShape3D
@onready var anim_player: AnimationPlayer = get_node_or_null("AnimationPlayer")


## Apply difficulty before adding the enemy to the tree.
func apply_run_balance(config: DungeonRunConfig) -> void:
	assert(not is_inside_tree() and run_config == null)
	run_config = config
	max_health = roundi(max_health * config.enemy_health_multiplier())
	melee_damage = roundi(melee_damage * config.enemy_damage_multiplier())
	gold_reward = roundi(gold_reward * config.reward_multiplier())
	armor = roundi(armor * config.enemy_armor_multiplier())


func _ready() -> void:
	scale *= size_multiplier
	health = max_health
	hurtbox.hit_received.connect(take_damage)
	# Match the hurtbox to the variant's body capsule.
	var hurtbox_shape: CollisionShape3D = $Hurtbox/CollisionShape3D
	hurtbox_shape.shape = _body_shape.shape
	hurtbox_shape.transform = _body_shape.transform
	_setup_readability_visuals()
	melee = MeleeSwing.new()
	melee.name = "MeleeSwing"
	melee.tint = Color(1.0, 0.34, 0.15, 0.85)
	melee.detailed_trail = true
	add_child(melee)
	if anim_player != null and melee_library != null:
		anim_player.add_animation_library("melee", melee_library)


func _physics_process(delta: float) -> void:
	_update_bleed(delta)
	melee_cooldown_left = maxf(0.0, melee_cooldown_left - delta)
	if is_dead or Globals.player_health <= 0:
		target = null
		return
	if not is_instance_valid(target):
		target = null
	_update_detection(delta)


func _update_detection(delta: float) -> void:
	_detection_time_left -= delta
	if _detection_time_left > 0.0:
		return
	_detection_time_left = DETECTION_INTERVAL
	target = null
	for body: Node3D in detection_area.get_overlapping_bodies():
		if _has_line_of_sight(body):
			target = body
			return


func _has_line_of_sight(body: Node3D) -> bool:
	var target_shape: CollisionShape3D = body.get_node_or_null("CollisionShape3D")
	if target_shape == null:
		return false
	return _ray_is_clear(_body_shape.global_position, target_shape.global_position, Layers.SOLID_WORLD)


func _ray_is_clear(origin: Vector3, destination: Vector3, mask: int) -> bool:
	var query := PhysicsRayQueryParameters3D.create(origin, destination, mask, [get_rid()])
	query.hit_from_inside = true
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Reapplying bleed refreshes its duration without restarting the tick timer.
func _update_bleed(delta: float) -> void:
	if is_dead or _bleed_time_left <= 0.0:
		return
	var active_delta: float = minf(delta, _bleed_time_left)
	_bleed_time_left = maxf(0.0, _bleed_time_left - delta)
	_bleed_tick_left -= active_delta
	while _bleed_tick_left <= 0.0 and not is_dead:
		_apply_bleed_tick()
		_bleed_tick_left += BLEED_TICK_INTERVAL
	if _bleed_time_left <= 0.0:
		_bleed_damage = 0


func _apply_bleed_tick() -> void:
	if _bleed_damage <= 0:
		return
	health -= _bleed_damage
	DamageNumber.spawn(self, str(_bleed_damage), BLEED_DAMAGE_COLOR)
	if health <= 0:
		_die(Vector3.ZERO)


func _apply_bleed(damage: int, duration: float) -> void:
	if damage <= 0 or duration <= 0.0:
		return
	var was_bleeding: bool = _bleed_time_left > 0.0
	_bleed_damage = maxi(_bleed_damage, damage)
	_bleed_time_left = duration
	if not was_bleeding:
		_bleed_tick_left = BLEED_TICK_INTERVAL


func random_walk(direction: Vector3, delta: float) -> void:
	_move(direction, walk_speed, delta)
	face_direction(direction, delta)


func chase_player(target_position: Vector3, delta: float) -> void:
	var direction: Vector3 = global_position.direction_to(target_position)
	direction.y = 0.0
	direction = direction.normalized()
	_move(direction, chase_speed, delta)
	face_direction(direction, delta)


## Move sideways while facing the target.
func strafe(direction: Vector3, delta: float) -> void:
	_move(direction, strafe_speed, delta)
	face_target(delta)


## Keeps gravity and knockback applied while a state holds still.
func stand_still(delta: float) -> void:
	_move(Vector3.ZERO, 0.0, delta)


func face_target(delta: float) -> void:
	if target != null:
		face_direction(global_position.direction_to(target.global_position), delta)


func face_direction(direction: Vector3, delta: float) -> void:
	var flat: Vector3 = Vector3(direction.x, 0.0, direction.z)
	if flat.length() < 0.01:
		return
	# KayKit rigs face local +Z.
	var new_angle: float = Vector3.BACK.signed_angle_to(flat.normalized(), Vector3.UP)
	rotation.y = lerp_angle(rotation.y, new_angle, ROT_SPEED * delta)


## Ranged variants override this to cast or keep their distance.
func engagement_state() -> String:
	return "ChasePlayer"


## Only Idle uses the alert pause before engaging.
func alert_state() -> String:
	return "Alarmed" if alert_duration > 0.0 else engagement_state()


func lost_target_state() -> String:
	return "SearchPlayer" if search_duration > 0.0 else "Idle"


func effective_melee_distance() -> float:
	return melee_reach * global_basis.get_scale().x * 0.85


func melee_step(direction: Vector3, delta: float) -> void:
	_move(direction, melee_step_speed * global_basis.get_scale().x, delta)


func show_danger_glow(color: Color) -> void:
	_readability_visuals.show_glow(color)


func update_danger_feedback(progress: float) -> void:
	_readability_visuals.update_danger_feedback(progress)


func hide_danger_feedback() -> void:
	_readability_visuals.hide_danger_feedback()


func show_alert_marker() -> void:
	_readability_visuals.show_head_marker("!", ReadabilityVisuals.ALERT_COLOR)


func show_search_marker() -> void:
	_readability_visuals.show_head_marker("?", ReadabilityVisuals.QUESTION_COLOR)


func hide_head_marker() -> void:
	_readability_visuals.hide_head_marker()


func set_targeted(targeted: bool) -> void:
	_readability_visuals.set_targeted(targeted)


func _setup_readability_visuals() -> void:
	_readability_visuals = ReadabilityVisuals.new()
	_readability_visuals.name = "ReadabilityVisuals"
	var capsule: CapsuleShape3D = _body_shape.shape as CapsuleShape3D
	var body_top: float = _body_shape.position.y + capsule.height * 0.5 if capsule != null else 1.0
	_readability_visuals.head_marker_height = body_top + HEAD_MARKER_CLEARANCE
	add_child(_readability_visuals)


func take_damage(hit: HitData) -> void:
	if is_dead:
		return
	var damage: int = CombatBalance.damage_after_armor(hit.damage, armor, hit.armor_pierce)
	health -= damage
	hit_flash.flash()
	DamageNumber.spawn(self, str(damage), Color.WHITE)
	_apply_bleed(hit.bleed_damage, hit.bleed_duration)
	if hit.source != null:
		# Recheck sight and range on the next physics tick.
		_detection_time_left = 0.0
	if health <= 0:
		_die(hit.knockback)
		return
	poise_buildup += maxf(0.0, hit.poise_damage)
	if poise_buildup >= maxf(1.0, max_poise):
		poise_buildup = 0.0
		_knockback_velocity = hit.knockback
		state_machine.force_transition("Hurt")


func _die(knockback: Vector3) -> void:
	is_dead = true
	_knockback_velocity = knockback
	state_machine.force_transition("Death")


## KayKit locomotion clips need looping enabled at runtime.
func play_anim(anim_name: String, blend: float = 0.2, speed: float = 1.0, loop: bool = false) -> void:
	_resolve_anim_player()
	if anim_player == null or anim_name.is_empty() or not anim_player.has_animation(anim_name):
		return
	if loop:
		var anim: Animation = anim_player.get_animation(anim_name)
		anim.loop_mode = Animation.LOOP_LINEAR
	if anim_name == walk_anim or anim_name == run_anim:
		speed *= 0.8
	anim_player.play(anim_name, blend, speed)


func anim_length(anim_name: String) -> float:
	_resolve_anim_player()
	if anim_player == null or anim_name.is_empty() or not anim_player.has_animation(anim_name):
		return 0.0
	return anim_player.get_animation(anim_name).length


## Clear the root rotation left by KayKit strafe clips.
func clear_animation_root_pose() -> void:
	_resolve_anim_player()
	if anim_player == null:
		return
	anim_player.stop()
	if _animation_skeleton == null:
		var animation_root: Node = anim_player.get_node_or_null(anim_player.root_node)
		if animation_root == null:
			return
		var skeletons: Array[Node] = animation_root.find_children("*", "Skeleton3D", true, false)
		if skeletons.is_empty():
			return
		_animation_skeleton = skeletons[0] as Skeleton3D
		if _animation_skeleton == null:
			return
		_animation_root_bone = _animation_skeleton.find_bone("root")
	if _animation_root_bone >= 0:
		_animation_skeleton.reset_bone_pose(_animation_root_bone)


## Idle can start before this node's @onready variables are set.
func _resolve_anim_player() -> void:
	if anim_player == null:
		anim_player = get_node_or_null("AnimationPlayer")


func _move(direction: Vector3, speed: float, delta: float) -> void:
	velocity.x = direction.x * speed + _knockback_velocity.x
	velocity.z = direction.z * speed + _knockback_velocity.z
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= FALL_ACCELERATION * delta
	move_and_slide()
	_knockback_velocity = _knockback_velocity.lerp(Vector3.ZERO, minf(KNOCKBACK_DECAY * delta, 1.0))


func _on_detection_area_body_entered(_body: Node3D) -> void:
	_detection_time_left = 0.0


func _on_detection_area_body_exited(body: Node3D) -> void:
	if body == target and not is_dead:
		target = null
