extends Node

const SAVE_NAME = "lichtwald-playtest"
const SCRIPT = """
window.__lichtwaldHarness = {
  version: 1,
  ready: false,
  snapshot() { this.readNative(); return JSON.parse(this.snapshotJson); },
  focus(id) { this.focusNative(id); return JSON.parse(this.replyJson); },
  reset(locale = 'de') { this.resetNative(locale); return JSON.parse(this.replyJson); }
};
"""

var _api: JavaScriptObject
var _callbacks: Array[JavaScriptObject] = []


func _ready() -> void:
	if not OS.has_feature("web") or not OS.has_feature("lichtwald_harness"):
		push_error("The playtest bridge requires the dedicated local harness export.")
		return
	JavaScriptBridge.eval(SCRIPT)
	var window: JavaScriptObject = JavaScriptBridge.get_interface("window")
	_api = window.__lichtwaldHarness
	_callbacks = [
		JavaScriptBridge.create_callback(_read),
		JavaScriptBridge.create_callback(_focus),
		JavaScriptBridge.create_callback(_reset)
	]
	_api.readNative = _callbacks[0]
	_api.focusNative = _callbacks[1]
	_api.resetNative = _callbacks[2]
	SaveFile.save_now()
	_read([])


func _read(_args: Array) -> void:
	var world: Control = get_parent()
	var bridge: Node = world.get("bridge")
	var state: Dictionary = bridge.get_state()
	var controls: Array[Dictionary] = []
	for button: Button in world.find_children("*", "Button", true, false):
		if str(button.name).begins_with("@") or button.is_queued_for_deletion():
			continue
		var rect: Rect2 = button.get_global_rect()
		controls.append(
			{
				"id": str(button.name),
				"text": button.text,
				"disabled": button.disabled,
				"visible": button.is_visible_in_tree(),
				"focused": button.has_focus(),
				"rect":
				{
					"x": rect.position.x,
					"y": rect.position.y,
					"width": rect.size.x,
					"height": rect.size.y
				}
			}
		)
	_api.snapshotJson = JSON.stringify(
		{
			"epoch": str(world.get_instance_id()),
			"saveName": SaveFile.active_file_name,
			"contentVersion": bridge.get_pkg().get("manifest", {}).get("contentVersion", ""),
			"runtime": state.get("story", {}).get("runtime", {}),
			"resources": state.get("resources", {}),
			"inventory": SaveFile.resources,
			"relationships": state.get("relationships", {}),
			"flags": state.get("flags", {}),
			"buttons": controls,
			"viewport": {"width": world.size.x, "height": world.size.y}
		}
	)
	_api.ready = true


func _focus(args: Array) -> void:
	var id: String = str(args[0]) if not args.is_empty() else ""
	for button: Button in get_parent().find_children("*", "Button", true, false):
		if str(button.name) == id and not button.is_queued_for_deletion():
			if button.disabled or not button.is_visible_in_tree():
				_api.replyJson = JSON.stringify({"ok": false, "error": "Button unavailable: " + id})
				return
			button.grab_focus()
			_api.replyJson = JSON.stringify({"ok": true})
			return
	_api.replyJson = JSON.stringify({"ok": false, "error": "Button not found: " + id})


func _reset(args: Array) -> void:
	var locale: String = str(args[0]) if not args.is_empty() else "de"
	if locale not in ["de", "en"]:
		_api.replyJson = JSON.stringify({"ok": false, "error": "Unsupported playtest locale."})
		return
	# Replace the reserved test slot without removing a file while Godot's
	# asynchronous IndexedDB synchronization may still be reading it.
	SaveFile.save_datas.erase(SAVE_NAME)
	SaveFile.initialize(SAVE_NAME, SAVE_NAME)
	SaveFile.locale = locale
	TranslationServer.set_locale(locale)
	SaveFile.post_initialize()
	_api.replyJson = JSON.stringify({"ok": true})
	_api.ready = false
	get_tree().reload_current_scene.call_deferred()
