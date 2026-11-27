extends PopupPanel

signal yes_pressed
@export var label_text: String:
	set(value):
		label_text = value
		if is_node_ready():
			%Label.text = value

var _frozen: Dictionary[Control, Dictionary] = {}
var _focus_before: Control = null


func _ready() -> void:
	%Label.text = label_text
	self.hide()
	# Use visibility changes because show() skips the popup signal.
	visibility_changed.connect(_on_visibility_changed)
	for button: Button in [%YesButton, %NoButton]:
		button.mouse_entered.connect(button.grab_focus)
		Utils.wire_menu_button(button)


func _on_visibility_changed() -> void:
	if not visible:
		_unfreeze_menu()
		return
	_center_on_viewport()
	_freeze_menu()
	# Focus No by default.
	%NoButton.grab_focus()


## Disable the controls behind the prompt even when the game is paused.
func _freeze_menu() -> void:
	if not _frozen.is_empty():
		return
	var panel: PanelContainer = _find_menu_panel()
	if panel == null:
		return
	_focus_before = panel.get_viewport().gui_get_focus_owner()

	for node: Node in panel.find_children("*", "BaseButton", true, false):
		var button: BaseButton = node as BaseButton
		if is_ancestor_of(button):
			continue  # the prompt's own buttons: it lives inside this panel
		_freeze(button, {"disabled": button.disabled})
		button.disabled = true

	for node: Node in panel.find_children("*", "Slider", true, false):
		var slider: Slider = node as Slider
		if is_ancestor_of(slider):
			continue
		_freeze(slider, {"editable": slider.editable})
		slider.editable = false


## Remove focus and mouse input so the obscured menu stays inactive.
func _freeze(control: Control, state: Dictionary) -> void:
	state["focus_mode"] = control.focus_mode
	state["mouse_filter"] = control.mouse_filter
	_frozen[control] = state
	control.focus_mode = Control.FOCUS_NONE
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _unfreeze_menu() -> void:
	for control: Control in _frozen:
		if not is_instance_valid(control):
			continue
		var state: Dictionary = _frozen[control]
		if state.has("disabled"):
			(control as BaseButton).disabled = state["disabled"]
		else:
			(control as Slider).editable = state["editable"]
		control.focus_mode = state["focus_mode"]
		control.mouse_filter = state["mouse_filter"]
	_frozen.clear()

	if is_instance_valid(_focus_before):
		_focus_before.grab_focus()
	_focus_before = null


func _center_on_viewport() -> void:
	# Reset the size before centering on the viewport.
	reset_size()
	var area: Rect2 = get_parent().get_viewport().get_visible_rect()
	position = Vector2i((area.position + (area.size - Vector2(size)) * 0.5).round())


func _find_menu_panel() -> PanelContainer:
	var node: Node = get_parent()
	while node != null:
		var panel := node as PanelContainer
		if panel != null:
			return panel
		node = node.get_parent()
	return null


func _on_yes_button_pressed() -> void:
	yes_pressed.emit()


func _on_no_button_pressed() -> void:
	close_requested.emit()
