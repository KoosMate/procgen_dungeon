class_name DodgeMeter
extends TextureProgressBar
## Follow the player with a circular cooldown indicator.

const HEIGHT: float = 1.05
const FADE_IN: float = 0.08
const FADE_OUT: float = 0.18
const FILL_ACCEL: float = 1.5
const POP_SCALE: float = 1.25

var _animation: Tween

@onready var _player: Node3D = get_parent() as Node3D


func _process(_delta: float) -> void:
	if not visible:
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null:
		var anchor: Vector3 = _player.global_position + Vector3.UP * HEIGHT
		position = camera.unproject_position(anchor) - pivot_offset


func begin() -> void:
	cancel()
	set_progress(0.0)
	show()
	_animation = create_tween()
	_animation.tween_property(self, "modulate:a", 1.0, FADE_IN)


func set_progress(fraction: float) -> void:
	value = pow(clampf(fraction, 0.0, 1.0), FILL_ACCEL)


func finish() -> void:
	if not visible:
		return
	set_progress(1.0)
	_animation.kill()
	_animation = create_tween()
	_animation.tween_property(self, "modulate:a", 0.0, FADE_OUT)
	_animation.parallel().tween_property(self, "scale", Vector2.ONE * POP_SCALE, FADE_OUT) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_animation.tween_callback(hide)


func cancel() -> void:
	if _animation != null:
		_animation.kill()
	modulate.a = 0.0
	scale = Vector2.ONE
	hide()
