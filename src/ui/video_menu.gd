extends SettingsMenu

@onready var fullscreen_button: CheckButton = %FullscreenButton
@onready var quality_button: OptionButton = %QualityButton
@onready var unsaved_popup: PopupPanel = %UnsavedPopUp
@onready var save_button: Button = %SaveButton


var quality_preset: String
var fullscreen: bool

var has_unsaved_changes: bool = false:
	set(value):
		has_unsaved_changes = value
		if save_button != null:
			save_button.disabled = not value

func _ready() -> void:
	super()
	for preset: String in ProfileSettings.SUPPORTED_QUALITY_PRESETS:
		quality_button.add_item(preset)

	quality_preset = ProfileSettings.quality_preset
	quality_button.select(ProfileSettings.SUPPORTED_QUALITY_PRESETS.find(quality_preset))
	fullscreen = ProfileSettings.fullscreen
	fullscreen_button.set_pressed_no_signal(fullscreen)
	_update_fullscreen_button_text()

	Utils.animate_menu_entrance($MarginContainer)
	for button: Button in [fullscreen_button, quality_button, %BackButton, save_button]:
		button.mouse_entered.connect(button.grab_focus)
		Utils.wire_menu_button(button)
	save_button.disabled = not has_unsaved_changes
	fullscreen_button.grab_focus()


## Restore live previews even when Escape bypasses Back.
func _exit_tree() -> void:
	if has_unsaved_changes:
		_restore_saved_video_settings()


func _restore_saved_video_settings() -> void:
	if fullscreen != ProfileSettings.fullscreen:
		ProfileSettings.apply_video_settings(
			ProfileSettings.resolution, ProfileSettings.fullscreen)
	if quality_preset != ProfileSettings.quality_preset:
		ProfileSettings.apply_quality_preset()


func _on_quality_button_item_selected(index: int) -> void:
	quality_preset = ProfileSettings.SUPPORTED_QUALITY_PRESETS[index]
	ProfileSettings.apply_quality_preset(quality_preset)
	_update_unsaved_changes()


func _on_fullscreen_button_toggled(toggled_on: bool) -> void:
	fullscreen = toggled_on
	_update_fullscreen_button_text()
	ProfileSettings.apply_video_settings(ProfileSettings.resolution, fullscreen)
	_update_unsaved_changes()


func _update_fullscreen_button_text() -> void:
	fullscreen_button.text = "On" if fullscreen else "Off"


func _update_unsaved_changes() -> void:
	has_unsaved_changes = (
		quality_preset != ProfileSettings.quality_preset
		or fullscreen != ProfileSettings.fullscreen)


func _on_back_button_pressed() -> void:
	# Keep one waiter for the unsaved-changes prompt.
	if unsaved_popup.visible:
		return
	if has_unsaved_changes:
		unsaved_popup.show()
		await unsaved_popup.close_requested
		unsaved_popup.hide()
		_restore_saved_video_settings()
		has_unsaved_changes = false
	_navigate(OPTIONS_MENU_SCENE)


func _apply_and_save() -> void:
	has_unsaved_changes = false
	ProfileSettings.quality_preset = quality_preset
	ProfileSettings.fullscreen = fullscreen
	ProfileSettings.save_settings()


func _on_save_button_pressed() -> void:
	if unsaved_popup.visible:
		return
	_apply_and_save()


func _on_unsaved_pop_up_yes_pressed() -> void:
	# Restore the underlying controls before updating the Save button.
	unsaved_popup.hide()
	_apply_and_save()

	_navigate(OPTIONS_MENU_SCENE)
