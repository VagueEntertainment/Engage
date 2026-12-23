extends Control

## Engage: battleships in space. Play the computer, or another player online: an S2P match through a Thicket lobby,
## kept by a node-hosted Engage server (this same game, headless). The Nebula pack, a paid add-on, adds three maps.
## A location can turn on tournament mode (shared config): battles are best of N rounds, with their own high scores.

const Fleet = preload("res://game/fleet.gd")
const Maps = preload("res://game/maps.gd")
const Battle = preload("res://game/battle.gd")
const Pads = preload("res://game/pads.gd")
const ScoreRow = preload("res://components/score_row.tscn")
const MODE_ORDER = ["computer", "online", "tournament"]
const SPLASH_SECONDS := 1.0
const SPLASH_FADE_SECONDS := 0.4
const SEALS = {
	"aquarian": preload("res://assets/img/seal_aquarian.png"),
	"gormok": preload("res://assets/img/seal_gormok.png"),
}
## Achievements (declare them on the Dashboard with these keys).
const ACHIEVEMENTS = {
	"first_victory": "Win a battle",
	"sharpshooter": "Win a battle with 40 shots or fewer",
	"online_victory": "Win a battle online",
	"tournament_champion": "Win a tournament",
	"nebula_explorer": "Win a battle on a Nebula pack map",
}

var online := false
var seat := 0
var map := "open"
var spec := {}           # the fleet being placed
var placing := 0         # index in Fleet.ORDER of the ship being placed
var rotation_now := 0
var hover := -1
var view := {}           # the last view of the battle
var owned_packs := []    # packs this account owns ("nebula")
var pack_product := {}
var tournament := false
var rounds := 3
var wins := [0, 0]       # rounds won, by seat
var tournament_points := 0
var scored := false      # this battle's end has been counted
var joined := false
var info_ship := "carrier"       # ship shown in the Setup ship info panel
var battle_info_ship := "carrier" # ship shown in the Battle ship info panel
var race := "aquarian"          # the player's chosen race
var race_next_online := false    # Race screen: choose a race, then open the Online lobby
var _screen := ""                # the active screen
var _splash_tween: Tween
var _enter_tween: Tween
var _exit_tween: Tween

func _ready() -> void:
	Config.ensure_loaded()
	Service.auto_peer = true  # the SDK sets multiplayer_peer from each match_ready
	Service.from_peer.connect(_on_from_peer)
	Service.match_ready.connect(_on_match_ready)
	Service.lobby_updated.connect(_on_lobby_updated)
	Service.payment_updated.connect(_on_payment_updated)
	multiplayer.connected_to_server.connect(_on_connected)
	if Service.node_hosted:
		print("engage: node-hosted server")
		return
	%Placement.build({})
	_prepare_screen_motion()
	show_screen("Title")
	show_splash()
	Service.request_app_settings()
	refresh_packs()

#### Screens

## Show the legacy splash screen, then fade it away to reveal the title.
func show_splash() -> void:
	_kill_tween(_splash_tween)
	%Splash.visible = true
	%Splash.modulate = Color.WHITE
	_splash_tween = create_tween()
	_splash_tween.tween_interval(SPLASH_SECONDS)
	_splash_tween.tween_property(%Splash, "modulate:a", 0.0, SPLASH_FADE_SECONDS)
	_splash_tween.tween_callback(func(): %Splash.visible = false)

func show_screen(which:String) -> void:
	var screens = [%Title, %Race, %Online, %Setup, %Battle, %End, %Store, %Scores]
	var target: Control = null
	for s in screens:
		if str(s.name) == which:
			target = s
			break
	if target == null:
		return
	if which != _screen:
		_kill_tween(_enter_tween)
		_kill_tween(_exit_tween)
		var old_root: Control = null
		if _screen != "":
			for s in screens:
				if str(s.name) == _screen:
					old_root = s
					break
		var old_motion: Array = _motion_for(old_root) if old_root != null else []
		for s in screens:
			if s == target:
				s.visible = true
				s.process_mode = Node.PROCESS_MODE_INHERIT
				_reset_motion(s)
			elif s == old_root and !old_motion.is_empty():
				s.visible = true
				s.process_mode = Node.PROCESS_MODE_DISABLED
			else:
				s.visible = false
				s.process_mode = Node.PROCESS_MODE_INHERIT
				_reset_motion(s)
		if !old_motion.is_empty():
			_animate_exit(old_root)
		if !_motion_for(target).is_empty():
			_animate_enter(target)
		if which == "Setup":
			%PhasePopup.show_message("Placement Phase:", 1)
		elif which == "Battle":
			%PhasePopup.show_message("Battle Phase:", 2)
		else:
			%PhasePopup.hide_now()
		_screen = which
	if which == "Title":
		%VsComputer.grab_focus()
		%TournamentNote.visible = tournament
		%TournamentNote.text = "Tournament: best of %d rounds" % rounds
	elif which == "Race":
		%RaceAquarian.grab_focus()

