extends Control

const FULL_CARD_POSITION: Vector2 = Vector2(-22.0, 0.0)
var name_label: String = "Name"
var text_label: String = "Text"
var prompt_texture: Texture2D

@onready var _card: Control = $Card
@onready var _prompt_badge: Control = $Card/Content/Row/PromptBadge
@onready var _info: VBoxContainer = $Card/Content/Row/Info
@onready var _name_label: Label = $Card/Content/Row/Info/NameLabel
@onready var _divider: HSeparator = $Card/Content/Row/Info/Divider
@onready var _text_label: Label = $Card/Content/Row/Info/TextLabel
@onready var _prompt: TextureRect = $Card/Content/Row/PromptBadge/Prompt

var _tween: Tween
var _rest_position: Vector2 = FULL_CARD_POSITION


func _ready() -> void:
	visible = false
	refresh_labels()


func refresh_labels() -> void:
	# Hide missing fields so optional content takes no space.
	var has_name: bool = not name_label.is_empty()
	var has_text: bool = not text_label.is_empty()
	_name_label.text = name_label
	_name_label.visible = has_name
	_divider.visible = has_name and has_text
	_text_label.text = text_label
	_text_label.visible = has_text
	_info.visible = has_name or has_text
	_prompt.texture = prompt_texture
	_prompt_badge.visible = prompt_texture != null


func appear() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	visible = true
	_card.pivot_offset = _card.size * 0.5
	_card.modulate.a = 0.0
	_card.position = _rest_position + Vector2(0.0, 7.0)
	_card.scale = Vector2(0.94, 0.94)
	_prompt_badge.scale = Vector2(0.82, 0.82)
	_prompt_badge.pivot_offset = _prompt_badge.size * 0.5
	_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_tween.parallel().tween_property(_card, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_SINE)
	_tween.parallel().tween_property(_card, "position", _rest_position, 0.22).set_trans(Tween.TRANS_QUAD)
	_tween.parallel().tween_property(_card, "scale", Vector2.ONE, 0.2)
	_tween.parallel().tween_property(_prompt_badge, "scale", Vector2.ONE, 0.26).set_delay(0.03)


## Hide immediately when the tree pauses to open a window.
func hide_instantly() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	visible = false
	_card.modulate.a = 1.0
	_card.position = _rest_position
	_card.scale = Vector2.ONE
	_prompt_badge.scale = Vector2.ONE


func disappear() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_card.pivot_offset = _card.size * 0.5
	_tween = create_tween().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	_tween.parallel().tween_property(_card, "modulate:a", 0.0, 0.12)
	_tween.parallel().tween_property(_card, "position", _rest_position + Vector2(0.0, 4.0), 0.12)
	_tween.parallel().tween_property(_card, "scale", Vector2(0.96, 0.96), 0.12)
	_tween.chain().tween_callback(func() -> void: visible = false)
