extends PauseableWindow
@onready var stay_button: Button = $PauseControl/Card/Content/Rows/Buttons/StayButton
@onready var return_button: Button = $PauseControl/Card/Content/Rows/Buttons/ReturnButton


func _ready() -> void:
	stay_button.pressed.connect(unpause_game)
	return_button.pressed.connect(_return_to_hub)
	for button: Button in [stay_button, return_button]:
		button.mouse_entered.connect(button.grab_focus)
	super._ready()


func pause_game() -> void:
	super.pause_game()
	if active:
		stay_button.grab_focus()


func _return_to_hub() -> void:
	if not SaveGame.return_from_dungeon():
		$PauseControl/Card/Content/Rows/Description.text = "Save failed. Your run is still active. Check disk space and try again."
		return
	unpause_game()
	SceneTransition.change_scene_with_loading("res://src/levels/hub_world.tscn", "Returning to Town...", false)
