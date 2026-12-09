extends Control

const Market := preload("res://market.tscn")
const Card := preload("res://fruit_card.tscn")
const Subjects := preload("res://subject_card.tscn")
const CatalogCard := preload("res://catalog_card.tscn")
const LessonPage := preload("res://lesson_page.tscn")
const WorkbookPage := preload("res://workbook_page.tscn")
const Workbook := preload("res://workbook.json")
const Paths := preload("res://workbook_paths.json")
const LessonBook := preload("res://lesson_book.json")
const Deck := preload("res://round_deck.gd")
const Profile := preload("res://profile.gd")
const BANK := preload("res://subject_cards.json")
const LEGACY_SHOP := ["word", "count", "english", "observe", "pattern", "trace"]
const ROUTES := ["hangul", "english", "numbers", "shop", "bakery"]
var save_path := "user://fruit_round.cfg"
var audio_path := "user://preferences.cfg"
var deck: Array = []
var results: Array = []
var index := 0
var number := 0
var route := "shop"
var writing_only := false
var saved := ConfigFile.new()
var page
var at_home := false
var pause_button: Button
var mode_button: Button
var menu: ColorRect
var profile: Panel
var profile_button: Button
var active_age := 4
var chosen_age := 4
var history_log: Array = []
var lesson_mode := ""
var lesson_number := 0
var lesson_step := 0
var lesson_entry: Dictionary
var lesson_nav: Array[Button] = []
var archive_buttons: Array[Button] = []

func _ready() -> void:
	get_tree().quit_on_go_back = false
	saved.load(save_path)
	# Previous versions had a single default age of four.
	var fallback := 4 if saved.has_section("round") or saved.has_section("menu") else 0
	chosen_age = clampi(int(saved.get_value("profile", "age", fallback)), 0, 5)
	if chosen_age == 1:
		chosen_age = 0
	var history = saved.get_value("profile", "history", [])
	if history is Array:
		history_log = history
	open_card(true)

func section(chosen: String, writing: bool) -> String:
	if chosen == "shop":
		return "round"
	return chosen + ("_writing" if writing else "_play")

func start_route(chosen: String, writing := false) -> void:
	if chosen not in ROUTES or chosen_age < 2:
		return
	lesson_mode = ""
	route = chosen
	writing_only = writing and Deck.TOPICS.has(route)
	var slot := section(route, writing_only)
	var stored = saved.get_value(slot, "deck", [])
	var history = saved.get_value(slot, "results", [])
	active_age = clampi(int(saved.get_value(slot, "age", 4)), 2, 5)
	number = maxi(0, int(saved.get_value(slot, "number", 0)))
	if valid_deck(stored, history):
		deck = stored.duplicate()
		results = history.duplicate(true)
		index = results.size()
		if index < deck.size():
			save_progress()
			open_card()
			return
		number += 1
	else:
		deck = []
	new_round()

func valid_deck(stored: Variant, history: Variant) -> bool:
	var length := 3 if Deck.TOPICS.has(route) else 5
	if not stored is Array or not history is Array or stored.size() != length or history.size() > length:
		return false
	for i in stored.size():
		var key = stored[i]
		if not key is String or stored.count(key) != 1 or Deck.CATALOG.data.has(key) != Deck.CATALOG.data.has(stored[0]):
			return false
		if Deck.CATALOG.data.has(key):
			var prefix := str(key).split("-")[0]
			if prefix.substr(1) != str(active_age):
				return false
			if route == "shop" and not key.begins_with("F"):
				return false
			if route == "bakery" and not key.begins_with("B"):
				return false
			if Deck.TOPICS.has(route) and (key[3] != Deck.TOPICS[route] or (writing_only and not key.begins_with("W"))):
				return false
		elif route == "shop":
			if key not in LEGACY_SHOP:
				return false
		elif not BANK.data.has(key) or BANK.data[key].subject != route or (writing_only and BANK.data[key].task != "write"):
			return false
		if i < history.size():
			var result = history[i]
			if not result is Dictionary or result.get("kind") != key or result.get("outcome") not in ["direct", "helped", "skipped"]:
				return false
	return true

func new_round() -> void:
	active_age = maxi(2, chosen_age)
	var slot := section(route, writing_only)
	var seen: Array = saved.get_value(slot, "seen", [])
	var practice: Array = saved.get_value(slot, "practice", [])
	deck = Deck.generate(route, active_age, writing_only, seen, deck, practice)
	results = []
	index = 0
	save_progress()
	open_card()

