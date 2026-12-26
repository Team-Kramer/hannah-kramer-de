extends SceneTree
## Exhaustive, deterministic matrix against the shipped package and runtime.
## Run with -- --report /absolute/path/report.json.

const NPC_IDS := ["juan", "lina", "tobi", "oma_linde"]
const BUILD_IDS := ["barrierefrei", "rutsche", "fussball", "ruhebereich"]
const EXPECTED_COUNTS := {"good": 96, "middle": 128, "weak": 272}
const TIMEOUT_MS := 60000

var loader: GDScript
var runner: GDScript
var engine: GDScript
var pkg: Dictionary
var catalog: Dictionary
var story: Dictionary
var conversations: Array
var rules: Array
var initial: Dictionary
var prices: Dictionary = {}
var failures: Array = []
var cases: Array = []
var counts: Dictionary = {"good": 0, "middle": 0, "weak": 0}
var reached: Dictionary = {"storyNodes": {}, "dialogueNodes": {}, "choiceEdges": {}}
var expected: Dictionary = {"storyNodes": {}, "dialogueNodes": {}, "choiceEdges": {}}
var started_ms: int
var report_path := ""
var pattern := 0
var finished := false
var context := "setup"
var npc_choices: Dictionary = {}


func _initialize() -> void:
	started_ms = Time.get_ticks_msec()
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--report":
			if i + 1 < args.size() and args[i + 1].is_absolute_path():
				report_path = args[i + 1]
			else:
				_fail("--report requires an absolute path")
	call_deferred("_setup")


func _setup() -> void:
	create_timer(float(TIMEOUT_MS) / 1000.0).timeout.connect(_watchdog)
	# Runtime loading is intentional: script-mode must not precompile autoloads.
	loader = load("res://global/engine/package_loader.gd")
	runner = load("res://global/engine/story_run.gd")
	engine = load("res://global/engine/event_engine.gd")
	if loader == null or runner == null or engine == null:
		_fail("Production scripts could not load")
		_finish()
		return
	var loaded: Dictionary = loader.call("load_package", "res://content/active")
	if not _check(loaded.get("ok", false), "Active package invalid: %s" % [loaded.get("messages")]):
		_finish()
		return
	pkg = loaded["assembled"]
	catalog = loaded["catalog"]
	if not _check(pkg["stories"].has("story_mission_spielplatz"), "Mission story missing"):
		_finish()
		return
	story = pkg["stories"]["story_mission_spielplatz"]["story"]
	conversations = runner.call("flatten_conversations", pkg)
	rules = pkg["rules"].get("rules", [])
	initial = engine.call("initial_state", pkg)
	for node in story["nodes"]:
		expected["storyNodes"][node["id"]] = true
		for choice in node.get("choices", []):
			expected["choiceEdges"][_edge("story", node["id"], choice)] = true
	for conversation in conversations:
		for node in conversation["nodes"]:
			expected["dialogueNodes"][conversation["id"] + "/" + node["id"]] = true
			for choice in node.get("choices", []):
				expected["choiceEdges"][_edge(conversation["id"], node["id"], choice)] = true
	var first := _node("first_choice")
	var second := _node("second_choice")
	_check(
		(
			_ids(first.get("choices", []))
			== _sorted(
				[
					"build_barrierefrei",
					"build_rutsche",
					"build_fussball",
					"build_ruhebereich",
					"later"
				]
			)
		),
		"First build branches changed/missing"
	)
	_check(
		(
			_ids(second.get("choices", []))
			== _sorted(
				["add_barrierefrei", "add_rutsche", "add_fussball", "add_ruhebereich", "finish"]
			)
		),
		"Second build branches changed/missing"
	)
	_check(
		_ids(_node("check_outcome").get("choices", [])) == _sorted(["good", "middle", "weak"]),
		"Outcome branches changed/missing"
	)
	for build in BUILD_IDS:
		var price := 0
		for choice in first.get("choices", []):
			if choice["id"] == "build_" + build:
				for effect in choice.get("effects", []):
					if (
						effect.get("op") == "resource.spend"
						and effect.get("resourceId") == "lichttropfen"
					):
						price += int(effect["amount"])
		_check(price > 0, "Missing authored price for " + build)
		prices[build] = price
	if not failures.is_empty():
		_finish()
		return
	call_deferred("_run_pattern")


