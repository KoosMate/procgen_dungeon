class_name Weapon
extends Item

@export var damage: int = 0
@export var attack_speed: float = 1.0
@export var armor_pierce: int = 0


func _stats_text(compared_to: Item = null) -> String:
	var equipped: Weapon = compared_to as Weapon
	if equipped == null:
		return "Damage: %d\nAttack speed: %.1f\nArmor pierce: %d" \
				% [damage, attack_speed, armor_pierce]
	return "Damage: %d%s\nAttack speed: %.1f%s\nArmor pierce: %d%s" % [
		damage, _comparison_suffix(damage - equipped.damage),
		attack_speed, _comparison_suffix(attack_speed - equipped.attack_speed, 1),
		armor_pierce, _comparison_suffix(armor_pierce - equipped.armor_pierce),
	]