func save_progress() -> void:
	var slot := section(route, writing_only)
	saved.set_value(slot, "deck", deck)
	saved.set_value(slot, "age", active_age)
	saved.set_value("profile", "age", chosen_age)
	saved.set_value("profile", "history", history_log)
	saved.set_value(slot, "number", number)
	saved.set_value(slot, "index", results.size())
	saved.set_value(slot, "results", results)
	saved.set_value("menu", route, writing_only)
	write_save()

func write_save() -> void:
	var pending := save_path + ".tmp"
	var error := saved.save(pending)
	if error == OK:
		error = DirAccess.rename_absolute(pending, save_path)
	if error != OK:
		push_error("Could not save play progress: " + error_string(error))

func lesson_section(chosen: String) -> String:
	return "workbook1_%d_%s" % [chosen_age, chosen]

func pick_route(chosen: String) -> void:
	route = chosen
	lesson_mode = "play"
	var slot := lesson_section(route)
	lesson_number = clampi(int(saved.get_value(slot, "scene", 0)), 0, 2)
	lesson_step = int(saved.get_value(slot, "step", 0))
	open_card()

func switch_mode() -> void:
	start_route(route, not writing_only)

func show_shelf(mode: String) -> void:
	lesson_mode = mode
	var slot := lesson_section(route) + "_" + mode
	lesson_number = int(saved.get_value(slot, "scene", 0))
	lesson_step = 0
	open_card()

func shelf_entries() -> Array:
	if lesson_mode == "play":
		return Workbook.data.routes["%d_%s" % [chosen_age, route]]
	var entries: Array = []
	var keys: Array = Workbook.data.cards[route]
	if lesson_mode == "writing" and chosen_age <= 3:
		keys = ["—", "│", "◯", "⌒", "zigzag"] if chosen_age == 3 else ["dot"]
	for key in keys:
		var entry: Dictionary = Workbook.data.items.get(key, {})
		var glyph: String = entry.get("symbol", key)
		var mode := "explore"
		if lesson_mode == "writing":
			mode = "free" if chosen_age == 2 else "trace"
		if mode == "trace" and not Paths.data.has(glyph):
			continue
		entries.append({"id": "shelf-" + lesson_mode + "-" + key, "title": entry.get("label", "손가락 그림"),
			"items": [key] if Workbook.data.items.has(key) else ["ball"], "target": glyph,
			"mode": mode, "prompt_voice": entry.get("voice", Workbook.data.shared["한 번 더 해 볼까?"]),
			"prompt": glyph + ("를 써 볼까?" if mode == "trace" else " — 톡 눌러 봐!"),
			"symbol": glyph if lesson_mode == "letters" or route == "numbers" else "",
			"letter": lesson_mode == "letters"})
		if route == "english" and lesson_mode in ["letters", "writing"] and chosen_age >= 4:
			var lower: Dictionary = entries.back().duplicate(true)
			lower.id += "-lower"
			lower.target = glyph.to_lower()
			lower.symbol = glyph.to_lower()
			entries.append(lower)
	return entries

func open_lesson() -> void:
	active_age = chosen_age
	var entries := shelf_entries()
	lesson_number = clampi(lesson_number, 0, entries.size() - 1)
	lesson_entry = entries[lesson_number]
	page = WorkbookPage.instantiate()
	page.kind = "workbook"
	page.subject = route
	page.script_data = lesson_entry
	page.reading_cards = lesson_mode in ["cards", "letters"]
	var slot := lesson_section(route) + ("_" + lesson_mode if lesson_mode != "play" else "")
	page.state = saved.get_value(slot, "state", {}).duplicate(true)
	if page.state.get("id", lesson_entry.id) != lesson_entry.id:
		page.state = {}
	page.restoring_result = bool(saved.get_value(slot, "complete", false))
	page.preferences_path = audio_path
	page.in_round = true
	page.checkpoint.connect(func(value: Dictionary):
		saved.set_value(slot, "scene", lesson_number)
		saved.set_value(slot, "state", value)
		write_save())
	page.exposure.connect(remember_exposure)
	page.lesson_done.connect(complete_lesson)
	page.advance_requested.connect(next_lesson)
	add_child(page)
	if lesson_mode == "play":
		add_lesson_button("Ⅱ 쉬기", Rect2(320, 27, 145, 60), pause_round)
	else:
		add_lesson_button("책으로", Rect2(320, 27, 145, 60), pick_route.bind(route))
		page.get_node("Replay").show()
	if Deck.TOPICS.has(route):
		add_lesson_button("낱말" if route != "numbers" else "수 카드", Rect2(475, 27, 130, 60), show_shelf.bind("cards"))
		add_lesson_button("써 보기", Rect2(615, 27, 145, 60), show_shelf.bind("writing"))
		if route in ["hangul", "english"]:
			add_lesson_button("글자", Rect2(770, 27, 115, 60), show_shelf.bind("letters"))

