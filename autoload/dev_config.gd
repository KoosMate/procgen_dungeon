extends Node
## Loads the git-ignored res://dev.cfg in debug builds only.
## In release builds (or when the file is absent) every accessor
## returns its default, so gameplay code can query it unconditionally.

const DEV_CFG_PATH := "res://dev.cfg"

var _cfg: ConfigFile = null


func _init() -> void:
	if not OS.is_debug_build():
		return
	var cfg := ConfigFile.new()
	if cfg.load(DEV_CFG_PATH) != OK:
		return
	_cfg = cfg


func _ready() -> void:
	if not is_active():
		return
	print("[DevConfig] %s loaded" % DEV_CFG_PATH)


func is_active() -> bool:
	return _cfg != null


func get_value(section: String, key: String, default: Variant = null) -> Variant:
	if _cfg == null:
		return default
	return _cfg.get_value(section, key, default)


func is_enabled(section: String, key: String) -> bool:
	return bool(get_value(section, key, false))


func god_mode() -> bool:
	return is_enabled("cheats", "god_mode")


## The forced dungeon seed from dev.cfg ([rng] seed), or null when each run
## should roll its own random seed. Only applies with [boot] debug_mode on.
func dungeon_seed_override() -> Variant:
	if not is_enabled("boot", "debug_mode"):
		return null
	return get_value("rng", "seed")


## Scene to boot straight into instead of the main menu,
## or "" when the normal boot flow should run.
func boot_scene_override() -> String:
	if not is_enabled("boot", "skip_menu"):
		return ""
	return str(get_value("boot", "scene", ""))
