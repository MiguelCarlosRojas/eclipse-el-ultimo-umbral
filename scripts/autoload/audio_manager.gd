extends Node

## Manages Godot AudioServer buses (Master, Music, SFX, Ambient, Notifications),
## music crossfading, ambient loops, and pooled SFX playback.

const BUS_MASTER := "Master"
const BUS_MUSIC := "Music"
const BUS_SFX := "SFX"
const BUS_AMBIENT := "Ambient"
const BUS_NOTIFICATIONS := "Notifications"

var bus_volumes: Dictionary = {
	"Master": 0.85,
	"Music": 0.70,
	"SFX": 0.85,
	"Ambient": 0.60,
	"Notifications": 0.90,
}
var muted: bool = false

var _music_player: AudioStreamPlayer
var _music_player_alt: AudioStreamPlayer
var _music_tween: Tween = null
var _ambient_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _notif_player: AudioStreamPlayer

var _current_music_path: String = ""
var _current_ambient_path: String = ""
var _last_sfx_times: Dictionary = {}
var _stream_cache: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_players()
	apply_bus_settings()


func _setup_players() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = BUS_MUSIC
	_music_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_music_player)

	_music_player_alt = AudioStreamPlayer.new()
	_music_player_alt.bus = BUS_MUSIC
	_music_player_alt.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_music_player_alt)

	_ambient_player = AudioStreamPlayer.new()
	_ambient_player.bus = BUS_AMBIENT
	_ambient_player.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_ambient_player)

	for i in range(6):
		var p := AudioStreamPlayer.new()
		p.bus = BUS_SFX
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(p)
		_sfx_players.append(p)

	_notif_player = AudioStreamPlayer.new()
	_notif_player.bus = BUS_NOTIFICATIONS
	_notif_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_notif_player)


func set_bus_volume(bus_name: String, linear_value: float) -> void:
	bus_volumes[bus_name] = clampf(linear_value, 0.0, 1.0)
	apply_bus_settings()


func get_bus_volume(bus_name: String) -> float:
	return float(bus_volumes.get(bus_name, 0.8))


func set_muted(value: bool) -> void:
	muted = value
	apply_bus_settings()


func is_muted() -> bool:
	return muted


func apply_bus_settings() -> void:
	var master_idx := AudioServer.get_bus_index(BUS_MASTER)
	if master_idx >= 0:
		AudioServer.set_bus_mute(master_idx, muted)
	for bus_name: String in bus_volumes.keys():
		var idx := AudioServer.get_bus_index(bus_name)
		if idx >= 0:
			var lin := float(bus_volumes[bus_name])
			var db := linear_to_db(maxf(0.0001, lin))
			AudioServer.set_bus_volume_db(idx, db)
			AudioServer.set_bus_mute(idx, muted or lin <= 0.001)


func _load_loop_stream(path: String) -> AudioStream:
	if path.is_empty():
		return null
	if _stream_cache.has(path):
		return _stream_cache[path]
	if not ResourceLoader.exists(path):
		return null
	var stream := ResourceLoader.load(path)
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
	_stream_cache[path] = stream
	return stream


func _load_oneshot_stream(path: String) -> AudioStream:
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var key := "oneshot:" + path
	if _stream_cache.has(key):
		return _stream_cache[key]
	var stream := ResourceLoader.load(path)
	_stream_cache[key] = stream
	return stream


func play_music(path: String, fade_seconds: float = 0.75) -> void:
	if path.is_empty():
		stop_music()
		return
	if path == _current_music_path and _music_player.playing:
		return
	var stream := _load_loop_stream(path)
	if stream == null:
		return
	_current_music_path = path
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	if _music_player.playing and fade_seconds > 0.05:
		# True dual-player crossfade
		var old_player := _music_player
		var new_player := _music_player_alt
		_music_player = new_player
		_music_player_alt = old_player
		new_player.stream = stream
		new_player.volume_db = -36.0
		new_player.play()
		_music_tween = create_tween()
		_music_tween.set_parallel(true)
		_music_tween.tween_property(old_player, "volume_db", -40.0, fade_seconds)
		_music_tween.tween_property(new_player, "volume_db", 0.0, fade_seconds)
		_music_tween.chain().tween_callback(func() -> void:
			old_player.stop()
		)
	else:
		_music_player.stream = stream
		_music_player.volume_db = 0.0
		_music_player.play()


func stop_music() -> void:
	_current_music_path = ""
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	if _music_player != null:
		_music_player.stop()
	if _music_player_alt != null:
		_music_player_alt.stop()


func play_ambient(path: String) -> void:
	if path.is_empty():
		stop_ambient()
		return
	if path == _current_ambient_path and _ambient_player.playing:
		return
	var stream := _load_loop_stream(path)
	if stream == null:
		return
	_current_ambient_path = path
	_ambient_player.stream = stream
	_ambient_player.volume_db = -6.0
	_ambient_player.play()


func stop_ambient() -> void:
	_current_ambient_path = ""
	if _ambient_player != null:
		_ambient_player.stop()


func play_sfx(path: String, min_interval_ms: int = 45, pitch_scale: float = 1.0, db_offset: float = 0.0) -> void:
	var now := Time.get_ticks_msec()
	if _last_sfx_times.has(path) and (now - int(_last_sfx_times[path])) < min_interval_ms:
		return
	var stream := _load_oneshot_stream(path)
	if stream == null:
		return
	_last_sfx_times[path] = now
	for p in _sfx_players:
		if not p.playing:
			p.stream = stream
			p.pitch_scale = pitch_scale
			p.volume_db = db_offset
			p.play()
			return
	_sfx_players[0].stream = stream
	_sfx_players[0].pitch_scale = pitch_scale
	_sfx_players[0].volume_db = db_offset
	_sfx_players[0].play()


func play_notification(path: String = "res://assets/audio/notifications/notify_chime.wav") -> void:
	var stream := _load_oneshot_stream(path)
	if stream == null:
		return
	_notif_player.stream = stream
	_notif_player.play()


func play_ui_click() -> void:
	play_sfx("res://assets/audio/sound_effects/ui_click.wav", 60, 1.0, -2.0)


func play_ui_hover() -> void:
	play_sfx("res://assets/audio/sound_effects/ui_click.wav", 90, 1.38, -14.0)


func to_dict() -> Dictionary:
	return {
		"volumes": bus_volumes.duplicate(),
		"muted": muted,
	}


func from_dict(d: Dictionary) -> void:
	if d.has("volumes") and d["volumes"] is Dictionary:
		for k in d["volumes"].keys():
			bus_volumes[str(k)] = clampf(float(d["volumes"][k]), 0.0, 1.0)
	muted = bool(d.get("muted", false))
	apply_bus_settings()
