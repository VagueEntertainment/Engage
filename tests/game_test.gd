extends SceneTree
## Engage's headless tests: fleets, maps, the battle, the S2P server's rules, and the real scene played against the
## computer, with the Nebula pack and tournament mode. No server. Run by tests/run.sh.
var fails = 0
func ok(what, cond, detail = ""):
	print("%s  %s  %s" % ["PASS" if cond else "FAIL", what, str(detail)])
	if !cond: fails += 1

## Every cell of seat's enemy, so the battle ends.
func sink_all(b, seat:int) -> Dictionary:
	var last = {}
	for c in b.fleets[1 - seat].keys():
		if b.turn != seat:
			var free = range(216).filter(func(x): return !b.shots[1 - seat].has(x) and !b.blocked.has(x))
			b.fire(1 - seat, free[0])
		last = b.fire(seat, c)
	return last

func _init():
	await process_frame
	var Fleet = load("res://game/fleet.gd")
	var Maps = load("res://game/maps.gd")
	var Battle = load("res://game/battle.gd")
	var rng = RandomNumberGenerator.new()
	rng.seed = 7

	ok("a carrier covers six cells, turned too", Fleet.cells("carrier", Fleet.at(5, 5), 0).size() == 6 and Fleet.cells("carrier", Fleet.at(5, 5), 1).size() == 6
		and Fleet.cells("carrier", Fleet.at(5, 5), 0) != Fleet.cells("carrier", Fleet.at(5, 5), 1))
	ok("a ship off the edge doesn't fit", Fleet.cells("destroyer1", Fleet.at(0, 3), 0).is_empty())
	var spec = Fleet.random(rng)
	var l = Fleet.layout(spec)
	ok("a random fleet: six ships, 19 cells, no overlaps", l is Dictionary and l.size() == 19, l.size() if l is Dictionary else l)
	var bad = spec.duplicate()
	bad.scout2 = bad.scout1
	ok("overlapping ships are refused", Fleet.layout(bad) is String)
	var partial = spec.duplicate()
	partial.erase("support")
	ok("every ship must be placed", str(Fleet.layout(partial)).contains("Support"))

	ok("open space is free; the Nebula maps block cells", Maps.blocked("open").is_empty() and Maps.blocked("asteroid_belt").size() > 5
		and Maps.blocked("twin_suns").size() == 18 and Maps.blocked("nebula_drift").size() == 20)
	ok("Nebula maps need the pack", Maps.playable("open", []) and !Maps.playable("twin_suns", []) and Maps.playable("twin_suns", ["nebula"]))
	var on_suns = Fleet.random(rng, Maps.blocked("twin_suns"))
	var ls = Fleet.layout(on_suns, Maps.blocked("twin_suns"))
	ok("a random fleet avoids the map's asteroids", ls is Dictionary and !ls.keys().any(func(c): return Maps.blocked("twin_suns").has(c)))

	var b = Battle.new("open")
	ok("no firing before both fleets are placed", !b.fire(0, 0).ok)
	b.place(0, spec)
	b.place(1, Fleet.random(rng))
	var enemy_cell = b.fleets[1].keys()[0]
	var empty_cell = range(216).filter(func(c): return !b.fleets[1].has(c))[0]
	ok("seat 1 can't fire out of turn", b.fire(1, 0).error == "Not your turn")
	ok("a hit", b.fire(0, enemy_cell).result == "hit" and b.turn == 1)
	b.fire(1, b.ai_shot(1, rng))
	ok("the same cell can't be fired at twice", !b.fire(0, enemy_cell).ok)
	ok("a miss", b.fire(0, empty_cell).result == "miss")
	var v = b.view(0)
	ok("a view hides the enemy's ships until they sink", v.enemy_sunk.is_empty() and !v.has("fleets") and v.outgoing.size() == 2 and v.fleet == spec)
	var last = sink_all(b, 0)
	ok("sinking every ship wins", last.get("winner", -1) == 0 and b.winner == 0 and b.sunk_of(1).size() == 6, last)
	ok("sunk ships show on the winner's view", b.view(0).enemy_sunk.size() == 6)
	ok("fewer shots score more", Battle.points(19) > Battle.points(100) and Battle.points(500) == 100)

	var b2 = Battle.new("twin_suns")
	b2.place(0, Fleet.random(rng, b2.blocked))
	b2.place(1, Fleet.random(rng, b2.blocked))
	ok("a sun can't be fired at", !b2.fire(0, b2.blocked.keys()[0]).ok)
	var b3 = Battle.new("open")
	b3.place(0, Fleet.random(rng))
	b3.place(1, spec)
	b3.fire(0, Fleet.cells("carrier", int(spec.carrier[0]), int(spec.carrier[1]))[0])
	b3.turn = 0
	var follow = b3.ai_shot(0, rng)
	var hit_at = Fleet.xy(Fleet.cells("carrier", int(spec.carrier[0]), int(spec.carrier[1]))[0])
	ok("the computer fires next to a hit", (Fleet.xy(follow) - hit_at).length() == 1, [Fleet.xy(follow), hit_at])

	# The S2P server's rules, with views caught instead of sent.
	var Match = load("res://game/match.gd")
	var m = Match.new()
	root.add_child(m)
	var sent = {}
	m.send_view = func(peer, v): sent[peer] = v
	m.serve_new()
	m.server_join(11)
	m.server_join(22)
	ok("two players get seats 0 and 1", sent[11].seat == 0 and sent[22].seat == 1 and sent[22].players == 2)
	m.server_join(33)
	ok("a third is turned away", str(sent[33].get("error", "")).contains("full"))
	m.server_map(22, "twin_suns")
	ok("only seat 0 chooses the map", m.map == "open")
	m.server_map(11, "twin_suns")
	ok("seat 0's map goes to both", m.map == "twin_suns" and sent[22].map == "twin_suns")
	var blocked = Maps.blocked("twin_suns")
	var f1 = Fleet.random(rng, blocked)
	var f2 = Fleet.random(rng, blocked)
	m.server_place(11, "open", f1)
	ok("one fleet in: not ready yet", sent[11].phase == "battle" and !sent[11].ready)
	m.server_place(22, "open", f2)
	ok("both fleets in: the battle is on the chosen map", sent[22].ready and sent[22].map == "twin_suns" and sent[11].turn == 0)
	m.server_fire(22, 0)
	ok("out of turn is refused", sent[22].get("error", "") == "Not your turn")
	var target = m.battle.fleets[1].keys()[0]
	m.server_fire(11, target)
	ok("a hit shows to both: outgoing for one, incoming for the other", sent[11].outgoing.get(target) == "hit" and sent[22].incoming.get(target) == "hit")
	ok("neither view shows the other's fleet", sent[11].fleet == f1 and sent[22].fleet == f2)
	m.server_map(11, "open")
	ok("the map can't change mid-battle", m.map == "twin_suns")
	m.queue_free()

	# The real scene, against the computer.
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.get_node("%Match").ai_delay = 0
	ok("starts on the title", main.get_node("%Title").visible)
	main.open_setup(false)
	ok("the fleet screen, with 216 cells and Engage! off", main.get_node("%Setup").visible and main.get_node("%Placement").get_child_count() == 216 and main.get_node("%Ready").disabled)
	ok("Nebula maps are off without the pack", main.get_node("%MapPick").is_item_disabled(1))
	main._on_placement_picked(Fleet.at(5, 5))
	ok("clicking places the carrier", main.spec.has("carrier") and main.current_ship() == "support")
	main._on_placement_picked(Fleet.at(5, 5))
	ok("clicking a placed ship picks it up", !main.spec.has("carrier") and main.current_ship() == "carrier")
	main.rotate_ship()
	main._on_placement_picked(Fleet.at(5, 5))
	ok("rotated", main.spec.carrier[1] == 1)
	main.random_fleet()
	ok("Random fills the fleet", main.spec.size() == 6 and !main.get_node("%Ready").disabled)
	main.engage()
	await process_frame
	ok("Engage! starts the battle", main.get_node("%Battle").visible and main.my_turn(), main.get_node("%Turn").text)
	var mb = main.get_node("%Match").battle
	var miss = range(216).filter(func(c): return !mb.fleets[1].has(c))[0]
	main._on_enemy_picked(miss)
	for i in 10:
		await process_frame
	ok("a miss, then the computer fires back", mb.shots[0].get(miss) == "miss" and mb.shots[1].size() == 1 and main.my_turn())
	for c in mb.fleets[1].keys():
		if main.my_turn():
			main._on_enemy_picked(c)
			await process_frame
	ok("sinking the fleet wins", main.get_node("%End").visible and main.get_node("%EndTitle").text == "Victory", main.get_node("%EndText").text)
	ok("Play again", main.get_node("%NextRound").visible and main.get_node("%NextRound").text == "Play again")

	# The Nebula pack: owning it opens its maps; the store shows its price.
	main.set_entitlements([{"kind": "item", "ref": Maps.ITEM_REF, "qty": 1}])
	main.open_setup(false)
	ok("owning the pack opens its maps", !main.get_node("%MapPick").is_item_disabled(1) and main.owned_packs == ["nebula"])
	main._on_map_pick_item_selected(2)
	ok("picking Twin suns shows its suns", main.map == "twin_suns" and main.get_node("%Placement").get_child(Fleet.at(5, 3)).blocked)
	main.set_entitlements([])
	ok("without it, back to open space", main.map == "open")
	main.open_store()
	main.show_products([{"uuid": "p1", "kind": "item", "ref": Maps.ITEM_REF, "amount": 299, "currency": "usd"}])
	ok("the store shows the price; Buy needs a login", main.get_node("%PackPrice").text == "2.99 USD" and main.get_node("%BuyPack").disabled)

	# Tournament mode from the location's settings: best of 3.
	main.apply_settings({"tournament": true, "tournament_rounds": 3})
	main.show_screen("Title")
	ok("the title says tournament", main.get_node("%TournamentNote").visible and main.get_node("%TournamentNote").text.contains("best of 3"))
	main.open_setup(false)
	main.random_fleet()
	main.engage()
	main.battle_over(true, 30)
	ok("round 1 won: Next round", main.wins == [1, 0] and main.get_node("%NextRound").text == "Next round")
	main.next_round()
	ok("the next round keeps the count", main.wins == [1, 0] and main.get_node("%Setup").visible)
	main.random_fleet()
	main.engage()
	main.battle_over(true, 50)
	ok("two of three: the tournament is won", main.get_node("%EndText").text.contains("win the tournament") and !main.get_node("%NextRound").visible
		and main.tournament_points == Battle.points(30) + Battle.points(50))
	main.apply_settings({})
	ok("no settings: the game's default (off)", !main.tournament)

	main.open_scores()
	main.show_scores([{"player": "ana", "score": 1700, "created_on": "2026-12-07"}])
	ok("high scores list", main.get_node("%ScoreList").get_child_count() == 1 and main.get_node("%ScoresNote").text == "")
	main.show_screen("Online")
	main._on_join_pressed()
	ok("online needs a login", main.get_node("%LobbyStatus").text.contains("Log in"))
	print("SUMMARY  engage %d failed" % fails)
	quit()