## Legacy Placement/Targeting enter/exit motion: [node, "scale" or "alpha", seconds].
func _motion_for(root:Node) -> Array:
	match str(root.name):
		"Setup":
			return [
				[%Setup.get_node("PlacementFrame"), "scale", 0.5],
				[%Setup.get_node("SideFrame"), "alpha", 0.65],
				[%SetupShipInfo, "scale", 0.75],
				[%SetupDamageList, "scale", 0.85],
				[%SetupCounters, "scale", 0.65],
				[%SetupShipSelector, "alpha", 0.65],
			]
		"Battle":
			return [
				[%Grids, "scale", 0.5],
				[%Battle.get_node("BattleBar"), "alpha", 0.65],
				[%BattleNote, "alpha", 0.65],
				[%BattleShipInfo, "scale", 0.75],
				[%BattleDamageList, "scale", 0.85],
				[%BattleCounters, "scale", 0.65],
				[%BattleShipSelector, "alpha", 0.65],
			]
	return []

func _prepare_screen_motion() -> void:
	for root in [%Setup, %Battle]:
		for item in _motion_for(root):
			if item[1] == "scale":
				var node: Control = item[0]
				node.resized.connect(_center_pivot.bind(node))
				_center_pivot(node)

func _center_pivot(node:Control) -> void:
	node.pivot_offset = node.size * 0.5

func _reset_motion(root:Control) -> void:
	for item in _motion_for(root):
		var node: Control = item[0]
		node.scale = Vector2.ONE
		node.modulate = Color.WHITE

func _animate_enter(root:Control) -> void:
	var tw = create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	for item in _motion_for(root):
		var node: Control = item[0]
		var kind: String = item[1]
		var secs: float = item[2]
		if kind == "scale":
			_center_pivot(node)
			node.scale = Vector2.ZERO
			node.modulate = Color.WHITE
			tw.tween_property(node, "scale", Vector2.ONE, secs)
		else:
			node.scale = Vector2.ONE
			node.modulate.a = 0.0
			tw.tween_property(node, "modulate:a", 1.0, secs)
	_enter_tween = tw

func _animate_exit(root:Control) -> void:
	var tw = create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	for item in _motion_for(root):
		var node: Control = item[0]
		var kind: String = item[1]
		var secs: float = item[2]
		if kind == "scale":
			_center_pivot(node)
			tw.tween_property(node, "scale", Vector2.ZERO, secs)
		else:
			tw.tween_property(node, "modulate:a", 0.0, secs)
	tw.chain().tween_callback(func(): _finish_exit(root))
	_exit_tween = tw

func _finish_exit(root:Control) -> void:
	root.visible = false
	root.process_mode = Node.PROCESS_MODE_INHERIT
	_reset_motion(root)

func _kill_tween(tw:Tween) -> void:
	if tw != null and tw.is_valid() and tw.is_running():
		tw.kill()

## Legacy FleetSelect: pick Aquarian or Gormok before playing the computer or going online.
func open_race(for_online:bool) -> void:
	race_next_online = for_online
	show_screen("Race")

func _on_race_picked(chosen:String) -> void:
	race = chosen if chosen in Battle.RACES else "aquarian"
	if race_next_online:
		show_screen("Online")
	else:
		open_setup(false)

func _on_quit_pressed() -> void:
	get_tree().quit()

func _on_login_changed(_account:String) -> void:
	refresh_packs()

func username() -> String:
	return str(Service.network_data.get("username", ""))

#### Shared config: tournament mode

## The location's settings (on an arcade), else the game's defaults.
func apply_settings(s:Dictionary) -> void:
	var opts = Config.data.get("shared", {})
	var get_opt = func(k, d):
		if s.has(k):
			return s[k]
		return opts.get(k, {}).get("default", d) if opts.get(k) is Dictionary else d
	tournament = bool(get_opt.call("tournament", false))
	rounds = clampi(int(get_opt.call("tournament_rounds", 3)), 1, 9)
	if %Title.visible:
		show_screen("Title")

