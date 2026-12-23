extends Panel

## One cell of a sea grid: empty space, an asteroid (blocked), part of a ship, a hit or a miss, and the target.
## Hit and miss markers play the legacy 75-frame animations once; the target marker loops while it shows.
## Cells fade in one after another on load (Tile.qml), a hovered cell brightens, and new markers grow in from
## double size with a fade.

signal picked(cell:int)
signal hovered(cell:int)

const EFFECT_FRAMES := 75
const EFFECT_SECONDS = {"hit": 0.01, "miss": 0.02, "target": 0.02}
const CELL_FADE_DELAY := 0.1
const CELL_FADE_STAGGER := 0.01
const CELL_FADE_SECONDS := 0.4
const MARKER_GROW_SECONDS := 0.4

static var _frames_cache := {}

var cell := 0
var blocked := false

var _shot := ""
var _shot_frame := 1
var _shot_time := 0.0
var _shot_done := false
var _target_on := false
var _target_frame := 1
var _target_time := 0.0
var _cell_tween: Tween
var _marker_tweens := {}

func _ready() -> void:
	set_process(false)
	for r in [%Hit, %Miss, %Target]:
		r.resized.connect(func(): r.pivot_offset = r.size / 2.0)

## The 75 legacy frames of an effect: "hit", "miss" or "target".
func _frames(effect:String) -> Array:
	if !_frames_cache.has(effect):
		var list := []
		for i in range(1, EFFECT_FRAMES + 1):
			list.append(load("res://assets/img/grid/%s1%04d.png" % [effect.capitalize(), i]))
		_frames_cache[effect] = list
	return _frames_cache[effect]

func load_cell(i:int, is_blocked:bool) -> void:
	cell = i
	blocked = is_blocked
	%Asteroid.visible = blocked
	_reset_marker(%Hit)
	_reset_marker(%Miss)
	_reset_marker(%Target)
	%Hit.texture = null
	%Miss.texture = null
	%Target.texture = null
	_shot = ""
	_shot_frame = 1
	_shot_time = 0.0
	_shot_done = false
	_target_on = false
	_target_frame = 1
	_target_time = 0.0
	set_process(false)
	%Hover.modulate.a = 0.0
	_fade_in()
	clear_ship()
	tooltip_text = "Asteroids: nothing sits or flies here" if blocked else ""

## Fades the cell background and border in after a short delay that grows with the cell number (Tile.qml).
func _fade_in() -> void:
	if _cell_tween != null and _cell_tween.is_valid():
		_cell_tween.kill()
	%Base.modulate.a = 0.0
	_cell_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_cell_tween.tween_interval(CELL_FADE_DELAY + cell * CELL_FADE_STAGGER)
	_cell_tween.tween_property(%Base, "modulate:a", 1.0, CELL_FADE_SECONDS)

func _kill_marker_tween(rect:TextureRect) -> void:
	if _marker_tweens.has(rect):
		var tw = _marker_tweens[rect]
		if tw != null and tw.is_valid():
			tw.kill()
		_marker_tweens.erase(rect)

func _reset_marker(rect:TextureRect) -> void:
	_kill_marker_tween(rect)
	rect.hide()
	rect.scale = Vector2.ONE
	rect.modulate.a = 1.0

## Shows a marker at double size and full transparency, then grows and fades it in over 400 ms (Tile.qml).
func _grow_marker(rect:TextureRect) -> void:
	_kill_marker_tween(rect)
	rect.pivot_offset = rect.size / 2.0
	rect.scale = Vector2(2.0, 2.0)
	rect.modulate.a = 0.0
	rect.show()
	var tw = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(rect, "scale", Vector2.ONE, MARKER_GROW_SECONDS)
	tw.parallel().tween_property(rect, "modulate:a", 1.0, MARKER_GROW_SECONDS)
	_marker_tweens[rect] = tw

## tex: the ship's texture. region: the part of tex that falls in this cell. rect: where it sits inside this cell, as
## fractions of the cell (x, y, width, height). tint: the colour to multiply the art by (for a preview).
func set_ship_slice(tex:Texture2D, region:Rect2, rect:Rect2, tint:Color = Color.WHITE) -> void:
	if blocked or tex == null or rect.size.x <= 0.0 or rect.size.y <= 0.0:
		clear_ship()
		return
	var atlas := AtlasTexture.new()
	atlas.atlas = tex
	atlas.region = region
	%Ship.texture = atlas
	%Ship.anchor_left = rect.position.x
	%Ship.anchor_top = rect.position.y
	%Ship.anchor_right = rect.end.x
	%Ship.anchor_bottom = rect.end.y
	%Ship.offset_left = 0.0
	%Ship.offset_top = 0.0
	%Ship.offset_right = 0.0
	%Ship.offset_bottom = 0.0
	%Ship.modulate = tint
	%Ship.visible = true

func clear_ship() -> void:
	%Ship.hide()
	%Ship.texture = null

## result: "hit", "miss" or "". A new hit or miss plays its animation once; the last frame stays.
func set_shot(result:String) -> void:
	if result != "hit" and result != "miss":
		result = ""
	if result == _shot:
		return
	_shot = result
	_shot_frame = 1
	_shot_time = 0.0
	_shot_done = result == ""
	_reset_marker(%Hit)
	_reset_marker(%Miss)
	if result != "":
		var rect:TextureRect = %Hit if result == "hit" else %Miss
		_show_shot_frame(result, 1)
		_grow_marker(rect)
	_update_process()

func _show_shot_frame(effect:String, n:int) -> void:
	var rect:TextureRect = %Hit if effect == "hit" else %Miss
	rect.texture = _frames(effect)[clampi(n, 1, EFFECT_FRAMES) - 1]

## Target marker: loops its frames while it is on.
func set_target(on:bool) -> void:
	if on == _target_on:
		return
	_target_on = on
	if on:
		_target_frame = 1
		_target_time = 0.0
		%Target.texture = _frames("target")[0]
		_grow_marker(%Target)
	else:
		_reset_marker(%Target)
	_update_process()

func _update_process() -> void:
	set_process(_target_on or ((_shot == "hit" or _shot == "miss") and !_shot_done))

func _process(delta:float) -> void:
	if _target_on:
		_target_time += delta
		var target_step:float = EFFECT_SECONDS["target"]
		while _target_time >= target_step:
			_target_time -= target_step
			_target_frame = _target_frame % EFFECT_FRAMES + 1
			%Target.texture = _frames("target")[_target_frame - 1]
	if (_shot == "hit" or _shot == "miss") and !_shot_done:
		_shot_time += delta
		var shot_step:float = EFFECT_SECONDS[_shot]
		while _shot_time >= shot_step and !_shot_done:
			_shot_time -= shot_step
			if _shot_frame >= EFFECT_FRAMES:
				_shot_done = true
			else:
				_shot_frame += 1
				_show_shot_frame(_shot, _shot_frame)
				if _shot_frame >= EFFECT_FRAMES:
					_shot_done = true
	if !_target_on and ((_shot != "hit" and _shot != "miss") or _shot_done):
		set_process(false)

func _on_gui_input(event:InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		picked.emit(cell)

func _on_mouse_entered() -> void:
	%Hover.modulate.a = 1.0
	hovered.emit(cell)

func _on_mouse_exited() -> void:
	%Hover.modulate.a = 0.0
