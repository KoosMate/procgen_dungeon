extends "res://src/levels/base_level.gd"
## Entering town restores health and tops up potions.


func _ready() -> void:
	SaveGame.load_progress()
	SaveGame.run_active = false
	Globals.player_health = Globals.MAX_PLAYER_HEALTH
	PlayerInventory.refill_potions()
	super()
