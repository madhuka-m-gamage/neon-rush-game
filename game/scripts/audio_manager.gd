extends Node

const BGM_PATH := "res://assets/audio/bgm_neon_rush.ogg"
const BGM_RUSH_LAYER_PATH := "res://assets/audio/bgm_rush_layer.ogg"
const SFX_PATHS: Dictionary = {
	"siren_burst": "res://assets/audio/sfx_siren_burst.wav",
	"near_miss": "res://assets/audio/sfx_near_miss.wav",
	"crash": "res://assets/audio/sfx_crash.wav",
	"brake_warn": "res://assets/audio/sfx_brake_warn.wav",
	"hospital_arrive": "res://assets/audio/sfx_hospital_arrive.wav",
	"time_low": "res://assets/audio/sfx_time_low.wav",
	"ui_click": "res://assets/audio/sfx_ui_click.wav",
	"upgrade": "res://assets/audio/sfx_upgrade.wav",
	"cone_hit": "res://assets/audio/sfx_cone_hit.wav",
	"oil_slip": "res://assets/audio/sfx_oil_slip.wav",
	"rush_hour": "res://assets/audio/sfx_rush_hour.wav",
	"rescue_pickup": "res://assets/audio/sfx_rescue_pickup.wav",
	"rescue_alert": "res://assets/audio/sfx_rescue_alert.wav",
	"medevac_inbound": "res://assets/audio/sfx_medevac_inbound.wav",
	"chopper_pulse": "res://assets/audio/sfx_chopper_pulse.wav",
	"crate_pickup": "res://assets/audio/sfx_crate_pickup.wav",
	"nvg_on": "res://assets/audio/sfx_nvg_on.wav",
	"nvg_off": "res://assets/audio/sfx_nvg_off.wav",
}
const CHOPPER_LOOP_PATH := "res://assets/audio/sfx_chopper_loop.wav"
const SIREN_LOOP_PATH := "res://assets/audio/sfx_siren_loop.wav"
const HORN_PATHS: Dictionary = {
	"sedan": "res://assets/audio/sfx_horn_sedan.wav",
	"sport": "res://assets/audio/sfx_horn_sport.wav",
	"van": "res://assets/audio/sfx_horn_van.wav",
}
const RADIO_CHATTER_PATHS: Array[String] = [
	"res://assets/audio/radio_chatter_1.ogg",
	"res://assets/audio/radio_chatter_2.ogg",
	"res://assets/audio/radio_chatter_3.ogg",
	"res://assets/audio/radio_chatter_4.ogg",
]

const BGM_BASE_VOLUME_DB := -8.0
const BGM_RUSH_VOLUME_DB := -6.8
const RUSH_LAYER_MIN_DB := -48.0
const RUSH_LAYER_MAX_DB := -7.5
const BGM_BASE_PITCH := 1.0
const BGM_RUSH_PITCH := 1.12
const CHOPPER_MIN_DB := -48.0
const CHOPPER_MAX_DB := -11.5

const SIREN_MIN_DB := -48.0
const SIREN_BASE_DB := -19.5
const SIREN_PEAK_DB := -14.5
const SIREN_PITCH_MIN := 0.92
const SIREN_PITCH_MAX := 1.18
const HORN_DOPPLER_SOUND_SPEED := 4000.0
const HORN_PITCH_MIN := 0.76
const HORN_PITCH_MAX := 1.26

