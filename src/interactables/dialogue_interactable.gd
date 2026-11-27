extends "res://src/interactables/interactable.gd"

const BALLOON_SCENE: PackedScene = preload("res://dialogue/balloon.tscn")

@export var dialogue_res: DialogueResource
@export var dialogue_start: String = "start"


func interact() -> void:
	# The balloon runs while paused and resumes the game when it exits.
	Globals.pause_menu_active = true
	get_tree().paused = true
	var balloon = BALLOON_SCENE.instantiate()
	get_tree().current_scene.add_child(balloon)
	var potion_field: Control = get_tree().current_scene.get_node_or_null(
			^"PlayerHUD/PotionField") as Control
	if potion_field != null:
		potion_field.hide()
		balloon.tree_exiting.connect(potion_field.show)
	balloon.start(dialogue_res, dialogue_start)
