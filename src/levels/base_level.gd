extends Node
class_name BaseLevel

@export var location_name: String = "Unknown Location"
@export var player: CharacterBody3D

@onready var anim_player: AnimationPlayer = $AnimationPlayer


func _ready() -> void:
	# Load these effects before gameplay needs them.
	Fireball.prepare_resources()
	GoldPickup.prepare_resources()
	MaterialPickup.prepare_resources()
	anim_player.play("fade_from_black")
