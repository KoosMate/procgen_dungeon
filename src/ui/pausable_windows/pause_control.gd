class_name PauseMenuControl
extends Control

@export var quit_game_popup: PopupPanel
@export var quit_menu_popup: PopupPanel
@onready var pause_menu: PauseableWindow = $".."
@onready var panel_container: PanelContainer = $PanelContainer
@onready var buttons_vbox: VBoxContainer = $PanelContainer/MarginContainer/Layout/MenuColumn

var submenu: SettingsMenu = null


func _ready() -> void:
	visibility_changed.connect(_on_visibility_changed)
	GlassStyles.wire_menu_buttons(buttons_vbox)


func _on_resume_button_pressed() -> void:
	if _popup_open():
		return
	pause_menu.unpause_game()


func _on_options_button_pressed() -> void:
	if _popup_open():
		return
	_open_submenu(SettingsMenu.OPTIONS_MENU_SCENE)


func _open_submenu(scene_path: String) -> void:
	if submenu:
		submenu.queue_free()
	var scene: PackedScene = load(scene_path)
	submenu = scene.instantiate() as SettingsMenu
	submenu.embedded = true
	submenu.navigation_requested.connect(_on_submenu_navigation_requested)
	panel_container.visible = false
	add_child(submenu)


func _on_submenu_navigation_requested(scene_path: String) -> void:
	# Return to the pause buttons when embedded options asks for the main menu.
	if scene_path == SettingsMenu.MAIN_MENU_SCENE:
		close_submenu()
	else:
		_open_submenu(scene_path)


## Find confirmations in embedded menus as well as pause buttons.
func close_confirmation_popup() -> bool:
	for node: Node in find_children("*", "PopupPanel", true, false):
		var popup: PopupPanel = node as PopupPanel
		if popup.visible:
			popup.close_requested.emit()
			return true
	return false


func close_submenu() -> bool:
	if submenu == null:
		return false
	submenu.queue_free()
	submenu = null
	panel_container.visible = true
	if visible:
		var first_focus: Control = find_next_valid_focus()
		if first_focus:
			first_focus.grab_focus()
	return true


func _on_visibility_changed() -> void:
	# Close confirmations before freeing menus so their rollback handlers run.
	if not visible:
		close_confirmation_popup()
		close_submenu()


func _on_quit_to_menu_pressed() -> void:
	_confirm_exit(quit_menu_popup, "return to the main menu")


func _on_quit_game_pressed() -> void:
	_confirm_exit(quit_game_popup, "quit the game")


func _confirm_exit(popup: PopupPanel, action: String) -> void:
	if _popup_open():
		return
	popup.label_text = SaveGame.quit_message(action)
	popup.show()
	await popup.close_requested
	popup.hide()


## Guard against stacking confirmations opened with show().
func _popup_open() -> bool:
	return quit_game_popup.visible or quit_menu_popup.visible


func _on_main_menu_game_pop_up_yes_pressed() -> void:
	if not SaveGame.prepare_to_leave():
		quit_menu_popup.label_text = SaveGame.status_text + "\nExit canceled. Resolve the save error and try again."
		return
	pause_menu.unpause_game()
	SceneTransition.change_scene_to_file("res://src/ui/main_menu.tscn")


func _on_quit_game_pop_up_yes_pressed() -> void:
	SaveGame.quit_game(quit_game_popup)
