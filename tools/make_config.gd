extends SceneTree
## Writes res://thicket_config.dat: Engage's Thicket identity, its shared options (tournament mode) and store text.
## Run from the project folder:
##   godot --headless --path . -s tools/make_config.gd
## The SDK's tabs in the editor change the same file afterwards (store images, network).

func _init():
	await process_frame
	var Config = root.get_node("Config")
	Config.open_config()
	var p = Config.data.project
	p.name = "Engage"
	p.company = "vagueentertainment"
	p.tld = "com"
	p.rdns = "com.vagueentertainment.engage"
	p.version = "2.0.0"
	p.genre = ["Strategy"]
	p.type = 0  # game
	Config.data.input = {"perfered": "mouse", "available": ["mouse", "keyboard", "gamepad"]}
	Config.data.shared = {
		"tournament": {"description": "Tournament mode: battles are best of several rounds, with their own high scores", "default": false},
		"tournament_rounds": {"description": "Rounds in a tournament (best of)", "default": 3},
	}
	Config.data.store.display_name = "Engage"
	Config.data.store.about = "Battleships, in space. Place your fleet of six ships, then trade shots with the computer or another player online until one fleet is gone. The Nebula pack adds three sectors with asteroids and dust."
	Config.write_config()
	print("wrote thicket_config.dat")
	quit()
