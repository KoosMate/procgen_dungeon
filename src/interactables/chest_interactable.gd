extends "res://src/interactables/interactable.gd"


@onready var chest: Node3D = $".."


func _ready() -> void:
	super()
	if chest.is_open:
		disable_interaction()


func interact() -> void:
	chest.open()
	disable_interaction()
