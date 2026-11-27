extends Node
## Saves player settings and uses defaults when they cannot be loaded.

const SETTINGS_PATH: String = "user://profile_settings.json"
const SUPPORTED_REFRESH_RATES: Array[int] = [60, 75, 90, 120, 144]
const SUPPORTED_RESOLUTIONS: Array[Vector2i] = [
	Vector2i(854, 480),
	Vector2i(1280, 720),
	Vector2i(1920, 1080),
]
const DEFAULT_RESOLUTION: Vector2i = Vector2i(1280, 720)
const SUPPORTED_QUALITY_PRESETS: Array[String] = ["Low", "Medium", "High"]
const DEFAULT_QUALITY_PRESET: String = "Medium"
## All levels share this resource, so effects update in the current level.
const WORLD_ENVIRONMENT: Environment = preload("res://src/levels/world_env.tres")
## Limits UI zoom so menus still fit at 480p.
const MAX_WINDOWED_UI_SCALE: float = 1.4
const DEFAULT_SETTINGS: Dictionary = {
	"Controls": {},
	"Video": {
		"Fullscreen": false,
		# Use the monitor's refresh rate when this is 0.
		"RefreshRate": 0,
		"ResolutionWidth": DEFAULT_RESOLUTION.x,
		"ResolutionHeight": DEFAULT_RESOLUTION.y,
		"Quality": DEFAULT_QUALITY_PRESET,
	},
}

var quality_preset: String = DEFAULT_QUALITY_PRESET
var refresh_rate: int
var resolution: Vector2i = DEFAULT_RESOLUTION
var fullscreen: bool = false
var _active_resolution: Vector2i = DEFAULT_RESOLUTION
var _active_fullscreen: bool = false


func _ready() -> void:
	get_tree().root.size_changed.connect(_update_resolution_scale)


func load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		_apply(DEFAULT_SETTINGS)
		save_settings()
		return

	var loaded: Dictionary = Utils.load_data_json(SETTINGS_PATH)
	_apply(DEFAULT_SETTINGS if loaded.is_empty() else loaded)


func save_settings() -> void:
	var settings: Dictionary = {
		"Controls": {},
		"Video": {
			"Fullscreen": fullscreen,
			"RefreshRate": refresh_rate,
			"ResolutionWidth": resolution.x,
			"ResolutionHeight": resolution.y,
			"Quality": quality_preset,
		},
	}
	Utils.save_data_json(settings, SETTINGS_PATH)


func apply_refresh_rate() -> void:
	Engine.physics_ticks_per_second = refresh_rate
	Engine.max_fps = refresh_rate


## A preview applies immediately without saving the preset.
func apply_quality_preset(preview: String = "") -> void:
	var preset: String = preview if preview in SUPPORTED_QUALITY_PRESETS else quality_preset
	var root_window: Window = get_tree().root
	var env: Environment = WORLD_ENVIRONMENT
	root_window.use_taa = false
	match preset:
		"Low":
			root_window.use_debanding = false
			root_window.msaa_3d = Viewport.MSAA_DISABLED
			root_window.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
			root_window.positional_shadow_atlas_size = 2048
			RenderingServer.directional_shadow_atlas_set_size(2048, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(
					RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW)
			RenderingServer.positional_soft_shadow_filter_set_quality(
					RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW)
			env.ssao_enabled = false
			env.glow_enabled = false
			env.ssil_enabled = false
		"Medium":
			root_window.use_debanding = true
			root_window.msaa_3d = Viewport.MSAA_2X
			root_window.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			root_window.positional_shadow_atlas_size = 4096
			RenderingServer.directional_shadow_atlas_set_size(4096, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(
					RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
			RenderingServer.positional_soft_shadow_filter_set_quality(
					RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
			env.ssao_enabled = true
			env.glow_enabled = true
			env.ssil_enabled = false
		"High":
			root_window.use_debanding = true
			root_window.msaa_3d = Viewport.MSAA_4X
			root_window.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			root_window.positional_shadow_atlas_size = 4096
			RenderingServer.directional_shadow_atlas_set_size(4096, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(
					RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
			RenderingServer.positional_soft_shadow_filter_set_quality(
					RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
			env.ssao_enabled = true
			env.glow_enabled = true
			env.ssil_enabled = true


## In fullscreen, the chosen resolution scales the 3D view inside the display size.
func apply_video_settings(target_resolution: Vector2i, use_fullscreen: bool) -> void:
	var root_window: Window = get_tree().root
	_active_resolution = target_resolution
	_active_fullscreen = use_fullscreen
	root_window.content_scale_size = DEFAULT_RESOLUTION
	if use_fullscreen:
		if root_window.mode != Window.MODE_EXCLUSIVE_FULLSCREEN:
			root_window.mode = Window.MODE_EXCLUSIVE_FULLSCREEN
	else:
		if root_window.mode != Window.MODE_WINDOWED:
			root_window.mode = Window.MODE_WINDOWED
		root_window.size = target_resolution
		root_window.move_to_center()
	_update_resolution_scale()


func _update_resolution_scale() -> void:
	var root_window: Window = get_tree().root
	var output_size: Vector2i = root_window.size
	if output_size.x <= 0 or output_size.y <= 0:
		root_window.scaling_3d_scale = 1.0
		root_window.content_scale_factor = 1.0
		return
	var width_scale: float = float(_active_resolution.x) / float(output_size.x)
	var height_scale: float = float(_active_resolution.y) / float(output_size.y)
	root_window.scaling_3d_scale = minf(width_scale, height_scale)

	# Boost the UI in small windows to keep text readable.
	if _active_fullscreen:
		root_window.content_scale_factor = 1.0
	else:
		var windowed_ui_scale: float = (
			float(DEFAULT_RESOLUTION.y) / float(output_size.y))
		root_window.content_scale_factor = clampf(
			windowed_ui_scale, 1.0, MAX_WINDOWED_UI_SCALE)


func _apply(settings: Dictionary) -> void:
	var video: Dictionary = settings.get("Video", DEFAULT_SETTINGS["Video"])
	fullscreen = bool(video.get("Fullscreen", false))
	refresh_rate = int(video.get("RefreshRate", 0))
	if refresh_rate not in SUPPORTED_REFRESH_RATES:
		refresh_rate = _detect_refresh_rate()
	resolution = Vector2i(
		int(video.get("ResolutionWidth", DEFAULT_RESOLUTION.x)),
		int(video.get("ResolutionHeight", DEFAULT_RESOLUTION.y)))
	if resolution not in SUPPORTED_RESOLUTIONS:
		resolution = DEFAULT_RESOLUTION
	quality_preset = str(video.get("Quality", DEFAULT_QUALITY_PRESET))
	if quality_preset not in SUPPORTED_QUALITY_PRESETS:
		quality_preset = DEFAULT_QUALITY_PRESET
	apply_refresh_rate()
	apply_video_settings(resolution, fullscreen)
	apply_quality_preset()


func _detect_refresh_rate() -> int:
	var screen_rate: float = DisplayServer.screen_get_refresh_rate()
	if screen_rate <= 0.0:  # -1 when the display server can't tell
		return SUPPORTED_REFRESH_RATES[0]
	var nearest: int = SUPPORTED_REFRESH_RATES[0]
	for rate: int in SUPPORTED_REFRESH_RATES:
		if absf(screen_rate - rate) < absf(screen_rate - nearest):
			nearest = rate
	return nearest