func add_lesson_button(caption: String, bounds: Rect2, action: Callable) -> Button:
	var button := make_button(caption, bounds, action)
	add_child(button)
	lesson_nav.append(button)
	return button

func save_lesson_step(value: int, primer_length: int) -> void:
	lesson_step = maxi(0, value - primer_length)
	var slot := lesson_section(route)
	saved.set_value(slot, "scene", lesson_number)
	saved.set_value(slot, "step", lesson_step)
	write_save()

func save_writing_step(value: int) -> void:
	lesson_step = value
	var slot := lesson_section(route) + "_writing"
	saved.set_value(slot, "scene", lesson_number)
	saved.set_value(slot, "step", value)
	write_save()

func remember_exposure(_title: String, voice_key: String, heard: bool) -> void:
	var slot := "lesson_exposure_%d" % active_age
	var kind := "heard" if heard else "seen"
	var visited: Array = saved.get_value(slot, kind, [])
	if not visited.has(voice_key):
		visited.append(voice_key)
		saved.set_value(slot, kind, visited)
		write_save()

func complete_lesson(assisted: bool, visual_help: bool) -> void:
	var slot := lesson_section(route) + ("_" + lesson_mode if lesson_mode != "play" else "")
	if not saved.get_value(slot, "complete", false):
		saved.set_value(slot, "scene", lesson_number)
		saved.set_value(slot, "complete", true)
		var recent: Array = saved.get_value(slot, "recent", [])
		recent.erase(lesson_number)
		recent.append(lesson_number)
		saved.set_value(slot, "recent", recent)
		var practice: Array = saved.get_value(slot, "practice", [])
		practice.erase(lesson_number)
		if assisted:
			practice.append(lesson_number)
		saved.set_value(slot, "practice", practice)
		var summary := {"title": lesson_entry.title, "observation": page.state.get("observation", "카드를 만졌어요"), "age": active_age, "direct": int(not assisted and not visual_help), "helped": int(assisted or visual_help), "skipped": 0}
		history_log.append(summary)
		if history_log.size() > 30:
			history_log.pop_front()
		saved.set_value("profile", "history", history_log)
		write_save()
	if lesson_mode != "play":
		return
	if is_instance_valid(page):
		add_lesson_button("또 해 보기", Rect2(427, 695, 238, 72), repeat_lesson)
		add_lesson_button("집으로", Rect2(680, 695, 166, 72), enter_home)
		page.get_node("Replay").position = Vector2(865, 695)
		page.get_node("Replay").size = Vector2(351, 72)

func repeat_lesson() -> void:
	reset_lesson_progress()
	open_card()

func reset_lesson_progress() -> void:
	lesson_step = 0
	var slot := lesson_section(route)
	saved.set_value(slot, "scene", lesson_number)
	saved.set_value(slot, "step", 0)
	saved.set_value(slot, "complete", false)
	saved.set_value(slot, "state", {"variant": bool(randi() % 2)})
	write_save()

func next_lesson() -> void:
	if lesson_mode == "play":
		var current := lesson_number
		var slot := lesson_section(route)
		var recent: Array = saved.get_value(slot, "recent", []).duplicate()
		recent.erase(current)
		recent.append(current)
		# First visit presents the planned sequence. Later loops can revisit a helped scene.
		var candidate := (current + 1) % shelf_entries().size()
		if recent.size() == shelf_entries().size():
			var practice: Array = saved.get_value(slot, "practice", [])
			candidate = recent.front()
			for assisted in practice:
				if assisted != current:
					candidate = assisted
					practice.erase(assisted)
					saved.set_value(slot, "practice", practice)
					break
		lesson_number = candidate
		reset_lesson_progress()
	else:
		lesson_number = (lesson_number + 1) % shelf_entries().size()
		lesson_step = 0
		var shelf_slot := lesson_section(route) + "_" + lesson_mode
		saved.set_value(shelf_slot, "scene", lesson_number)
		saved.set_value(shelf_slot, "state", {})
		saved.set_value(shelf_slot, "complete", false)
		write_save()
	open_card()

