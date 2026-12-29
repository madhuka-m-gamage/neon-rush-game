extends Node
## Persistent per-player JSON storage (synced into games by Pillowfort, with
## standalone Web localStorage and Desktop/Mobile user:// fallbacks).
##
## Registered as the `PillowfortStorage` autoload singleton.
## Every async method returns a Dictionary:
##   `{ "ok": true, "data": <Variant>, "error": "" }` on success, or
##   `{ "ok": false, "data": null, "error": "<message>" }` on failure.

const _BRIDGE_GLOBAL := "pillowfortGodotBridge"
const _WEB_KEY_PREFIX := "nsr_store:"
const _LOCAL_FILE_PATH := "user://neon_siren_rush_storage.json"

var _bridge: JavaScriptObject
var _bridge_checked := false
var _web_storage: JavaScriptObject
var _web_storage_checked := false
var _next_request_id := 1
var _pending_callbacks: Dictionary = {}
var _auto_save_callbacks: Dictionary = {}


class _PendingRequest extends RefCounted:
	signal completed(result: Dictionary)
	var done := false
	var result: Dictionary = {}

	func resolve(res: Dictionary) -> void:
		if done:
			return
		done = true
		result = res
		completed.emit(res)


func _exit_tree() -> void:
	var bridge := _get_bridge()
	if bridge != null:
		for sub_id in _auto_save_callbacks.keys():
			bridge.storageUnsubscribeAutoSave(sub_id)
	_auto_save_callbacks.clear()
	_pending_callbacks.clear()


## Reads stored JSON for `key`, returning `default_value` in `data` when unset.
func get_value(key: String, default_value: Variant = null) -> Dictionary:
	var bridge := _get_bridge()
	if bridge != null:
		return await _call_bridge("get", {"key": key, "defaultValue": default_value})
	if OS.has_feature("web"):
		var storage := _get_web_storage()
		if storage == null:
			return {"ok": true, "data": default_value, "error": ""}
		var raw: Variant = storage.getItem(_WEB_KEY_PREFIX + key)
		if raw == null or str(raw).is_empty():
			return {"ok": true, "data": default_value, "error": ""}
		var parsed: Variant = JSON.parse_string(str(raw))
		if parsed == null:
			return {"ok": true, "data": default_value, "error": ""}
		return {"ok": true, "data": parsed, "error": ""}
	var store := _read_local_file()
	if store.has(key):
		return {"ok": true, "data": store[key], "error": ""}
	return {"ok": true, "data": default_value, "error": ""}


## Saves JSON-serializable `value` under `key`.
func set_value(key: String, value: Variant) -> Dictionary:
	var bridge := _get_bridge()
	if bridge != null:
		return await _call_bridge("set", {"key": key, "value": value})
	if OS.has_feature("web"):
		var storage := _get_web_storage()
		if storage == null:
			return {"ok": false, "data": null, "error": "Web localStorage unavailable"}
		storage.setItem(_WEB_KEY_PREFIX + key, JSON.stringify(value))
		return {"ok": true, "data": value, "error": ""}
	var store := _read_local_file()
	store[key] = value
	var write_res := _write_local_file(store)
	if not bool(write_res.get("ok", false)):
		return write_res
	return {"ok": true, "data": value, "error": ""}


## Deletes a single stored key.
func delete_key(key: String) -> Dictionary:
	var bridge := _get_bridge()
	if bridge != null:
		return await _call_bridge("delete", {"key": key})
	if OS.has_feature("web"):
		var storage := _get_web_storage()
		if storage != null:
			storage.removeItem(_WEB_KEY_PREFIX + key)
		return {"ok": true, "data": null, "error": ""}
	var store := _read_local_file()
	if store.has(key):
		store.erase(key)
		var write_res := _write_local_file(store)
		if not bool(write_res.get("ok", false)):
			return write_res
	return {"ok": true, "data": null, "error": ""}


## Clears all stored keys for this player and game.
func clear() -> Dictionary:
	var bridge := _get_bridge()
	if bridge != null:
		return await _call_bridge("clear", {})
	if OS.has_feature("web"):
		var storage := _get_web_storage()
		if storage != null:
			var count := int(storage.length)
			for i in range(count - 1, -1, -1):
				var k := str(storage.key(i))
				if k.begins_with(_WEB_KEY_PREFIX):
					storage.removeItem(k)
		return {"ok": true, "data": null, "error": ""}
	return _write_local_file({})


## Lists stored keys (`data` is an Array of String).
func keys() -> Dictionary:
	var bridge := _get_bridge()
	if bridge != null:
		return await _call_bridge("keys", {})
	if OS.has_feature("web"):
		var out: Array[String] = []
		var storage := _get_web_storage()
		if storage != null:
			var count := int(storage.length)
			for i in range(count):
				var k := str(storage.key(i))
				if k.begins_with(_WEB_KEY_PREFIX):
					out.append(k.substr(_WEB_KEY_PREFIX.length()))
		return {"ok": true, "data": out, "error": ""}
	var store := _read_local_file()
	var local_keys: Array[String] = []
	for k in store.keys():
		local_keys.append(str(k))
	return {"ok": true, "data": local_keys, "error": ""}


