class_name MeleeSwing
extends Node3D
## The hit sweep and its visible ribbon use the same angles.

const ANGLE_STEP: float = PI / 36.0
const BLADE_WIDTH: float = 0.16

var reach: float = 1.0
var arc_degrees: float = 150.0
var height: float = 0.4
var tint: Color = Color(0.65, 0.9, 1.0, 0.8)
var detailed_trail: bool = false
var active: bool = false

var _source: CharacterBody3D
var _hit: HitData
var _direction: Vector3
var _reverse: bool
var _previous_progress: float = 0.0
var _victims: Array[Hurtbox] = []
var _shape: BoxShape3D = BoxShape3D.new()
var _query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
var _mesh: ImmediateMesh = ImmediateMesh.new()
var _visual: MeshInstance3D
var _material: StandardMaterial3D = StandardMaterial3D.new()


func _ready() -> void:
	_query.shape = _shape
	_query.collide_with_areas = true
	_query.collide_with_bodies = false
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.vertex_color_use_as_albedo = true
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_visual = MeshInstance3D.new()
	_visual.mesh = _mesh
	_visual.material_override = _material
	_visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_visual)
	top_level = true
	# Reset the basis because the sweep vertices already use world directions.
	global_basis = Basis.IDENTITY
	clear()


func begin(source: CharacterBody3D, direction: Vector3, reverse: bool,
		hit: HitData, mask: int) -> void:
	_source = source
	_direction = direction.normalized()
	_reverse = reverse
	_hit = hit
	_query.collision_mask = mask
	_previous_progress = 0.0
	_victims.clear()
	active = true
	global_position = source.global_position + Vector3.UP * height


## Sweep skipped angles on slow ticks and count each victim once.
func advance(progress: float) -> void:
	if not active:
		return
	global_position = _source.global_position + Vector3.UP * height
	progress = clampf(progress, _previous_progress, 1.0)
	var from_angle: float = _angle(_previous_progress)
	var to_angle: float = _angle(progress)
	var steps: int = maxi(1, ceili(absf(to_angle - from_angle) / ANGLE_STEP))
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	_shape.size = Vector3(BLADE_WIDTH, 0.6, reach)
	for index: int in range(steps + 1):
		_sample(lerpf(from_angle, to_angle, float(index) / steps), space)
	_previous_progress = progress
	if detailed_trail:
		_draw_slash(maxf(0.0, progress - 0.55), progress)
	else:
		_draw_ribbon(maxf(0.0, progress - 0.35), progress, tint)


func telegraph(source: CharacterBody3D, direction: Vector3, progress: float,
		step_distance: float = 0.0) -> void:
	_direction = direction.normalized()
	_reverse = false
	global_position = source.global_position + Vector3.UP * 0.035
	_draw_telegraph(clampf(progress, 0.0, 1.0), step_distance)


func fade(amount: float) -> void:
	_visual.transparency = clampf(amount, 0.0, 1.0)


func clear() -> void:
	active = false
	_victims.clear()
	_mesh.clear_surfaces()
	if _visual != null:
		_visual.transparency = 0.0


func _angle(progress: float) -> float:
	return lerpf(0.5, -0.5, progress) * deg_to_rad(arc_degrees) * (
		-1.0 if _reverse else 1.0
	)


func _sample(angle: float, space: PhysicsDirectSpaceState3D) -> void:
	var radial: Vector3 = _direction.rotated(Vector3.UP, angle)
	_query.transform = Transform3D(
		Basis.looking_at(radial), global_position + radial * reach * 0.5
	)
	for result: Dictionary in space.intersect_shape(_query, 64):
		var victim: Hurtbox = result.collider as Hurtbox
		if victim == null or not victim.monitorable or victim in _victims:
			continue
		var shape: CollisionShape3D = victim.get_node_or_null("CollisionShape3D")
		var aim: Vector3 = shape.global_position if shape != null else victim.global_position
		if not has_clear_path(_source, global_position, aim):
			continue
		_victims.append(victim)
		var hit: HitData = HitData.new()
		hit.source = _source
		hit.damage = _hit.damage
		hit.poise_damage = _hit.poise_damage
		hit.armor_pierce = _hit.armor_pierce
		hit.bleed_damage = _hit.bleed_damage
		hit.bleed_duration = _hit.bleed_duration
		hit.knockback_strength = _hit.knockback_strength
		var push: Vector3 = aim - global_position
		push.y = 0.0
		hit.knockback = (push.normalized() if not push.is_zero_approx() else _direction) \
			* hit.knockback_strength
		victim.take_hit(hit)


