extends Node

## A match of Engage. Against the computer this machine keeps the battle. Online it's S2P: a node-hosted Engage
## server keeps it, players send their fleet and shots by RPC, and the server sends each player its own view. Every
## copy of the game has this node at the same path, so the RPCs meet.

signal view_changed(view:Dictionary)
signal problem(text:String)

const Battle = preload("res://game/battle.gd")
const Fleet = preload("res://game/fleet.gd")
const Maps = preload("res://game/maps.gd")

var battle = null          # here: against the computer, or on the server
var vs_computer := false
var rng := RandomNumberGenerator.new()
var seats := {}            # server: peer id -> seat 0 or 1
var map := "open"          # server: the map seat 0 chose for the next battle
var ai_delay := 0.6        # seconds the computer "thinks"
## Server: how a view reaches a peer (tests swap it).
var send_view:Callable = func(peer:int, v:Dictionary): show_view.rpc_id(peer, v)

#### Against the computer

func start_vs_computer(map:String, spec:Dictionary, race:String = "aquarian") -> String:
	vs_computer = true
	battle = Battle.new(map)
	var err = battle.place(0, spec, race)
	if err != "":
		return err
	battle.place(1, Fleet.random(rng, battle.blocked))
	_emit_local()
	return ""

#### Either way: what the player does

## Online, once connected to the server: take a seat.
func join() -> void:
	join_match.rpc_id(1)

## Online: seat 0 chooses the map (a Nebula pack map needs the pack on seat 0's account only).
func choose_map(m:String) -> void:
	pick_map.rpc_id(1, m)

func send_fleet(m:String, spec:Dictionary, race:String = "aquarian") -> void:
	place_fleet.rpc_id(1, m, spec, race)

func shoot(cell:int) -> void:
	if vs_computer:
		var r = battle.fire(0, cell)
		if !r.ok:
			problem.emit(r.error)
			return
		_emit_local()
		if battle.winner < 0 and battle.turn == 1:
			_computer_turn()
	else:
		fire.rpc_id(1, cell)

func _computer_turn() -> void:
	if ai_delay > 0:
		await get_tree().create_timer(ai_delay).timeout
	if battle == null or battle.winner >= 0:
		return
	battle.fire(1, battle.ai_shot(1, rng))
	_emit_local()

func _emit_local() -> void:
	var v = battle.view(0)
	v["ready"] = true
	v["phase"] = "battle"
	view_changed.emit(v)

#### The server (S2P)

## A new match on this host: no seats, no battle yet.
func serve_new() -> void:
	vs_computer = false
	battle = null
	map = "open"
	seats.clear()

func seat_of(peer:int) -> int:
	if !seats.has(peer):
		if seats.size() >= 2:
			return -1
		seats[peer] = 0 if !seats.values().has(0) else 1
	return int(seats[peer])

@rpc("any_peer", "call_remote", "reliable")
func join_match() -> void:
	server_join(multiplayer.get_remote_sender_id())

@rpc("any_peer", "call_remote", "reliable")
func pick_map(m:String) -> void:
	server_map(multiplayer.get_remote_sender_id(), m)

@rpc("any_peer", "call_remote", "reliable")
func place_fleet(m:String, spec:Dictionary, race:String) -> void:
	server_place(multiplayer.get_remote_sender_id(), m, spec, race)

@rpc("any_peer", "call_remote", "reliable")
func fire(cell:int) -> void:
	server_fire(multiplayer.get_remote_sender_id(), cell)

## A seat for peer, and the setup to everyone: {phase: "setup", seat, map, players}.
func server_join(peer:int) -> void:
	if seat_of(peer) < 0:
		send_view.call(peer, {"error": "This battle is full"})
		return
	_send_setup()

## Seat 0's map for the next battle; the others can't choose, and a battle under way keeps its map.
func server_map(peer:int, m:String) -> void:
	if seat_of(peer) != 0 or !Maps.MAPS.has(m) or (battle != null and battle.winner < 0):
		return
	map = m
	_send_setup()

func _send_setup() -> void:
	for peer in seats:
		send_view.call(peer, {"phase": "setup", "seat": seats[peer], "map": map, "players": seats.size()})

## A player's fleet and race, for the map seat 0 chose. A won battle makes way for the next round's.
func server_place(peer:int, _m:String, spec:Dictionary, race:String = "") -> void:
	var seat = seat_of(peer)
	if seat < 0:
		return
	if battle == null or battle.winner >= 0:
		battle = Battle.new(map)
	var err = battle.place(seat, spec, race)
	if err != "":
		send_view.call(peer, {"error": err})
		return
	_send_all()

func server_fire(peer:int, cell:int) -> void:
	var seat = seat_of(peer)
	if seat < 0 or battle == null:
		return
	var r = battle.fire(seat, cell)
	if !r.ok:
		send_view.call(peer, {"error": r.error})
		return
	_send_all()

func _send_all() -> void:
	for peer in seats:
		var v = battle.view(seats[peer])
		v["ready"] = battle.ready()
		v["phase"] = "battle"
		send_view.call(peer, v)

@rpc("authority", "call_remote", "reliable")
func show_view(v:Dictionary) -> void:
	if v.has("error"):
		problem.emit(str(v.error))
	else:
		view_changed.emit(v)
