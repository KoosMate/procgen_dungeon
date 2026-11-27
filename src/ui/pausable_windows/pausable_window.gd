class_name PauseableWindow
extends CanvasLayer
## Only one window can hold the global pause lock.

@export var toggle_action: StringName
@export var opening_source: NodePath

@onready var pause_menu_control: Control = $PauseControl

var active: bool = false
var closes_on_pause_action: bool = true


func _ready() -> void:
	pause_menu_control.visible = false
	if not opening_source.is_empty():
		get_node(opening_source).connect("open_requested", _on_open_requested)


# Consume Esc so closing a window does not open the pause menu.
func _input(event: InputEvent) -> void:
	if not toggle_action.is_empty() and event.is_action_pressed(toggle_action):
		toggle_window()
		return
	if not active or not closes_on_pause_action:
		return
	if not event.is_action_pressed("pause"):
		return
	get_viewport().set_input_as_handled()
	unpause_game()


func toggle_window() -> void:
	if active:
		unpause_game()
	else:
		pause_game()


func pause_game() -> void:
	if Globals.pause_menu_active:
		return

	active = true
	pause_menu_control.visible = true
	Globals.pause_menu_active = true
	get_tree().paused = true

	for child: Node in pause_menu_control.get_children():
		if child is Control and not child is ColorRect:
			Utils.animate_menu_entrance(child, 16.0, 0.18)
	var first_focus: Control = pause_menu_control.find_next_valid_focus()
	if first_focus:
		first_focus.grab_focus()


# Only the active window may release the global pause lock.
func unpause_game() -> void:
	if not active:
		return
	active = false
	pause_menu_control.visible = false
	Globals.pause_menu_active = false
	get_tree().paused = false


func _on_open_requested() -> void:
	# Dialogue releases its pause lock when the balloon exits.
	while Globals.pause_menu_active:
		await get_tree().process_frame
	pause_game()