static func has_clear_path(source: CollisionObject3D, from: Vector3, to: Vector3) -> bool:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		from, to, Layers.SOLID_WORLD, [source.get_rid()]
	)
	ray.hit_from_inside = true
	return source.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _draw_telegraph(progress: float, step_distance: float) -> void:
	_mesh.clear_surfaces()
	_visual.transparency = 0.0
	# Keep the reach constant while telegraph opacity builds.
	var radii: PackedFloat32Array = PackedFloat32Array([0.0, 0.18, 0.45, 0.72, 0.88, 0.95, 1.0])
	var opacity: PackedFloat32Array = PackedFloat32Array([0.0, 0.08, 0.12, 0.18, 0.4, 0.7, 0.0])
	var strength: float = smoothstep(0.0, 0.18, progress) * lerpf(0.16, 0.34, progress)
	var color: Color = tint.lerp(Color(0.65, 0.3, 0.18, tint.a), 0.55)
	for band: int in range(radii.size() - 1):
		_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for index: int in range(49):
			var fraction: float = float(index) / 48.0
			var radial: Vector3 = _direction.rotated(Vector3.UP, _angle(fraction))
			var side_fade: float = smoothstep(0.0, 0.06, fraction) \
				* smoothstep(0.0, 0.06, 1.0 - fraction)
			# Preview the attacker's forward step along the sweep.
			var origin: Vector3 = _direction * step_distance * fraction
			for edge: int in range(2):
				var ring: int = band + edge
				var radius: float = radii[ring]
				# Keep the visual variation within the collision bounds.
				var grain: float = 0.84 + 0.1 * sin(fraction * 23.0 + radius * 17.0 + progress) \
					+ 0.06 * sin(fraction * 41.0 - radius * 11.0 - progress * 0.7)
				color.a = strength * opacity[ring] * side_fade * grain
				_mesh.surface_set_color(color)
				_mesh.surface_add_vertex(origin + radial * reach * radius)
		_mesh.surface_end()


func _draw_slash(from: float, to: float) -> void:
	_mesh.clear_surfaces()
	_visual.transparency = 0.0
	if is_equal_approx(from, to):
		return
	# Keep the trail behind the blade and within its reach.
	var body: Color = tint
	body.a *= 0.55
	_add_slash_band(from, to, 0.99, 0.32, body)
	var edge: Color = tint.lerp(Color(1.0, 0.97, 0.86, tint.a), 0.8)
	_add_slash_band(from, to, 1.0, 0.045, edge)
	var streak: Color = tint.lerp(Color(1.0, 0.97, 0.86, tint.a), 0.45)
	streak.a *= 0.6
	_add_slash_band(from, lerpf(from, to, 0.88), 0.87, 0.018, streak)
	streak.a *= 0.65
	_add_slash_band(lerpf(from, to, 0.12), lerpf(from, to, 0.72), 0.75, 0.012, streak)


func _add_slash_band(from: float, to: float, radius: float,
		width: float, color: Color) -> void:
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for index: int in range(33):
		var fraction: float = float(index) / 32.0
		var radial: Vector3 = _direction.rotated(Vector3.UP, _angle(lerpf(from, to, fraction)))
		var taper: float = sin(PI * fraction)
		var edge_color: Color = color
		edge_color.a *= smoothstep(0.0, 0.45, fraction) * (1.0 - pow(fraction, 12.0))
		_mesh.surface_set_color(edge_color)
		_mesh.surface_add_vertex(radial * reach * radius)
		edge_color.a *= 0.15
		_mesh.surface_set_color(edge_color)
		_mesh.surface_add_vertex(radial * reach * (radius - width * taper))
	_mesh.surface_end()


func _draw_ribbon(from: float, to: float, color: Color) -> void:
	_mesh.clear_surfaces()
	_visual.transparency = 0.0
	if is_equal_approx(from, to):
		return
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for index: int in range(25):
		var fraction: float = float(index) / 24.0
		var radial: Vector3 = _direction.rotated(Vector3.UP, _angle(lerpf(from, to, fraction)))
		var edge_color: Color = color
		edge_color.a *= lerpf(0.1, 1.0, fraction)
		_mesh.surface_set_color(edge_color)
		_mesh.surface_add_vertex(radial * reach)
		edge_color.a *= 0.2
		_mesh.surface_set_color(edge_color)
		_mesh.surface_add_vertex(radial * reach * 0.4)
	_mesh.surface_end()
