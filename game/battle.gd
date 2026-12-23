extends RefCounted

## One battle between seats 0 and 1: each places a fleet, then they take turns firing at the other's grid. Whoever
## sinks every enemy ship wins. The server (or, against the computer, this machine) keeps it; players see views.

const Fleet = preload("res://game/fleet.gd")
const Maps = preload("res://game/maps.gd")

const RACES = ["aquarian", "gormok"]
var map := "open"
var blocked := {}
var specs := [{}, {}]    # each seat's fleet spec
var fleets := [{}, {}]   # each seat's cell -> ship
var shots := [{}, {}]    # shots fired BY each seat: cell -> "hit" or "miss"
var races := ["aquarian", "gormok"]  # each seat's chosen race
var turn := 0
var winner := -1

static func other_race(race:String) -> String:
	return "gormok" if race == "aquarian" else "aquarian"

func _init(m:String = "open") -> void:
	map = m if Maps.MAPS.has(m) else "open"
	blocked = Maps.blocked(map)

## Places seat's fleet, with the seat's chosen race; "" or what's wrong.
func place(seat:int, spec:Dictionary, race:String = "") -> String:
	var l = Fleet.layout(spec, blocked)
	if l is String:
		return l
	specs[seat] = spec
	fleets[seat] = l
	if race in RACES:
		races[seat] = race
	return ""

func ready() -> bool:
	return !fleets[0].is_empty() and !fleets[1].is_empty()

## seat fires at cell: {ok, error?, result: hit|miss, sunk: ship or "", winner}.
func fire(seat:int, cell:int) -> Dictionary:
	if !ready():
		return {"ok": false, "error": "Both fleets aren't placed yet"}
	if winner >= 0:
		return {"ok": false, "error": "The battle is over"}
	if seat != turn:
		return {"ok": false, "error": "Not your turn"}
	if cell < 0 or cell >= Fleet.COLUMNS * Fleet.ROWS or blocked.has(cell) or shots[seat].has(cell):
		return {"ok": false, "error": "Can't fire there"}
	var enemy = fleets[1 - seat]
	var hit = enemy.has(cell)
	shots[seat][cell] = "hit" if hit else "miss"
	var sunk = ""
	if hit and enemy.keys().filter(func(c): return enemy[c] == enemy[cell]).all(func(c): return shots[seat].has(c)):
		sunk = enemy[cell]
	if enemy.keys().all(func(c): return shots[seat].has(c)):
		winner = seat
	else:
		turn = 1 - seat
	return {"ok": true, "result": "hit" if hit else "miss", "sunk": sunk, "winner": winner}

## Ships of seat's fleet that the other seat has sunk.
func sunk_of(seat:int) -> Array:
	var f = fleets[seat]
	var out = []
	for ship in Fleet.ORDER:
		var cs = f.keys().filter(func(c): return f[c] == ship)
		if !cs.is_empty() and cs.all(func(c): return shots[1 - seat].has(c)):
			out.append(ship)
	return out

## What seat may see: its own fleet and the shots at it, its shots at the enemy (with the enemy ships it sank), whose
## turn and the winner.
func view(seat:int) -> Dictionary:
	var enemy_sunk = sunk_of(1 - seat)
	var revealed = {}
	for ship in enemy_sunk:
		revealed[ship] = specs[1 - seat][ship]
	var own_race = races[seat]
	return {"seat": seat, "map": map, "fleet": specs[seat], "incoming": shots[1 - seat].duplicate(), "outgoing": shots[seat].duplicate(),
		"enemy_sunk": revealed, "my_sunk": sunk_of(seat), "race": own_race, "enemy_race": other_race(own_race),
		"turn": turn, "winner": winner, "shots": shots[seat].size()}

## The computer's shot for seat: next to a hit on a ship not yet sunk if there is one, else a random cell.
func ai_shot(seat:int, rng:RandomNumberGenerator) -> int:
	var mine = shots[seat]
	var sunk = sunk_of(1 - seat)
	var open = func(c): return c >= 0 and c < Fleet.COLUMNS * Fleet.ROWS and !mine.has(c) and !blocked.has(c)
	for c in mine:
		if mine[c] == "hit" and !(fleets[1 - seat].get(c) in sunk):
			var p = Fleet.xy(c)
			var near = []
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q = p + d
				if q.x >= 0 and q.y >= 0 and q.x < Fleet.COLUMNS and q.y < Fleet.ROWS and open.call(Fleet.at(q.x, q.y)):
					near.append(Fleet.at(q.x, q.y))
			if !near.is_empty():
				return near[rng.randi_range(0, near.size() - 1)]
	var free = []
	for c in Fleet.COLUMNS * Fleet.ROWS:
		if open.call(c):
			free.append(c)
	return free[rng.randi_range(0, free.size() - 1)] if !free.is_empty() else -1

## Points for a won battle: fewer shots score more.
static func points(shots_fired:int) -> int:
	return maxi(100, 2000 - shots_fired * 10)
