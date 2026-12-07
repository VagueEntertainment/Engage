extends SceneTree
## One side of a loopback battle over ENet, with the real scene at /root/Main (as in the game), no lobby.
## ROLE=server: keeps the battle. ROLE=client: places a random fleet and fires at every cell in turn until the
## battle ends. Run by tests/net_test.sh.

func _init():
	await process_frame
	var port = int(OS.get_environment("PORT"))
	var main = load("res://main.tscn").instantiate()
	main.name = "Main"
	root.add_child(main)
	await process_frame
	var peer = ENetMultiplayerPeer.new()
	var end = Time.get_ticks_msec() + 60000
	if OS.get_environment("ROLE") == "server":
		peer.create_server(port, 2)
		root.multiplayer.multiplayer_peer = peer
		main.get_node("%Match").serve_new()
		var had = false
		while Time.get_ticks_msec() < end:
			await create_timer(0.2).timeout
			var n = root.multiplayer.get_peers().size()
			had = had or n > 0
			if had and n == 0:
				break
		var b = main.get_node("%Match").battle
		print("%s  server kept a battle to its end  %s" % ["PASS" if b != null and b.winner >= 0 else "FAIL", b.winner if b else "none"])
		quit()
		return
	main.open_setup(true)
	peer.create_client("127.0.0.1", port)
	root.multiplayer.multiplayer_peer = peer
	while !main.joined and Time.get_ticks_msec() < end:
		await create_timer(0.1).timeout
	print("%s  joined, seat %d" % ["PASS" if main.joined else "FAIL", main.seat])
	while main.get_node("%SetupNote").text != "Both players are in." and Time.get_ticks_msec() < end:
		await create_timer(0.1).timeout
	main.random_fleet()
	main.engage()
	var next = 0
	while !main.get_node("%End").visible and Time.get_ticks_msec() < end:
		if main.my_turn():
			var shots = main.view.get("outgoing", {})
			while shots.has(next) or shots.has(str(next)):
				next += 1
			main._on_enemy_picked(next)
			var before = shots.size()
			while main.view.get("outgoing", {}).size() == before and Time.get_ticks_msec() < end:
				await create_timer(0.02).timeout
		await create_timer(0.02).timeout
	var t = main.get_node("%EndTitle").text
	print("%s  the battle ended for seat %d  %s" % ["PASS" if main.get_node("%End").visible else "FAIL", main.seat, t])
	print("RESULT %s" % t)
	await create_timer(0.5).timeout
	peer.close()
	await create_timer(0.5).timeout
	quit()
