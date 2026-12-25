extends SceneTree

func _init() -> void:
	root.size = Vector2i(540, 960)
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var failures: Array[String] = []

	for scenario in ["win", "lose", "two", "none"]:
		game.current_level = 2
		game._start_level()
		game._clear_level_intro()
		game.coin_count = 1000
		if scenario == "win":
			game.balls = game.balls.filter(func(b): return b.is_target and b.color_name == "red")
		if scenario != "none":
			game._activate_or_buy_color_bomb("red")
			if game.pending_color_bombs.size() != 1 or game.coin_count != 1000 - game.COLOR_BOMB_COST:
				failures.append("%s: red bomb was not paid and queued" % scenario)
		if scenario == "two":
			for _i in range(15):
				game._tick_play(1.0 / 60.0)
			game._activate_or_buy_color_bomb("yellow")
			if game.pending_color_bombs.size() != 2 or game.coin_count != 1000 - 2 * game.COLOR_BOMB_COST:
				failures.append("two: second bomb did not queue alongside first")
		game.shots_used = game.shot_limit
		game._check_level_failed()
		if scenario == "none":
			if not game.level_failed:
				failures.append("none: empty bomb queue should fail immediately")
			continue
		if game.level_failed:
			failures.append("%s: last miss should wait for queued bomb" % scenario)
		for _i in range(30 if scenario == "two" else 45):
			game._tick_play(1.0 / 60.0)
		if game._target_count_for_color("red") != 0:
			failures.append("%s: first bomb did not detonate on schedule" % scenario)
		if scenario == "two":
			if game.level_failed or game.pending_color_bombs.size() != 1:
				failures.append("two: second bomb should still be pending after first detonates")
			for _i in range(15):
				game._tick_play(1.0 / 60.0)
			if game._target_count_for_color("yellow") != 0:
				failures.append("two: second bomb did not detonate on schedule")
		if not game.pending_color_bombs.is_empty():
			failures.append("%s: pending bomb queue did not drain" % scenario)
		if scenario == "win":
			if game.level_failed or not (game.level_complete_pending or game.level_complete):
				failures.append("win: clearing last target via bomb did not trigger completion")
		else:
			if game.level_failed != (game._remaining_target_count() > 0):
				failures.append("%s: remaining targets did not determine failure state" % scenario)
			if scenario == "lose" and not game.level_failed:
				failures.append("lose: unmatched targets should lead to level failure")

	await load("res://tests/test_cleanup.gd").finish(game, self)
	if failures.is_empty():
		print("PENDING_COLOR_BOMBS_PROBE_OK")
		quit(0)
	else:
		for failure in failures:
			printerr(failure)
		quit(1)
