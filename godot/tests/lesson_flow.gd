extends SceneTree

const Round := preload("res://round.tscn")
const Book := preload("res://lesson_book.json")
var faults := 0
var save_path := "user://lessons_test_%d.cfg" % OS.get_process_id()
var audio_path := "user://lessons_audio_%d.cfg" % OS.get_process_id()
var game

func _initialize() -> void:
	run.call_deferred()

func check(value: bool, description: String) -> void:
	if not value:
		faults += 1
		push_error(description)

func launch() -> void:
	game = Round.instantiate()
	game.save_path = save_path
	game.audio_path = audio_path
	root.add_child(game)

func close_game() -> void:
	game.page.stop_voice()
	game.page.get_node("Done").stop()
	game.page.get_node("Chime").stop()
	game.queue_free()

func mouse_at(point: Vector2, down: bool) -> void:
	var mouse := InputEventMouseButton.new()
	mouse.position = point
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.device = InputEvent.DEVICE_ID_EMULATION
	mouse.pressed = down
	root.push_input(mouse, true)
	var touch := InputEventScreenTouch.new()
	touch.position = point
	touch.pressed = down
	root.push_input(touch, true)

func tap(point: Vector2) -> void:
	mouse_at(point, true)
	mouse_at(point, false)

func press(node: Control) -> void:
	tap(node.get_global_rect().get_center())

func swipe(origin: Vector2, destination: Vector2) -> void:
	mouse_at(origin, true)
	var motion := InputEventMouseMotion.new()
	motion.position = destination
	motion.relative = destination - origin
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(motion, true)
	mouse_at(destination, false)

func play_scene(page: Control, drag_object: bool, muted: bool) -> void:
	for n in 24:
		var at: int = page.step_index
		var title: String = page.script_data.title
		if page.finished:
			return
		var step: Dictionary = page.step
		check(ResourceLoader.exists("res://sound/lessons/" + step.cue[1] + ".wav"), title + " missing audio")
		check(page.get_node("Voice").playing != muted, title + " wrong audio state")
		for entry in step.get("props", []):
			var slot: String = entry.split("@")[1]
			check(page.props.has(slot), title + " missing prop")
		match step.motion:
			"show":
				await create_timer(maxf(page.clock.time_left + 0.12, 0.18)).timeout
			"trace":
				for i in page.trace.strokes.size() * 3:
					press(page.help_button)
					if page.finished or page.step_index != at:
						break
			"free":
				tap(Vector2(800, 450))
				await create_timer(1.16).timeout
			_:
				var origin: Vector2 = page.props[step.touch].get_global_rect().get_center()
				if step.motion == "move" and drag_object:
					swipe(origin, Vector2(1268, 648))
					check(not page.locked and page.step_index == at, title + " accepted bad drop")
					swipe(origin, page.AREAS[step.dest].get_center())
				else:
					tap(origin)
				check(page.locked, title + " did not accept action " + str(step))
				await create_timer(1.31).timeout
		for frame in 30:
			if page.finished or page.step_index > at:
				break
			await create_timer(0.12).timeout
		check(page.finished or page.step_index > at, title + " did not advance")
	check(false, page.script_data.title + " did not finish")

func run() -> void:
	Engine.time_scale = 7
	launch()
	await process_frame
	check(game.profile.onboarding and game.page.route_buttons.size() == 5, "Onboarding")
	var completed := 0
	for age in range(2, 6):
		game.select_age(age)
		for route in game.ROUTES:
			var expected: Array = Book.data.routes["%d_%s" % [age, route]]
			press(game.page.route_buttons[route])
			var muted := age % 2 == 1
			if game.page.sound_on == muted:
				press(game.page.get_node("Sound"))
			for chapter in 3:
				var page: Control = game.page
				check(page.script_data.title == expected[chapter].title, "Wrong first rotation or menu")
				if age == 2 and route == "english" and chapter == 0:
					check(page.step.cue[0] == "어? 바나나다!" and not muted, "English preceded Korean")
					await create_timer(page.clock.time_left + 0.08).timeout
					check(page.step.cue[0] == "Banana!", "Word did not follow Korean")
					close_game()
					await process_frame
					launch()
					press(game.page.route_buttons[route])
					page = game.page
					check(page.step_index == 1 and page.step.cue[0] == "Banana!", "Restart did not restore current introduction")
				await play_scene(page, chapter % 2 == 1, muted)
				completed += 1
				if age == 2 and route == "shop" and chapter == 0:
					var history: int = game.history_log.size()
					close_game()
					await process_frame
					launch()
					press(game.page.route_buttons[route])
					page = game.page
					check(page.finished and game.history_log.size() == history and page.get_node("Replay").visible, "Restart duplicated completion")
				press(page.get_node("Replay"))
			game.enter_home()
	for age in range(2, 6):
		game.select_age(age)
		for route in ["hangul", "english", "numbers"]:
			game.pick_route(route)
			if not game.page.sound_on:
				press(game.page.get_node("Sound"))
			game.show_shelf("cards")
			check(game.page.reading_cards and game.shelf_entries().size() >= 2, "Missing card shelf")
			if route == "numbers":
				check(game.page.props.has(game.page.step.touch) and game.page.props.has("topright"), "Number card lacks focus or numeral")
			game.next_lesson()
			game.show_shelf("writing")
			for i in game.shelf_entries().size():
				await play_scene(game.page, false, false)
				game.next_lesson()
			game.enter_home()
	close_game()
	Engine.time_scale = 1
	await create_timer(0.45).timeout
	DirAccess.remove_absolute(save_path)
	DirAccess.remove_absolute(audio_path)
	print("Curriculum gameplay: %d scenes, %d failures" % [completed, faults])
	quit(1 if faults else 0)
