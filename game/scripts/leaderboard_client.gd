extends Node

signal leaderboard_loaded(entries: Array, ok: bool, status_msg: String)

const DEFAULT_PROD_URL := "https://neon-siren-rush.vercel.app/api/leaderboard"

var cached_entries: Array = []
var last_status: String = "NOT SYNCED"
var _http: HTTPRequest = null
var _busy: bool = false
var _pending_fetch: bool = false
var _retried_once: bool = false
var _last_was_get: bool = false


func _ready() -> void:
	_http = HTTPRequest.new()
	_http.timeout = 12.0
	add_child(_http)
	_http.request_completed.connect(_on_request_completed)


func _get_endpoint() -> String:
	if OS.has_feature("web"):
		var origin_v: Variant = JavaScriptBridge.eval("typeof window !== 'undefined' && window.location ? window.location.origin : ''")
		var origin := str(origin_v) if origin_v != null else ""
		if origin.begins_with("http://") or origin.begins_with("https://"):
			return origin + "/api/leaderboard"
	return DEFAULT_PROD_URL


func fetch_top_scores() -> void:
	if _http == null:
		return
	if _busy:
		_pending_fetch = true
		return
	_busy = true
	_last_was_get = true
	var err := _http.request(_get_endpoint(), [], HTTPClient.METHOD_GET)
	if err != OK:
		_busy = false
		last_status = "OFFLINE — LOCAL BEST ONLY"
		leaderboard_loaded.emit(cached_entries, false, last_status)


func submit_score(callsign: String, score: int, route_level: int, deliveries: int) -> void:
	if score <= 0 or _http == null or _busy:
		return
	_busy = true
	_last_was_get = false
	var payload := JSON.stringify({
		"name": callsign,
		"score": score,
		"route": route_level,
		"deliveries": deliveries,
	})
	var headers := PackedStringArray(["Content-Type: application/json"])
	var err := _http.request(_get_endpoint(), headers, HTTPClient.METHOD_POST, payload)
	if err != OK:
		_busy = false
		last_status = "OFFLINE — LOCAL BEST ONLY"
		leaderboard_loaded.emit(cached_entries, false, last_status)


func _on_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_busy = false
	if result == HTTPRequest.RESULT_SUCCESS and response_code == 200:
		_retried_once = false
		var text := body.get_string_from_utf8()
		var parsed: Variant = JSON.parse_string(text)
		if parsed is Dictionary and bool(parsed.get("ok", false)) and parsed.get("entries") is Array:
			cached_entries = parsed["entries"]
			last_status = "ONLINE — GLOBAL TOP 10"
			leaderboard_loaded.emit(cached_entries, true, last_status)
			if _pending_fetch:
				_pending_fetch = false
				fetch_top_scores()
			return

	if _last_was_get and not _retried_once:
		_retried_once = true
		fetch_top_scores()
		return

	_retried_once = false
	last_status = "OFFLINE — LOCAL BEST ONLY"
	leaderboard_loaded.emit(cached_entries, false, last_status)
	if _pending_fetch:
		_pending_fetch = false
		fetch_top_scores()
