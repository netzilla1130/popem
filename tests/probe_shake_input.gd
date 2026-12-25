extends SceneTree

func _press(game, mouse: bool, local: Vector2, down: bool, failures: Array[String]) -> void:
	var event: InputEvent = InputEventMouseButton.new() if mouse else InputEventScreenTouch.new()
	if mouse:
		event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	var viewport_pos: Vector2 = local + game.position
	event.position = viewport_pos
	game._input(event)
	if event.position != viewport_pos:
		failures.append("input handler must not mutate the shared event position")

func _init() -> void:
	root.size = Vector2i(540, 960)
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var failures: Array[String] = []

	for mouse in [false, true]:
		game.current_level = 2
		game._start_level()
		game._clear_level_intro()
		game.position = Vector2(6.0, 0.0)
		_press(game, mouse, game.pause_button_rect.end - Vector2.ONE, true, failures)
		if not game.game_paused:
			failures.append("pause edge hit failed during shake (mouse=%s)" % str(mouse))
		game.game_paused = false
		var center: Vector2 = game._button_center("red")
		_press(game, mouse, center + Vector2(game.button_radius - 1.0, 0.0), true, failures)
		if not (game.drag_active and game.drag_color == "red"):
			failures.append("launcher edge hit failed during shake (mouse=%s)" % str(mouse))
		if not game.drag_active:
			_press(game, mouse, center, true, failures)
		game.position = Vector2(-3.0, 4.0)
		var pull := center + Vector2(0.0, 76.0)
		if not mouse:
			var drag := InputEventScreenDrag.new()
			drag.position = pull + game.position
			game._input(drag)
			if not game.drag_raw_position.is_equal_approx(pull):
				failures.append("touch drag did not compensate for current shake offset")
		game.position = Vector2(5.0, -2.0)
		_press(game, mouse, pull, false, failures)
		if game.shots_used != 1 or absf(game.balls.back().velocity.x) >= 0.001:
			failures.append("vertical release skewed during shake (mouse=%s)" % str(mouse))
		var slot: Vector2 = game.powerup_bar_rect.get_center()
		_press(game, mouse, slot, true, failures)
		if not (game.powerup_touch_active and game.powerup_touch_start_position.is_equal_approx(slot)):
			failures.append("powerup bar touch misaligned during shake (mouse=%s)" % str(mouse))
		game._clear_powerup_touch()

	await load("res://tests/test_cleanup.gd").finish(game, self)
	if failures.is_empty():
		print("SHAKE_INPUT_PROBE_OK")
		quit(0)
	else:
		for failure in failures:
			printerr(failure)
		quit(1)