var _bgm_player: AudioStreamPlayer
var _rush_layer_player: AudioStreamPlayer
var _chopper_player: AudioStreamPlayer
var _siren_loop_player: AudioStreamPlayer
var _siren_burst_player: AudioStreamPlayer
var _radio_player: AudioStreamPlayer
var _radio_streams: Array[AudioStream] = []
var _last_radio_idx: int = -1
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_streams: Dictionary = {}
var _sfx_index: int = 0
var _horn_streams: Dictionary = {}
var _horn_slots: Array[Dictionary] = []
var _horn_global_cd: float = 0.0
var muted: bool = false
var _audio_unlocked: bool = false
var _rush_intensity: float = 0.0
var _target_rush_intensity: float = 0.0
var _chopper_intensity: float = 0.0
var _target_chopper_intensity: float = 0.0
var _siren_intensity: float = 0.0
var _target_siren_intensity: float = 0.0
var _siren_pitch: float = 1.0
var _target_siren_pitch: float = 1.0
var _siren_proximity_boost: float = 0.0
var _siren_burst_base_pitch: float = 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.volume_db = BGM_BASE_VOLUME_DB
	_bgm_player.autoplay = false
	add_child(_bgm_player)
	if ResourceLoader.exists(BGM_PATH):
		var bgm_stream: AudioStream = load(BGM_PATH)
		if bgm_stream is AudioStreamOggVorbis:
			(bgm_stream as AudioStreamOggVorbis).loop = true
		_bgm_player.stream = bgm_stream

	_rush_layer_player = AudioStreamPlayer.new()
	_rush_layer_player.volume_db = RUSH_LAYER_MIN_DB
	_rush_layer_player.autoplay = false
	add_child(_rush_layer_player)
	if ResourceLoader.exists(BGM_RUSH_LAYER_PATH):
		var rush_stream: AudioStream = load(BGM_RUSH_LAYER_PATH)
		if rush_stream is AudioStreamOggVorbis:
			(rush_stream as AudioStreamOggVorbis).loop = true
		_rush_layer_player.stream = rush_stream

	_chopper_player = AudioStreamPlayer.new()
	_chopper_player.volume_db = CHOPPER_MIN_DB
	_chopper_player.autoplay = false
	add_child(_chopper_player)
	if ResourceLoader.exists(CHOPPER_LOOP_PATH):
		var chopper_stream: AudioStream = load(CHOPPER_LOOP_PATH)
		if chopper_stream is AudioStreamWAV:
			var wav := chopper_stream as AudioStreamWAV
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = int(roundf(wav.get_length() * float(wav.mix_rate)))
		_chopper_player.stream = chopper_stream

	_siren_loop_player = AudioStreamPlayer.new()
	_siren_loop_player.volume_db = SIREN_MIN_DB
	_siren_loop_player.autoplay = false
	add_child(_siren_loop_player)
	if ResourceLoader.exists(SIREN_LOOP_PATH):
		var siren_stream: AudioStream = load(SIREN_LOOP_PATH)
		if siren_stream is AudioStreamWAV:
			var swav := siren_stream as AudioStreamWAV
			swav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			swav.loop_begin = 0
			swav.loop_end = int(roundf(swav.get_length() * float(swav.mix_rate)))
		_siren_loop_player.stream = siren_stream

	_siren_burst_player = AudioStreamPlayer.new()
	_siren_burst_player.autoplay = false
	add_child(_siren_burst_player)

	_radio_player = AudioStreamPlayer.new()
	_radio_player.volume_db = -16.5
	_radio_player.autoplay = false
	add_child(_radio_player)
	for rpath in RADIO_CHATTER_PATHS:
		if ResourceLoader.exists(rpath):
			var rstream: AudioStream = load(rpath)
			if rstream is AudioStreamOggVorbis:
				(rstream as AudioStreamOggVorbis).loop = false
			_radio_streams.append(rstream)

	for i in range(8):
		var p := AudioStreamPlayer.new()
		p.autoplay = false
		add_child(p)
		_sfx_players.append(p)

	for i in range(4):
		var hp := AudioStreamPlayer.new()
		hp.autoplay = false
		add_child(hp)
		hp.finished.connect(_on_horn_finished.bind(i))
		_horn_slots.append({
			"player": hp,
			"source": null,
			"base_pitch": 1.0,
			"current_pitch": 1.0,
			"base_vol_db": -8.0,
			"active": false,
			"last_dy": 0.0,
			"last_dx": 80.0,
			"last_rel_vy": 450.0,
		})

	for key in SFX_PATHS.keys():
		var path: String = str(SFX_PATHS[key])
		if ResourceLoader.exists(path):
			_sfx_streams[key] = load(path)

	for hkey in HORN_PATHS.keys():
		var hpath: String = str(HORN_PATHS[hkey])
		if ResourceLoader.exists(hpath):
			_horn_streams[hkey] = load(hpath)

	call_deferred("_start_bgm_deferred")


func _exit_tree() -> void:
	for i in range(_horn_slots.size()):
		var slot: Dictionary = _horn_slots[i]
		var hp: Variant = slot.get("player", null)
		if is_instance_valid(hp) and hp is AudioStreamPlayer:
			var player := hp as AudioStreamPlayer
			for conn in player.finished.get_connections():
				var cb: Callable = conn["callable"]
				if player.finished.is_connected(cb):
					player.finished.disconnect(cb)
			if player.playing:
				player.stop()
		slot["active"] = false
		slot["source"] = null


