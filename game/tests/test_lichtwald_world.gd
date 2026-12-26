extends SceneTree

const TEST_SAVE = "test_lichtwald_world"
var failures: int = 0
var world: Control
var bridge: Node
var save_file: Node


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	create_timer(30).timeout.connect(
		func():
			push_error("Lichtwald world test timed out.")
			quit(1)
	)
	save_file = root.get_node("SaveFile")
	if save_file.save_datas.has(TEST_SAVE):
		save_file.delete(TEST_SAVE)
	save_file.initialize(TEST_SAVE, TEST_SAVE)
	save_file.locale = "de"
	var scene: PackedScene = load("res://scenes/autostart/main/lichtwald_world.tscn")
	world = scene.instantiate()
	root.add_child(world)
	await process_frame
	bridge = world.get_node("RuleBridge")
	_check(bridge.get("_loaded"), "The world loads the active JSON package")
	_check(world.find_child("WorldPanel", true, false) != null, "The integrated world panel exists")
	_check(world.find_child("SuppliesPanel", true, false) != null, "The resource panel exists")
	_test_gather_and_craft()
	_test_capacity_and_invalid_action()
	_test_resource_gated_story()
	bridge.export_story_state()
	save_file.save_now()
	world.queue_free()
	await process_frame
	save_file.initialize(TEST_SAVE, "")
	world = scene.instantiate()
	root.add_child(world)
	await process_frame
	bridge = world.get_node("RuleBridge")
	var state: Dictionary = bridge.get_state()
	_check(
		state["story"]["runtime"]["currentNodeId"] == "good",
		"Save/reload resumes the exact outcome"
	)
	_check(
		int(save_file.resources["mut_sterne"]) == 15, "Reload does not repeat the outcome reward"
	)
	_check(
		int(save_file.resources["freundschaft"]) == 20, "Friendship uses the shared saved resource"
	)
	_check(state["flags"]["built_barrierefrei"] == true, "The world remembers the accessible path")
	var old_story: Dictionary = state.duplicate(true)
	old_story["resources"].erase("holz")
	old_story["resources"].erase("stein")
	save_file.story_state = old_story
	_check(bridge.restore_story_state(), "Older story saves accept newly added resources")
	_check(
		(
			bridge.get_state()["resources"].has("holz")
			and bridge.get_state()["resources"].has("stein")
		),
		"Missing resource totals are seeded without losing story progress"
	)
	_check(
		bridge.get_state()["story"]["runtime"]["currentNodeId"] == "good",
		"Additive resources do not restart the story"
	)
	world.queue_free()
	await process_frame
	save_file.delete(TEST_SAVE)
	save_file.initialize(TEST_SAVE, TEST_SAVE)
	_check(save_file.resources.is_empty(), "A fresh game does not inherit resource changes")
	_check(save_file.story_state == null, "A fresh game does not inherit story progress")
	save_file.delete(TEST_SAVE)
	if failures == 0:
		print("Lichtwald world tests passed.")
	else:
		push_error("Lichtwald world tests failed: %d" % failures)
	quit(0 if failures == 0 else 1)


func _test_gather_and_craft() -> void:
	save_file.resources["holz"] = 0
	save_file.resources["stein"] = 0
	var light: int = int(save_file.resources["lichttropfen"])
	var blocked: Dictionary = bridge.perform_resource_action("make_lichttropfen", true)
	_check(not blocked.get("available", true), "Crafting requires both materials")
	_check(int(save_file.resources["lichttropfen"]) == light, "A rejected craft grants nothing")
	_check(
		bridge.perform_resource_action("gather_holz").get("available", false),
		"Wood can be gathered"
	)
	_check(
		bridge.perform_resource_action("gather_stein").get("available", false),
		"Stones can be gathered"
	)
	_check(
		int(save_file.resources["holz"]) == 2 and int(save_file.resources["stein"]) == 1,
		"Gathering updates the real SaveFile resources"
	)
	_check(
		bridge.perform_resource_action("make_lichttropfen", true).get("available", false),
		"The JSON recipe crafts light"
	)
	_check(
		int(save_file.resources["holz"]) == 0 and int(save_file.resources["stein"]) == 0,
		"Crafting spends the declared materials once"
	)
	_check(
		int(save_file.resources["lichttropfen"]) == light + 10,
		"Crafting grants the declared light output"
	)


func _test_capacity_and_invalid_action() -> void:
	save_file.resources["lichttropfen"] = 999
	save_file.resources["holz"] = 2
	save_file.resources["stein"] = 1
	var full: Dictionary = bridge.perform_resource_action("make_lichttropfen", true)
	_check(full.get("reason") == "storage_full", "Full storage prevents crafting")
	_check(
		int(save_file.resources["holz"]) == 2 and int(save_file.resources["stein"]) == 1,
		"Full storage does not consume inputs"
	)
	save_file.resources["lichttropfen"] = 995
	bridge.perform_resource_action("make_lichttropfen", true)
	_check(
		int(save_file.resources["lichttropfen"]) == 999,
		"Craft output respects the package resource cap"
	)
	var invalid: Dictionary = bridge.perform_resource_action("missing-action")
	_check(not invalid.get("ok", true), "An unknown action is rejected explicitly")


func _test_resource_gated_story() -> void:
	save_file.resources["lichttropfen"] = 0
	bridge.story_advance("story_mission_spielplatz")
	var conversations: Array = [
		["hannah_listening", "weiter"],
		["juan_wishes", "listen"],
		["lina_wishes", "listen"],
		["tobi_wishes", "listen"],
		["oma_linde_wishes", "listen"]
	]
	for conversation in conversations:
		var chosen: Dictionary = bridge.story_select_conversation_choice(
			conversation[0], conversation[1], "world_" + conversation[0]
		)
		_check(chosen.get("available", false), "A conversation is playable in the shared world")
		bridge.story_advance("story_mission_spielplatz")
	var blocked: Dictionary = bridge.story_select_choice(
		"story_mission_spielplatz", "first_choice", "build_barrierefrei", "world_build_path"
	)
	_check(not blocked.get("available", true), "Story building is blocked without light")
	var surface: Node = world.get("story_surface")
	surface.refresh()
	var story_buttons: VBoxContainer = surface.get("buttons")
	for button in story_buttons.get_children():
		if button.disabled:
			_check(
				button.focus_mode == Control.FOCUS_NONE,
				"Keyboard navigation skips unavailable story choices"
			)
	_make_light(5)
	var built: Dictionary = bridge.story_select_choice(
		"story_mission_spielplatz", "first_choice", "build_barrierefrei", "world_build_path"
	)
	_check(built.get("available", false), "Gathered and crafted light unlocks a story choice")
	_check(int(save_file.resources["lichttropfen"]) == 0, "Story building spends the shared light")
	_make_light(5)
	bridge.story_select_choice(
		"story_mission_spielplatz", "second_choice", "add_ruhebereich", "world_build_quiet"
	)
	bridge.story_select_choice("story_mission_spielplatz", "check_outcome", "good", "world_good")
	_check(int(save_file.resources["mut_sterne"]) == 15, "The shared story grants courage")
	_check(int(save_file.resources["freundschaft"]) == 20, "The shared story grants friendship")
	world.get("story_surface").refresh()


func _make_light(count: int) -> void:
	for index in count:
		bridge.perform_resource_action("gather_holz")
		bridge.perform_resource_action("gather_stein")
		bridge.perform_resource_action("make_lichttropfen", true)


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