func rounds_to_win() -> int:
	return rounds / 2 + 1

#### The Nebula pack (paid add-on)

func refresh_packs() -> void:
	owned_packs = []
	refresh_maps()
	if username() != "":
		Service.get_entitlements()

func set_entitlements(list:Array) -> void:
	owned_packs = []
	for e in list:
		if e is Dictionary and str(e.get("kind", "")) == "item" and str(e.get("ref", "")) == Maps.ITEM_REF:
			owned_packs.append("nebula")
	refresh_maps()

## Pack maps can be picked once the pack is owned (online, only seat 0 picks).
func refresh_maps() -> void:
	for i in Maps.ORDER.size():
		%MapPick.set_item_disabled(i, !Maps.playable(Maps.ORDER[i], owned_packs) or (online and seat != 0))
	if online and seat != 0:
		return
	if !Maps.playable(map, owned_packs):
		set_map("open")

func open_store() -> void:
	show_screen("Store")
	%BuyPack.disabled = true
	if "nebula" in owned_packs:
		%PackPrice.text = "Owned. Pick a Nebula map when you place your fleet."
		%StoreNote.text = ""
		return
	%PackPrice.text = "…"
	%StoreNote.text = "" if username() != "" else "Log in to buy the pack."
	Service.get_products("", "item", Maps.ITEM_REF)

func show_products(list:Array) -> void:
	pack_product = {}
	for p in list:
		if p is Dictionary and str(p.get("ref", "")) == Maps.ITEM_REF:
			pack_product = p
	if pack_product.is_empty():
		%PackPrice.text = "Not on sale yet"
		return
	%PackPrice.text = "%.2f %s" % [int(pack_product.get("amount", 0)) / 100.0, str(pack_product.get("currency", "")).to_upper()]
	%BuyPack.disabled = username() == ""

func _on_buy_pack_pressed() -> void:
	if pack_product.is_empty():
		return
	%StoreNote.text = "Finish paying on your phone or in the browser."
	Service.checkout_qr([{"product_id": str(pack_product.uuid), "qty": 1}], "game", "", false, self, "Scan to buy the Nebula pack")

func _on_payment_updated(info:Dictionary) -> void:
	if str(info.get("status", "")) == "paid":
		%StoreNote.text = "Thank you! The Nebula maps are yours."
		Service.get_entitlements()

#### Placing the fleet

func open_setup(is_online:bool) -> void:
	online = is_online
	if !online:
		seat = 0
		wins = [0, 0]
		tournament_points = 0
	clear_fleet()
	%SetupNote.text = ""
	%SetupTitle.text = "Place your fleet"
	refresh_maps()
	set_map(map)
	show_screen("Setup")

func set_map(m:String) -> void:
	map = m
	%MapPick.select(Maps.ORDER.find(m))
	%Placement.race = race
	%Placement.build(Maps.blocked(m))
	for ship in spec.keys():
		if Fleet.layout(_only(ship), Maps.blocked(m)) is String:
			spec.erase(ship)
	_next_unplaced()
	show_placement()

## spec with only ship, for checking that one ship fits.
func _only(ship:String) -> Dictionary:
	var out = {}
	for s in Fleet.ORDER:
		out[s] = spec[ship] if s == ship else null
	return out

func _on_map_pick_item_selected(i:int) -> void:
	var m = Maps.ORDER[i]
	if !Maps.playable(m, owned_packs):
		%SetupNote.text = "That map comes with the Nebula pack."
		%MapPick.select(Maps.ORDER.find(map))
		return
	set_map(m)
	if online and seat == 0:
		%Match.choose_map(m)

func _next_unplaced() -> void:
	placing = Fleet.ORDER.size()
	for i in Fleet.ORDER.size():
		if !spec.has(Fleet.ORDER[i]):
			placing = i
			break

func current_ship() -> String:
	return Fleet.ORDER[placing] if placing < Fleet.ORDER.size() else ""

func occupied(except:String = "") -> Dictionary:
	var out = Maps.blocked(map)
	for ship in spec:
		if ship != except:
			for c in Fleet.cells(ship, int(spec[ship][0]), int(spec[ship][1])):
				out[c] = ship
	return out

