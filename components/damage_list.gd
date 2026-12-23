extends "res://components/frame_panel.gd"

## Legacy Discription panel: "Your Fleet" and each ship's damage count. The text and line are gold with border 1
## (Setup) and red with border 2 (Battle).

const Fleet = preload("res://game/fleet.gd")
const ShipArt = preload("res://components/ship_art.gd")
const COLORS = {1: Color(0.95, 0.78, 0.12), 2: Color(1.0, 0.25, 0.2)}

var _title: Label
var _line: ColorRect
var _labels: Array[Label] = []
var _counts := {}

func _init() -> void:
	pad_h = 14.0
	pad_v = 6.0
	inset = 0.12

func _ready() -> void:
	_build()
	super._ready()
	_apply_color()

func _build() -> void:
	var back := ColorRect.new()
	back.name = "Back"
	back.color = Color.BLACK
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	var list := VBoxContainer.new()
	list.name = "List"
	list.add_theme_constant_override("separation", 1)
	add_child(list)
	_title = Label.new()
	_title.text = "Your Fleet"
	_title.add_theme_font_size_override("font_size", 16)
	list.add_child(_title)
	_labels.append(_title)
	_line = ColorRect.new()
	_line.custom_minimum_size = Vector2(0, 3)
	list.add_child(_line)
	for ship in ShipArt.INFO_ORDER:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var name_label := Label.new()
		name_label.text = ShipArt.LABELS[ship]
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.add_theme_font_size_override("font_size", 12)
		row.add_child(name_label)
		_labels.append(name_label)
		var count := Label.new()
		count.text = "0/%d" % Fleet.SHIPS[ship].cells.size()
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		count.add_theme_font_size_override("font_size", 12)
		row.add_child(count)
		_labels.append(count)
		list.add_child(row)
		_counts[ship] = count

func _apply_border() -> void:
	super._apply_border()
	_apply_color()

func _apply_color() -> void:
	if _line == null:
		return
	var col: Color = COLORS.get(border, COLORS[1])
	_line.color = col
	for label in _labels:
		label.add_theme_color_override("font_color", col)

## Shows hits per ship for fleet (a fleet spec), counting the "hit" entries in incoming (cell -> "hit" or "miss").
func update_fleet(fleet:Dictionary, incoming:Dictionary) -> void:
	if _counts.is_empty():
		return
	for ship in ShipArt.INFO_ORDER:
		var total: int = Fleet.SHIPS[ship].cells.size()
		var hits := 0
		var spot = fleet.get(ship)
		if spot is Array and spot.size() == 2:
			for c in Fleet.cells(ship, int(spot[0]), int(spot[1])):
				var result = incoming.get(c, incoming.get(str(c), ""))
				if str(result) == "hit":
					hits += 1
		_counts[ship].text = "%d/%d" % [hits, total]