func _is_player_valid(p: Variant) -> bool:
	if not is_instance_valid(p) or not (p is AudioStreamPlayer):
		return false
	var player := p as AudioStreamPlayer
	return player.is_inside_tree() and not player.is_queued_for_deletion()


func _on_horn_finished(slot_idx: int) -> void:
	if not is_inside_tree() or slot_idx < 0 or slot_idx >= _horn_slots.size():
		return
	var slot: Dictionary = _horn_slots[slot_idx]
	slot["active"] = false
	slot["source"] = null


func _process(delta: float) -> void:
	if not _is_player_valid(_bgm_player):
		return
	var rate: float = 0.95 if _target_rush_intensity > _rush_intensity else 0.62
	_rush_intensity = move_toward(_rush_intensity, _target_rush_intensity, delta * rate)
	_apply_dynamic_music_mix()

	var chopper_rate: float = 1.6 if _target_chopper_intensity > _chopper_intensity else 1.2
	_chopper_intensity = move_toward(_chopper_intensity, _target_chopper_intensity, delta * chopper_rate)
	_apply_chopper_mix()

	var siren_rate: float = 1.8 if _target_siren_intensity > _siren_intensity else 2.6
	_siren_intensity = move_toward(_siren_intensity, _target_siren_intensity, delta * siren_rate)
	if _target_siren_intensity <= 0.01:
		_target_siren_pitch = 1.0
		_siren_proximity_boost = move_toward(_siren_proximity_boost, 0.0, delta * 3.0)
	_siren_pitch = lerpf(_siren_pitch, _target_siren_pitch, clampf(delta * 9.0, 0.0, 1.0))
	_apply_siren_mix()

	if _horn_global_cd > 0.0:
		_horn_global_cd = maxf(0.0, _horn_global_cd - delta)


func set_rush_hour_intensity(target: float) -> void:
	_target_rush_intensity = clampf(target, 0.0, 1.0)


func get_rush_hour_intensity() -> float:
	return _rush_intensity


func set_chopper_active(active: bool) -> void:
	_target_chopper_intensity = 1.0 if active else 0.0


func set_siren_active(active: bool) -> void:
	_target_siren_intensity = 1.0 if active else 0.0
	if not active:
		_target_siren_pitch = 1.0
		_siren_proximity_boost = 0.0


func get_siren_doppler_pitch() -> float:
	return _siren_pitch


func get_active_horn_pitches() -> Array[float]:
	var out: Array[float] = []
	for slot in _horn_slots:
		if bool(slot["active"]):
			var p: Variant = slot.get("player", null)
			if _is_player_valid(p) and (p as AudioStreamPlayer).playing:
				out.append(float(slot["current_pitch"]))
	return out


func _compute_horn_doppler_pitch(dy: float, dx: float, rel_vy: float, base_pitch: float) -> float:
	# dy < 0: civilian car is ahead (approaching) -> higher pitch
	# dy == 0: passing right beside ambulance -> neutral inflection point
	# dy > 0: civilian car is behind (receding) -> lower pitch
	var eff_dx: float = maxf(dx, 52.0)
	var dist: float = sqrt(dy * dy + eff_dx * eff_dx)
	var cos_theta: float = -dy / maxf(dist, 1.0)
	var beta: float = clampf((maxf(0.0, rel_vy) / HORN_DOPPLER_SOUND_SPEED) * cos_theta, -0.22, 0.19)
	var doppler_ratio: float = clampf(1.0 / (1.0 - beta), 0.78, 1.24)
	return clampf(base_pitch * doppler_ratio, HORN_PITCH_MIN, HORN_PITCH_MAX)


