extends Control

const FONT = preload("res://assets/font/noto_sans/woff/noto_sans.woff")
const INK = Color("#2a2440")
const CREAM = Color("#fff9ef")
const GOLD = Color("#f5b942")

var columns: GridContainer
var diary: VBoxContainer
var supplies: VBoxContainer
var community: VBoxContainer
var actions: VBoxContainer
var location_image: TextureRect
var notice: Label
var compact_resources: Label
var world_panel: PanelContainer
var _refresh_pending: bool = false
var _action_shortcuts: Array = []

@onready var bridge: Node = $RuleBridge
@onready var story_surface: StorySurface = $StorySurface


func _ready() -> void:
	_update_viewport_scale()
	theme = _make_theme()
	_build_surface()
	story_surface.setup(bridge)
	story_surface.changed.connect(_refresh)
	story_surface.open_story("story_mission_spielplatz")
	SignalBus.resource_updated.connect(_on_resource_updated)
	resized.connect(_resize_columns)
	get_tree().root.size_changed.connect(_resize_columns)
	_refresh()
	_resize_columns()
	if OS.has_feature("web") and OS.has_feature("lichtwald_harness"):
		var harness: GDScript = load("res://global/engine/playtest_bridge.gd")
		add_child(harness.new())


func _make_theme() -> Theme:
	var result := Theme.new()
	var font: FontFile = FONT.duplicate() as FontFile
	font.multichannel_signed_distance_field = true
	result.default_font = font
	result.default_font_size = 18
	result.set_color("font_color", "Label", INK)
	result.set_stylebox("panel", "PanelContainer", _box(Color(1, 0.976, 0.937, 0.97), 20))
	result.set_stylebox("normal", "Button", _box(Color("#fff4e3"), 12))
	result.set_stylebox("hover", "Button", _box(Color("#ede1ce"), 12))
	result.set_stylebox("pressed", "Button", _box(Color("#dfcbb0"), 12))
	result.set_stylebox("disabled", "Button", _box(Color("#e7e1d8"), 12))
	var focus: StyleBoxFlat = _box(Color(0, 0, 0, 0), 12)
	focus.set_border_width_all(3)
	focus.border_color = Color("#8b5b0d")
	result.set_stylebox("focus", "Button", focus)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		result.set_color(state, "Button", INK)
	result.set_color("font_disabled_color", "Button", Color("#625c69"))
	result.set_font_size("font_size", "Button", 18)
	return result


