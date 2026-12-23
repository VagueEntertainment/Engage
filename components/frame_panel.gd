extends Container

## A reusable panel frame in the legacy Engage style: the gold (border 1) or red (border 2) bracket images hug the
## panel's left and right edges, sized to its height. Put content inside as children; the frame sizes to that content.

const BORDERS = {
	1: preload("res://assets/img/borders/border1.png"),
	2: preload("res://assets/img/borders/border2.png"),
}
## The border art is 91 x 512: its width follows the panel height.
const ART_ASPECT := 91.0 / 512.0

@export var border := 1:
	set(value):
		border = clampi(value, 1, 2)
		_apply_border()
## How far the bracket hooks reach inside the panel, as a fraction of its height (legacy panel: 0.1, grid: 0.07).
@export_range(0.0, 0.3) var inset := 0.1
## Space left for the content inside the frame.
@export var pad_h := 24.0
@export var pad_v := 10.0

var _left:TextureRect
var _right:TextureRect

func _ready() -> void:
	_make_sides()
	_watch_children()
	resized.connect(queue_sort)
	queue_sort()

func _make_sides() -> void:
	if _left != null:
		return
	_left = _border_rect("LeftBorder")
	_right = _border_rect("RightBorder")
	_right.flip_h = true
	add_child(_left)
	add_child(_right)
	_apply_border()

func _border_rect(node_name:String) -> TextureRect:
	var r := TextureRect.new()
	r.name = node_name
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.z_index = 2
	return r

func _apply_border() -> void:
	if _left == null:
		return
	var tex:Texture2D = BORDERS.get(border, BORDERS[1])
	_left.texture = tex
	_right.texture = tex
	queue_sort()

func _notification(what:int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		_layout()
	elif what == NOTIFICATION_CHILD_ORDER_CHANGED:
		_watch_children()

## Keeps the frame's minimum size in step with its content.
func _watch_children() -> void:
	if _left == null:
		return
	var changed := false
	for c in _content():
		if !c.minimum_size_changed.is_connected(_on_child_minimum_size):
			c.minimum_size_changed.connect(_on_child_minimum_size)
			changed = true
	if changed:
		update_minimum_size()
	queue_sort()

func _on_child_minimum_size() -> void:
	update_minimum_size()
	queue_sort()

func _content() -> Array:
	var out = []
	for c in get_children():
		if c != _left and c != _right and c is Control and c.visible:
			out.append(c)
	return out

func _get_minimum_size() -> Vector2:
	var m := Vector2.ZERO
	for c in _content():
		m = m.max(c.get_combined_minimum_size())
	return m + Vector2(pad_h * 2.0, pad_v * 2.0)

func _layout() -> void:
	if _left == null:
		return
	var h := size.y
	var w := h * ART_ASPECT
	var reach := h * inset
	fit_child_in_rect(_left, Rect2(reach - w, 0.0, w, h))
	fit_child_in_rect(_right, Rect2(size.x - reach, 0.0, w, h))
	var area := Rect2(pad_h, pad_v, maxf(size.x - pad_h * 2.0, 0.0), maxf(size.y - pad_v * 2.0, 0.0))
	for c in _content():
		fit_child_in_rect(c, area)
