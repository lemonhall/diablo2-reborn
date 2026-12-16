extends Node
## Voice I/O for the mercenary HUD chat box.
## Push-to-talk recording (AudioStreamMicrophone + AudioEffectRecord) -> tools/voice_bridge.mjs
## (local SenseVoice ASR) ; mercenary replies -> bridge TTS (edge-tts, SAPI fallback) -> AudioStreamMP3.

signal recording_changed(recording: bool)
signal transcript_ready(text: String)
signal voice_status(text: String)
signal speak_started
signal speak_finished

var bridge_url := "http://127.0.0.1:8790"
var language := "zh"
var mic_device := "Default"
var tts_enabled := true
var tts_voice := "zh-CN-XiaoyiNeural"
var tts_rate := "+8%"
var recording := false
var busy_stt := false

var _health_req: HTTPRequest
var _stt_req: HTTPRequest
var _tts_req: HTTPRequest
var _tts_player: AudioStreamPlayer
var _record_player: AudioStreamPlayer
var _record_effect: AudioEffectRecord
var _record_ready := false
var _bridge_ready := false
var _bridge_spawned := false
var _bridge_pid := -1
var _tts_queue: Array = []
var _tts_busy := false
var _tts_wanted := ""
var _tts_gen := 0
var _tts_active_gen := 0


func setup(cfg: Dictionary) -> void:
	bridge_url = str(cfg.get("voice_bridge", bridge_url)).strip_edges()
	if bridge_url == "":
		bridge_url = "http://127.0.0.1:8790"
	bridge_url = bridge_url.rstrip("/")
	language = str(cfg.get("asr_language", "zh")).strip_edges()
	if language == "":
		language = "zh"
	mic_device = str(cfg.get("mic_device", "Default")).strip_edges()
	if mic_device == "":
		mic_device = "Default"
	apply_input_device()
	tts_enabled = bool(cfg.get("speech_enabled", true))
	tts_voice = str(cfg.get("speech_voice", "zh-CN-XiaoyiNeural")).strip_edges()
	if tts_voice == "":
		tts_voice = "zh-CN-XiaoyiNeural"
	tts_rate = str(cfg.get("speech_rate", "+8%")).strip_edges()
	if tts_rate == "":
		tts_rate = "+8%"
	_health_req = HTTPRequest.new()
	_health_req.timeout = 6.0
	_health_req.request_completed.connect(_on_health_done)
	add_child(_health_req)
	_stt_req = HTTPRequest.new()
	_stt_req.timeout = 30.0
	_stt_req.request_completed.connect(_on_stt_done)
	add_child(_stt_req)
	_tts_req = HTTPRequest.new()
	_tts_req.timeout = 60.0
	_tts_req.request_completed.connect(_on_tts_done)
	add_child(_tts_req)
	_tts_player = AudioStreamPlayer.new()
	_tts_player.finished.connect(_on_tts_finished)
	add_child(_tts_player)
	if _should_autostart():
		_ensure_bridge()


func _should_autostart() -> bool:
	if OS.get_environment("MERC_VOICE_AUTOSTART") == "0":
		return false
	for a in OS.get_cmdline_user_args():
		var s := str(a)
		if s.begins_with("--scenario") or s.begins_with("--shot") or s.begins_with("--page") or s.begins_with("--open"):
			return false
	return true


func _ensure_bridge() -> void:
	if _health_req == null:
		return
	if _health_req.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		return
	var err := _health_req.request(bridge_url + "/health")
	if err != OK:
		_try_spawn_bridge()


func _spawn_bridge_once() -> void:
	if _bridge_spawned:
		return
	_try_spawn_bridge()


func _node_executable() -> String:
	var env_node := OS.get_environment("MERC_NODE")
	if env_node != "" and FileAccess.file_exists(env_node):
		return env_node
	for cand in ["D:/Program Files/nodejs/node.exe", "C:/Program Files/nodejs/node.exe"]:
		if FileAccess.file_exists(cand):
			return cand
	return "node"


func _try_spawn_bridge() -> void:
	if _bridge_spawned:
		return
	var script_path := ProjectSettings.globalize_path("res://tools/voice_bridge.mjs")
	if not FileAccess.file_exists(script_path):
		voice_status.emit("语音桥脚本不存在：tools/voice_bridge.mjs")
		return
	var port := 8790
	var parts := bridge_url.split(":")
	if parts.size() >= 3:
		port = int(str(parts[2]).split("/")[0])
	_bridge_spawned = true
	_bridge_pid = OS.create_process(_node_executable(), PackedStringArray([script_path, "--port", str(port)]), false)
	if _bridge_pid <= 0:
		voice_status.emit("语音桥启动失败（需要 Node.js 与 tools/voice_bridge.mjs）")


