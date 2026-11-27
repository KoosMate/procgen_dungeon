extends CanvasLayer
@onready var banner: CenterContainer = $Banner
@onready var objective: Label = $Banner/Panel/Objective


func _ready() -> void:
	Globals.pause_menu_active_changed.connect(_on_pause_changed)
	_on_pause_changed(Globals.pause_menu_active)


func show_enemies(remaining: int) -> void:
	match remaining:
		0:
			objective.text = "Opening the boss room…"
		1:
			objective.text = "Defeat 1 more enemy to unlock the boss room."
		_:
			objective.text = "Defeat %d more enemies to unlock the boss room." % remaining


func show_boss() -> void:
	objective.text = "Boss room unlocked. Defeat the Golem."


func show_victory() -> void:
	objective.text = "Dungeon complete. Return to town."


func _on_pause_changed(active: bool) -> void:
	banner.visible = not active
