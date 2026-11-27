class_name Accessory
extends Item

## Flat stat bonuses, e.g. {"damage": 1, "armor": 2}.
@export var bonuses: Dictionary = {}


func _stats_text(compared_to: Item = null) -> String:
	var equipped: Accessory = compared_to as Accessory
	var lines: PackedStringArray = PackedStringArray()
	var stat_names: Array[String] = []
	for stat: String in bonuses:
		stat_names.append(stat)
	if equipped != null:
		for stat: String in equipped.bonuses:
			if not stat_names.has(stat):
				stat_names.append(stat)

	for stat: String in stat_names:
		var value: int = int(bonuses.get(stat, 0))
		var line: String = "%s: +%d" % [stat.capitalize(), value]
		if equipped != null:
			line += _comparison_suffix(value - int(equipped.bonuses.get(stat, 0)))
		lines.append(line)
	return "\n".join(lines)