func clear_extra_buttons() -> void:
	for button in lesson_nav + archive_buttons:
		if is_instance_valid(button):
			remove_child(button)
			button.queue_free()
	lesson_nav.clear()
	archive_buttons.clear()

func open_card(show_home := false) -> void:
	clear_extra_buttons()
	at_home = show_home
	for button in [pause_button, mode_button, profile_button, profile]:
		if is_instance_valid(button):
			remove_child(button)
			button.queue_free()
	pause_button = null
	mode_button = null
	profile_button = null
	profile = null
	if is_instance_valid(page):
		var replay: Button = page.get_node("Replay")
		if replay.visibility_changed.is_connected(record_completion):
			replay.visibility_changed.disconnect(record_completion)
		page.stop_voice()
		page.get_node("Chime").stop()
		page.get_node("Done").stop()
		remove_child(page)
		page.queue_free()
	if at_home:
		page = Subjects.instantiate()
		page.kind = "hub"
		page.choosing_profile = chosen_age == 0
		for chosen in ROUTES:
			var slot := lesson_section(chosen)
			if saved.has_section(slot):
				page.resume_routes.append(chosen)
		page.preferences_path = audio_path
		page.route_selected.connect(pick_route)
		add_child(page)
		profile_button = make_button("보호자", Rect2(341, 27, 185, 60), open_profile)
		add_child(profile_button)
		if chosen_age == 0:
			open_profile()
		return
	if not lesson_mode.is_empty():
		open_lesson()
		return
	var is_end := index == deck.size()
	var key: String = "end" if is_end else str(deck[index])
	var catalog_round: bool = Deck.CATALOG.data.has(deck.front())
	if catalog_round:
		page = CatalogCard.instantiate()
		page.kind = "catalog_end" if is_end else key
		page.age = active_age
		page.venue = route
		page.subject = route
	elif route != "shop":
		page = Subjects.instantiate()
		page.kind = "subject_end" if is_end else key
		page.subject = route
	elif key == "count":
		page = Market.instantiate()
	else:
		page = Card.instantiate()
		page.kind = key
	page.in_round = true
	page.preferences_path = audio_path
	if key != "count":
		page.swap_options = (index + number) % 2 == 1
		for item in results:
			if item.outcome != "skipped":
				page.prizes.append(item.kind)
	add_child(page)
	if not is_end:
		remember_presented(key)
	page.advance_requested.connect(advance)
	if is_end:
		pause_button = make_button("놀이마당", Rect2(341, 27, 185, 60), enter_home)
	else:
		page.get_node("Speaker").text = "%s     %d / %d" % ["모모의 주문" if not Deck.TOPICS.has(route) else "모모", index + 1, deck.size()]
		page.get_node("Replay").visibility_changed.connect(record_completion)
		if index == deck.size() - 1:
			page.get_node("Replay").text = "모은 것 보기  →" if not Deck.TOPICS.has(route) else "다 했어!  →"
		pause_button = make_button("Ⅱ   잠깐 쉬기", Rect2(341, 27, 185, 60), pause_round)
	add_child(pause_button)
	if Deck.TOPICS.has(route):
		mode_button = make_button("다른 놀이" if writing_only else "따라 쓰기", Rect2(551, 27, 175, 60), switch_mode)
		add_child(mode_button)

func remember_presented(key: String) -> void:
	var slot := section(route, writing_only)
	var seen: Array = saved.get_value(slot, "seen", [])
	seen.erase(key)
	seen.append(key)
	if seen.size() > 60:
		seen.pop_front()
	saved.set_value(slot, "seen", seen)
	save_progress()

func store_result(outcome: String) -> void:
	var key: String = deck[index]
	results.append({"kind": key, "outcome": outcome})
	var slot := section(route, writing_only)
	if outcome == "helped":
		var practice: Array = saved.get_value(slot, "practice", [])
		practice.erase(key)
		practice.append(key)
		if practice.size() > 6:
			practice.pop_front()
		saved.set_value(slot, "practice", practice)
	if results.size() == deck.size():
		var summary := {"title": page.TITLES[route] if Deck.TOPICS.has(route) or route == "bakery" else "과일 가게", "age": active_age, "direct": 0, "helped": 0, "skipped": 0}
		for result in results:
			summary[result.outcome] += 1
		history_log.append(summary)
		if history_log.size() > 30:
			history_log.pop_front()
	save_progress()

