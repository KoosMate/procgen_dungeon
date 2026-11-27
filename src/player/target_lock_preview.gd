@tool
extends Node3D
## Draw an editor-only target cone and break range.

const ARC_SEGMENTS: int = 64
const ACQUISITION_COLOR: Color = Color(0.9, 0.06, 0.035, 0.14)
const ACQUISITION_EDGE_COLOR: Color = Color(1.0, 0.12, 0.07, 0.9)
const BREAK_RANGE_COLOR: Color = Color(1.0, 0.62, 0.12, 0.72)
const SURFACE_HEIGHT: float = 0.025
const LINE_HEIGHT: float = 0.035

var _preview: MeshInstance3D
var _mesh: ImmediateMesh
var _fill_material: StandardMaterial3D
var _edge_material: StandardMaterial3D
var _break_material: StandardMaterial3D
var _last_acquisition_range: float = -1.0
var _last_break_range: float = -1.0
var _last_angle: float = -1.0


func _enter_tree() -> void:
	set_process(Engine.is_editor_hint())
	if Engine.is_editor_hint():
		call_deferred("_update_preview")


func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		_update_preview()


func _update_preview() -> void:
	if not is_inside_tree():
		return
	_ensure_preview()
	var player: Node = get_parent().get_parent()
	var acquisition_range: float = float(player.get("target_lock_range"))
	var break_range: float = maxf(float(player.get("target_lock_break_range")), acquisition_range)
	var angle: float = float(player.get("target_lock_angle"))
	if (
		is_equal_approx(acquisition_range, _last_acquisition_range)
		and is_equal_approx(break_range, _last_break_range)
		and is_equal_approx(angle, _last_angle)
	):
		return
	_last_acquisition_range = acquisition_range
	_last_break_range = break_range
	_last_angle = angle
	_rebuild_mesh(acquisition_range, break_range, angle)


func _ensure_preview() -> void:
	if is_instance_valid(_preview):
		return
	_mesh = ImmediateMesh.new()
	_fill_material = _make_material(ACQUISITION_COLOR)
	_edge_material = _make_material(ACQUISITION_EDGE_COLOR)
	_break_material = _make_material(BREAK_RANGE_COLOR)

	_preview = MeshInstance3D.new()
	_preview.name = "EditorPreviewMesh"
	_preview.mesh = _mesh
	_preview.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_preview)


func _make_material(color: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.no_depth_test = true
	material.albedo_color = color
	return material


func _rebuild_mesh(acquisition_range: float, break_range: float, angle: float) -> void:
	_mesh.clear_surfaces()
	var half_angle: float = deg_to_rad(clampf(angle, 1.0, 180.0) * 0.5)

	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _fill_material)
	for index: int in range(ARC_SEGMENTS):
		var angle_from: float = lerpf(-half_angle, half_angle, float(index) / ARC_SEGMENTS)
		var angle_to: float = lerpf(-half_angle, half_angle, float(index + 1) / ARC_SEGMENTS)
		_mesh.surface_add_vertex(Vector3(0.0, SURFACE_HEIGHT, 0.0))
		_mesh.surface_add_vertex(_point_on_arc(angle_from, acquisition_range, SURFACE_HEIGHT))
		_mesh.surface_add_vertex(_point_on_arc(angle_to, acquisition_range, SURFACE_HEIGHT))
	_mesh.surface_end()

	_mesh.surface_begin(Mesh.PRIMITIVE_LINES, _edge_material)
	_add_line(Vector3(0.0, LINE_HEIGHT, 0.0), _point_on_arc(-half_angle, acquisition_range, LINE_HEIGHT))
	_add_line(Vector3(0.0, LINE_HEIGHT, 0.0), _point_on_arc(half_angle, acquisition_range, LINE_HEIGHT))
	_add_line(Vector3(0.0, LINE_HEIGHT, 0.0), Vector3.BACK * acquisition_range + Vector3.UP * LINE_HEIGHT)
	_add_arc(-half_angle, half_angle, acquisition_range, LINE_HEIGHT)
	_mesh.surface_end()

	_mesh.surface_begin(Mesh.PRIMITIVE_LINES, _break_material)
	_add_arc(-PI, PI, break_range, LINE_HEIGHT)
	_mesh.surface_end()


func _add_arc(angle_from: float, angle_to: float, radius: float, height: float) -> void:
	for index: int in range(ARC_SEGMENTS):
		var segment_start: float = lerpf(angle_from, angle_to, float(index) / ARC_SEGMENTS)
		var segment_end: float = lerpf(angle_from, angle_to, float(index + 1) / ARC_SEGMENTS)
		_add_line(
			_point_on_arc(segment_start, radius, height),
			_point_on_arc(segment_end, radius, height)
		)


func _add_line(start: Vector3, end: Vector3) -> void:
	_mesh.surface_add_vertex(start)
	_mesh.surface_add_vertex(end)


## KayKit models face local +Z.
func _point_on_arc(angle: float, radius: float, height: float) -> Vector3:
	return Vector3(sin(angle) * radius, height, cos(angle) * radius)
