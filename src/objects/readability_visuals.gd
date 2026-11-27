class_name ReadabilityVisuals
extends Node3D
## Enemy danger lights and markers.

const DANGER_GLOW_RANGE: float = 1.5
const TARGET_RING_INNER_RADIUS: float = 0.329
const TARGET_RING_OUTER_RADIUS: float = 0.391
const ALERT_COLOR: Color = Color(1.0, 0.83, 0.18, 1.0)
const QUESTION_COLOR: Color = Color(0.72, 0.88, 1.0, 1.0)
const HEAD_MARKER_SIZE: float = 0.26
const HEAD_MARKER_POP_SCALE: float = 1.2

var head_marker_height: float = 1.0

var _target_ring: MeshInstance3D
var _danger_light: OmniLight3D
var _head_marker: Label3D
var _head_marker_tween: Tween


## Create the target ring on first use.
func set_targeted(targeted: bool) -> void:
	if targeted and _target_ring == null:
		_create_target_ring()
	if _target_ring != null:
		_target_ring.visible = targeted


func show_glow(color: Color) -> void:
	if _danger_light == null:
		_create_danger_light()
	_danger_light.light_color = color
	_danger_light.light_energy = 0.25
	_danger_light.visible = true


func update_danger_feedback(progress: float) -> void:
	if _danger_light != null and _danger_light.visible:
		var clamped_progress: float = clampf(progress, 0.0, 1.0)
		_danger_light.light_energy = lerpf(0.25, 0.6, clamped_progress * clamped_progress)


func hide_danger_feedback() -> void:
	if _danger_light != null:
		_danger_light.visible = false


func show_head_marker(mark: String, color: Color) -> void:
	if _head_marker == null:
		_create_head_marker()
	if _head_marker_tween != null and _head_marker_tween.is_valid():
		_head_marker_tween.kill()
	_head_marker.text = mark
	_head_marker.modulate = color
	_head_marker.scale = Vector3.ONE * 0.4
	_head_marker.visible = true
	_head_marker_tween = _head_marker.create_tween()
	_head_marker_tween.tween_property(
		_head_marker, "scale", Vector3.ONE * HEAD_MARKER_POP_SCALE, 0.12
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_head_marker_tween.tween_property(_head_marker, "scale", Vector3.ONE, 0.1)


func hide_head_marker() -> void:
	if _head_marker == null:
		return
	if _head_marker_tween != null and _head_marker_tween.is_valid():
		_head_marker_tween.kill()
	_head_marker.visible = false


func _create_target_ring() -> void:
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = TARGET_RING_INNER_RADIUS
	ring.outer_radius = TARGET_RING_OUTER_RADIUS
	ring.rings = 48
	ring.ring_segments = 8
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(1.0, 0.87, 0.48)
	ring.material = material

	_target_ring = MeshInstance3D.new()
	_target_ring.name = "TargetRing"
	_target_ring.mesh = ring
	_target_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Keep the ring above the ground-level melee telegraph.
	_target_ring.position.y = 0.045
	add_child(_target_ring)


# Keep awareness markers visible through nearby scenery.
func _create_head_marker() -> void:
	const FONT_SIZE: int = 44
	_head_marker = Label3D.new()
	_head_marker.name = "HeadMarker"
	_head_marker.outline_modulate = Color(0.08, 0.05, 0.0, 1.0)
	_head_marker.font_size = FONT_SIZE
	_head_marker.outline_size = 12
	_head_marker.pixel_size = HEAD_MARKER_SIZE / float(FONT_SIZE)
	_head_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_head_marker.no_depth_test = true
	_head_marker.shaded = false
	_head_marker.position.y = head_marker_height
	_head_marker.visible = false
	add_child(_head_marker)


func _create_danger_light() -> void:
	_danger_light = OmniLight3D.new()
	_danger_light.name = "DangerGlow"
	_danger_light.position.y = 0.45
	_danger_light.omni_range = DANGER_GLOW_RANGE
	_danger_light.omni_attenuation = 2.0
	_danger_light.shadow_enabled = false
	_danger_light.visible = false
	add_child(_danger_light)