## Runs `callback(reason: String)` synchronously on tab hide/close, host flush,
## and every `intervalMs` (default 10000, min 1000; 0 disables timer).
## Return a Dictionary of `{ key: value }` entries (or a single value when
## `options["key"]` is set), or `null` to skip saving. Must not `await`.
## Returns a `Callable` that unsubscribes the listener.
func on_auto_save(callback: Callable, options: Dictionary = {}) -> Callable:
	if not callback.is_valid():
		return func() -> void: pass
	var bridge := _get_bridge()
	if bridge == null:
		var interval_ms := int(options.get("intervalMs", 10000))
		if interval_ms <= 0:
			return func() -> void: pass
		var timer := Timer.new()
		timer.wait_time = maxf(float(interval_ms) / 1000.0, 1.0)
		timer.one_shot = false
		timer.autostart = true
		timer.timeout.connect(func() -> void:
			if not callback.is_valid():
				return
			var payload: Variant = callback.call("timer")
			if payload != null:
				_persist_fallback_payload(payload, options)
		)
		add_child(timer)
		return func() -> void:
			if is_instance_valid(timer):
				timer.stop()
				timer.queue_free()
	var js_cb := JavaScriptBridge.create_callback(func(js_args: Array) -> void:
		if not callback.is_valid():
			return
		var raw_reason: Variant = js_args[0] if js_args.size() > 0 else null
		var reason := str(raw_reason) if raw_reason != null else ""
		var payload: Variant = callback.call(reason)
		if payload == null:
			return
		var json := JSON.stringify(payload)
		if js_args.size() > 1 and js_args[1] != null:
			js_args[1].submit(json)
	)
	var sub_id := int(bridge.storageSubscribeAutoSave(JSON.stringify(options), js_cb))
	if sub_id == 0:
		return func() -> void: pass
	_auto_save_callbacks[sub_id] = js_cb
	return func() -> void:
		if not _auto_save_callbacks.has(sub_id):
			return
		_auto_save_callbacks.erase(sub_id)
		var current_bridge := _get_bridge()
		if current_bridge != null:
			current_bridge.storageUnsubscribeAutoSave(sub_id)


func _persist_fallback_payload(payload: Variant, options: Dictionary) -> void:
	var single_key := str(options.get("key", ""))
	if OS.has_feature("web"):
		var storage := _get_web_storage()
		if storage == null:
			return
		if not single_key.is_empty():
			storage.setItem(_WEB_KEY_PREFIX + single_key, JSON.stringify(payload))
		elif payload is Dictionary:
			for k in payload.keys():
				storage.setItem(_WEB_KEY_PREFIX + str(k), JSON.stringify(payload[k]))
		return
	var store := _read_local_file()
	if not single_key.is_empty():
		store[single_key] = payload
	elif payload is Dictionary:
		for k in payload.keys():
			store[str(k)] = payload[k]
	else:
		return
	_write_local_file(store)


func _get_web_storage() -> JavaScriptObject:
	if _web_storage_checked:
		return _web_storage
	_web_storage_checked = true
	if OS.has_feature("web"):
		if bool(JavaScriptBridge.eval("typeof window !== 'undefined' && typeof window.localStorage !== 'undefined'")):
			_web_storage = JavaScriptBridge.get_interface("localStorage")
	return _web_storage


func _read_local_file() -> Dictionary:
	if not FileAccess.file_exists(_LOCAL_FILE_PATH):
		return {}
	var file := FileAccess.open(_LOCAL_FILE_PATH, FileAccess.READ)
	if file == null:
		return {}
	var text := file.get_as_text()
	file.close()
	if text.is_empty():
		return {}
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed
	return {}


func _write_local_file(store: Dictionary) -> Dictionary:
	var file := FileAccess.open(_LOCAL_FILE_PATH, FileAccess.WRITE)
	if file == null:
		return {"ok": false, "data": null, "error": "Failed to open save file"}
	file.store_string(JSON.stringify(store))
	file.close()
	return {"ok": true, "data": null, "error": ""}


func _get_bridge() -> JavaScriptObject:
	if _bridge_checked:
		return _bridge
	_bridge_checked = true
	if OS.has_feature("web"):
		if bool(JavaScriptBridge.eval("typeof window !== 'undefined' && typeof window.pillowfortGodotBridge !== 'undefined'")):
			_bridge = JavaScriptBridge.get_interface(_BRIDGE_GLOBAL)
	return _bridge


func _call_bridge(method: String, args: Dictionary) -> Dictionary:
	var bridge := _get_bridge()
	if bridge == null:
		return {"ok": false, "data": null, "error": "Storage bridge unavailable"}
	var req := _PendingRequest.new()
	var req_id := _next_request_id
	_next_request_id += 1
	var cb := JavaScriptBridge.create_callback(func(js_args: Array) -> void:
		_pending_callbacks.erase(req_id)
		var raw_arg: Variant = js_args[0] if js_args.size() > 0 else null
		var raw := str(raw_arg) if raw_arg != null else ""
		req.resolve(_parse_result(raw))
	)
	_pending_callbacks[req_id] = cb
	bridge.storageCall(method, JSON.stringify(args), cb)
	if not req.done:
		await req.completed
	return req.result


func _parse_result(raw: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(raw) if not raw.is_empty() else null
	if parsed is Dictionary:
		return {
			"ok": bool(parsed.get("ok", false)),
			"data": parsed.get("data", null),
			"error": str(parsed.get("error", "")),
		}
	return {"ok": false, "data": null, "error": "Malformed storage bridge response"}
