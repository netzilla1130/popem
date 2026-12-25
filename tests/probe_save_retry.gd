extends SceneTree

class SaveFaults:
	extends "res://scripts/main.gd"
	var fail_replace := true
	var fail_backup := false
	var damage_backup := false
	var fail_direct_readback := false
	var direct_writes := 0
	var direct_reads := 0
	var checking_direct := false

	func _replace_progress_file(temporary: String, path: String) -> bool:
		if path == SAVE_BACKUP_PATH and fail_backup:
			return false
		if path == SAVE_PATH and fail_replace:
			if damage_backup:
				ConfigFile.new().save(SAVE_BACKUP_PATH)
			return false
		return super._replace_progress_file(temporary, path)

	func _stage_progress_file(config: ConfigFile, path: String) -> bool:
		if path == SAVE_PATH:
			direct_writes += 1
			checking_direct = true
		var ok := super._stage_progress_file(config, path)
		checking_direct = false
		return ok

	func _read_progress_file(path: String) -> ConfigFile:
		if path == SAVE_PATH and checking_direct:
			direct_reads += 1
			if fail_direct_readback:
				return null
		return super._read_progress_file(path)

func _check(condition: bool, note: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(note)

func _init() -> void:
	var failures: Array[String] = []
	var cleanup = load("res://tests/test_cleanup.gd")

	var g := SaveFaults.new()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.coin_count = 101
	g._save_progress(2)
	_check(not g.last_progress_write_ok and g.direct_writes == 0 and not FileAccess.file_exists(g.SAVE_PATH), "no direct writes without backup", failures)
	_check(g.get("save_failure_shown") == true, "first failure visible", failures)
	g.fail_replace = false
	g._save_progress(2)
	_check(g.last_progress_write_ok, "restored normal writes", failures)
	g.coin_count = 202
	g.fail_backup = true
	g._save_progress(3)
	_check(not g.last_progress_write_ok and g.direct_writes == 0 and g._read_progress_file(g.SAVE_PATH).get_value("progress", "coins") == 101, "failed backup leaves primary intact", failures)
	g.fail_backup = false
	g.fail_replace = true
	g.damage_backup = true
	g._save_progress(3)
	_check(not g.last_progress_write_ok and g.direct_writes == 0 and g._read_progress_file(g.SAVE_PATH).get_value("progress", "coins") == 101, "bad backup prevents unsafe overwrite", failures)
	g.damage_backup = false
	await cleanup.finish(g, self)

	g = SaveFaults.new()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.coin_count = 202
	g._save_progress(3)
	_check(g.last_progress_write_ok and g.direct_writes == 1 and g.direct_reads == 1, "rename failure retries once and verifies", failures)
	_check(g._read_progress_file(g.SAVE_PATH).get_value("progress", "coins") == 202 and g._read_progress_file(g.SAVE_BACKUP_PATH).get_value("progress", "coins") == 101, "verified primary and prior backup", failures)
	_check(g.get("save_failure_shown") == false, "successful retry stays quiet", failures)
	g.coin_count = 303
	g.fail_direct_readback = true
	Engine.print_error_messages = false
	g._save_progress(4)
	Engine.print_error_messages = true
	_check(not g.last_progress_write_ok and g.direct_reads == 2 and g.direct_writes == 2, "direct readback failure reported", failures)
	var expected := {"zh": "进度没有存上，请检查存储空间", "zh_hant": "進度沒有存上，請檢查儲存空間", "en": "Progress not saved. Check storage space."}
	if g.has_method("_prompt_tag_text"):
		for lang in expected:
			g.settings_language = lang
			_check(g.call("_prompt_tag_text") == expected[lang], "notice " + lang, failures)
		g._process(1.0)
		var left = g.get("save_failure_left")
		Engine.print_error_messages = false
		g._save_progress(4)
		Engine.print_error_messages = true
		_check(left > 0.0 and g.get("save_failure_left") == left, "no extension on repeated failure", failures)
		g._process(5.0)
		Engine.print_error_messages = false
		g._save_progress(4)
		Engine.print_error_messages = true
		_check(g.get("save_failure_left") == 0.0, "no second warning", failures)
	else:
		_check(false, "no notice method", failures)
	await cleanup.finish(g, self)

	g = SaveFaults.new()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.progress_write_blocked = true
	var before := FileAccess.get_file_as_bytes(g.SAVE_PATH)
	# Suppress the intentional push_error inside _try_save_progress while testing blocked-write protection.
	Engine.print_error_messages = false
	g._save_progress(8)
	Engine.print_error_messages = true
	_check(not g.last_progress_write_ok and g.direct_writes == 0 and before == FileAccess.get_file_as_bytes(g.SAVE_PATH) and g.get("save_failure_shown") == true, "blocked write leaves disk untouched and shows warning", failures)
	await cleanup.finish(g, self)

	if failures.is_empty():
		print("SAVE_RETRY_PROBE_OK")
		quit(0)
	else:
		for failure in failures:
			printerr(failure)
		quit(1)
