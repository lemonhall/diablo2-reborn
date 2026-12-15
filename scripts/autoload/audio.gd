extends Node
## Procedural music + SFX playback with crossfade and a small SFX pool.

const AUDIO_DIR := "res://assets/gen/audio/"

var music_a: AudioStreamPlayer
var music_b: AudioStreamPlayer
var _music_name := ""
var _fade := 0.0
var _pool: Array[AudioStreamPlayer] = []
var _pool_idx := 0
var _cache: Dictionary = {}
var music_volume := 0.0   # linear 0..1
var amb_a: AudioStreamPlayer
var amb_b: AudioStreamPlayer
var _amb_name := ""
var _amb_fade := 0.0
var sfx_volume := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus_name in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus_name) < 0:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")
	music_a = AudioStreamPlayer.new()
	music_b = AudioStreamPlayer.new()
	music_a.bus = "Music"
	music_b.bus = "Music"
	add_child(music_a)
	add_child(music_b)
	amb_a = AudioStreamPlayer.new()
	amb_b = AudioStreamPlayer.new()
	amb_a.bus = "SFX"
	amb_b.bus = "SFX"
	add_child(amb_a)
	add_child(amb_b)
	for _i in 14:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_pool.append(p)
	update_volumes()


func _stream(stream_name: String, looping: bool) -> AudioStream:
	var key := stream_name + ("_loop" if looping else "")
	if _cache.has(key):
		return _cache[key]
	var path := AUDIO_DIR + stream_name + ".wav"
	if not ResourceLoader.exists(path):
		_cache[key] = null
		return null
	var s: AudioStream = load(path)
	if s is AudioStreamWAV and looping:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = int(s.get_length() * s.mix_rate)
	_cache[key] = s
	return s


func play_music(track: String) -> void:
	if track == _music_name:
		return
	_music_name = track
	var s := _stream(track, true)
	if s == null:
		return
	# swap players: b becomes the new one, a fades out
	var old := music_a
	music_a = music_b
	music_b = old
	music_a.stream = s
	music_a.volume_db = -40.0
	music_a.play()
	_fade = 0.0


func stop_music() -> void:
	_music_name = ""
	music_a.stop()
	music_b.stop()


func play_ambience(track: String) -> void:
	if track == _amb_name:
		return
	_amb_name = track
	var s := _stream(track, true)
	if s == null or amb_a == null:
		return
	var old := amb_a
	amb_a = amb_b
	amb_b = old
	amb_a.stream = s
	amb_a.volume_db = -70.0
	amb_a.play()
	_amb_fade = 0.0


func stop_ambience() -> void:
	_amb_name = ""
	if amb_a:
		amb_a.stop()
	if amb_b:
		amb_b.stop()


func _process(delta: float) -> void:
	_fade = min(1.0, _fade + delta / 1.5)
	var target_db := -80.0 if music_volume <= 0.001 else linear_to_db(music_volume) - 4.0
	music_a.volume_db = lerp(-40.0, target_db, _fade)
	if music_b.playing:
		music_b.volume_db = lerp(music_b.volume_db, target_db - 40.0, min(1.0, delta * 2.5))
		if music_b.volume_db <= target_db - 38.0:
			music_b.stop()
	# ambience crossfade
	_amb_fade = min(1.0, _amb_fade + delta / 2.2)
	if amb_a != null and amb_a.playing:
		var atarget := -80.0 if sfx_volume <= 0.001 else linear_to_db(sfx_volume) - 16.0
		amb_a.volume_db = lerpf(-70.0, atarget, _amb_fade)
		if amb_b.playing:
			amb_b.volume_db = lerpf(amb_b.volume_db, atarget - 30.0, min(1.0, delta * 2.5))
			if amb_b.volume_db <= atarget - 28.0:
				amb_b.stop()


func sfx(sfx_name: String, pitch_var: float = 0.06, vol_db: float = 0.0) -> void:
	var s := _stream("sfx_" + sfx_name, false)
	if s == null:
		return
	var p := _pool[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _pool.size()
	p.stream = s
	p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	p.volume_db = vol_db
	p.play()


func update_volumes() -> void:
	var mi := AudioServer.get_bus_index("Music")
	if mi >= 0:
		AudioServer.set_bus_volume_db(mi, -60.0 if music_volume <= 0.001 else linear_to_db(music_volume) - 4.0)
	var si := AudioServer.get_bus_index("SFX")
	if si >= 0:
		AudioServer.set_bus_volume_db(si, -60.0 if sfx_volume <= 0.001 else linear_to_db(sfx_volume))


func set_music_volume(v: float) -> void:
	music_volume = clampf(v, 0.0, 1.0)
	update_volumes()


func set_sfx_volume(v: float) -> void:
	sfx_volume = clampf(v, 0.0, 1.0)
	update_volumes()
