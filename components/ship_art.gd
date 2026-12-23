extends RefCounted

## Shared names and paths for the ship info art (legacy Info#### frames).

const INFO_ORDER = ["destroyer1", "destroyer2", "support", "carrier", "scout1", "scout2"]
const FOLDERS = {
	"carrier": "Carrier",
	"support": "Support",
	"destroyer1": "Destroyer1",
	"destroyer2": "Destroyer2",
	"scout1": "Scout1",
	"scout2": "Scout2",
}
const LABELS = {
	"carrier": "Carrier",
	"support": "Support",
	"destroyer1": "Destroyer 1",
	"destroyer2": "Destroyer 2",
	"scout1": "Scout 1",
	"scout2": "Scout 2",
}

static func info_path(race:String, ship:String, frame:int) -> String:
	return "res://assets/img/info/%s/%s/Info%04d.png" % [race, FOLDERS[ship], frame]
