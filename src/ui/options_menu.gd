extends SettingsMenu

@onready var menu_panel: MarginContainer = $MarginContainer
@onready var buttons_vbox: VBoxContainer = $MarginContainer/PanelContainer/MarginContainer/VBoxContainer
@onready var reset_button: Button = %ResetProgressButton
@onready var reset_popup: PopupPanel = %ResetProgressPopup
@onready var reset_status: Label = %ResetStatus


func _ready() -> void:
	super()
	reset_button.visible = not embedded
	reset_button.disabled = embedded
	Utils.animate_menu_entrance(menu_panel)
	GlassStyles.wire_menu_buttons(buttons_vbox)
	%VideoButton.grab_focus()


func _on_back_button_pressed() -> void:
	if reset_popup.visible:
		return
	_navigate(MAIN_MENU_SCENE)


func _on_video_button_pressed() -> void:
	if reset_popup.visible:
		return
	_navigate(VIDEO_MENU_SCENE)


func _on_reset_progress_pressed() -> void:
	if embedded or reset_popup.visible:
		return
	reset_popup.show()


func _on_reset_cancelled() -> void:
	reset_popup.hide()


func _on_reset_confirmed() -> void:
	if embedded or not reset_popup.visible:
		return
	reset_popup.hide()
	if SaveGame.reset_progress():
		reset_status.text = "Progress reset. Your next adventure starts fresh."
	else:
		reset_status.text = "Reset failed. Your progress was kept. Check disk space and permissions."
	reset_status.show()