func _run_pattern() -> void:
	if not _within_budget():
		return
	context = "npc-%s" % _bits(pattern)
	npc_choices = {}
	for i in NPC_IDS.size():
		npc_choices[NPC_IDS[i] + "_wishes"] = (
			"listen" if (pattern & (1 << (3 - i))) == 0 else "distract"
		)
	var state: Dictionary = initial.duplicate(true)
	if not _ok(runner.call("begin_story", story, state, conversations, catalog, pkg), "begin"):
		_finish()
		return
	if not _opening(state):
		_finish()
		return
	var before := cases.size()
	_branch(state, "", null, [])
	_check(
		cases.size() - before == 31,
		"Expected 31 ordered traces for this NPC pattern, got %d" % (cases.size() - before)
	)
	pattern += 1
	if pattern < 16:
		call_deferred("_run_pattern")
	else:
		_finish()


func _opening(state: Dictionary) -> bool:
	for step in 24:
		_record(state)
		if _runtime(state)["currentNodeId"] == "first_choice":
			_check(
				state["flags"].get("encounter_schatten_der_eile_unlocked") == true,
				"Hannah rule did not fire"
			)
			_check(
				state["unlocks"]["combatEncounters"].get("encounter_schatten_der_eile") == true,
				"Hannah encounter not unlocked"
			)
			return true
		if _kind(state) == "conversationChoice":
			var conversation := _conversation(str(_runtime(state)["currentDialogueId"]))
			var choice_id := str(npc_choices.get(conversation["id"], "weiter"))
			if not _choose(state, conversation, choice_id, true):
				return false
		elif not _advance(state):
			return false
	_fail("Opening exceeded 24-step bound")
	return false


func _branch(state: Dictionary, first: String, second: Variant, builds: Array) -> void:
	if not _within_budget():
		return
	_record(state)
	var node_id := str(_runtime(state)["currentNodeId"])
	if ["good", "middle", "weak"].has(node_id):
		_case(state, first, second, builds, node_id)
		return
	if not _check(
		["first_choice", "second_choice", "check_outcome"].has(node_id),
		"Unexpected decision node " + node_id
	):
		return
	var eligible: Array = []
	for choice in _node(node_id).get("choices", []):
		var result: Dictionary = engine.call(
			"evaluate_condition", choice.get("when", {"all": []}), state, catalog
		)
		if not _ok(result, "condition " + choice["id"]):
			continue
		var available := bool(result.get("value", false))
		if available:
			eligible.append(choice["id"])
		else:
			var gated := state.duplicate(true)
			var rejection: Dictionary = runner.call(
				"select_story_choice",
				story,
				node_id,
				choice["id"],
				"gated-" + choice["id"],
				gated,
				conversations,
				catalog,
				pkg
			)
			_check(
				(
					rejection.get("ok") == true
					and rejection.get("available") == false
					and gated == state
				),
				"Ineligible choice mutated state: " + choice["id"]
			)
	_check(
		_sorted(eligible) == _expected_choices(node_id, builds),
		"Eligible branches differ from independent build intent at %s: %s" % [node_id, eligible]
	)
	for choice_id in eligible:
		var draft := state.duplicate(true)
		var next_builds := builds.duplicate()
		var next_first := first
		var next_second: Variant = second
		if node_id == "first_choice":
			next_first = choice_id
			if choice_id.begins_with("build_"):
				next_builds.append(choice_id.trim_prefix("build_"))
		elif node_id == "second_choice":
			next_second = choice_id
			if choice_id.begins_with("add_"):
				next_builds.append(choice_id.trim_prefix("add_"))
		if _choose(draft, _node(node_id), choice_id, false):
			_verify_totals(draft, next_builds, str(_runtime(draft)["currentNodeId"]))
			_branch(draft, next_first, next_second, next_builds)


