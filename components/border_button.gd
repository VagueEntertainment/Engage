extends Button

## A reusable menu button in the legacy Engage style: the label sits between two bracket images that spin once when
## the pointer enters, the button takes focus, or it is pressed. border 1 is gold (normal), 2 is red (combat).

const FRAME_COUNT := 30
const FRAME_SECONDS := 0.02
const ART_ASPECT := 91.0 / 512.0
const COLORS = {1: Color(0.95, 0.78, 0.12), 2: Color(1.0, 0.25, 0.2)}

static var _frame_cache := {}

@export var border := 1:
	set(value):
		border = clampi(value, 1, 2)
		_style()
## Smallest size for the button, so the bracket art stays readable.
@export var min_size := Vector2(112, 44)

var _left:TextureRect
var _right:TextureRect
var _timer:Timer
var _frame := 1

func _ready() -> void:
	_make_parts()
	_style()
	_show_frame(1)
	custom_minimum_size = Vector2(maxf(custom_minimum_size.x, min_size.x), maxf(custom_minimum_size.y, min_size.y))
	resized.connect(_place)
	mouse_entered.connect(_start_spin)
	mouse_exited.connect(_start_spin)
	focus_entered.connect(_start_spin)
	pressed.connect(_start_spin)
	_place()

func _make_parts() -> void:
	if _left != null:
		return
	_left = TextureRect.new()
	_left.name = "LeftBorder"
	_right = TextureRect.new()
	_right.name = "RightBorder"
	for r in [_left, _right]:
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_SCALE
		r.z_index = 1
		add_child(r)
	_right.flip_h = true
	_timer = Timer.new()
	_timer.name = "SpinTimer"
	_timer.wait_time = FRAME_SECONDS
	_timer.timeout.connect(_tick)
	add_child(_timer)

func _style() -> void:
	if _left == null:
		return
	var col:Color = COLORS.get(border, COLORS[1])
	var blank := StyleBoxEmpty.new()
	blank.content_margin_left = 10.0
	blank.content_margin_right = 10.0
	blank.content_margin_top = 4.0
	blank.content_margin_bottom = 4.0
	for s in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(s, blank)
	add_theme_color_override("font_color", col)
	add_theme_color_override("font_hover_color", col.lightened(0.35))
	add_theme_color_override("font_pressed_color", col.darkened(0.2))
	add_theme_color_override("font_hover_pressed_color", col)
	add_theme_color_override("font_focus_color", col)
	add_theme_color_override("font_disabled_color", Color(col.r, col.g, col.b, 0.35))
	add_theme_font_size_override("font_size", 20)
	_show_frame(_frame)

func _frames() -> Array:
	if !_frame_cache.has(border):
		var list := []
		for i in range(1, FRAME_COUNT + 1):
			list.append(load("res://assets/img/borders/menuItem/menu%d%04d.png" % [border, i]))
		_frame_cache[border] = list
	return _frame_cache[border]

func _show_frame(n:int) -> void:
	if _left == null:
		return
	var tex:Texture2D = _frames()[clampi(n, 1, FRAME_COUNT) - 1]
	_left.texture = tex
	_right.texture = tex

## Plays the spin: frames 1 to 30, then back to the resting frame 1.
func _start_spin() -> void:
	if _left == null:
		return
	_frame = 1
	_show_frame(_frame)
	_timer.start()

func _tick() -> void:
	if _frame >= FRAME_COUNT:
		_timer.stop()
		_frame = 1
		_show_frame(1)
		return
	_frame += 1
	_show_frame(_frame)

func _place() -> void:
	if _left == null:
		return
	var h := size.y
	var w := h * ART_ASPECT
	_left.position = Vector2(-w, 0.0)
	_left.size = Vector2(w, h)
	_right.position = Vector2(size.x, 0.0)
	_right.size = Vector2(w, h)
