extends GridContainer

## A grid of 18 x 12 sea cells: a fleet's own (its ships and the shots at it) or the enemy's (our shots).
## Ships are drawn with the legacy ship sprites: the player's fleet is Aquarian, the enemy's is Gormok.

signal picked(cell:int)
signal hovered(cell:int)

const Cell = preload("res://components/sea_cell.tscn")
const Fleet = preload("res://game/fleet.gd")

## Ship art per race, by Fleet.SHIPS[ship].art.
const SHIP_ART = {
	"aquarian": {
		"carrier": preload("res://assets/img/ships/aquarian_carrier.png"),
		"support": preload("res://assets/img/ships/aquarian_support.png"),
		"destroyer": preload("res://assets/img/ships/aquarian_destroyer.png"),
		"scout": preload("res://assets/img/ships/aquarian_scout.png"),
	},
	"gormok": {
		"carrier": preload("res://assets/img/ships/gormok_carrier.png"),
		"support": preload("res://assets/img/ships/gormok_support.png"),
		"destroyer": preload("res://assets/img/ships/gormok_destroyer.png"),
		"scout": preload("res://assets/img/ships/gormok_scout.png"),
	},
}

## Which race's art this grid shows ("aquarian" or "gormok").
@export var race := "aquarian"

var cursor := -1
var _turned := {}  # "race:art:q" -> the art turned q quarter turns clockwise from its nose-up pose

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

## Shows fleet spec's ships, and with preview one more ship (also a spec) in a light tint, or red if it doesn't fit.
func show_fleet(spec:Dictionary, preview:Dictionary = {}, preview_ok:bool = true) -> void:
	var all = cells()
	for c in all:
		c.clear_ship()
	for ship in spec:
		_draw_ship(all, ship, spec[ship], Color.WHITE)
	for ship in preview:
		_draw_ship(all, ship, preview[ship], Color(1, 1, 1, 0.55) if preview_ok else Color(1, 0.3, 0.3, 0.65))

## Draws one ship as pieces of its sprite, one piece in each cell it covers. The nose-up art is turned a quarter
## clockwise for an unrotated ship (and a half turn for a rotated one) so it lies along the ship's cells. The sprite
## keeps its proportions and is fitted inside the rectangle of cells the ship covers.
func _draw_ship(all:Array, ship:String, spot, tint:Color) -> void:
	var art = str(Fleet.SHIPS.get(ship, {}).get("art", ""))
	if !(spot is Array) or spot.size() != 2 or !SHIP_ART.get(race, {}).has(art):
		return
	var center = int(spot[0])
	var rot = int(spot[1]) % 2
	var cs = Fleet.cells(ship, center, rot)
	if cs.is_empty():
		return
	var minx = Fleet.COLUMNS
	var maxx = -1
	var miny = Fleet.ROWS
	var maxy = -1
	for c in cs:
		var p = Fleet.xy(c)
		minx = mini(minx, p.x)
		maxx = maxi(maxx, p.x)
		miny = mini(miny, p.y)
		maxy = maxi(maxy, p.y)
	var bw = maxx - minx + 1
	var bh = maxy - miny + 1
	# Quarter turns clockwise from the art's nose-up pose: 1 for an unrotated ship, 2 for a rotated one.
	var q = (rot + 1) % 4
	var tex = _turned_texture(art, q)
	if tex == null:
		return
	var tex_size = tex.get_size()
	var rw = float(tex_size.x)
	var rh = float(tex_size.y)
	# Fit the sprite in the ship's cells, measured in cells (the cells are square).
	var fit = minf(bw / rw, bh / rh)
	var dw = rw * fit
	var dh = rh * fit
	var ox = (bw - dw) / 2.0
	var oy = (bh - dh) / 2.0
	for c in cs:
		var p = Fleet.xy(c)
		var col = p.x - minx
		var row = p.y - miny
		var x0 = maxf(ox, col)
		var x1 = minf(ox + dw, col + 1)
		var y0 = maxf(oy, row)
		var y1 = minf(oy + dh, row + 1)
		if x1 <= x0 or y1 <= y0:
			continue
		var rx0 = (x0 - ox) / dw * rw
		var rx1 = (x1 - ox) / dw * rw
		var ry0 = (y0 - oy) / dh * rh
		var ry1 = (y1 - oy) / dh * rh
		all[c].set_ship_slice(tex, Rect2(rx0, ry0, rx1 - rx0, ry1 - ry0), Rect2(x0 - col, y0 - row, x1 - x0, y1 - y0), tint)

## This race's ship art turned q quarter turns clockwise, made once and kept.
func _turned_texture(art:String, q:int) -> Texture2D:
	var key = "%s:%s:%d" % [race, art, q]
	if _turned.has(key):
		return _turned[key]
	var src:Texture2D = SHIP_ART.get(race, {}).get(art)
	if src == null:
		return null
	if q == 0:
		_turned[key] = src
		return src
	var img = src.get_image()
	if img == null:
		return src
	if img.is_compressed():
		img.decompress()
	img = img.duplicate()
	match q:
		1: img.rotate_90(0)  # a quarter turn clockwise: the nose turns from up to right
		2: img.rotate_180()
		3: img.rotate_90(1)  # a quarter turn counter-clockwise
	var turned = ImageTexture.create_from_image(img)
	_turned[key] = turned
	return turned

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
