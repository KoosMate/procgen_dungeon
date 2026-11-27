class_name HitFlash
extends Node
## Colors the body's meshes and blinks during hit invulnerability.

const FLASH_MATERIAL: StandardMaterial3D = preload("res://src/combat/flash_material.tres")
const HEAL_MATERIAL: StandardMaterial3D = preload("res://src/combat/heal_flash_material.tres")
const FLASH_TIME: float = 0.08

var _meshes: Array[Node] = []
var _tween: Tween
var _overlay_material: StandardMaterial3D = FLASH_MATERIAL
## Restore overlays that were present before the flash.
var _previous_overlays: Dictionary[MeshInstance3D, Material] = {}


func _ready() -> void:
	_meshes = get_parent().find_children("*", "MeshInstance3D", true, false)


## Run the flash tween even while the game is paused.
func flash(duration: float = FLASH_TIME, material: StandardMaterial3D = FLASH_MATERIAL) -> void:
	_reset_flash(material)
	_set_overlay(true)
	_tween = create_tween()
	_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween.tween_interval(duration)
	_tween.tween_callback(_set_overlay.bind(false))


func blink(duration: float, interval: float = 0.1) -> void:
	_reset_flash(FLASH_MATERIAL)
	_tween = create_tween().set_loops(maxi(1, ceili(duration / (interval * 2.0))))
	_tween.tween_callback(_set_overlay.bind(true))
	_tween.tween_interval(interval)
	_tween.tween_callback(_set_overlay.bind(false))
	_tween.tween_interval(interval)


func _reset_flash(material: StandardMaterial3D) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_set_overlay(false)
	_overlay_material = material


func _set_overlay(enabled: bool) -> void:
	for node: Node in _meshes:
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh == null or not is_instance_valid(mesh):
			continue
		if enabled:
			# Keep the original overlay through repeated flashes.
			if not _is_own_overlay(mesh.material_overlay):
				_previous_overlays[mesh] = mesh.material_overlay
			mesh.material_overlay = _overlay_material
		elif _is_own_overlay(mesh.material_overlay):
			mesh.material_overlay = _previous_overlays.get(mesh) as Material


static func _is_own_overlay(material: Material) -> bool:
	return material == FLASH_MATERIAL or material == HEAL_MATERIAL