## Places the current ship centered on cell, or picks up the ship already there.
func _on_placement_picked(cell:int) -> void:
	var taken = occupied()
	if taken.has(cell) and taken[cell] is String:
		spec.erase(taken[cell])
		placing = Fleet.ORDER.find(taken[cell])
		info_ship = taken[cell]
		show_placement()
		return
	var ship = current_ship()
	if ship == "":
		return
	var cs = Fleet.cells(ship, cell, rotation_now)
	if cs.is_empty() or cs.any(func(c): return taken.has(c)):
		%SetupNote.text = "%s doesn't fit there." % Fleet.SHIPS[ship].name
		return
	spec[ship] = [cell, rotation_now]
	%SetupNote.text = ""
	_next_unplaced()
	if current_ship() != "":
		info_ship = current_ship()
	show_placement()

func _on_placement_hovered(cell:int) -> void:
	hover = cell
	%Placement.set_cursor(cell)
	show_placement()

func rotate_ship() -> void:
	rotation_now = 1 - rotation_now
	show_placement()

func random_fleet() -> void:
	spec = Fleet.random(RandomNumberGenerator.new(), Maps.blocked(map))
	_next_unplaced()
	show_placement()

func clear_fleet() -> void:
	spec = {}
	placing = 0
	info_ship = Fleet.ORDER[0]
	show_placement()

func show_placement() -> void:
	var ship = current_ship()
	var preview = {}
	var ok = true
	if ship != "" and hover >= 0:
		var cs = Fleet.cells(ship, hover, rotation_now)
		preview = {ship: [hover, rotation_now]}
		var taken = occupied()
		ok = !cs.is_empty() and !cs.any(func(c): return taken.has(c))
	%Placement.show_fleet(spec, preview, ok)
	%Placing.text = "Place: %s (%d %s)" % [Fleet.SHIPS[ship].name, Fleet.SHIPS[ship].cells.size(), "cell" if Fleet.SHIPS[ship].cells.size() == 1 else "cells"] if ship != "" else "Fleet ready."
	%Ready.disabled = ship != "" or (online and !joined)
	_update_setup_status()

func _update_setup_status() -> void:
	%SetupShipInfo.set_ship(info_ship, race)
	%SetupShipSelector.set_race(race)
	%SetupShipSelector.select(info_ship)
	%SetupDamageList.update_fleet(spec, {})

func _on_setup_ship_picked(ship:String) -> void:
	info_ship = ship
	if !spec.has(ship):
		placing = Fleet.ORDER.find(ship)
	show_placement()

## The fleet is placed: start the battle (against the computer) or send it to the server.
func engage() -> void:
	if spec.size() < Fleet.ORDER.size():
		return
	scored = false
	if online:
		%Ready.disabled = true
		%SetupNote.text = "Waiting for the other player's fleet…"
		%Match.send_fleet(map, spec, race)
	else:
		var err = %Match.start_vs_computer(map, spec, race)
		if err != "":
			%SetupNote.text = err

#### Online: lobby, then an S2P match

func _on_join_pressed() -> void:
	if username() == "":
		%LobbyStatus.text = "Log in first: online play needs an account."
		return
	var name = %LobbyName.text.strip_edges()
	if name == "":
		name = "engage"
	%LobbyStatus.text = "Joining %s…" % name
	%Join.disabled = true
	Service.lobby_join(name, {"mode": "s2p", "max": 2, "min": 2})

func _on_lobby_updated(lobby) -> void:
	if !(lobby is Dictionary) or !%Online.visible:
		return
	var members = lobby.get("members", [])
	%LobbyStatus.text = "In lobby %s: %d of 2 players. The battle starts when two are in." % [str(lobby.get("name", "")), members.size()]
	Service.lobby_ready(true)

func _on_match_ready(info) -> void:
	if !(info is Dictionary):
		return
	if Service.node_hosted:
		if str(info.get("role", "")) == "host":
			serve_match(str(info.get("lobby", {}).get("id", "")))
		return
	if str(info.get("role", "")) != "player":
		return
	joined = false
	wins = [0, 0]
	tournament_points = 0
	%LobbyStatus.text = "Connecting to the battle…"
	open_setup(true)
	%SetupNote.text = "Connecting…"

func _on_connected() -> void:
	if online:
		%Match.join()

func leave_online() -> void:
	if online:
		Service.lobby_leave()
		if multiplayer.multiplayer_peer:
			multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	online = false
	joined = false
	%Match.battle = null
	%Join.disabled = false
	%LobbyStatus.text = ""
	show_screen("Title")

