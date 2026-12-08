extends RefCounted

## Engage's fleets: six ships on an 18 x 12 grid. A fleet is {ship: [center cell, rotation 0 or 1]}; cells are
## y * COLUMNS + x.

const COLUMNS = 18
const ROWS = 12
## Each ship's cells around its center, unrotated; rotation 1 turns it a quarter.
const SHIPS = {
	"carrier": {"name": "Carrier", "art": "carrier", "cells": [Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1)]},
	"support": {"name": "Support", "art": "support", "cells": [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]},
	"destroyer1": {"name": "Destroyer", "art": "destroyer", "cells": [Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0)]},
	"destroyer2": {"name": "Destroyer", "art": "destroyer", "cells": [Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0)]},
	"scout1": {"name": "Scout", "art": "scout", "cells": [Vector2i(0, 0)]},
	"scout2": {"name": "Scout", "art": "scout", "cells": [Vector2i(0, 0)]},
}
const ORDER = ["carrier", "support", "destroyer1", "destroyer2", "scout1", "scout2"]

static func at(x:int, y:int) -> int:
	return y * COLUMNS + x

static func xy(cell:int) -> Vector2i:
	return Vector2i(cell % COLUMNS, cell / COLUMNS)

## The cells ship covers centered on center with rotation, or [] if any is off the grid.
static func cells(ship:String, center:int, rotation:int) -> Array:
	var c = xy(center)
	var out = []
	for d in SHIPS[ship].cells:
		var r = d if rotation % 2 == 0 else Vector2i(-d.y, d.x)
		var p = c + r
		if p.x < 0 or p.y < 0 or p.x >= COLUMNS or p.y >= ROWS:
			return []
		out.append(at(p.x, p.y))
	return out

## cell -> ship of a fleet spec, or a String saying what's wrong: every ship once, on the grid, no overlaps, nothing
## on a blocked cell.
static func layout(spec:Dictionary, blocked:Dictionary = {}):
	var out = {}
	for ship in ORDER:
		if !(spec.get(ship) is Array) or spec[ship].size() != 2:
			return "Place every ship (%s)" % SHIPS[ship].name
		var cs = cells(ship, int(spec[ship][0]), int(spec[ship][1]))
		if cs.is_empty():
			return "%s is off the grid" % SHIPS[ship].name
		for c in cs:
			if out.has(c) or blocked.has(c):
				return "%s overlaps" % SHIPS[ship].name
			out[c] = ship
	return out

## A random legal fleet.
static func random(rng:RandomNumberGenerator, blocked:Dictionary = {}) -> Dictionary:
	for attempt in 200:
		var spec = {}
		var used = blocked.duplicate()
		var ok = true
		for ship in ORDER:
			var placed = false
			for t in 100:
				var center = rng.randi_range(0, COLUMNS * ROWS - 1)
				var rot = rng.randi_range(0, 1)
				var cs = cells(ship, center, rot)
				if cs.is_empty() or cs.any(func(c): return used.has(c)):
					continue
				for c in cs:
					used[c] = true
				spec[ship] = [center, rot]
				placed = true
				break
			if !placed:
				ok = false
				break
		if ok:
			return spec
	return {}
