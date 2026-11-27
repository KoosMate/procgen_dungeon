class_name Skill
extends Resource
## Static definition of one passive skill of the Town Wizard's skill tree.
## Instances are parsed from res://data/skills.json by the SkillTree autoload.

## Human-readable names of the stat keys used in [member bonuses].
const BONUS_NAMES: Dictionary[String, String] = {
	"damage": "Damage",
	"bleed_damage": "Bleed Damage",
	"armor": "Armor",
	"speed": "Speed",
	"dodge_charges": "Dodge Charge",
}

@export var id: String = ""
@export var name: String = ""
## Column of the skill tree the skill belongs to; see SkillTree.BRANCH_NAMES.
@export var branch: String = ""
## Gold cost to unlock.
@export var cost: int = 0
## Id of the prerequisite skill; empty means a branch root.
@export var requires: String = ""
## Flat stat bonuses granted while unlocked, e.g. {"damage": 2}. Keys follow
## Accessory.bonuses ("damage", "armor") plus the combat and movement hooks
## listed in BONUS_NAMES.
@export var bonuses: Dictionary[String, int] = {}


func tooltip() -> String:
	var text: String = RichTooltip.title(name)
	var lines: PackedStringArray = _bonus_lines()
	if not lines.is_empty():
		text += "\n\n" + "\n".join(lines)
	return text


## The bonuses on one line ("+2 Damage  +1 Armor"), for listings that show
## what a skill grants without opening its tooltip. Empty if it grants none.
func bonus_summary() -> String:
	return "   ".join(_bonus_lines())


func _bonus_lines() -> PackedStringArray:
	var lines: PackedStringArray = []
	for key: String in bonuses:
		lines.append("+%d %s" % [bonuses[key], BONUS_NAMES.get(key, key.capitalize())])
	return lines