func play_traffic_horn(car: Node2D, car_type: String, amb_pos: Vector2, ambulance_speed: float, volume_db: float = -7.5, priority: bool = false) -> bool:
	if muted or car == null or not is_instance_valid(car) or not car.is_inside_tree():
		return false
	if _horn_global_cd > 0.0 and not (priority and _horn_global_cd <= 0.14):
		return false
	var stream_key: String = car_type if _horn_streams.has(car_type) else "sedan"
	if not _horn_streams.has(stream_key):
		return false

	var chosen_idx: int = -1
	for i in range(_horn_slots.size()):
		var slot: Dictionary = _horn_slots[i]
		var p: Variant = slot.get("player", null)
		if not _is_player_valid(p):
			slot["active"] = false
			slot["source"] = null
			continue
		if not bool(slot["active"]) or not (p as AudioStreamPlayer).playing:
			chosen_idx = i
			break

	if chosen_idx == -1:
		if not priority:
			return false
		# Steal the farthest active horn slot for high-priority near-miss / brake honks
		var max_dist: float = -1.0
		for i in range(_horn_slots.size()):
			var slot: Dictionary = _horn_slots[i]
			if not _is_player_valid(slot.get("player", null)):
				continue
			var d: float = absf(float(slot["last_dy"])) + float(slot["last_dx"])
			if d > max_dist:
				max_dist = d
				chosen_idx = i

	if chosen_idx < 0:
		return false

	var slot: Dictionary = _horn_slots[chosen_idx]
	var p_raw: Variant = slot.get("player", null)
	if not _is_player_valid(p_raw):
		return false
	var player := p_raw as AudioStreamPlayer
	var dy: float = car.position.y - amb_pos.y
	var dx: float = absf(car.position.x - amb_pos.x)
	var car_speed: float = float(car.forward_speed) if "forward_speed" in car else 320.0
	var rel_vy: float = maxf(0.0, ambulance_speed - car_speed)
	var base_pitch: float = randf_range(0.96, 1.04)
	var init_pitch: float = _compute_horn_doppler_pitch(dy, dx, rel_vy, base_pitch)
	var total_dist: float = sqrt(dy * dy + dx * dx)
	var atten_db: float = clampf(-(total_dist / 420.0) * 10.5, -18.0, 0.0)

	player.stream = _horn_streams[stream_key]
	player.pitch_scale = init_pitch
	player.volume_db = volume_db + atten_db
	player.play()

	slot["source"] = weakref(car)
	slot["base_pitch"] = base_pitch
	slot["current_pitch"] = init_pitch
	slot["base_vol_db"] = volume_db
	slot["active"] = true
	slot["last_dy"] = dy
	slot["last_dx"] = dx
	slot["last_rel_vy"] = rel_vy

	_horn_global_cd = 0.24 if priority else 0.42
	return true


func update_doppler_audio(delta: float, amb_pos: Vector2, ambulance_speed: float, traffic_nodes: Array) -> void:
	# 1. Ambulance siren Doppler pitch shift driven by speed + passing civilian traffic proximity
	var speed_norm: float = clampf((ambulance_speed - 760.0) / 520.0, -0.8, 1.0)
	var speed_pitch_offset: float = speed_norm * 0.065

	var doppler_num: float = 0.0
	var doppler_den: float = 0.0
	var max_prox: float = 0.0
	for node in traffic_nodes:
		if not is_instance_valid(node) or not (node is Node2D):
			continue
		var car := node as Node2D
		if not car.is_inside_tree():
			continue
		var dy: float = car.position.y - amb_pos.y
		var dx: float = absf(car.position.x - amb_pos.x)
		if absf(dy) > 420.0 or dx > 280.0:
			continue
		var car_speed: float = float(car.forward_speed) if "forward_speed" in car else 320.0
		var rel_vy: float = maxf(0.0, ambulance_speed - car_speed)
		var eff_dx: float = maxf(dx, 56.0)
		var dist: float = sqrt(dy * dy + eff_dx * eff_dx)
		var cos_theta: float = -dy / maxf(dist, 1.0)
		var prox_w: float = 1.0 / (1.0 + (dist / 210.0) * (dist / 210.0))
		var lat_w: float = clampf(1.0 - (dx / 290.0), 0.15, 1.0)
		var w: float = prox_w * lat_w
		var car_doppler: float = (rel_vy / 5200.0) * cos_theta
		doppler_num += car_doppler * w
		doppler_den += w
		if w > max_prox:
			max_prox = w

	var proximity_shift: float = 0.0
	if doppler_den > 0.001:
		var avg_doppler: float = doppler_num / doppler_den
		var blend_w: float = minf(1.0, doppler_den * 1.4)
		proximity_shift = clampf(avg_doppler * blend_w, -0.095, 0.115)

	_target_siren_pitch = clampf(1.0 + speed_pitch_offset + proximity_shift, SIREN_PITCH_MIN, SIREN_PITCH_MAX)
	_siren_proximity_boost = lerpf(_siren_proximity_boost, clampf(max_prox + maxf(0.0, speed_norm) * 0.45, 0.0, 1.0), clampf(delta * 6.0, 0.0, 1.0))

	# 2. Real-time Doppler pitch & distance attenuation sweep on active civilian traffic horns
	for slot in _horn_slots:
		if not bool(slot["active"]):
			continue
		var p_raw: Variant = slot.get("player", null)
		if not _is_player_valid(p_raw) or not (p_raw as AudioStreamPlayer).playing:
			slot["active"] = false
			slot["source"] = null
			continue
		var player := p_raw as AudioStreamPlayer

		var dy: float = float(slot["last_dy"])
		var dx: float = float(slot["last_dx"])
		var rel_vy: float = float(slot["last_rel_vy"])
		var src_ref: Variant = slot.get("source", null)
		var src_obj: Object = (src_ref as WeakRef).get_ref() if src_ref is WeakRef else null
		if is_instance_valid(src_obj) and src_obj is Node2D and (src_obj as Node2D).is_inside_tree():
			var car_node := src_obj as Node2D
			dy = car_node.position.y - amb_pos.y
			dx = absf(car_node.position.x - amb_pos.x)
			var car_spd: float = float(car_node.forward_speed) if "forward_speed" in car_node else 320.0
			rel_vy = maxf(0.0, ambulance_speed - car_spd)
			slot["last_dy"] = dy
			slot["last_dx"] = dx
			slot["last_rel_vy"] = rel_vy
		else:
			# Extrapolate recession smoothly if car despawned while horn tail is fading
			dy += rel_vy * delta
			slot["last_dy"] = dy
			slot["source"] = null

		var target_pitch: float = _compute_horn_doppler_pitch(dy, dx, rel_vy, float(slot["base_pitch"]))
		var cur_pitch: float = lerpf(float(slot["current_pitch"]), target_pitch, clampf(delta * 16.0, 0.0, 1.0))
		slot["current_pitch"] = cur_pitch
		player.pitch_scale = cur_pitch

		var total_dist: float = sqrt(dy * dy + dx * dx)
		var atten_db: float = clampf(-(total_dist / 420.0) * 10.5, -18.0, 0.0)
		var target_vol: float = float(slot["base_vol_db"]) + atten_db
		player.volume_db = lerpf(player.volume_db, target_vol, clampf(delta * 12.0, 0.0, 1.0))