#### The server (a node-hosted, headless Engage)

func serve_match(lobby_id:String) -> void:
	print("engage: serving match %s" % lobby_id)
	%Match.serve_new()
	var had := false
	var end := Time.get_ticks_msec() + 3600 * 1000  # an hour at most
	while Time.get_ticks_msec() < end:
		await get_tree().create_timer(0.5).timeout
		var n := multiplayer.get_peers().size()
		had = had or n > 0
		if had and n == 0:
			break
	print("engage: match %s over" % lobby_id)
	%Match.serve_new()
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	Service.host_done(lobby_id)

#### The battle

func show_view(v:Dictionary) -> void:
	if str(v.get("phase", "")) == "setup":
		joined = true
		seat = int(v.get("seat", 0))
		refresh_maps()
		if str(v.get("map", "open")) != map:
			set_map(str(v.get("map", "open")))
		%SetupTitle.text = "Place your fleet" + (" (you choose the map)" if seat == 0 else "")
		%SetupNote.text = "Both players are in." if int(v.get("players", 1)) >= 2 else "Waiting for the other player…"
		show_placement()
		return
	if !bool(v.get("ready", false)):
		return
	view = v
	seat = int(v.get("seat", 0))
	if map != str(v.get("map", map)):
		map = str(v.map)
	var own_race = str(v.get("race", race))
	if !(own_race in Battle.RACES):
		own_race = "aquarian"
	var enemy_race = str(v.get("enemy_race", Battle.other_race(own_race)))
	if !(enemy_race in Battle.RACES):
		enemy_race = Battle.other_race(own_race)
	race = own_race
	if !%Battle.visible:
		%MyGrid.build(Maps.blocked(map))
		%EnemyGrid.build(Maps.blocked(map))
		battle_info_ship = "carrier"
		show_screen("Battle")
	%MyGrid.race = own_race
	%EnemyGrid.race = enemy_race
	%MySeal.texture = SEALS[own_race]
	%TheirSeal.texture = SEALS[enemy_race]
	%MyGrid.show_fleet(v.get("fleet", {}))
	%MyGrid.show_shots(v.get("incoming", {}))
	%EnemyGrid.show_fleet(v.get("enemy_sunk", {}))
	%EnemyGrid.show_shots(v.get("outgoing", {}))
	_update_battle_status(v)
	%MyFleet.text = "Your fleet: %d of 6 ships left" % (6 - v.get("my_sunk", []).size())
	%TheirFleet.text = "Enemy: %d of 6 ships left" % (6 - v.get("enemy_sunk", {}).size())
	%Round.text = "Round %d of %d, %d–%d" % [wins[0] + wins[1] + 1, rounds, wins[seat], wins[1 - seat]] if tournament else ""
	var winner = int(v.get("winner", -1))
	if winner >= 0:
		battle_over(winner == seat, int(v.get("shots", 0)))
	else:
		%Turn.text = "Your turn: fire!" if int(v.get("turn", 0)) == seat else ("The computer is aiming…" if !online else "Their turn…")

func _update_battle_status(v:Dictionary) -> void:
	%BattleShipInfo.set_ship(battle_info_ship, race)
	%BattleShipSelector.set_race(race)
	%BattleShipSelector.select(battle_info_ship)
	%BattleDamageList.update_fleet(v.get("fleet", {}), v.get("incoming", {}))

func _on_battle_ship_picked(ship:String) -> void:
	battle_info_ship = ship
	%BattleShipInfo.set_ship(battle_info_ship)
	%BattleShipSelector.select(battle_info_ship)

func my_turn() -> bool:
	return _screen == "Battle" and int(view.get("winner", -1)) < 0 and int(view.get("turn", -1)) == seat

func _on_enemy_picked(cell:int) -> void:
	if !my_turn():
		return
	%EnemyGrid.set_cursor(cell)
	%Match.shoot(cell)

func _on_match_problem(text:String) -> void:
	%BattleNote.text = text
	%SetupNote.text = text
	if _screen == "Setup":
		%Ready.disabled = false

