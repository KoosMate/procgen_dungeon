extends "res://src/ui/pausable_windows/pausable_window.gd"

@onready var pause_control: PauseMenuControl = $PauseControl


## Handle the pause event once, even if other inputs arrive in the same frame.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		# Dismiss the topmost popup before handling the pause menu.
		if active and pause_control.close_confirmation_popup():
			get_viewport().set_input_as_handled()
			return
		if active and pause_control.close_submenu():
			return
		self.toggle_window()
