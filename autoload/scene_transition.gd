extends CanvasLayer
## Fades between scenes even while the game is paused.

const LOADING_SCREEN_SCENE: PackedScene = preload("res://src/ui/loading_screen.tscn")
## Keeps the loading screen from flashing during fast loads.
const MIN_LOADING_SCREEN_MS: int = 500

var _rect: ColorRect
var _loading_screen: LoadingScreen
var _busy := false


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rect = ColorRect.new()
	_rect.color = Color(0, 0, 0, 0)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_rect)
	_loading_screen = LOADING_SCREEN_SCENE.instantiate()
	_loading_screen.visible = false
	add_child(_loading_screen)


func change_scene_to_file(path: String, fade_in := true, duration := 0.25) -> void:
	if _busy:
		return
	await _fade_out(duration)
	get_tree().change_scene_to_file(path)
	await _fade_in(fade_in, duration)


func change_scene_to_packed(scene: PackedScene, fade_in := true, duration := 0.25) -> void:
	if _busy:
		return
	await _fade_out(duration)
	get_tree().change_scene_to_packed(scene)
	await _fade_in(fade_in, duration)


## Pass fade_in = false if the new scene plays its own fade.
func change_scene_with_loading(path: String, message: String = "Loading...",
		fade_in := true, duration := 0.25) -> void:
	if _busy:
		return
	await _fade_out(duration)
	_loading_screen.set_message(message)
	_loading_screen.set_progress(0.0)
	_loading_screen.visible = true
	var shown_at: int = Time.get_ticks_msec()
	ResourceLoader.load_threaded_request(path)
	var progress: Array = []
	while true:
		var status: ResourceLoader.ThreadLoadStatus = (
				ResourceLoader.load_threaded_get_status(path, progress))
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_loading_screen.set_progress(progress[0])
			await get_tree().process_frame
		elif status == ResourceLoader.THREAD_LOAD_LOADED:
			break
		else:
			push_error("SceneTransition: threaded load of '%s' failed (status %d)"
					% [path, status])
			_loading_screen.visible = false
			get_tree().change_scene_to_file(path)
			await _fade_in(fade_in, duration)
			return
	_loading_screen.set_progress(1.0)
	while Time.get_ticks_msec() - shown_at < MIN_LOADING_SCREEN_MS:
		await get_tree().process_frame
	get_tree().change_scene_to_packed(ResourceLoader.load_threaded_get(path))
	# Let the dungeon generate behind the loading screen.
	await get_tree().process_frame
	_loading_screen.visible = false
	await _fade_in(fade_in, duration)


func _fade_out(duration: float) -> void:
	_busy = true
	_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var tween := create_tween()
	tween.tween_property(_rect, "color:a", 1.0, duration)
	await tween.finished


func _fade_in(fade_in: bool, duration: float) -> void:
	if fade_in:
		var tween := create_tween()
		tween.tween_property(_rect, "color:a", 0.0, duration)
		await tween.finished
	else:
		_rect.color.a = 0.0
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false
