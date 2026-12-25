extends SceneTree

func _touch(game, finger: int, pos: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = pos
	event.index = finger
	event.pressed = down
	game._input(event)

func _drag(game, finger: int, pos: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.position = pos
	event.index = finger
	game._input(event)

func _init() -> void:
	root.size = Vector2i(540, 960)
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var failures: Array[String] = []
	var pull := Vector2(0.0, 220.0)

	for level in range(26, 31):
		game.current_level = level
		game._start_level()
		game._clear_level_intro()
		var red: Vector2 = game._button_center("red")
		var yellow: Vector2 = game._button_center("yellow")
		var blue: Vector2 = game._button_center("blue")
		_touch(game, 0, red, true)
		_drag(game, 0, yellow)
		if not (game.drag_mix_locked and game.drag_mix_result_color == "orange"):
			failures.append("level %d: must lock orange before handoff" % level)
		_touch(game, 1, blue, true)
		if not (not game.drag_mix_locked and game.drag_mix_first_color == "" and game.drag_mix_result_color == "" and game.mix_touch_drags.size() == 2):
			failures.append("level %d: two-finger mix handoff failed to clear single-finger mix state" % level)
		_drag(game, 0, red + pull)
		_drag(game, 1, blue + pull)
		_touch(game, 0, red + pull, false)
		_touch(game, 1, blue + pull, false)
		game.balls = game.balls.filter(func(b): return b.is_target)
		var before: int = game.shots_used
		_touch(game, 0, blue, true)
		_drag(game, 0, blue + pull)
		_touch(game, 0, blue + pull, false)
		if game.shots_used != before or game._has_active_launcher_balls():
			failures.append("level %d: no blue target, must not fire phantom mixed shot" % level)
		game.balls[0].color_name = "blue"
		game.drag_mix_locked = true
		game.drag_mix_first_color = "red"
		game.drag_mix_result_color = "orange"
		_touch(game, 0, blue, true)
		if not (not game.drag_mix_locked and game.drag_mix_first_color.is_empty() and game.drag_mix_result_color.is_empty()):
			failures.append("level %d: stale mix state was not cleared on new touch" % level)
		_touch(game, 0, blue + pull, false)
		if game.shots_used != before + 1 or game._launcher_count_for_color("blue") != 1:
			failures.append("level %d: legal primary blue shot failed to fire once" % level)

	await load("res://tests/test_cleanup.gd").finish(game, self)
	if failures.is_empty():
		print("MIX_HANDOFF_PROBE_OK")
		quit(0)
	else:
		for failure in failures:
			printerr(failure)
		quit(1)
