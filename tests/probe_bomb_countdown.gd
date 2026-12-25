extends SceneTree

const TICK := 1.0 / 60.0
const GAP_FRAMES := 21
const SEED := 20261225

func _reset_level(game, level: int, coins: int) -> void:
	game.game_paused = false
	game.rng.seed = SEED
	game.fx_rng.seed = SEED + 1
	game.audio_rng.seed = SEED + 2
	game.current_level = level
	game._start_level()
	game._clear_level_intro()
	game.coin_count = coins
	game.pending_refund_notice = 0

func _buy_bomb(game, color_name: String, tracker: Dictionary) -> void:
	var before: int = game.pending_color_bombs.size()
	game._activate_powerup_by_id("bomb_%s" % color_name)
	if game.pending_color_bombs.size() <= before:
		return
	var entry: Dictionary = game.pending_color_bombs[game.pending_color_bombs.size() - 1]
	var played := int(entry.get("ticks_played", 0))
	var frames: Array = []
	for _i in range(played):
		frames.append(int(tracker["frame"]))
	var bombs: Array = tracker["bombs"]
	bombs.append({"color": color_name, "entry": entry, "played": played, "frames": frames, "gone": -1})

func _still_queued(game, entry: Dictionary) -> bool:
	for other in game.pending_color_bombs:
		if is_same(other, entry):
			return true
	return false

func _step_bombs(game, tracker: Dictionary, count: int) -> void:
	var bombs: Array = tracker["bombs"]
	for _i in range(count):
		game._process(TICK)
		tracker["frame"] = int(tracker["frame"]) + 1
		for bomb in bombs:
			var entry: Dictionary = bomb["entry"]
			var played := int(entry.get("ticks_played", 0))
			while played > int(bomb["played"]):
				bomb["played"] = int(bomb["played"]) + 1
				var frames: Array = bomb["frames"]
				frames.append(int(tracker["frame"]))
			if int(bomb["gone"]) < 0 and not _still_queued(game, entry):
				bomb["gone"] = int(tracker["frame"])

