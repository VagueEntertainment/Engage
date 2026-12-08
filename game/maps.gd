extends RefCounted

## Where the battle is fought. Open space comes with the game; the Nebula pack (a paid add-on, the item ITEM_REF)
## adds three sectors with asteroids and dust that ships can't sit in and shots can't cross.

const ITEM_REF = "com.vagueentertainment.engage/nebula_pack"
const Fleet = preload("res://game/fleet.gd")

const MAPS = {
	"open": {"name": "Open space", "pack": ""},
	"asteroid_belt": {"name": "Asteroid belt", "pack": "nebula"},
	"twin_suns": {"name": "Twin suns", "pack": "nebula"},
	"nebula_drift": {"name": "Nebula drift", "pack": "nebula"},
}
const ORDER = ["open", "asteroid_belt", "twin_suns", "nebula_drift"]

## The map's blocked cells: {cell: true}.
static func blocked(map:String) -> Dictionary:
	var out = {}
	match map:
		"asteroid_belt":  # a broken band from corner to corner
			for x in Fleet.COLUMNS:
				var y = int(round(x * (Fleet.ROWS - 1) / float(Fleet.COLUMNS - 1)))
				if x % 4 != 1:
					out[Fleet.at(x, y)] = true
		"twin_suns":  # two suns, 3 x 3
			for c in [Vector2i(5, 3), Vector2i(12, 8)]:
				for dx in range(-1, 2):
					for dy in range(-1, 2):
						out[Fleet.at(c.x + dx, c.y + dy)] = true
		"nebula_drift":  # drifting clouds
			for c in [Vector2i(3, 2), Vector2i(9, 5), Vector2i(14, 2), Vector2i(4, 9), Vector2i(14, 9)]:
				for d in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
					out[Fleet.at(c.x + d.x, c.y + d.y)] = true
	return out

## True if map can be played: open space always, a pack's maps once it's owned.
static func playable(map:String, owned_packs:Array) -> bool:
	var pack = str(MAPS.get(map, {}).get("pack", "x"))
	return pack == "" or pack in owned_packs
