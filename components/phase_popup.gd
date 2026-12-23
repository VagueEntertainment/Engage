extends "res://components/frame_panel.gd"

## Legacy Info.qml phase popup: a black panel with big white text and side brackets. It slides up from below the
## screen in 400 ms, waits 2 seconds, then slides back down in 400 ms.

const SLIDE_SECONDS := 0.4
const HOLD_SECONDS := 2.0

var _text: Label
var _timer: Timer
var _tween: Tween
var _hidden_y := 0.0
var _shown_y := 0.0

func _init() -> void:
	pad_h = 32.0
	pad_v = 12.0
	inset = 0.1

func _ready() -> void:
	_build()
	super._ready()
	z_index = 5
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(_slide_out)
	add_child(_timer)

func _build() -> void:
	var back := ColorRect.new()
	back.name = "Back"
	back.color = Color.BLACK
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	_text = Label.new()
	_text.name = "Text"
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text.add_theme_color_override("font_color", Color.WHITE)
	_text.add_theme_font_size_override("font_size", 56)
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_text)

## Shows message with the gold (1) or red (2) frame brackets and slides it up.
func show_message(message:String, border_num:int = 1) -> void:
	_kill_tween()
	_timer.stop()
	border = border_num
	_text.text = message
	_layout_size()
	position = Vector2((_parent_size().x - size.x) * 0.5, _hidden_y)
	visible = true
	_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(self, "position:y", _shown_y, SLIDE_SECONDS)
	_tween.tween_callback(func(): _timer.start(HOLD_SECONDS))

func hide_now() -> void:
	_kill_tween()
	if _timer != null:
		_timer.stop()
	visible = false

func _parent_size() -> Vector2:
	var parent := get_parent() as Control
	if parent != null and parent.size.x > 0.0 and parent.size.y > 0.0:
		return parent.size
	return get_viewport().get_visible_rect().size

func _layout_size() -> void:
	var p := _parent_size()
	size = Vector2(p.x * 0.6, p.y * 0.3)
	_hidden_y = p.y * 1.2
	_shown_y = p.y * 0.5 - size.y * 0.5

func _slide_out() -> void:
	_kill_tween()
	_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(self, "position:y", _hidden_y, SLIDE_SECONDS)
	_tween.tween_callback(func(): visible = false)

func _kill_tween() -> void:
	if _tween != null and _tween.is_valid() and _tween.is_running():
		_tween.kill()
