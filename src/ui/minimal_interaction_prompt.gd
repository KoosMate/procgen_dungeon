extends Node3D
## World-space prompt for simple interactions.

var name_label: String
var text_label: String
var prompt_texture: Texture2D

@onready var _backdrop: Sprite3D = $Backdrop
@onready var _prompt: Sprite3D = $Prompt

var _tween: Tween


func _ready() -> void:
	visible = false
	refresh_labels()


func refresh_labels() -> void:
	_prompt.texture = prompt_texture


func appear() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	visible = true
	scale = Vector3.ONE * 0.78
	_set_alpha(0.0)
	_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_tween.parallel().tween_property(self, "scale", Vector3.ONE, 0.2)
	_tween.parallel().tween_method(_set_alpha, 0.0, 1.0, 0.14).set_trans(Tween.TRANS_SINE)


func hide_instantly() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	visible = false
	scale = Vector3.ONE
	_set_alpha(1.0)


func disappear() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	_tween.parallel().tween_property(self, "scale", Vector3.ONE * 0.86, 0.1)
	_tween.parallel().tween_method(_set_alpha, _backdrop.modulate.a, 0.0, 0.1)
	_tween.chain().tween_callback(func() -> void: visible = false)


func _set_alpha(alpha: float) -> void:
	_backdrop.modulate.a = alpha
	_prompt.modulate.a = alpha
