class_name DamageNumber
extends Label3D
## Floating combat text uses a separate RNG from dungeon generation.

const LIFETIME: float = 0.9
const FADE_IN_DURATION: float = 0.1
const FADE_OUT_DURATION: float = 0.28
const RISE: float = 0.55
const START_SCALE: float = 0.72
const POP_SCALE: float = 1.08

## Merge nearby pickup amounts within this time window.
const MERGE_WINDOW_MSEC: int = 350
const MERGE_RADIUS: float = 1.25

static var _rng: RandomNumberGenerator = null
static var _merge_numbers: Array[WeakRef] = []

var _motion_tween: Tween
var _fade_tween: Tween
var _scale_tween: Tween
var _rest_y: float
var _merge_amount: int = 0
var _merge_suffix: String = ""
var _merge_origin: Vector3
var _last_merge_msec: int = 0


## Spawn text as a sibling so it survives the anchor.
static func spawn(anchor: Node3D, value: String, color: Color, height: float = 0.9) -> void:
	var number: DamageNumber = _create(anchor, value, color, height)
	if number != null:
		number._animate()


static func spawn_accumulated(
		anchor: Node3D,
		amount: int,
		suffix: String,
		color: Color,
		height: float = 0.9
) -> void:
	if amount <= 0:
		return
	var parent: Node = anchor.get_parent()
	if parent == null:
		return
	var origin: Vector3 = anchor.global_position
	var now: int = Time.get_ticks_msec()
	for index: int in range(_merge_numbers.size() - 1, -1, -1):
		var candidate: DamageNumber = _merge_numbers[index].get_ref() as DamageNumber
		if candidate == null:
			_merge_numbers.remove_at(index)
			continue
		var horizontal_delta := Vector2(
				candidate._merge_origin.x - origin.x,
				candidate._merge_origin.z - origin.z)
		if candidate.get_parent() == parent \
				and candidate._merge_suffix == suffix \
				and now - candidate._last_merge_msec <= MERGE_WINDOW_MSEC \
				and horizontal_delta.length_squared() <= MERGE_RADIUS * MERGE_RADIUS:
			candidate._accumulate(amount, origin, now)
			return

	var new_number: DamageNumber = _create(anchor, "+%d%s" % [amount, suffix], color, height)
	if new_number == null:
		return
	new_number._merge_amount = amount
	new_number._merge_suffix = suffix
	new_number._merge_origin = origin
	new_number._last_merge_msec = now
	_merge_numbers.append(weakref(new_number))
	new_number._animate()


static func _create(
		anchor: Node3D,
		value: String,
		color: Color,
		height: float
) -> DamageNumber:
	if _rng == null:
		_rng = RandomNumberGenerator.new()
		_rng.randomize()
	var parent: Node = anchor.get_parent()
	if parent == null:
		return null
	var number := DamageNumber.new()
	number.text = value
	number.font = preload("res://graphics/themes/main_theme.tres").default_font
	number.modulate = color
	number.outline_modulate = Color(0.0, 0.0, 0.0, 0.9)
	number.transparency = 1.0
	number.font_size = 40
	number.outline_size = 10
	number.pixel_size = 0.005
	number.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	number.no_depth_test = true
	parent.add_child(number)
	number.global_position = anchor.global_position + Vector3(
			_rng.randf_range(-0.25, 0.25),
			height + _rng.randf_range(0.0, 0.16),
			_rng.randf_range(-0.1, 0.1))
	number._rest_y = number.position.y
	return number


func _accumulate(amount: int, origin: Vector3, now: int) -> void:
	var combined_amount: int = _merge_amount + amount
	_merge_origin = (_merge_origin * _merge_amount + origin * amount) / float(combined_amount)
	_merge_amount = combined_amount
	_last_merge_msec = now
	text = "+%d%s" % [_merge_amount, _merge_suffix]
	_animate(true)


func _animate(is_update: bool = false) -> void:
	_kill_tweens()

	_motion_tween = create_tween()
	_motion_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_motion_tween.tween_property(self, "position:y", _rest_y + RISE, LIFETIME)

	_fade_tween = create_tween()
	_fade_tween.tween_property(self, "transparency", 0.0, FADE_IN_DURATION) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_fade_tween.tween_interval(LIFETIME - FADE_IN_DURATION - FADE_OUT_DURATION)
	_fade_tween.tween_property(self, "transparency", 1.0, FADE_OUT_DURATION) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_fade_tween.tween_callback(queue_free)

	if not is_update:
		scale = Vector3.ONE * START_SCALE
	_scale_tween = create_tween()
	_scale_tween.tween_property(self, "scale", Vector3.ONE * POP_SCALE, 0.1) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_scale_tween.tween_property(self, "scale", Vector3.ONE, 0.1) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _kill_tweens() -> void:
	if _motion_tween != null:
		_motion_tween.kill()
	if _fade_tween != null:
		_fade_tween.kill()
	if _scale_tween != null:
		_scale_tween.kill()
