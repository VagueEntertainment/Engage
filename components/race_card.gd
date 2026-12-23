extends Button

## One big race card from the legacy FleetSelect.qml menu: a seal image and the race name in yellow, over a dark
## rectangle, with the gold frame brackets hugging the sides.

const SEALS = {
	"aquarian": preload("res://assets/img/seal_aquarian.png"),
	"gormok": preload("res://assets/img/seal_gormok.png"),
}
const BORDER_ART = preload("res://assets/img/borders/border1.png")
const ART_ASPECT := 91.0 / 512.0
const CARD_COLOR = Color(0.25, 0.25, 0.25, 0.19)

@export var race := "aquarian":
	set(value):
		race = "gormok" if value == "gormok" else "aquarian"
		_style()

var _back: ColorRect
var _seal: TextureRect
var _label: Label
var _left: TextureRect
var _right: TextureRect

func _ready() -> void:
	_build()
	_style()
	resized.connect(_place)
	_place()

func _build() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_back = ColorRect.new()
	_back.name = "Back"
	_back.color = CARD_COLOR
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_back)
	_seal = TextureRect.new()
	_seal.name = "Seal"
	_seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_seal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_seal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(_seal)
	_label = Label.new()
	_label.name = "Name"
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_color_override("font_color", Color(1, 1, 0))
	_label.add_theme_font_size_override("font_size", 26)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	_left = _border_rect("LeftBorder")
	_right = _border_rect("RightBorder")
	_right.flip_h = true
	add_child(_left)
	add_child(_right)

func _border_rect(node_name: String) -> TextureRect:
	var r := TextureRect.new()
	r.name = node_name
	r.texture = BORDER_ART
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.z_index = 1
	return r

func _style() -> void:
	if _seal == null:
		return
	_seal.texture = SEALS[race]
	_label.text = race.capitalize()

func _place() -> void:
	if _back == null:
		return
	_back.position = Vector2.ZERO
	_back.size = size
	var d = minf(size.x * 0.72, size.y * 0.64)
	_seal.position = Vector2((size.x - d) * 0.5, size.y * 0.08)
	_seal.size = Vector2(d, d)
	_label.position = Vector2(0.0, size.y * 0.80)
	_label.size = Vector2(size.x, size.y * 0.16)
	var h := size.y
	var w := h * ART_ASPECT
	var reach := h * 0.08
	_left.position = Vector2(reach - w, 0.0)
	_left.size = Vector2(w, h)
	_right.position = Vector2(size.x - reach, 0.0)
	_right.size = Vector2(w, h)
