class_name MeleeAnimation
extends RefCounted
## Sample the imported clip on the combat clock and reverse the sweep for follow-up attacks.

var player: AnimationPlayer
var clip: StringName
var strike_start: float = 0.2
var strike_end: float = 0.4
var settle_end: float = 1.1
var _last_sample_time: float = 0.0
var _windup_from: float = 0.0


func begin(continuing: bool = false) -> void:
	_windup_from = _last_sample_time if continuing else 0.0
	if player != null and player.has_animation(clip):
		player.play(clip, 0.0)
		player.pause()


func sample(elapsed: float, windup: float, active_time: float,
		recovery: float, reverse: bool) -> void:
	if player == null or not player.has_animation(clip):
		return
	var sweep_from: float = strike_end if reverse else strike_start
	var sweep_to: float = strike_start if reverse else strike_end
	var active_end: float = windup + active_time
	var time: float
	if elapsed < windup:
		time = lerpf(_windup_from, sweep_from, elapsed / windup)
	elif elapsed < active_end:
		time = lerpf(sweep_from, sweep_to, (elapsed - windup) / active_time)
	else:
		var progress: float = clampf((elapsed - active_end) / recovery, 0.0, 1.0)
		time = lerpf(sweep_to, 0.0 if reverse else settle_end, progress)
	_last_sample_time = time
	player.seek(time, true)
