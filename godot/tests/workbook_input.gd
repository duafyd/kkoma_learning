extends SceneTree
var game
func _initialize() -> void:
	run.call_deferred()
func mouse(point: Vector2, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = point
	root.push_input(e, true)
func run() -> void:
	game = load("res://round.tscn").instantiate()
	game.save_path = "user://workbook_input_%d.cfg" % OS.get_process_id()
	game.audio_path = "user://workbook_input_audio_%d.cfg" % OS.get_process_id()
	root.add_child(game)
	game.select_age(5)
	game.pick_route("shop")
	game.lesson_number = 1
	game.reset_lesson_progress()
	game.open_card()
	await process_frame
	while game.page.intro_phase:
		game.page.continue_intro()
	var page = game.page
	var supply := Vector2(774,596)
	var tray := Vector2(740,400)
	mouse(supply, true)
	mouse(supply, false)
	assert(page.count == 4, "a tap moves exactly one")
	mouse(supply, true)
	var motion := InputEventMouseMotion.new()
	motion.position = tray
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(motion, true)
	mouse(tray, false)
	assert(page.count == 5, "a drag moves exactly one")
	mouse(supply, true)
	motion = InputEventMouseMotion.new()
	motion.position = Vector2(1220,200)
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(motion, true)
	mouse(Vector2(1220,200), false)
	assert(page.count == 5, "a wrong drop keeps quantity")
	page._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	assert(not is_instance_valid(page.dragging_node))
	page.count_clock.start(1)
	page._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert(page.count_clock.is_stopped())
	var save_path: String = game.save_path
	var audio_path: String = game.audio_path
	page.stop_voice()
	page.get_node("Chime").stop()
	page.get_node("Done").stop()
	for tween in get_processed_tweens():
		tween.kill()
	game.queue_free()
	await process_frame
	await create_timer(1.2).timeout
	DirAccess.remove_absolute(save_path)
	DirAccess.remove_absolute(audio_path)
	print("Workbook normal mouse tap, drag, wrong drop and pause passed")
	quit()
