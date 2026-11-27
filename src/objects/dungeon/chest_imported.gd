extends Node3D

@onready var anim_player: AnimationPlayer = $AnimationPlayer

func play_open_anim() -> void:
	anim_player.play("open")
	
func play_close_anim() -> void:
	anim_player.play("close")