func _same_frames(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in range(a.size()):
		if int(a[i]) != int(b[i]):
			return false
	return true

func _init() -> void:
	root.size = Vector2i(540, 960)
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var failures: Array[String] = []

	# 1. Single color bomb: 3 countdown ticks total.
	_reset_level(game, 5, 3000)
	var t1 := {"frame": 0, "bombs": []}
	_buy_bomb(game, "red", t1)
	var bought1: Array = t1["bombs"]
	if bought1.size() != 1:
		failures.append("single: expected 1 queued bomb, got %d" % bought1.size())
	_step_bombs(game, t1, 120)
	var single_frames: Array = bought1[0]["frames"] if bought1.size() == 1 else []
	if single_frames.size() != 3:
		failures.append("single: expected 3 ticks, got %d (%s)" % [single_frames.size(), str(single_frames)])

	# 2. Three different colors queued together: only the oldest sounds, max 1 tick per frame, same rhythm as single.
	_reset_level(game, 5, 3000)
	var t2 := {"frame": 0, "bombs": []}
	_buy_bomb(game, "red", t2)
	_buy_bomb(game, "yellow", t2)
	_buy_bomb(game, "blue", t2)
	var bought2: Array = t2["bombs"]
	if bought2.size() != 3:
		failures.append("queue: expected 3 queued bombs, got %d" % bought2.size())
	_step_bombs(game, t2, 200)
	var total2 := 0
	var per_frame := {}
	for bomb in bought2:
		var frames2: Array = bomb["frames"]
		for f in frames2:
			total2 += 1
			per_frame[int(f)] = int(per_frame.get(int(f), 0)) + 1
	var worst_frame := 0
	for key in per_frame.keys():
		worst_frame = maxi(worst_frame, int(per_frame[key]))
	if total2 != 3:
		failures.append("queue: expected 3 total ticks, got %d" % total2)
	if worst_frame != 1:
		failures.append("queue: expected max 1 tick per frame, got %d" % worst_frame)
	var oldest_frames: Array = bought2[0]["frames"] if bought2.size() >= 1 else []
	if not _same_frames(oldest_frames, single_frames):
		failures.append("queue: oldest bomb rhythm %s != single %s" % [str(oldest_frames), str(single_frames)])

	# 3. Two bombs of the same color bought 21 frames apart: second refunds and stays silent.
	_reset_level(game, 5, 3000)
	var coins3: int = game.coin_count
	var t3 := {"frame": 0, "bombs": []}
	_buy_bomb(game, "red", t3)
	_step_bombs(game, t3, GAP_FRAMES)
	_buy_bomb(game, "red", t3)
	var bought3: Array = t3["bombs"]
	if bought3.size() != 2:
		failures.append("refund: expected 2 queued bombs, got %d" % bought3.size())
	_step_bombs(game, t3, 160)
	var total3 := 0
	for bomb in bought3:
		total3 += (bomb["frames"] as Array).size()
	var second3: int = (bought3[1]["frames"] as Array).size() if bought3.size() == 2 else -1
	if total3 != 3:
		failures.append("refund: expected 3 total ticks, got %d" % total3)
	if second3 != 0:
		failures.append("refund: expected refunded second bomb to play 0 ticks, got %d" % second3)
	if game.coin_count != coins3 - game.COLOR_BOMB_COST:
		failures.append("refund: expected net cost %d, coins %d -> %d" % [game.COLOR_BOMB_COST, coins3, game.coin_count])

	# 4. Two different colors bought 21 frames apart: handover plays 0 before first detonates and only 1 remaining tick after.
	_reset_level(game, 5, 3000)
	var t4 := {"frame": 0, "bombs": []}
	_buy_bomb(game, "red", t4)
	_step_bombs(game, t4, GAP_FRAMES)
	_buy_bomb(game, "yellow", t4)
	var bought4: Array = t4["bombs"]
	if bought4.size() != 2:
		failures.append("handover: expected 2 queued bombs, got %d" % bought4.size())
	_step_bombs(game, t4, 160)
	var total4 := 0
	for bomb in bought4:
		total4 += (bomb["frames"] as Array).size()
	var red_gone := int(bought4[0]["gone"]) if bought4.size() == 2 else -1
	var yellow_frames: Array = bought4[1]["frames"] if bought4.size() == 2 else []
	var before_handover := 0
	for f in yellow_frames:
		if int(f) <= red_gone:
			before_handover += 1
	if total4 != 4:
		failures.append("handover: expected 4 total ticks, got %d" % total4)
	if before_handover != 0:
		failures.append("handover: expected 0 ticks from second bomb before first detonates (frame %d), got %d (%s)" % [red_gone, before_handover, str(yellow_frames)])
	if yellow_frames.size() != 1:
		failures.append("handover: expected 1 remaining tick from second bomb, got %d (%s)" % [yellow_frames.size(), str(yellow_frames)])

	# 5. While paused, a queued bomb must neither count down nor tick.
	_reset_level(game, 5, 3000)
	var t5 := {"frame": 0, "bombs": []}
	_buy_bomb(game, "red", t5)
	game.game_paused = true
	var timer_before := float(game.pending_color_bombs[0].get("timer", 0.0)) if game.pending_color_bombs.size() == 1 else -1.0
	var ticks_before := int(game.pending_color_bombs[0].get("ticks_played", -1)) if game.pending_color_bombs.size() == 1 else -1
	for _i in range(60):
		game._process(TICK)
	var timer_after := float(game.pending_color_bombs[0].get("timer", -1.0)) if game.pending_color_bombs.size() == 1 else -2.0
	var ticks_after := int(game.pending_color_bombs[0].get("ticks_played", -2)) if game.pending_color_bombs.size() == 1 else -2
	if game.pending_color_bombs.size() != 1 or timer_after != timer_before or ticks_after != ticks_before:
		failures.append("paused: bomb changed while paused (count=%d timer=%f->%f ticks=%d->%d)" % [game.pending_color_bombs.size(), timer_before, timer_after, ticks_before, ticks_after])

	await load("res://tests/test_cleanup.gd").finish(game, self)
	if failures.is_empty():
		print("BOMB_COUNTDOWN_PROBE_OK")
		quit(0)
	else:
		for failure in failures:
			printerr(failure)
		quit(1)