func open_profile() -> void:
	if is_instance_valid(profile):
		return
	for button in page.route_buttons.values():
		button.disabled = true
	profile_button.hide()
	page.choosing_profile = true
	page.stop_voice()
	page.layer.hide()
	page.get_node("Listen").hide()
	page.get_node("Order").text = "안녕! 어른이랑 나이를 골라 줘."
	profile = Profile.new()
	profile.age = chosen_age
	profile.onboarding = chosen_age == 0
	profile.history = history_log
	profile.age_changed.connect(select_age)
	profile.returned.connect(enter_home)
	add_child(profile)
	if chosen_age >= 2:
		for chosen in ROUTES:
			var writing: bool = saved.get_value("menu", chosen, false)
			var slot := section(chosen, writing)
			var stored: Array = saved.get_value(slot, "deck", [])
			var cursor: int = saved.get_value(slot, "index", 0)
			if cursor >= stored.size():
				continue
			var bounds := Rect2(76 + 220 * archive_buttons.size(), 705, 208, 59)
			var button := make_button("지난 " + page.TITLES[chosen], bounds, start_route.bind(chosen, writing))
			add_child(button)
			archive_buttons.append(button)

func select_age(value: int) -> void:
	chosen_age = value
	saved.set_value("profile", "age", chosen_age)
	write_save()
	open_card(true)

func record_completion() -> void:
	if index >= deck.size() or results.size() != index or not page.get_node("Replay").visible:
		return
	var assistance: bool = deck[index] != "count" and page.helped
	store_result("helped" if assistance else "direct")

func advance() -> void:
	if index == deck.size():
		number += 1
		new_round()
		return
	record_completion()
	index += 1
	open_card()

func make_button(caption: String, bounds: Rect2, action: Callable) -> Button:
	var button: Button = page.get_node("Listen").duplicate(0)
	button.theme = page.theme
	button.show()
	button.text = caption
	button.position = bounds.position
	button.size = bounds.size
	button.pressed.connect(action)
	return button

func pause_round() -> void:
	if is_instance_valid(menu) or (lesson_mode.is_empty() and index >= deck.size()):
		return
	page.stop_voice()
	page.get_node("Chime").stop()
	page.get_node("Done").stop()
	page.cancel_hold()
	if page.has_method("reset_drag"):
		page.reset_drag()
	get_tree().paused = true
	menu = ColorRect.new()
	menu.process_mode = Node.PROCESS_MODE_ALWAYS
	menu.color = Color(0.12, 0.20, 0.18, 0.71)
	menu.size = size
	add_child(menu)
	menu.add_child(make_button("계속 놀기   ▶", Rect2(453, 233, 374, 86), resume_round))
	var lesson := not lesson_mode.is_empty()
	menu.add_child(make_button("다음 놀이   →" if lesson or Deck.TOPICS.has(route) else "다음 주문   →", Rect2(453, 354, 374, 86), skip_card))
	menu.add_child(make_button("놀이마당", Rect2(453, 475, 374, 86), enter_home))

func enter_home() -> void:
	lesson_mode = ""
	if is_instance_valid(menu):
		close_menu()
	index = results.size()
	open_card(true)

func resume_round() -> void:
	close_menu()
	page.repeat_line()

func close_menu() -> void:
	if not is_instance_valid(menu):
		return
	remove_child(menu)
	menu.queue_free()
	menu = null
	get_tree().paused = false

func skip_card() -> void:
	if not lesson_mode.is_empty():
		close_menu()
		var slot := lesson_section(route)
		if not saved.get_value(slot, "complete", false):
			history_log.append({"title": lesson_entry.title, "age": active_age, "direct": 0, "helped": 0, "skipped": 1})
			if history_log.size() > 30:
				history_log.pop_front()
			saved.set_value("profile", "history", history_log)
		next_lesson()
		return
	if results.size() == index:
		store_result("skipped")
	close_menu()
	advance()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():
		if is_instance_valid(menu):
			resume_round()
		elif at_home:
			if is_instance_valid(profile) and chosen_age > 0:
				enter_home()
			else:
				get_tree().quit()
		elif lesson_mode == "play":
			pause_round()
		elif not lesson_mode.is_empty():
			pick_route(route)
		elif index < deck.size():
			pause_round()
		else:
			enter_home()
