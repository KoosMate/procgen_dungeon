class_name Hurtbox
extends Area3D
## Forward incoming hits to the owning body.

signal hit_received(hit: HitData)


func take_hit(hit: HitData) -> void:
	hit_received.emit(hit)
