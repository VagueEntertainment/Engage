extends TextureRect

## Legacy star field zoom (Background.qml): after 1 second, show frames 1 to 45 once at 45 ms per frame, then hold
## the last frame.

const FRAME_COUNT := 45
const START_DELAY := 1.0
const FRAME_SECONDS := 0.045

var _frames_cache := []
var _frame := 1
var _elapsed := -START_DELAY

func _ready() -> void:
	texture = _frames()[0]
	set_process(true)

func _frames() -> Array:
	if _frames_cache.is_empty():
		for i in range(1, FRAME_COUNT + 1):
			_frames_cache.append(load("res://assets/img/backgrounds/star1/%04d.png" % i))
	return _frames_cache

func _process(delta:float) -> void:
	_elapsed += delta
	if _elapsed < 0.0:
		return
	while _elapsed >= FRAME_SECONDS:
		_elapsed -= FRAME_SECONDS
		if _frame >= FRAME_COUNT:
			set_process(false)
			return
		_frame += 1
		texture = _frames()[_frame - 1]
