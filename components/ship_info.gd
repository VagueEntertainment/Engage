extends "res://components/frame_panel.gd"

## Legacy ShipInfoSmall panel: the selected ship's 75-frame illustration over black inside the frame brackets.
## After a 1 second pause the frames play in a loop at 100 ms per frame.

const ShipArt = preload("res://components/ship_art.gd")
const FRAME_COUNT := 75
const START_DELAY := 1.0
const FRAME_SECONDS := 0.1
static var _frames_cache := {}

var _art: TextureRect
var _ship := ""
var _race := "aquarian"
var _frame := 1
var _elapsed := 0.0
var _started := false

func _init() -> void:
	pad_h = 8.0
	pad_v = 6.0
	inset = 0.2

func _ready() -> void:
	_build()
	super._ready()
	_show()
	set_process(true)

func _build() -> void:
	var back := ColorRect.new()
	back.name = "Back"
	back.color = Color.BLACK
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	_art = TextureRect.new()
	_art.name = "Art"
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_art.custom_minimum_size = Vector2(224, 126)
	add_child(_art)

## Shows and animates a ship's illustration: "carrier", "support", "destroyer1", "destroyer2", "scout1" or "scout2".
func set_ship(ship:String, race:String = "aquarian") -> void:
	var r = "gormok" if race == "gormok" else "aquarian"
	if ship == _ship and r == _race:
		return
	_ship = ship
	_race = r
	_frame = 1
	_elapsed = 0.0
	if _art != null:
		_show()
	set_process(true)

func _frames_for(ship:String, race:String) -> Array:
	var key = race + "/" + ship
	if !_frames_cache.has(key):
		var list := []
		if ShipArt.FOLDERS.has(ship):
			for i in range(1, FRAME_COUNT + 1):
				list.append(load(ShipArt.info_path(race, ship, i)))
		_frames_cache[key] = list
	return _frames_cache[key]

func _show() -> void:
	if _art == null:
		return
	var frames = _frames_for(_ship, _race) if _ship != "" else []
	if frames.is_empty():
		_art.texture = null
		_art.hide()
		return
	_art.texture = frames[(_frame - 1) % frames.size()]
	_art.show()

func _process(delta:float) -> void:
	if _ship == "" or _art == null:
		return
	_elapsed += delta
	if !_started:
		if _elapsed < START_DELAY:
			return
		_elapsed -= START_DELAY
		_started = true
	if _frames_for(_ship, _race).is_empty():
		set_process(false)
		return
	var changed := false
	while _elapsed >= FRAME_SECONDS:
		_elapsed -= FRAME_SECONDS
		_frame = _frame % FRAME_COUNT + 1
		changed = true
	if changed:
		_show()