func _expected_choices(node_id: String, builds: Array) -> Array:
	var light := _expected_light(builds)
	var result: Array = []
	if node_id == "check_outcome":
		result.append("weak")
		if builds.has("barrierefrei") and builds.size() >= 2:
			result.append("good")
		if not builds.has("barrierefrei") and (builds.has("rutsche") or builds.has("fussball")):
			result.append("middle")
	else:
		result.append("later" if node_id == "first_choice" else "finish")
		for build in BUILD_IDS:
			if not builds.has(build) and light >= int(prices[build]):
				result.append(("build_" if node_id == "first_choice" else "add_") + build)
	return _sorted(result)


func _choose(state: Dictionary, container: Dictionary, choice_id: String, dialogue: bool) -> bool:
	_record(state)
	var node_id := str(
		_runtime(state)["currentDialogueNodeId"] if dialogue else _runtime(state)["currentNodeId"]
	)
	var event_id := "%s/%s/%s" % [container["id"], node_id, choice_id]
	var choice: Dictionary = {}
	var choices: Array = container.get("choices", [])
	if dialogue:
		for node in container["nodes"]:
			if node["id"] == node_id:
				choices = node.get("choices", [])
	for item in choices:
		if item["id"] == choice_id:
			choice = item
	if not _check(not choice.is_empty(), "Choice missing: " + event_id):
		return false
	var result := _selection(state, container, choice_id, event_id, dialogue)
	if (
		not _ok(result, event_id)
		or not _check(result.get("available") == true, "Choice unexpectedly gated: " + event_id)
	):
		return false
	var scope := str(container["id"]) if dialogue else "story"
	reached["choiceEdges"][_edge(scope, node_id, choice)] = true
	var snapshot := state.duplicate(true)
	var duplicate := _selection(state, container, choice_id, event_id, dialogue)
	_check(
		duplicate.get("ok") == true and duplicate.get("duplicate") == true and state == snapshot,
		"Duplicate replayed effects: " + event_id
	)
	_record(state)
	return true


func _selection(
	state: Dictionary, container: Dictionary, choice_id: String, event_id: String, dialogue: bool
) -> Dictionary:
	if dialogue:
		return runner.call(
			"select_conversation_choice",
			container,
			choice_id,
			event_id,
			rules,
			state,
			conversations,
			catalog,
			pkg
		)
	return runner.call(
		"select_story_choice",
		story,
		container["id"],
		choice_id,
		event_id,
		state,
		conversations,
		catalog,
		pkg
	)


func _case(
	state: Dictionary, first: String, second: Variant, builds: Array, outcome: String
) -> void:
	context = (
		"npc-%s__%s__%s__%s"
		% [_bits(pattern), first, str(second) if second != null else "none", outcome]
	)
	var before := failures.size()
	_verify_totals(state, builds, outcome)
	_verify_relationships(state)
	_check(
		state["flags"].get("licht_rat_unlocked", false) == (outcome == "good"),
		"Good outcome unlock flag"
	)
	_check(
		state["flags"].get("schatten_der_eile_stronger", false) == (outcome == "middle"),
		"Middle outcome shadow flag"
	)
	# Save at the outcome, then continue both live and JSON-normalized runs.
	var restored: Dictionary = runner.call(
		"normalize_state_numbers", JSON.parse_string(JSON.stringify(state))
	)
	_check(restored == state, "JSON-normalized state differs")
	for amount in restored["resources"].values():
		_check(amount is int, "Restored resource is not normalized to int")
	var live := state.duplicate(true)
	var live_end := _complete(live, outcome)
	var restored_end := _complete(restored, outcome)
	_check(live_end == restored_end and live == restored, "Save round-trip continuation diverged")
	_verify_totals(live, builds, outcome)
	_verify_relationships(live)
	_check(
		live["story"]["runtime"]["appliedOutcomeNodeIds"].count(outcome) == 1,
		"Outcome effects applied more than once"
	)
	(
		cases
		. append(
			{
				"id": context,
				"npcChoices": npc_choices.duplicate(),
				"firstChoice": first,
				"secondChoice": second,
				"outcome": outcome,
				"expectedLight": _expected_light(builds),
				"finalNode": _runtime(live)["currentNodeId"],
				"finalDialogueNode": _runtime(live)["currentDialogueNodeId"],
				"completion": live_end,
				"resources": live["resources"].duplicate(),
				"relationships": live["relationships"].duplicate(),
				"saveRoundTrip": live == restored,
				"status": "passed" if failures.size() == before else "failed",
				"storyNodes": live["story"]["runtime"]["visits"].duplicate(),
			}
		)
	)
	counts[outcome] += 1


