class_name Armor
extends Item

@export var armor: int = 0


func _stats_text(compared_to: Item = null) -> String:
	var equipped: Armor = compared_to as Armor
	if equipped == null:
		return "Armor: %d" % armor
	return "Armor: %d%s" % [armor, _comparison_suffix(armor - equipped.armor)]
