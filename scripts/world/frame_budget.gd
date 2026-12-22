extends RefCounted
## Adjust only the world, never the canvas that carries letters and games.
## Two slow windows to step down, many fast ones to climb back. A single
## shader compile, loading screen or suspended tab shouldn't change quality.

const WINDOW_SECONDS := 1.0
const RECOVER_WINDOWS := 8
var level := 0
var _elapsed := 0.0
var _frames := 0
var _streak := 0
## After a climb that didn't last, wait three times as long for the next one:
## the shadows shouldn't come and go all afternoon.
var _patience := 1
var _climbed := false


func reset_samples() -> void:
	_elapsed = 0.0
	_frames = 0
	_streak = 0


## `open_air`: a small room is easy to draw and says nothing about the valley,
## so indoors the count toward a climb waits.
func sample(delta: float, open_air := true) -> bool:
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
	var slow := 28.0 if level == 0 else 25.0
	if level < 2 and fps < slow:
		_streak = maxi(_streak, 0) + 1
	elif not open_air:
		_streak = mini(_streak, 0)
	elif level > 0 and fps > 42.0:
		_streak = mini(_streak, 0) - 1
	else:
		_streak = 0
	if _streak >= 2:
		level += 1
		if _climbed:
			_patience *= 3
		_climbed = false
	elif _streak <= -RECOVER_WINDOWS * _patience:
		level -= 1
		_climbed = true
	else:
		return false
	_streak = 0
	return true