func _complete(state: Dictionary, outcome: String) -> String:
	for step in 16:
		if not _within_budget():
			return "timeout"
		_record(state)
		var node_id := str(_runtime(state)["currentNodeId"])
		if outcome == "weak" and node_id == "first_choice":
			_check(_kind(state) == "storyChoice", "Weak retry did not return to first choice")
			return "retry_bounded"
		if _kind(state) == "complete":
			_check(outcome != "weak", "Weak unexpectedly completed")
			return "complete"
		if (
			["continue", "continueConversation"].has(_kind(state))
			and _node(node_id).get("transitions", []).is_empty()
		):
			var dialogue := _kind(state) == "continueConversation"
			if dialogue:
				_check(
					(
						outcome == "middle"
						and node_id == "shadow"
						and _runtime(state)["currentDialogueNodeId"] == "fade"
					),
					"Unexpected terminal dialogue"
				)
			else:
				_check(outcome == "good" and node_id == "licht_rat", "Unexpected terminal beat")
			var terminal: Dictionary = runner.call(
				"advance_story", story, state, conversations, catalog, pkg
			)
			_check(
				terminal.get("ok") == true and terminal.get("status") == "complete",
				"Terminal continuation did not complete"
			)
			if dialogue:
				_check(
					_kind(state) == "complete",
					"Terminal shadow must persist pendingInput.kind=complete"
				)
			return "complete"
		var progressed: bool
		if _kind(state) == "conversationChoice":
			var conversation := _conversation(str(_runtime(state)["currentDialogueId"]))
			progressed = _choose(state, conversation, "stand_firm", true)
		else:
			progressed = _advance(state)
		if not progressed:
			return "failed"
	_fail("Continuation exceeded 16-step bound")
	return "failed"


func _verify_totals(state: Dictionary, builds: Array, outcome: String) -> void:
	var totals: Dictionary = initial["resources"].duplicate()
	totals["lichttropfen"] = _expected_light(builds)
	if outcome == "good":
		totals["mut_sterne"] += 15
		totals["freundschaft"] += 20
	_check(
		state["resources"] == totals,
		"Resource costs/rewards differ: expected %s, got %s" % [totals, state["resources"]]
	)
	for resource in pkg["resources"]["resources"]:
		var amount := int(state["resources"][resource["id"]])
		_check(
			(
				amount >= 0
				and amount >= int(resource.get("bounds", {}).get("min", 0))
				and amount <= int(resource.get("bounds", {}).get("max", 999999))
			),
			"Resource bounds: " + resource["id"]
		)


func _verify_relationships(state: Dictionary) -> void:
	var relationships: Dictionary = initial["relationships"].duplicate()
	for npc in NPC_IDS:
		var listened: bool = npc_choices[npc + "_wishes"] == "listen"
		relationships[npc] += 5 if listened else 0
		_check(
			state["flags"].get(npc + "_listened", false) == listened, "NPC listening flag: " + npc
		)
	_check(
		state["relationships"] == relationships, "Independent NPC relationship expectation differs"
	)


func _expected_light(builds: Array) -> int:
	var light := int(initial["resources"]["lichttropfen"])
	for build in builds:
		light -= int(prices[build])
	return light


func _advance(state: Dictionary) -> bool:
	var result: Dictionary = runner.call("advance_story", story, state, conversations, catalog, pkg)
	return (
		_ok(result, "advance")
		and _check(
			result.get("status") != "waiting" and result.get("status") != "branch_required",
			"Unexpected continuation status: " + str(result)
		)
	)