func stop_traffic_horns() -> void:
	for slot in _horn_slots:
		var p_raw: Variant = slot.get("player", null)
		if _is_player_valid(p_raw) and (p_raw as AudioStreamPlayer).playing:
			(p_raw as AudioStreamPlayer).stop()
		slot["active"] = false
		slot["source"] = null
	_horn_global_cd = 0.0


func _apply_siren_mix() -> void:
	if _is_player_valid(_siren_burst_player) and _siren_burst_player.playing:
		_siren_burst_player.pitch_scale = clampf(_siren_burst_base_pitch * _siren_pitch, SIREN_PITCH_MIN, SIREN_PITCH_MAX)

	if not _is_player_valid(_siren_loop_player) or _siren_loop_player.stream == null:
		return
	if muted or _siren_intensity <= 0.01:
		_siren_loop_player.volume_db = SIREN_MIN_DB
		if _siren_loop_player.playing:
			_siren_loop_player.stop()
	else:
		if not _siren_loop_player.playing:
			_siren_loop_player.play()
		_siren_loop_player.pitch_scale = _siren_pitch
		var target_db: float = lerpf(SIREN_BASE_DB, SIREN_PEAK_DB, _siren_proximity_boost)
		_siren_loop_player.volume_db = lerpf(SIREN_MIN_DB, target_db, sqrt(_siren_intensity))


func _apply_chopper_mix() -> void:
	if not _is_player_valid(_chopper_player) or _chopper_player.stream == null:
		return
	if muted or _chopper_intensity <= 0.01:
		_chopper_player.volume_db = CHOPPER_MIN_DB
		if _chopper_player.playing:
			_chopper_player.stop()
	else:
		if not _chopper_player.playing:
			_chopper_player.play()
		_chopper_player.volume_db = lerpf(CHOPPER_MIN_DB, CHOPPER_MAX_DB, sqrt(_chopper_intensity))


