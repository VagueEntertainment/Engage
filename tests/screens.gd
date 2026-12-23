extends SceneTree
## Engage's screens as PNGs in OUT: title, placing on a Nebula map, a battle, the pack. Run by tests/screens.sh.

func shot(name:String) -> void:
	for i in 4:
		await process_frame
	root.get_texture().get_image().save_png(OS.get_environment("OUT").path_join(name + ".png"))
	print("PASS  " + name)

func _init():
	await process_frame
	var Maps = load("res://game/maps.gd")
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.get_node("%Match").ai_delay = 0
	m.apply_settings({"tournament": true, "tournament_rounds": 3})
	await shot("0-splash")
	await create_timer(1.5).timeout
	await shot("1-title")
	m.set_entitlements([{"kind": "item", "ref": Maps.ITEM_REF}])
	m.open_setup(false)
	m._on_map_pick_item_selected(1)
	m.random_fleet()
	m.spec.erase("scout2")
	m._next_unplaced()
	m._on_placement_hovered(40)
	await create_timer(2.8).timeout
	await shot("2-setup")
	m.random_fleet()
	m.engage()
	await create_timer(2.8).timeout
	var b = m.get_node("%Match").battle
	var cells = b.fleets[1].keys().slice(0, 7) + range(0, 216, 11)
	for c in cells:
		if m.my_turn() and !b.shots[0].has(c) and !b.blocked.has(c):
			m._on_enemy_picked(c)
	await create_timer(0.5).timeout
	await shot("3-battle")
	m.open_store()
	m.set_entitlements([])
	m.open_store()
	m.show_products([{"uuid": "p", "ref": Maps.ITEM_REF, "amount": 299, "currency": "usd"}])
	await shot("4-store")
	print("SUMMARY  screens")
	quit()
