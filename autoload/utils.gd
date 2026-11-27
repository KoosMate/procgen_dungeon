extends Node
## Generic, game-agnostic helpers. Domain logic lives in its own
## autoload or class (profile persistence: ProfileSettings,
## pausing: PauseableWindow).

func save_data_json(data: Dictionary, path: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Couldn't open '%s' for writing: %s"
				% [path, error_string(FileAccess.get_open_error())])
		return
	file.store_string(JSON.stringify(data))


func load_data_json(path: String) -> Dictionary:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Couldn't open '%s' for reading: %s"
				% [path, error_string(FileAccess.get_open_error())])
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is not Dictionary:
		push_error("'%s' does not contain a valid JSON dictionary" % path)
		return {}
	return parsed


## The focus style makes a focused button read like a hovered one. The theme's
## `focus` box has transparent edges and is drawn on top of the current state
## box; when a button is focused but not hovered, that state box is the opaque
## dark `normal`, whose border bleeds through. While focused, swap `normal` for
## the `hover` box so keyboard/controller selection looks identical to a mouse
## hover.
func wire_menu_button(button: Button) -> void:
	button.focus_entered.connect(func() -> void:
		button.add_theme_stylebox_override("normal", button.get_theme_stylebox("hover")))
	button.focus_exited.connect(func() -> void:
		button.remove_theme_stylebox_override("normal"))


func animate_menu_entrance(panel: Control, offset: float = 24.0, duration: float = 0.25) -> void:
	panel.modulate.a = 0.0
	var tween: Tween = panel.create_tween().set_parallel(true)
	tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(panel, "modulate:a", 1.0, duration)
	tween.tween_property(panel, "position:y", panel.position.y, duration)\
		.from(panel.position.y + offset)
