extends SceneTree

const Round := preload("res://round.tscn")
const Book := preload("res://workbook.json")
var faults := 0
var game
var test_save := "user://workbook_test_%d.cfg" % OS.get_process_id()
var test_audio := "user://workbook_audio_%d.cfg" % OS.get_process_id()

func check(ok: bool, message: String) -> void:
	if not ok:
		faults += 1
		push_error(message)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	game = Round.instantiate()
	game.save_path = test_save
	game.audio_path = test_audio
	root.add_child(game)
	await process_frame
	for age in range(2, 6):
		game.chosen_age = age
		for menu in ["hangul","english","numbers","shop","bakery"]:
			game.pick_route(menu)
			await process_frame
			for number in 3:
				print("route ", age, " ", menu, " ", number)
				var page = game.page
				check(page.script_data.id == "%d-%s-%02d" % [age, menu, number + 1], "normal entry id")
				while page.intro_phase:
					page.continue_intro()
				check(not page.finished, "introduction is not completion")
				var data: Dictionary = page.script_data
				match data.mode:
					"explore":
						page.explore()
						page.explore()
						check(not page.finished, "free repetition")
						page.finish_page(true)
					"count":
						var previous: int = page.count
						page.check_count()
						check(page.count == previous, "submission preserves quantity")
						for attempt in 22:
							if page.count == int(data.target):
								break
							page.change_count(1 if page.count < int(data.target) else -1)
						page.check_count()
					"choose","match","quantity","compare","pattern":
						page.answer("wrong")
						check(not page.finished, "wrong option stays in scene")
						page.answer(str(data.target))
					"compose":
						for part in data.parts:
							page.add_piece(str(part))
					"sort":
						for attempt in 6:
							if not page.finished:
								page.sort_to(page.selected_item)
					"orders":
						for side in 2:
							for i in int(data.targets[side]):
								page.order_change(side, 1)
						page.check_orders()
				check(page.finished, "unit complete " + data.id)
				var size: int = game.history_log.size()
				game.complete_lesson(false, false)
				check(game.history_log.size() == size, "no duplicate completion")
				check(game.saved.get_value(game.lesson_section(menu), "complete", false), "persist completion")
				if number < 2:
					game.next_lesson()
					await process_frame
			# Cards, letters and every supported path must open through the real shelf.
			if menu in ["hangul","english","numbers"]:
				for mode in ["cards","letters","writing"]:
					if mode == "letters" and menu == "numbers":
						continue
					game.show_shelf(mode)
					await process_frame
					var entries: Array = game.shelf_entries()
					print("shelf ", age, " ", menu, " ", mode, " ", entries.size())
					for i in entries.size():
						if i not in [0, entries.size() - 1] and age != 5:
							continue
						game.lesson_number = i
						game.open_card()
						await process_frame
						var p = game.page
						while p.intro_phase:
							p.continue_intro()
						if p.script_data.mode == "trace":
							check(p.trace.strokes.size() > 0, "path " + str(p.script_data.target))
					game.enter_home()
					await process_frame
	game.chosen_age = 5
	game.pick_route("shop")
	game.lesson_number = 1
	game.reset_lesson_progress()
	game.open_card()
	await process_frame
	while game.page.intro_phase:
		game.page.continue_intro()
	game.page.change_count(-1)
	var stored: int = game.page.count
	game.enter_home()
	game.pick_route("shop")
	check(game.page.count == stored, "resume exact quantity")
	game.page.toggle_sound()
	check(not game.page.sound_on, "mute toggled")
	game.enter_home()
	game.pick_route("english")
	while game.page.intro_phase:
		game.page.continue_intro()
	check(not game.page.sound_on, "mute persists across routes")
	check(game.page.state.get("visual_used", false), "muted action recorded visually")
	print("WORKBOOK 60 units, shelves and resume, failures=", faults)
	game.page.stop_voice()
	game.page.get_node("Done").stop()
	game.page.get_node("Chime").stop()
	game.queue_free()
	await process_frame
	DirAccess.remove_absolute(test_save)
	DirAccess.remove_absolute(test_audio)
	await create_timer(1.2).timeout
	quit(1 if faults else 0)
