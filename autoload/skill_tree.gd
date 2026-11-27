extends Node
## Stores passive skill unlocks across scenes.

signal skills_changed()
signal open_requested()

const SKILLS_CONFIG_PATH: String = "res://data/skills.json"
## The skill tree shows its columns in this order.
const BRANCH_NAMES: Dictionary[String, String] = {
	"offense": "Offense",
	"defense": "Defense",
	"mobility": "Mobility",
}

var _defs: Dictionary[String, Skill] = {}
var _unlocked: Dictionary[String, bool] = {}


func _ready() -> void:
	_load_defs()


## Returns definitions in the order they appear in skills.json.
func skill_definitions() -> Array[Skill]:
	var defs: Array[Skill] = []
	for id: String in _defs:
		defs.append(_defs[id])
	return defs


func get_skill(id: String) -> Skill:
	if not _defs.has(id):
		push_warning("Unknown skill id: " + id)
		return null
	return _defs[id]


func is_unlocked(id: String) -> bool:
	return _unlocked.has(id)


func unlocked_ids() -> Array:
	return _unlocked.keys()


## Restores skill IDs already checked by SaveGame.
func restore_unlocks(ids: Array) -> void:
	_unlocked.clear()
	for id: String in ids:
		_unlocked[id] = true
	skills_changed.emit()


func can_unlock(id: String) -> bool:
	var skill: Skill = get_skill(id)
	if skill == null or is_unlocked(id):
		return false
	if not skill.requires.is_empty() and not is_unlocked(skill.requires):
		return false
	return Globals.player_gold_amount >= skill.cost


func unlock(id: String) -> bool:
	if not can_unlock(id):
		return false
	Globals.player_gold_amount -= _defs[id].cost
	_unlocked[id] = true
	skills_changed.emit()
	return true


func spent_gold() -> int:
	var total: int = 0
	for id: String in _unlocked:
		total += _defs[id].cost
	return total


## The gold cap can limit the refund.
func reset() -> void:
	Globals.player_gold_amount += spent_gold()
	_unlocked.clear()
	skills_changed.emit()


func bonus(key: String) -> int:
	var total: int = 0
	for id: String in _unlocked:
		total += int(_defs[id].bonuses.get(key, 0))
	return total


## Return immediately so the dialogue can end before the skill window opens.
func request_open() -> void:
	open_requested.emit()


func _load_defs() -> void:
	var raw: Dictionary = Utils.load_data_json(SKILLS_CONFIG_PATH)
	for id: String in raw:
		var skill: Skill = _make_skill(id, raw[id])
		if skill != null:
			_defs[id] = skill
	# Removing a skill can leave other skills without a prerequisite.
	var dropped_any: bool = true
	while dropped_any:
		dropped_any = false
		for id: String in _defs.keys():
			var requires: String = _defs[id].requires
			if not requires.is_empty() and not _defs.has(requires):
				push_warning("Skill '%s' requires unknown skill '%s', dropping" % [id, requires])
				_defs.erase(id)
				dropped_any = true


func _make_skill(id: String, data: Dictionary) -> Skill:
	var branch: String = str(data.get("branch", ""))
	if not BRANCH_NAMES.has(branch):
		push_warning("Skill '%s' has unknown branch '%s', skipping" % [id, branch])
		return null
	var skill: Skill = Skill.new()
	skill.id = id
	skill.name = str(data.get("name", id))
	skill.branch = branch
	skill.cost = int(data.get("cost", 0))
	skill.requires = str(data.get("requires", ""))
	var raw_bonuses: Dictionary = data.get("bonuses", {})
	for key: String in raw_bonuses:
		skill.bonuses[key] = int(raw_bonuses[key])
	return skill
