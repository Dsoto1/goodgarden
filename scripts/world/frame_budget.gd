extends RefCounted
## Adjust only the world, never the canvas that carries letters and games.
## Two slow windows to step down, eight fast ones to climb back. A single
## shader compile, loading screen or suspended tab shouldn't change quality.

const WINDOW_SECONDS := 1.0
const RECOVER_WINDOWS := 8
var level := 0
var _elapsed := 0.0
var _frames := 0
var _streak := 0


func reset_samples() -> void:
	_elapsed = 0.0
	_frames = 0
	_streak = 0


func sample(delta: float) -> bool:
	if delta <= 0.0 or delta > 1.0:
		reset_samples()
		return false
	_elapsed += delta
	_frames += 1
	if _elapsed < WINDOW_SECONDS:
		return false
	var fps := _frames / _elapsed
	_frames = 0
	_elapsed = 0.0
	var slow := 26.0 if level == 0 else 21.0
	if level < 2 and fps < slow:
		_streak = maxi(_streak, 0) + 1
	elif level > 0 and fps > 42.0:
		_streak = mini(_streak, 0) - 1
	else:
		_streak = 0
	if _streak >= 2 or _streak <= -RECOVER_WINDOWS:
		level += 1 if _streak > 0 else -1
		_streak = 0
		return true
	return false
