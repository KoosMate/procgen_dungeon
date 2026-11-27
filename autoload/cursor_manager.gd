extends Node
## Owns the game's hardware-cursor states across gameplay and paused UI.

const DEFAULT_CURSOR: Texture2D = preload(
		"res://graphics/ui/kenney_cursors/touch_finger_one.svg")
const CLICK_CURSOR: Texture2D = preload(
		"res://graphics/ui/kenney_cursors/touch_finger_one_pressed.svg")
const CURSOR_HOTSPOT: Vector2 = Vector2(29.0, 28.0)

var _ui_pressed: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_refresh_cursor()


func _input(event: InputEvent) -> void:
	var mouse_event: InputEventMouseButton = event as InputEventMouseButton
	if mouse_event == null or mouse_event.button_index != MOUSE_BUTTON_LEFT:
		return
	_ui_pressed = mouse_event.pressed and _is_clickable(get_viewport().gui_get_hovered_control())
	_refresh_cursor()


func _is_clickable(control: Control) -> bool:
	while control != null:
		var button: BaseButton = control as BaseButton
		if button != null:
			return not button.disabled
		var slider: Slider = control as Slider
		if slider != null:
			return slider.editable
		if control.mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND:
			return true
		control = control.get_parent_control()
	return false


func _refresh_cursor() -> void:
	var cursor: Texture2D = CLICK_CURSOR if _ui_pressed else DEFAULT_CURSOR
	Input.set_custom_mouse_cursor(cursor, Input.CURSOR_ARROW, CURSOR_HOTSPOT)
	Input.set_custom_mouse_cursor(cursor, Input.CURSOR_POINTING_HAND, CURSOR_HOTSPOT)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _ui_pressed:
		_ui_pressed = false
		_refresh_cursor()
