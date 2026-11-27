class_name HitData
extends RefCounted

var damage: int = 1
## Poise damage adds to stagger buildup.
var poise_damage: float = 0.0
var armor_pierce: int = 0
## Bleed damage per second.
var bleed_damage: int = 0
var bleed_duration: float = 0.0
var knockback_strength: float = 3.0
var knockback: Vector3 = Vector3.ZERO
var source: Node3D = null
