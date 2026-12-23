extends HBoxContainer

## Legacy shipselector strip: six ship thumbnails (Info0001.png) in the frame brackets. A thumbnail grows on hover
## and reports the ship it shows when clicked.

signal ship_picked(ship:String)

const ShipArt = preload("res://components/ship_art.gd")
const BORDERS = {
	1: preload("res://assets/img/borders/border1.png"),
	2: preload("res://assets/img/borders/border2.png"),
}
const ART_ASPECT := 91.0 / 512.0
const THUMB_SIZE := 72.0
const REST_SCALE := 0.9

@export var border := 1

var _buttons := {}
var _parts := {}
var _selected := ""
var _race := "aquarian"

func _ready() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_theme_constant_override("separation", 14)
	var tex: Texture2D = BORDERS.get(border, BORDERS[1])
	for ship in ShipArt.INFO_ORDER:
		var b := Button.new()
		b.name = ship
		b.custom_minimum_size = Vector2(THUMB_SIZE, THUMB_SIZE)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.tooltip_text = ShipArt.LABELS[ship]
		for state in ["normal", "hover", "pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		add_child(b)
		var back := ColorRect.new()
		back.name = "Back"
		back.color = Color.BLACK
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(back)
		back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var art := TextureRect.new()
		art.name = "Art"
		art.texture = load(ShipArt.info_path(_race, ship, 1))
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(art)
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var left := TextureRect.new()
		left.name = "LeftBorder"
		left.texture = tex
		left.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		left.stretch_mode = TextureRect.STRETCH_SCALE
		left.mouse_filter = Control.MOUSE_FILTER_IGNORE
		left.z_index = 1
		b.add_child(left)
		var right := TextureRect.new()
		right.name = "RightBorder"
		right.texture = tex
		right.flip_h = true
		right.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		right.stretch_mode = TextureRect.STRETCH_SCALE
		right.mouse_filter = Control.MOUSE_FILTER_IGNORE
		right.z_index = 1
		b.add_child(right)
		b.pivot_offset = Vector2(THUMB_SIZE, THUMB_SIZE) * 0.5
		b.scale = Vector2.ONE * REST_SCALE
		b.resized.connect(_place.bind(b))
		b.mouse_entered.connect(_on_hover.bind(b, true))
		b.mouse_exited.connect(_on_hover.bind(b, false))
		b.pressed.connect(_on_pressed.bind(ship))
		_buttons[ship] = b
		_parts[b] = {"art": art, "left": left, "right": right}
		_place(b)

func _place(b: Button) -> void:
	if !_parts.has(b):
		return
	b.pivot_offset = b.size * 0.5
	var info: Dictionary = _parts[b]
	var w: float = b.size.y * ART_ASPECT
	info.left.position = Vector2(0.0, 0.0)
	info.left.size = Vector2(w, b.size.y)
	info.right.position = Vector2(b.size.x - w, 0.0)
	info.right.size = Vector2(w, b.size.y)

func _on_hover(b: Button, on: bool) -> void:
	b.scale = Vector2.ONE if on else Vector2.ONE * REST_SCALE

func _on_pressed(ship: String) -> void:
	select(ship)
	ship_picked.emit(ship)

## Changes the race whose ship art the thumbnails show ("aquarian" or "gormok").
func set_race(race: String) -> void:
	var r = "gormok" if race == "gormok" else "aquarian"
	if r == _race:
		return
	_race = r
	if _parts.is_empty():
		return
	for ship in ShipArt.INFO_ORDER:
		var art: TextureRect = _parts[_buttons[ship]].art
		art.texture = load(ShipArt.info_path(_race, ship, 1))

## Marks ship as the one whose picture the info panel shows; others are slightly dimmed.
func select(ship: String) -> void:
	_selected = ship
	for key in ShipArt.INFO_ORDER:
		var art: TextureRect = _parts[_buttons[key]].art
		art.modulate = Color(1, 1, 1, 1.0 if key == _selected else 0.65)