func _apply_dynamic_music_mix() -> void:
	if not _is_player_valid(_bgm_player):
		return
	var eased: float = _rush_intensity * _rush_intensity * (3.0 - 2.0 * _rush_intensity)
	var pitch: float = lerpf(BGM_BASE_PITCH, BGM_RUSH_PITCH, eased)
	_bgm_player.pitch_scale = pitch
	_bgm_player.volume_db = lerpf(BGM_BASE_VOLUME_DB, BGM_RUSH_VOLUME_DB, eased)

	if not _is_player_valid(_rush_layer_player) or _rush_layer_player.stream == null:
		return
	_rush_layer_player.pitch_scale = pitch

	if muted or eased <= 0.008:
		_rush_layer_player.volume_db = RUSH_LAYER_MIN_DB
		if _rush_layer_player.playing:
			_rush_layer_player.stop()
	else:
		if not _rush_layer_player.playing and _bgm_player.playing:
			var sync_pos: float = _bgm_player.get_playback_position()
			var layer_len: float = _rush_layer_player.stream.get_length()
			if layer_len > 0.1:
				sync_pos = fmod(sync_pos, layer_len)
			_rush_layer_player.play(sync_pos)
		_rush_layer_player.volume_db = lerpf(RUSH_LAYER_MIN_DB, RUSH_LAYER_MAX_DB, sqrt(eased))


func _start_bgm_deferred() -> void:
	await get_tree().process_frame
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_inside_tree():
		return
	if not muted and _is_player_valid(_bgm_player) and _bgm_player.stream != null and not _bgm_player.playing:
		_bgm_player.play()
		_apply_dynamic_music_mix()


func _input(event: InputEvent) -> void:
	if _audio_unlocked:
		return
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch:
		if event.is_pressed():
			_audio_unlocked = true
			if not muted and _is_player_valid(_bgm_player) and _bgm_player.stream != null and not _bgm_player.playing:
				_bgm_player.play()
				_apply_dynamic_music_mix()
			_apply_siren_mix()


func set_muted(is_muted: bool) -> void:
	muted = is_muted
	if muted:
		if _is_player_valid(_bgm_player) and _bgm_player.playing:
			_bgm_player.stop()
		if _is_player_valid(_rush_layer_player) and _rush_layer_player.playing:
			_rush_layer_player.stop()
		if _is_player_valid(_chopper_player) and _chopper_player.playing:
			_chopper_player.stop()
		if _is_player_valid(_siren_loop_player) and _siren_loop_player.playing:
			_siren_loop_player.stop()
		if _is_player_valid(_siren_burst_player) and _siren_burst_player.playing:
			_siren_burst_player.stop()
		stop_traffic_horns()
		stop_radio_chatter()
	else:
		if _is_player_valid(_bgm_player) and _bgm_player.stream != null and not _bgm_player.playing:
			_bgm_player.play()
		_apply_dynamic_music_mix()
		_apply_chopper_mix()
		_apply_siren_mix()


func toggle_mute() -> bool:
	set_muted(not muted)
	return muted


func play_sfx(name_key: String, volume_db: float = -3.0, pitch_scale: float = 1.0) -> void:
	if muted or not is_inside_tree():
		return
	if not _sfx_streams.has(name_key):
		return
	if name_key == "siren_burst" and _is_player_valid(_siren_burst_player):
		_siren_burst_base_pitch = pitch_scale
		_siren_burst_player.stream = _sfx_streams[name_key]
		_siren_burst_player.volume_db = volume_db
		_siren_burst_player.pitch_scale = clampf(_siren_burst_base_pitch * _siren_pitch, SIREN_PITCH_MIN, SIREN_PITCH_MAX)
		_siren_burst_player.play()
		return
	if _sfx_players.is_empty():
		return
	var player: AudioStreamPlayer = _sfx_players[_sfx_index]
	_sfx_index = (_sfx_index + 1) % _sfx_players.size()
	if not _is_player_valid(player):
		return
	player.stream = _sfx_streams[name_key]
	player.volume_db = volume_db
	player.pitch_scale = pitch_scale
	player.play()


func play_radio_chatter(volume_db: float = -16.5) -> void:
	if muted or _radio_streams.is_empty() or not _is_player_valid(_radio_player):
		return
	if _radio_player.playing:
		return
	var idx: int = randi() % _radio_streams.size()
	if _radio_streams.size() > 1 and idx == _last_radio_idx:
		idx = (idx + 1) % _radio_streams.size()
	_last_radio_idx = idx
	_radio_player.stream = _radio_streams[idx]
	_radio_player.volume_db = volume_db
	_radio_player.pitch_scale = randf_range(0.97, 1.04)
	_radio_player.play()


func stop_radio_chatter() -> void:
	if _is_player_valid(_radio_player) and _radio_player.playing:
		_radio_player.stop()