func _on_health_done(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_bridge_ready = result == HTTPRequest.RESULT_SUCCESS and code == 200 and body.get_string_from_utf8().contains("\"stt\":true")
	if not _bridge_ready and _should_autostart():
		_try_spawn_bridge()


func apply_input_device() -> void:
	var dev := mic_device.strip_edges()
	if dev != "" and dev != "Default" and dev in AudioServer.get_input_device_list():
		AudioServer.set_input_device(dev)
	elif dev == "Default":
		AudioServer.set_input_device("Default")
	AudioServer.set_input_device_active(true)


func _setup_recording() -> bool:
	if _record_ready:
		return true
	apply_input_device()
	if DisplayServer.get_name() == "headless":
		return false
	var bus_name := "MercVoiceMic"
	if AudioServer.get_bus_index(bus_name) == -1:
		var idx := AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, bus_name)
		AudioServer.set_bus_send(idx, "")
	var bidx := AudioServer.get_bus_index(bus_name)
	# In Godot 4.7.2 set_bus_send(bus, "") does NOT stop the bus from reaching Master
	# (probe: bus_peak == master_peak with a test tone), which plays the player's own
	# voice out of the speakers (sidetone -> acoustic feedback / howling).
	# Muting the bus is what silences the monitor; AudioEffectRecord still captures
	# the same audio (probe: rec_peak unchanged while muted).
	AudioServer.set_bus_mute(bidx, true)
	_record_effect = AudioEffectRecord.new()
	_record_effect.format = 1  # AudioEffectRecord: 0=8bit, 1=16bit, 2=IMA ADPCM
	AudioServer.add_bus_effect(bidx, _record_effect)
	_record_player = AudioStreamPlayer.new()
	_record_player.stream = AudioStreamMicrophone.new()
	_record_player.bus = bus_name
	add_child(_record_player)
	_record_ready = true
	return true


func _pcm16_peak(raw: PackedByteArray) -> int:
	var peak := 0
	var i := 0
	var n := raw.size()
	while i + 1 < n:
		var v: int = raw.decode_s16(i)
		if v < 0:
			v = -v
		if v > peak:
			peak = v
		i += 2
	return peak


func is_recording() -> bool:
	return recording


func start_recording() -> void:
	if recording:
		return
	if not _setup_recording():
		voice_status.emit("没有可用的麦克风（或语音输入被禁用）")
		return
	# Push-to-talk is half-duplex: if she is still talking, pressing V interrupts
	# her immediately (barge-in), so the microphone never records the TTS echo
	# and never feeds her own voice back into DeepSeek.
	if _tts_busy or not _tts_queue.is_empty() or (_tts_player != null and _tts_player.playing):
		stop_speaking()
	# Defensive: the mic monitoring bus must stay muted on every take.
	var mb := AudioServer.get_bus_index("MercVoiceMic")
	if mb >= 0:
		AudioServer.set_bus_mute(mb, true)
	_ensure_bridge()
	apply_input_device()
	_record_effect.set_recording_active(false)
	_record_player.play()
	_record_effect.set_recording_active(true)
	recording = true
	recording_changed.emit(true)
	voice_status.emit("正在聆听……松开 V 发送")
	Audio.sfx("ui_click", 0.05, -18.0)


func stop_recording() -> void:
	if not recording:
		return
	recording = false
	recording_changed.emit(false)
	if _record_effect != null:
		_record_effect.set_recording_active(false)
	if _record_player != null:
		_record_player.stop()
	var rec: AudioStreamWAV = null
	if _record_effect != null:
		rec = _record_effect.get_recording()
	if rec == null or rec.get_length() < 0.25:
		voice_status.emit("没录到声音，再试一次")
		return
	var peak := _pcm16_peak(rec.data)
	if peak < 200:
		voice_status.emit("麦克风没有声音（峰值 %d）：检查耳机/麦克风是否静音、Windows 默认输入设备，或在「设置」→麦克风里换一个设备" % peak)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://voice"))
	var wav_path := "user://voice/merc_input.wav"
	var err := rec.save_to_wav(wav_path)
	if err != OK:
		voice_status.emit("录音保存失败（%d）" % err)
		return
	var f := FileAccess.open(wav_path, FileAccess.READ)
	if f == null:
		voice_status.emit("录音读取失败")
		return
	var bytes := f.get_buffer(f.get_length())
	if bytes.size() < 100:
		voice_status.emit("没录到声音，再试一次")
		return
	busy_stt = true
	voice_status.emit("正在识别……")
	var rerr := _stt_req.request_raw(bridge_url + "/stt?language=" + language.uri_encode(), PackedStringArray(["Content-Type: audio/wav"]), HTTPClient.METHOD_POST, bytes)
	if rerr != OK:
		busy_stt = false
		voice_status.emit("语音桥不可用：先运行 tools/voice_bridge.mjs（或检查设置里的 voice_bridge）")
		_ensure_bridge()


