extends SceneTree

func _touch(game, index: int, position: Vector2, pressed: bool, canceled: bool = false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = position
	event.pressed = pressed
	event.canceled = canceled
	game._input(event)

func _drag(game, index: int, position: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = position
	game._input(event)

func _start(game, level: int) -> void:
	game.current_level = level
	game._start_level()
	game._clear_level_intro()

func _mouse(game, position: Vector2, pressed: bool, emulated: bool = false) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = position
	event.pressed = pressed
	if emulated:
		event.device = InputEvent.DEVICE_ID_EMULATION
	game._input(event)

func _init() -> void:
	root.size = Vector2i(540, 960)
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var failures: Array[String] = []

	# On normal levels, an incidental second finger must not aim, fire, or cancel the held shot.
	for interruption in ["release", "cancel"]:
		_start(game, 1)
		_touch(game, 3, game._button_center("red"), true)
		var pull1: Vector2 = game._button_center("red") + Vector2(0.0, game.button_radius * game.MAX_PULL_RADIUS_MULTIPLIER * 0.7)
		_drag(game, 3, pull1)
		var held_position: Vector2 = game.drag_raw_position
		var held_color: String = game.drag_color
		_touch(game, 7, game._button_center("blue"), true)
		_drag(game, 7, pull1 + Vector2(30.0, 0.0))
		if game.drag_raw_position != held_position or game.drag_color != held_color:
			failures.append("level 1: second finger changed the held aim/color")
		_touch(game, 7, pull1, false, interruption == "cancel")
		if game.shots_used != 0 or not game.drag_active:
			failures.append("level 1: second finger %s ended the held shot" % interruption)
		_touch(game, 3, pull1, false)
		if game.shots_used != 1 or game.drag_active:
			failures.append("level 1: owning finger should release exactly one shot")
		for ball in game.balls:
			if not ball.is_target and ball.color_name != "red":
				failures.append("level 1: owning finger shot used the wrong color")

	# On color-mix levels (26+), a second finger on another primary intentionally hands off to 2-finger mixing.
	_start(game, 26)
	var mix_pull_offset := Vector2(0.0, game.button_radius * game.MAX_PULL_RADIUS_MULTIPLIER * 0.7)
	_touch(game, 3, game._button_center("red"), true)
	_drag(game, 3, game._button_center("yellow"))
	if not game.drag_mix_locked or game.drag_mix_result_color != "orange":
		failures.append("level 26: single-finger drag should lock orange before handoff")
	_touch(game, 7, game._button_center("blue"), true)
	if game.drag_mix_locked or game.drag_active or game.mix_touch_drags.size() != 2:
		failures.append("level 26: second finger should hand off into two-finger color mixing")
	_drag(game, 3, game._button_center("red") + mix_pull_offset)
	_drag(game, 7, game._button_center("blue") + mix_pull_offset)
	_touch(game, 3, game._button_center("red") + mix_pull_offset, false)
	_touch(game, 7, game._button_center("blue") + mix_pull_offset, false)
	if game.shots_used != 1:
		failures.append("level 26: two-finger mix handoff should fire one mixed shot (got %d)" % game.shots_used)
	var mix_launchers: Array = []
	for ball in game.balls:
		if not ball.is_target:
			mix_launchers.append(ball)
	if mix_launchers.size() != 2:
		failures.append("level 26: two-finger red+blue mix should launch two converging balls (got %d)" % mix_launchers.size())
	else:
		var mix_colors := [String(mix_launchers[0].color_name), String(mix_launchers[1].color_name)]
		mix_colors.sort()
		if mix_colors != ["blue", "red"] or mix_launchers[0].mix_batch_id <= 0 or mix_launchers[0].mix_batch_id != mix_launchers[1].mix_batch_id:
			failures.append("level 26: two-finger red+blue mix batch invalid (%s, ids %d/%d)" % [str(mix_colors), mix_launchers[0].mix_batch_id, mix_launchers[1].mix_batch_id])

	# Only the finger that pressed a power-up can complete its purchase.
	_start(game, 2)
	game.coin_count = 1000
	game.aimer_charges = 0
	game.aimer_armed = false
	game.powerup_help_seen["aimer"] = true
	game._layout_powerup_slots()
	var slot: Vector2 = game.powerup_slots["aimer"].get_center()
	_touch(game, 3, slot, true)
	_touch(game, 7, slot, true)
	_touch(game, 7, slot, false)
	if game.coin_count != 1000 or game.aimer_armed or not game.powerup_touch_active:
		failures.append("second finger completed or interrupted the power-up purchase")
	_touch(game, 3, slot, false)
	if game.coin_count != 1000 - game.AIMER_COST or not game.aimer_armed:
		failures.append("owning finger should still complete the power-up purchase")

	# Cancellation frees ownership for a new finger, including a nonzero index.
	_start(game, 1)
	var pull: Vector2 = game._button_center("red") + Vector2(0.0, game.button_radius * game.MAX_PULL_RADIUS_MULTIPLIER * 0.7)
	_touch(game, 3, game._button_center("red"), true)
	_drag(game, 3, pull)
	_touch(game, 3, pull, false, true)
	_touch(game, 7, game._button_center("red"), true)
	_drag(game, 7, pull)
	_touch(game, 7, pull, false)
	if game.shots_used != 1 or game.drag_active:
		failures.append("a new finger should work after the owning finger is canceled")

	# Synthesized mouse events cannot bypass ownership; a real mouse still fires.
	_start(game, 1)
	_touch(game, 3, game._button_center("red"), true)
	_drag(game, 3, pull)
	_mouse(game, pull, false, true)
	if game.shots_used != 0 or not game.drag_active:
		failures.append("an emulated mouse release ended the held touch")
	_touch(game, 3, pull, false)
	_touch(game, 7, pull, false)
	if game.shots_used != 1 or game.drag_active:
		failures.append("late non-owning release should not add another shot")
	_start(game, 1)
	_mouse(game, game._button_center("red"), true)
	_mouse(game, pull, false)
	if game.shots_used != 1 or game.drag_active:
		failures.append("normal mouse input should still fire")

	# Leaving a held gesture through the menu must not lock out later touches.
	_start(game, 1)
	_touch(game, 3, game._button_center("red"), true)
	game._return_to_start_menu()
	_touch(game, 7, game.start_menu_buttons["restart"].get_center(), true)
	game._clear_level_intro()
	_touch(game, 7, game._button_center("red"), true)
	_drag(game, 7, pull)
	_touch(game, 7, pull, false)
	if game.menu_active or game.shots_used != 1:
		failures.append("returning to the menu should free touch ownership")

	await load("res://tests/test_cleanup.gd").finish(game, self)
	if failures.is_empty():
		print("TOUCH_OWNERSHIP_PROBE_OK")
		quit(0)
	else:
		for failure in failures:
			printerr(failure)
		quit(1)
