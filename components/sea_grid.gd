extends GridContainer

## A grid of 18 x 12 sea cells: a fleet's own (its ships and the shots at it) or the enemy's (our shots).

signal picked(cell:int)
signal hovered(cell:int)

const Cell = preload("res://components/sea_cell.tscn")
const Fleet = preload("res://game/fleet.gd")
## Each ship's colour.
const COLORS = {"carrier": Color(0.3, 0.7, 1.0), "support": Color(0.5, 0.9, 0.5), "destroyer1": Color(1.0, 0.75, 0.3),
	"destroyer2": Color(1.0, 0.6, 0.2), "scout1": Color(0.85, 0.5, 1.0), "scout2": Color(0.7, 0.4, 0.95)}

var cursor := -1

func build(blocked:Dictionary) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	for i in Fleet.COLUMNS * Fleet.ROWS:
		var c = Cell.instantiate()
		add_child(c)
		c.load_cell(i, blocked.has(i))
		c.picked.connect(func(x): picked.emit(x))
		c.hovered.connect(func(x): hovered.emit(x))

func cells() -> Array:
	return get_children()

## Shows fleet spec's ships (and, with preview, one more ship's cells in a lighter colour).
func show_fleet(spec:Dictionary, preview:Array = [], preview_ok:bool = true) -> void:
	var all = cells()
	for c in all:
		c.set_ship(null)
	for ship in spec:
		for i in Fleet.cells(ship, int(spec[ship][0]), int(spec[ship][1])):
			all[i].set_ship(COLORS.get(ship, Color.WHITE))
	for i in preview:
		all[i].set_ship(Color(1, 1, 1, 0.5) if preview_ok else Color(1, 0.2, 0.2, 0.6))

func show_shots(shots:Dictionary) -> void:
	var all = cells()
	for c in all:
		c.set_shot(str(shots.get(c.cell, shots.get(str(c.cell), ""))))

func set_cursor(i:int) -> void:
	var all = cells()
	if cursor >= 0 and cursor < all.size():
		all[cursor].set_target(false)
	cursor = i
	if i >= 0 and i < all.size():
		all[i].set_target(true)