func _on_stt_done(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	busy_stt = false
	if result != HTTPRequest.RESULT_SUCCESS:
		voice_status.emit("语音桥连接失败（%d）：检查 tools/voice_bridge.mjs 是否在运行" % result)
		_ensure_bridge()
		return
	var txt := body.get_string_from_utf8()
	var d = JSON.parse_string(txt)
	if code != 200 or not (d is Dictionary) or not bool(d.get("ok", false)):
		var em := str(d.get("error", "")) if d is Dictionary else txt.left(200)
		voice_status.emit("识别失败：%s" % em.left(200))
		return
	var text := str(d.get("text", "")).strip_edges()
	if text == "":
		voice_status.emit("没听清，再说一次？")
		return
	transcript_ready.emit(text)


func set_tts_enabled(on: bool) -> void:
	tts_enabled = on
	if not on:
		stop_speaking()


func stop_speaking() -> void:
	_tts_gen += 1
	_tts_queue.clear()
	_tts_busy = false
	_tts_wanted = ""
	if _tts_req != null and _tts_req.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		_tts_req.cancel_request()
	if _tts_player != null and _tts_player.playing:
		_tts_player.stop()


func speak(text: String) -> void:
	if not tts_enabled:
		return
	# Never talk over the player while V is held or while her previous utterance
	# is still being transcribed (that would loop her own voice back into the mic).
	if recording or busy_stt:
		return
	var t := text.strip_edges()
	if t == "":
		return
	_tts_queue.append(t)
	_play_next_tts()


func _play_next_tts() -> void:
	if _tts_busy or _tts_queue.is_empty():
		return
	_tts_busy = true
	_tts_gen += 1
	_tts_active_gen = _tts_gen
	_tts_wanted = str(_tts_queue.pop_front())
	var payload := JSON.stringify({"text": _tts_wanted, "voice": tts_voice, "rate": tts_rate})
	var err := _tts_req.request(bridge_url + "/tts", PackedStringArray(["Content-Type: application/json"]), HTTPClient.METHOD_POST, payload)
	if err != OK:
		_tts_busy = false
		voice_status.emit("语音合成请求失败（%d）" % err)
		return


func _on_tts_done(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	# A barge-in cancelled this request; ignore its late response (and do not
	# play stale audio over the user's new utterance).
	if _tts_active_gen != _tts_gen:
		return
	if result != HTTPRequest.RESULT_SUCCESS:
		_tts_busy = false
		voice_status.emit("语音合成连接失败（%d）" % result)
		_ensure_bridge()
		return
	var d = JSON.parse_string(body.get_string_from_utf8())
	if code != 200 or not (d is Dictionary) or not bool(d.get("ok", false)):
		_tts_busy = false
		var em := str(d.get("error", "")) if d is Dictionary else body.get_string_from_utf8().left(200)
		voice_status.emit("语音合成失败：%s" % em.left(200))
		return
	var p := str(d.get("path", ""))
	if p == "" or not FileAccess.file_exists(p):
		_tts_busy = false
		voice_status.emit("语音文件不存在")
		return
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null:
		_tts_busy = false
		voice_status.emit("语音文件读取失败")
		return
	var mp3 := AudioStreamMP3.new()
	mp3.data = f.get_buffer(f.get_length())
	if mp3.data.is_empty():
		_tts_busy = false
		return
	_tts_player.stream = mp3
	_tts_player.play()
	speak_started.emit()


func _on_tts_finished() -> void:
	_tts_busy = false
	speak_finished.emit()
	_play_next_tts()


func _exit_tree() -> void:
	if _record_ready:
		if _record_effect != null:
			_record_effect.set_recording_active(false)
		if _record_player != null:
			_record_player.stop()
	if _bridge_spawned and _bridge_pid > 0:
		if OS.is_process_running(_bridge_pid):
			OS.kill(_bridge_pid)
