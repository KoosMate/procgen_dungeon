extends Node
## Global game state shared across scenes.

signal player_speed_changed(new_speed: float)
signal player_health_changed(new_health: int)
signal player_gold_amount_changed(new_amount: int)
## Raised once the player's death animation finishes; the Game Over screen
## listens for it. The screen's buttons handle respawning / returning to menu.
@warning_ignore("unused_signal")
signal player_died
## Raised whenever a pause window or dialogue opens or closes. World prompts
## listen for it so they can get out of the way while a window is up.
signal pause_menu_active_changed(is_active: bool)

const MAX_PLAYER_SPEED: float = 100.0
const DEFAULT_PLAYER_SPEED: float = 3.2
const MAX_PLAYER_HEALTH: int = 100
const MAX_GOLD_AMOUNT: int = 9999

## Blocks opening a pause window while another one (or a dialogue) is active.
var pause_menu_active: bool = false:
	set(value):
		if value == pause_menu_active:
			return
		pause_menu_active = value
		pause_menu_active_changed.emit(pause_menu_active)

## Base movement speed in m/s, before the skill tree's speed bonus.
var player_speed: float = DEFAULT_PLAYER_SPEED:
	set(value):
		player_speed = clampf(value, 0.0, MAX_PLAYER_SPEED)
		player_speed_changed.emit(player_speed)

var player_health: int = MAX_PLAYER_HEALTH:
	set(value):
		if value < player_health and DevConfig.god_mode():
			return
		player_health = clampi(value, 0, MAX_PLAYER_HEALTH)
		player_health_changed.emit(player_health)

var player_gold_amount: int = 0:
	set(value):
		player_gold_amount = clampi(value, 0, MAX_GOLD_AMOUNT)
		player_gold_amount_changed.emit(player_gold_amount)