func _box(color: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	return style


func _build_surface() -> void:
	var background := TextureRect.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.texture = _asset_texture("bg_spielplatz")
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	move_child(background, 0)
	var dim := ColorRect.new()
	dim.color = Color(0.075, 0.10, 0.14, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	move_child(dim, 1)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	add_child(margin)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	margin.add_child(scroll)
	var page := VBoxContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation", 20)
	scroll.add_child(page)
	var title := _label(bridge.text("ui.title"), 34)
	title.add_theme_color_override("font_color", CREAM)
	page.add_child(title)
	var tagline := _label(bridge.text("ui.tagline"), 18)
	tagline.add_theme_color_override("font_color", CREAM)
	page.add_child(tagline)
	var toolbar := HFlowContainer.new()
	toolbar.add_theme_constant_override("h_separation", 12)
	toolbar.add_theme_constant_override("v_separation", 8)
	page.add_child(toolbar)
	var save := _button(bridge.text("ui.save"), _save_game)
	save.name = "SaveGame"
	toolbar.add_child(save)
	var language := _button("Deutsch / English", _change_language)
	language.name = "Language"
	toolbar.add_child(language)
	var home := _button(bridge.text("ui.home" if OS.has_feature("web") else "ui.quit"), _go_home)
	toolbar.add_child(home)
	columns = GridContainer.new()
	columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("h_separation", 20)
	columns.add_theme_constant_override("v_separation", 20)
	page.add_child(columns)
	diary = _panel(bridge.text("ui.diary"))
	diary.get_parent().name = "DiaryPanel"
	diary.add_child(_label(bridge.text("ui.diary_hint"), 16))
	var world: VBoxContainer = _panel(bridge.text("ui.world"))
	world.get_parent().name = "WorldPanel"
	world_panel = world.get_parent()
	compact_resources = _label("", 17)
	world.add_child(compact_resources)
	location_image = TextureRect.new()
	location_image.custom_minimum_size.y = 190
	location_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	location_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	location_image.texture = _asset_texture("bg_spielplatz")
	location_image.tooltip_text = str(bridge.get_asset("bg_spielplatz").get("artBrief", ""))
	world.add_child(location_image)
	world.add_child(_label(bridge.text("ui.gather_hint"), 17))
	actions = VBoxContainer.new()
	actions.name = "Actions"
	actions.add_theme_constant_override("separation", 8)
	world.add_child(actions)
	world.add_child(_label(bridge.text("ui.craft_hint"), 16))
	notice = _label(bridge.text("ui.save_hint"), 15)
	world.add_child(notice)
	story_surface.reparent(world)
	story_surface.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	story_surface.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	story_surface.size_flags_vertical = Control.SIZE_FILL
	world.add_child(
		_button(
			bridge.text("ui.story_resume"),
			story_surface.open_story.bind("story_mission_spielplatz")
		)
	)
	supplies = _panel(bridge.text("ui.resources"))
	supplies.get_parent().name = "SuppliesPanel"
	community = VBoxContainer.new()
	community.add_theme_constant_override("separation", 12)
	supplies.add_child(community)


func _panel(title: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	columns.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 16)
	panel.add_child(content)
	content.add_child(_label(title, 24))
	return content


func _label(text: String, font_size: int = 18) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label


func _button(text: String, pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.custom_minimum_size.y = 56
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(pressed)
	return button


func _resize_columns() -> void:
	_update_viewport_scale()
	var wide: bool = size.x >= 1100
	columns.columns = 3 if wide else 1
	columns.move_child(diary.get_parent(), 0 if wide else 2)
	columns.move_child(world_panel, 1 if wide else 0)
	columns.move_child(supplies.get_parent(), 2 if wide else 1)
	compact_resources.visible = not wide
	for panel: Control in columns.get_children():
		panel.custom_minimum_size.x = 0
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _update_viewport_scale() -> void:
	var pixel_ratio: float = 1.0
	if OS.has_feature("web"):
		pixel_ratio = maxf(1.0, float(JavaScriptBridge.eval("window.devicePixelRatio || 1")))
	var window: Window = get_tree().root
	var logical_size := Vector2i(Vector2(window.size) / pixel_ratio)
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	if window.content_scale_size != logical_size:
		window.content_scale_size = logical_size


func _refresh() -> void:
	if supplies == null:
		return
	_refresh_actions()
	_refresh_supplies()
	_refresh_diary()


func _clear(container: Container, keep: int = 0) -> void:
	for child in container.get_children().slice(keep):
		container.remove_child(child)
		child.queue_free()


func _refresh_actions() -> void:
	var focused_id: String = ""
	for button in actions.get_children():
		if button.has_focus():
			focused_id = str(button.name)
	_clear(actions)
	_action_shortcuts.clear()
	var resources_doc: Dictionary = bridge.get_pkg().get("resources", {})
	for domain in ["producers", "recipes"]:
		for action in resources_doc.get(domain, []):
			var recipe: bool = domain == "recipes"
			var id: String = str(action["id"])
			var label: String = bridge.text(str(action["nameKey"]))
			_action_shortcuts.append({"id": id, "recipe": recipe})
			if _action_shortcuts.size() <= 9:
				label += " [%d]" % _action_shortcuts.size()
			var button := _button(label, _perform_action.bind(id, recipe))
			button.name = id
			var status: Dictionary = bridge.resource_action_status(id, recipe)
			button.disabled = not status.get("available", false)
			button.focus_mode = Control.FOCUS_NONE if button.disabled else Control.FOCUS_ALL
			button.tooltip_text = (
				bridge.text("ui.not_enough")
				if status.get("reason") == "insufficient_resources"
				else label
			)
			actions.add_child(button)
	if focused_id != "":
		call_deferred("_focus_action", focused_id)


func _focus_action(id: String) -> void:
	if not is_inside_tree():
		return
	var button: Button = actions.get_node_or_null(id)
	if button != null and not button.disabled:
		button.grab_focus()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.ctrl_pressed or event.alt_pressed or event.meta_pressed or event.shift_pressed:
		return
	var index: int = event.keycode - KEY_1
	if index >= 0 and index < mini(9, _action_shortcuts.size()):
		var action: Dictionary = _action_shortcuts[index]
		_perform_action(action["id"], action["recipe"])
		get_viewport().set_input_as_handled()


func _perform_action(id: String, recipe: bool) -> void:
	var result: Dictionary = bridge.perform_resource_action(id, recipe)
	if not result.get("ok", false) or not result.get("available", false):
		notice.text = bridge.text(
			"ui.storage_full" if result.get("reason") == "storage_full" else "ui.action_unavailable"
		)
	else:
		notice.text = bridge.text("ui.save_hint")
	story_surface.refresh()
	_refresh()


func _refresh_supplies() -> void:
	_clear(supplies, 1)
	var compact: Array[String] = []
	for resource in bridge.get_pkg().get("resources", {}).get("resources", []):
		compact.append(
			(
				"%s: %d"
				% [
					bridge.text(str(resource["nameKey"])),
					int(SaveFile.resources.get(str(resource["id"]), 0))
				]
			)
		)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var icon := TextureRect.new()
		icon.texture = _asset_texture(str(resource["iconAssetId"]))
		icon.custom_minimum_size = Vector2(40, 40)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(icon)
		row.add_child(_label(bridge.text(str(resource["nameKey"])), 18))
		var amount := _label(str(SaveFile.resources.get(str(resource["id"]), 0)), 22)
		amount.autowrap_mode = TextServer.AUTOWRAP_OFF
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		amount.size_flags_horizontal = Control.SIZE_SHRINK_END
		row.add_child(amount)
		supplies.add_child(row)
	compact_resources.text = " | ".join(compact)
	community = VBoxContainer.new()
	community.add_theme_constant_override("separation", 10)
	supplies.add_child(community)
	community.add_child(_label(bridge.text("ui.community"), 22))
	var state: Dictionary = bridge.get_state()
	var flags: Dictionary = state.get("flags", {})
	community.add_child(
		_label(
			bridge.text(
				(
					"ui.community_ready"
					if flags.get("licht_rat_unlocked", false)
					else "ui.community_hint"
				)
			),
			17
		)
	)
	for flag in ["built_barrierefrei", "built_rutsche", "built_fussball", "built_ruhebereich"]:
		if flags.get(flag, false):
			community.add_child(_label(bridge.text("ui." + flag), 17))
	for npc in bridge.get_npcs():
		var relationship: int = int(state.get("relationships", {}).get(str(npc["id"]), 0))
		if relationship > 0:
			community.add_child(
				_label("%s  +%d" % [bridge.text(str(npc["displayNameKey"])), relationship], 16)
			)


func _refresh_diary() -> void:
	_clear(diary, 2)
	var story: Dictionary = bridge.get_story("story_mission_spielplatz")
	var runtime: Dictionary = bridge.get_state().get("story", {}).get("runtime", {})
	var visits: Array = runtime.get("visits", [])
	for node_id in visits.slice(maxi(0, visits.size() - 6), maxi(0, visits.size() - 1)):
		for node in story.get("nodes", []):
			if str(node["id"]) != str(node_id):
				continue
			var caption: String = bridge.text(
				str(node.get("captionKey", node.get("promptKey", "")))
			)
			var entry := VBoxContainer.new()
			entry.add_theme_constant_override("separation", 8)
			entry.add_child(_label(caption, 16))
			var asset: Dictionary = bridge.get_asset(
				str(node.get("illustration", {}).get("assetId", ""))
			)
			var art := _label(bridge.text("ui.art_pending"), 13)
			art.tooltip_text = str(asset.get("artBrief", ""))
			entry.add_child(art)
			diary.add_child(entry)


func _asset_texture(asset_id: String) -> Texture2D:
	var path: String = str(bridge.get_asset(asset_id).get("imagePath", ""))
	if path != "" and ResourceLoader.exists(path):
		return load(path) as Texture2D
	push_warning("Lichtwald image unavailable: " + asset_id)
	return null


func _on_resource_updated(_id: String, _total: int, _amount: int, _source: String) -> void:
	if _refresh_pending:
		return
	_refresh_pending = true
	call_deferred("_refresh_resources")


func _refresh_resources() -> void:
	_refresh_pending = false
	story_surface.refresh()
	_refresh()


func _save_game() -> void:
	SaveFile.save_now()


func _change_language() -> void:
	SaveFile.locale = "en" if SaveFile.locale == "de" else "de"
	TranslationServer.set_locale(SaveFile.locale)
	SaveFile.save_now()
	get_tree().reload_current_scene()


func _go_home() -> void:
	SaveFile.save_now()
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.top.location.href='/'")
	else:
		get_tree().quit()