func battle_over(won:bool, shots:int) -> void:
	if scored:
		return
	scored = true
	var points = Battle.points(shots) if won else 0
	wins[seat if won else 1 - seat] += 1
	%EndTitle.text = "Victory" if won else "Defeat"
	var lines = ["Enemy fleet destroyed in %d shots: %d points." % [shots, points] if won else "Your fleet is gone."]
	if won:
		unlock("first_victory")
		if shots <= 40:
			unlock("sharpshooter")
		if online:
			unlock("online_victory")
		if Maps.MAPS[map].pack != "":
			unlock("nebula_explorer")
	var over = true
	if tournament:
		tournament_points += points
		over = wins.max() >= rounds_to_win()
		lines.append("Rounds: you %d, them %d (best of %d)." % [wins[seat], wins[1 - seat], rounds])
		if over:
			var champion = wins[seat] > wins[1 - seat]
			lines.append("You win the tournament! %d points." % tournament_points if champion else "They win the tournament.")
			if champion:
				unlock("tournament_champion")
			submit("tournament", tournament_points)
	elif won:
		submit("online" if online else "computer", points)
	%EndText.text = "\n".join(lines)
	%NextRound.visible = tournament and !over or !tournament
	%NextRound.text = "Next round" if tournament and !over else "Play again"
	show_screen("End")

func next_round() -> void:
	if tournament and wins.max() >= rounds_to_win():
		wins = [0, 0]
		tournament_points = 0
	var keep_wins = wins.duplicate()
	var keep_points = tournament_points
	open_setup(online)
	wins = keep_wins
	tournament_points = keep_points
	if online:
		%SetupNote.text = "Place your fleet for the next battle."

func submit(mode:String, points:int) -> void:
	if username() != "" and points > 0:
		Service.submit_score(mode, username(), points)

func unlock(key:String) -> void:
	if username() != "":
		Service.unlock_achievement(key)

#### High scores

func open_scores() -> void:
	show_screen("Scores")
	%ScoreMode.select(2 if tournament else 0)
	_on_score_mode_item_selected(%ScoreMode.selected)

func _on_score_mode_item_selected(i:int) -> void:
	%ScoresNote.text = "Loading…"
	Service.request_scores(MODE_ORDER[maxi(i, 0)], 10)

func show_scores(list:Array) -> void:
	for c in %ScoreList.get_children():
		%ScoreList.remove_child(c)
		c.queue_free()
	for i in list.size():
		var r = ScoreRow.instantiate()
		%ScoreList.add_child(r)
		r.load_row(str(i + 1), str(list[i].get("player", "")), str(list[i].get("created_on", "")).left(10), str(list[i].get("score", 0)))
	%ScoresNote.text = "" if !list.is_empty() else "No scores yet."

func _on_from_peer(_id, type, data) -> void:
	match type:
		"scores":
			if %Scores.visible and data is Dictionary:
				show_scores(data.get("scores", []))
		"app_settings":
			if data is Dictionary:
				apply_settings(data.get("settings", {}))
		"entitlements":
			if data is Array:
				set_entitlements(data)
		"products":
			if data is Array and %Store.visible:
				show_products(data)
		"error":
			if %Online.visible and data is Dictionary and str(data.get("kind", "")).begins_with("lobby"):
				%LobbyStatus.text = str(data.get("error", ""))
				%Join.disabled = false

#### Keyboard and controllers: move over a grid, place or fire

func _unhandled_input(event:InputEvent) -> void:
	if event is InputEventKey and event.pressed and !event.echo and event.physical_keycode == KEY_R and _screen == "Setup":
		rotate_ship()
		return
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_Y and _screen == "Setup":
		rotate_ship()
		return
	var r = Pads.read(event)
	if r.is_empty():
		return
	var grid = %Placement if _screen == "Setup" else (%EnemyGrid if _screen == "Battle" else null)
	if grid == null:
		return
	var at = Fleet.xy(maxi(grid.cursor, 0))
	match r[1]:
		"left": at.x = posmod(at.x - 1, Fleet.COLUMNS)
		"right": at.x = posmod(at.x + 1, Fleet.COLUMNS)
		"up": at.y = posmod(at.y - 1, Fleet.ROWS)
		"down": at.y = posmod(at.y + 1, Fleet.ROWS)
		"accept":
			if _screen == "Setup":
				_on_placement_picked(grid.cursor)
			else:
				_on_enemy_picked(grid.cursor)
			get_viewport().set_input_as_handled()
			return
		_:
			return
	var cell = Fleet.at(at.x, at.y)
	if _screen == "Setup":
		_on_placement_hovered(cell)
	else:
		grid.set_cursor(cell)
	get_viewport().set_input_as_handled()