func _record(state: Dictionary) -> void:
	var runtime := _runtime(state)
	reached["storyNodes"][str(runtime["currentNodeId"])] = true
	if runtime.get("currentDialogueId") != null and runtime.get("currentDialogueNodeId") != null:
		var dialogue_node := (
			str(runtime["currentDialogueId"]) + "/" + str(runtime["currentDialogueNodeId"])
		)
		reached["dialogueNodes"][dialogue_node] = true


func _node(id: String) -> Dictionary:
	for node in story.get("nodes", []):
		if node["id"] == id:
			return node
	return {}


func _conversation(id: String) -> Dictionary:
	for conversation in conversations:
		if conversation["id"] == id:
			return conversation
	return {}


func _runtime(state: Dictionary) -> Dictionary:
	return state["story"]["runtime"]


func _kind(state: Dictionary) -> String:
	return str(_runtime(state).get("pendingInput", {}).get("kind", ""))


func _edge(scope: String, node: String, choice: Dictionary) -> String:
	return "%s/%s--%s-->%s" % [scope, node, choice["id"], choice["to"]]


func _bits(value: int) -> String:
	var result := ""
	for i in 4:
		result += str((value >> (3 - i)) & 1)
	return result


func _ids(items: Array) -> Array:
	var result: Array = []
	for item in items:
		result.append(item["id"])
	return _sorted(result)


func _sorted(items: Array) -> Array:
	var result := items.duplicate()
	result.sort()
	return result


func _ok(result: Dictionary, operation: String) -> bool:
	return _check(result.get("ok") == true, "%s: %s" % [operation, result])


func _check(condition: bool, message: String) -> bool:
	if not condition:
		_fail(message)
	return condition


func _fail(message: String) -> void:
	var text := context + ": " + message
	failures.append(text)
	printerr("STORY MATRIX FAILURE: " + text)


func _within_budget() -> bool:
	if finished:
		return false
	if Time.get_ticks_msec() - started_ms > TIMEOUT_MS:
		_watchdog()
		return false
	return true


func _watchdog() -> void:
	if not finished:
		_fail("60-second watchdog expired")
		_finish()


func _finish() -> void:
	if finished:
		return
	finished = true
	context = "summary"
	_check(cases.size() == 496, "Expected 496 cases, got %d" % cases.size())
	_check(
		counts == EXPECTED_COUNTS, "Outcome counts expected %s, got %s" % [EXPECTED_COUNTS, counts]
	)
	var coverage: Dictionary = {}
	var gaps: Dictionary = {}
	for domain in reached:
		coverage[domain] = _sorted(reached[domain].keys())
		gaps[domain] = []
		for id in expected[domain]:
			if not reached[domain].has(id):
				gaps[domain].append(id)
		gaps[domain].sort()
		_check(gaps[domain].is_empty(), "Coverage gaps in %s: %s" % [domain, gaps[domain]])
	var report := {
		"status": "passed" if failures.is_empty() else "failed",
		"caseCount": cases.size(),
		"outcomeCounts": counts,
		"coverage": coverage,
		"coverageGaps": gaps,
		"cases": cases,
		"durationMs": Time.get_ticks_msec() - started_ms,
		"failures": failures,
	}
	if not report_path.is_empty():
		var file := FileAccess.open(report_path, FileAccess.WRITE)
		if file == null:
			_fail("Cannot write report %s (error %s)" % [report_path, FileAccess.get_open_error()])
		else:
			file.store_string(JSON.stringify(report, "\t") + "\n")
			file.close()
	print(
		(
			"STORY MATRIX: %s | cases=%d good=%d middle=%d weak=%d | %dms | failures=%d"
			% [
				"PASS" if failures.is_empty() else "FAIL",
				cases.size(),
				counts["good"],
				counts["middle"],
				counts["weak"],
				Time.get_ticks_msec() - started_ms,
				failures.size(),
			]
		)
	)
	quit(0 if failures.is_empty() else 1)
