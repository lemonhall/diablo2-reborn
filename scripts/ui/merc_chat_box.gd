extends Control
## In-game HUD chat box with the hired mercenary.
## Backend: the user's OpenAgentic Godot addon (res://addons/openagentic/):
## per-save/per-NPC event-sourced sessions (JSONL), OpenAI Responses-compatible
## SSE via a local proxy, optional tool calling with a permission gate.
## This widget is part of the normal gameplay HUD; it is not a modal panel.

const DEFAULT_BASE := "https://api.deepseek.com/chat/completions"
const DEFAULT_MODEL := "deepseek-flash"
const CFG_PATH := "user://merc_ai_config.json"
const DeepSeekProviderScript := preload("res://scripts/ai/deepseek_chat_provider.gd")
const MercOrdersScript := preload("res://scripts/ai/merc_orders.gd")
const MercVoiceScript := preload("res://scripts/ai/merc_voice.gd")
const MercMemoryScript := preload("res://scripts/ai/merc_memory.gd")
const MercTraderScript := preload("res://scripts/ai/merc_trader.gd")

var ui = null
var world = null
var config: Dictionary = {}
var busy := false
var title_lbl: Label
var msg_box: VBoxContainer
var scroll: ScrollContainer
var input_edit: LineEdit
var send_btn: Button
var status_lbl: Label
var chat_body: VBoxContainer
var settings_body: VBoxContainer
var base_edit: LineEdit
var model_edit: LineEdit
var key_edit: LineEdit
var temp_edit: LineEdit
var mic_edit: OptionButton = null
var _settings_open := false
var _stream_buf := ""
var _stream_lbl: Label = null
var _tool_ready := false
var _turn_note_used := false
var voice: Node = null
var mic_btn: Button = null
var speech_btn: Button = null


func _ready() -> void:
	position = Vector2(16, 196)
	size = Vector2(460, 330)
	custom_minimum_size = Vector2(460, 330)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_load_config()
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.03, 0.05, 0.62)
	bg.position = Vector2.ZERO
	bg.size = size
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var vb := VBoxContainer.new()
	vb.position = Vector2(10, 6)
	vb.size = Vector2(440, 318)
	vb.add_theme_constant_override("separation", 4)
	add_child(vb)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	vb.add_child(head)
	title_lbl = UITheme.label("佣兵闲聊", 15, UITheme.GOLD_HI, "serif_bold")
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title_lbl)
	speech_btn = UITheme.small_button("语音 开", 12, 58, 22)
	speech_btn.focus_mode = Control.FOCUS_NONE
	speech_btn.pressed.connect(func(): _toggle_speech())
	head.add_child(speech_btn)
	var gear := UITheme.small_button("设置", 12, 48, 22)
	gear.focus_mode = Control.FOCUS_NONE
	gear.pressed.connect(func(): _open_settings())
	head.add_child(gear)
	chat_body = VBoxContainer.new()
	chat_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chat_body.add_theme_constant_override("separation", 4)
	vb.add_child(chat_body)
	scroll = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 196)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	chat_body.add_child(scroll)
	msg_box = VBoxContainer.new()
	msg_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	msg_box.add_theme_constant_override("separation", 4)
	scroll.add_child(msg_box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	chat_body.add_child(row)
	input_edit = LineEdit.new()
	input_edit.placeholder_text = "Enter 发言…（Esc 收起输入）"
	input_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input_edit.custom_minimum_size = Vector2(0, 32)
	input_edit.add_theme_font_override("font", UITheme.font(14, "ui"))
	input_edit.add_theme_font_size_override("font_size", 14)
	input_edit.text_submitted.connect(func(_t): _on_send())
	row.add_child(input_edit)
	mic_btn = UITheme.small_button("按住说", 12, 64, 30)
	mic_btn.focus_mode = Control.FOCUS_NONE
	mic_btn.button_down.connect(func(): voice_ptt(true))
	mic_btn.button_up.connect(func(): voice_ptt(false))
	row.add_child(mic_btn)
	send_btn = UITheme.small_button("发送", 13, 54, 30)
	send_btn.focus_mode = Control.FOCUS_NONE
	send_btn.pressed.connect(_on_send)
	row.add_child(send_btn)
	status_lbl = UITheme.label("", 11, UITheme.DIM)
	status_lbl.clip_text = true
	chat_body.add_child(status_lbl)
	# ---------------- inline settings body ----------------
	settings_body = VBoxContainer.new()
	settings_body.add_theme_constant_override("separation", 4)
	settings_body.visible = false
	vb.add_child(settings_body)
	var note := UITheme.label("借用 OpenAgentic 运行时（存档+佣兵 JSONL 会话/事件流/工具循环），底层直连 DeepSeek Chat Completions API。默认模型 deepseek-flash；若接口提示没有它，改成 deepseek-chat。API Key 只存本机 user://merc_ai_config.json（或环境变量 DEEPSEEK_API_KEY / DSF_API_KEY）。\n语音：按住 V 或「按住说」；麦克风在下方选择。TTS 音色/桥地址在配置文件的 speech_voice / speech_rate / voice_bridge / asr_language（或 MERC_TTS_VOICE 等），语音桥 tools/voice_bridge.mjs 会自动启动。", 11, UITheme.DIM)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	settings_body.add_child(note)
	base_edit = _add_field(settings_body, "接口地址", 26)
	model_edit = _add_field(settings_body, "模型", 26)
	key_edit = _add_field(settings_body, "API Key", 26, true)
	temp_edit = _add_field(settings_body, "温度", 26)
	var mic_row := HBoxContainer.new()
	mic_row.add_theme_constant_override("separation", 6)
	settings_body.add_child(mic_row)
	var mic_lbl := UITheme.label("麦克风", 12, UITheme.BONE)
	mic_lbl.custom_minimum_size = Vector2(72, 0)
	mic_row.add_child(mic_lbl)
	mic_edit = OptionButton.new()
	mic_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mic_edit.custom_minimum_size = Vector2(0, 26)
	mic_edit.add_theme_font_override("font", UITheme.font(12, "ui"))
	mic_edit.add_theme_font_size_override("font_size", 12)
	mic_row.add_child(mic_edit)
	voice = MercVoiceScript.new()
	voice.connect("recording_changed", Callable(self, "_on_voice_recording"))
	voice.connect("transcript_ready", Callable(self, "_on_voice_transcript"))
	voice.connect("voice_status", Callable(self, "_on_voice_status"))
	add_child(voice)
	voice.call("setup", config)
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 6)
	settings_body.add_child(btns)
	var save_btn := UITheme.small_button("保存并返回", 13, 100, 28)
	save_btn.focus_mode = Control.FOCUS_NONE
	save_btn.pressed.connect(func(): _save_settings())
	btns.add_child(save_btn)
	var back_btn := UITheme.small_button("返回聊天", 13, 86, 28)
	back_btn.focus_mode = Control.FOCUS_NONE
	back_btn.pressed.connect(func(): _show_chat())
	btns.add_child(back_btn)
	visible = false


func _add_field(parent: VBoxContainer, title: String, edit_height: float, secret: bool = false) -> LineEdit:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)
	var l := UITheme.label(title, 12, UITheme.BONE)
	l.custom_minimum_size = Vector2(72, 0)
	row.add_child(l)
	var e := LineEdit.new()
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.custom_minimum_size = Vector2(0, edit_height)
	e.secret = secret
	e.add_theme_font_override("font", UITheme.font(12, "ui"))
	e.add_theme_font_size_override("font_size", 12)
	row.add_child(e)
	return e


func _load_config() -> void:
	config = {"api_base_url": DEFAULT_BASE, "model": DEFAULT_MODEL, "api_key": "", "temperature": 1.0,
		"voice_bridge": "http://127.0.0.1:8790", "asr_language": "zh", "speech_enabled": true,
		"speech_voice": "zh-CN-XiaoyiNeural", "speech_rate": "+8%", "mic_device": "Default"}
	if FileAccess.file_exists(CFG_PATH):
		var f := FileAccess.open(CFG_PATH, FileAccess.READ)
		if f != null:
			var d = JSON.parse_string(f.get_as_text())
			if d is Dictionary:
				for k in config.keys():
					if d.has(k):
						config[k] = d[k]
	for pair in [["DEEPSEEK_API_KEY", "api_key"], ["DSF_API_KEY", "api_key"], ["DEEPSEEK_BASE_URL", "api_base_url"], ["DSF_BASE_URL", "api_base_url"], ["DEEPSEEK_MODEL", "model"], ["DSF_MODEL", "model"], ["MERC_VOICE_BRIDGE", "voice_bridge"], ["MERC_ASR_LANG", "asr_language"], ["MERC_TTS_VOICE", "speech_voice"], ["MERC_TTS_RATE", "speech_rate"], ["MERC_MIC_DEVICE", "mic_device"]]:
		var ev := OS.get_environment(str(pair[0]))
		if ev.strip_edges() != "":
			config[str(pair[1])] = ev.strip_edges()
	if OS.get_environment("MERC_SPEECH_ENABLED") == "0":
		config["speech_enabled"] = false


func _process(_delta: float) -> void:
	if ui == null or not Game.has_character:
		if visible:
			visible = false
		return
	var merc = Game.character.get("mercenary")
	var hired: bool = merc is Dictionary and bool(merc.get("hired", false))
	var want: bool = hired and ui.open_stack.is_empty()
	if visible != want:
		visible = want
		if not want and input_edit != null and input_edit.has_focus():
			input_edit.release_focus()
		if want:
			refresh()


func refresh() -> void:
	_load_config()
	var merc = Game.character.get("mercenary") if Game.has_character else null
	if not (merc is Dictionary) or not bool(merc.get("hired", false)):
		return
	var nm := str(merc.get("name", "佣兵"))
	title_lbl.text = "与 %s 闲聊" % nm
	if speech_btn != null:
		speech_btn.text = "语音 开" if bool(config.get("speech_enabled", true)) else "语音 关"
	if voice != null:
		voice.set("tts_enabled", bool(config.get("speech_enabled", true)))
		voice.set("tts_voice", str(config.get("speech_voice", "zh-CN-XiaoyiNeural")))
		voice.set("tts_rate", str(config.get("speech_rate", "+8%")))
		voice.set("language", str(config.get("asr_language", "zh")))
		voice.set("bridge_url", str(config.get("voice_bridge", "http://127.0.0.1:8790")).rstrip("/"))
		voice.set("mic_device", str(config.get("mic_device", "Default")))
		voice.call("apply_input_device")
		voice.set("mic_device", str(config.get("mic_device", "Default")))
		voice.call("apply_input_device")
	if not _settings_open:
		status_lbl.text = "DeepSeek · 模型：%s · 状态自动带入" % str(config.get("model", ""))
	if msg_box.get_child_count() == 0:
		_append_message(nm, "……有事？说清楚，我箭在弦上呢。", Color(0.72, 0.85, 1.0))


func focus_input() -> void:
	var merc = Game.character.get("mercenary")
	if not (merc is Dictionary) or not bool(merc.get("hired", false)):
		return
	refresh()
	visible = true
	if _settings_open:
		_show_chat()
	input_edit.grab_focus()


func on_close() -> void:
	busy = false
	if send_btn != null:
		send_btn.disabled = false


func _open_settings() -> void:
	_load_config()
	base_edit.text = str(config.get("api_base_url", DEFAULT_BASE))
	model_edit.text = str(config.get("model", DEFAULT_MODEL))
	key_edit.text = str(config.get("api_key", ""))
	temp_edit.text = str(config.get("temperature", 1.0))
	if mic_edit != null:
		mic_edit.clear()
		var devs: PackedStringArray = AudioServer.get_input_device_list()
		if devs.is_empty():
			devs = PackedStringArray(["Default"])
		var want := str(config.get("mic_device", "Default"))
		var sel := 0
		for i in devs.size():
			mic_edit.add_item(str(devs[i]))
			if str(devs[i]) == want:
				sel = i
		mic_edit.selected = sel
	_settings_open = true
	chat_body.visible = false
	settings_body.visible = true


func _show_chat() -> void:
	_settings_open = false
	settings_body.visible = false
	chat_body.visible = true
	_load_config()
	status_lbl.text = "DeepSeek · 模型：%s · 状态自动带入" % str(config.get("model", ""))


func _save_config_file() -> void:
	var out: Dictionary = {}
	for k in config.keys():
		out[k] = config[k]
	var f := FileAccess.open(CFG_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(out, "  "))


func _toggle_speech() -> void:
	config["speech_enabled"] = not bool(config.get("speech_enabled", true))
	_save_config_file()
	if voice != null:
		voice.call("set_tts_enabled", bool(config["speech_enabled"]))
	if speech_btn != null:
		speech_btn.text = "语音 开" if bool(config["speech_enabled"]) else "语音 关"
	if status_lbl != null:
		status_lbl.text = "语音播报：已开启" if bool(config["speech_enabled"]) else "语音播报：已关闭"


func voice_ptt(pressed: bool) -> void:
	if voice == null or not visible:
		return
	if pressed:
		if not Game.has_character:
			return
		var merc = Game.character.get("mercenary")
		if not (merc is Dictionary) or not bool(merc.get("hired", false)):
			return
		voice.call("start_recording")
	else:
		voice.call("stop_recording")


func _on_voice_recording(rec: bool) -> void:
	if mic_btn != null:
		mic_btn.text = "● 停止" if rec else "按住说"
		mic_btn.modulate = Color(1.0, 0.55, 0.5) if rec else Color(1, 1, 1)


func _on_voice_transcript(text: String) -> void:
	input_edit.text = text
	_on_send()


func _on_voice_status(text: String) -> void:
	if status_lbl != null:
		status_lbl.text = text


func _save_settings() -> void:
	config["api_base_url"] = base_edit.text.strip_edges() if base_edit.text.strip_edges() != "" else DEFAULT_BASE
	config["model"] = model_edit.text.strip_edges() if model_edit.text.strip_edges() != "" else DEFAULT_MODEL
	config["api_key"] = key_edit.text.strip_edges()
	var ts := temp_edit.text.strip_edges()
	config["temperature"] = clampf(float(ts), 0.0, 1.5) if ts.is_valid_float() else 1.0
	if mic_edit != null and mic_edit.item_count > 0 and mic_edit.selected >= 0:
		config["mic_device"] = mic_edit.get_item_text(mic_edit.selected)
	_save_config_file()
	_load_config()
	_show_chat()
	if voice != null:
		voice.set("tts_enabled", bool(config.get("speech_enabled", true)))
		voice.set("tts_voice", str(config.get("speech_voice", "zh-CN-XiaoyiNeural")))
		voice.set("tts_rate", str(config.get("speech_rate", "+8%")))
		voice.set("language", str(config.get("asr_language", "zh")))
		voice.set("bridge_url", str(config.get("voice_bridge", "http://127.0.0.1:8790")).rstrip("/"))
		voice.set("mic_device", str(config.get("mic_device", "Default")))
		voice.call("apply_input_device")


func _save_id() -> String:
	return "slot_%d" % int(Game.current_slot)


func _npc_id() -> String:
	if not Game.has_character:
		return "merc"
	var merc = Game.character.get("mercenary")
	if not (merc is Dictionary):
		return "merc"
	var nm := str(merc.get("name", "hireling")).strip_edges().replace(" ", "_")
	if nm == "":
		nm = "hireling"
	return "merc_" + nm


func _configure_agent() -> bool:
	var oa = get_node_or_null("/root/OpenAgentic")
	if oa == null or not Game.has_character:
		return false
	_load_config()
	oa.set_save_id(_save_id())
	oa.provider = DeepSeekProviderScript.new(str(config.get("api_base_url", DEFAULT_BASE)), str(config.get("api_key", "")), float(config.get("temperature", 1.0)))
	oa.model = str(config.get("model", DEFAULT_MODEL))
	if not _tool_ready:
		var tool_script = load("res://addons/openagentic/core/OATool.gd")
		if tool_script != null:
			oa.register_tool(tool_script.new("get_game_state", "读取当前游戏状态（玩家、地点、任务、佣兵、附近敌人、当前战术指令）。无参数。", func(_input: Dictionary, _ctx: Dictionary):
				return {"text": _build_system_prompt()}
			))
			oa.register_tool(tool_script.new("merc_follow", "让佣兵恢复自由跟随：跟上玩家、回到玩家身边、自由行动。玩家说「跟上」「回来」「跟我走」「自由行动」时用。", func(_input: Dictionary, _ctx: Dictionary):
				return MercOrdersScript.set_order("follow")
			))
			oa.register_tool(tool_script.new("merc_hold", "让佣兵原地固守当前位置（不跟随），只打靠近这个位置的敌人。玩家说「守在这」「待在这」「原地待命」「守住这里」「别乱跑」时用。", func(_input: Dictionary, _ctx: Dictionary):
				return MercOrdersScript.set_order("hold")
			))
			oa.register_tool(tool_script.new("merc_defend", "让佣兵贴身保护玩家：靠近玩家，只打靠近玩家的敌人。玩家说「保护我」「防守」「别离我太远」「贴着点」时用。", func(_input: Dictionary, _ctx: Dictionary):
				return MercOrdersScript.set_order("defend")
			))
			oa.register_tool(tool_script.new("merc_attack", "让佣兵主动进攻：主动搜索并攻击附近敌人。玩家说「冲上去」「主动进攻」「去杀光它们」「别等它们过来」时用。", func(input: Dictionary, _ctx: Dictionary):
				return MercOrdersScript.set_order("attack", "auto", float(input.get("duration_sec", 0.0)))
			, {"type": "object", "properties": {"duration_sec": {"type": "number", "description": "持续秒数；0 或不填表示直到新命令"}}}))
			oa.register_tool(tool_script.new("merc_focus", "让佣兵集火一个敌人。pick: hero_target=玩家当前目标，nearest=离佣兵最近，strongest=血量最高，ranged=优先远程/施法敌人。玩家说「打那个法师」「集火最肉的」「优先射后排」时用。", func(input: Dictionary, _ctx: Dictionary):
				return MercOrdersScript.set_order("focus", str(input.get("pick", "nearest")), float(input.get("duration_sec", 0.0)))
			, {"type": "object", "properties": {"pick": {"type": "string", "enum": ["hero_target", "nearest", "strongest", "ranged"], "description": "选择集火目标的方式"}, "duration_sec": {"type": "number", "description": "持续秒数；0 或不填表示直到目标倒下或新命令"}}}))
			oa.register_tool(tool_script.new("merc_regroup", "让佣兵撤回玩家身边并暂时停手不攻击。玩家说「撤回来」「别打了」「回到我身边」「先躲一下」时用。", func(input: Dictionary, _ctx: Dictionary):
				return MercOrdersScript.set_order("regroup", "auto", float(input.get("duration_sec", 6.0)))
			, {"type": "object", "properties": {"duration_sec": {"type": "number", "description": "停手秒数，默认 6 秒"}}}))
			oa.register_tool(tool_script.new("merc_clear", "让佣兵带着所有召唤物（骷髅、石魔、复生、女武神等）主动清理当前地图的全部敌人，并在途中自动拾取掉落物（金币、装备、药水自动进玩家背包/腰带）。玩家说「把全图都清理掉」「全图清理」「扫图」「带骷髅把怪清干净」「自动清图捡东西」时用。只是打附近怪用 merc_attack；这个会全图索敌并自动拾取。", func(input: Dictionary, _ctx: Dictionary):
				return MercOrdersScript.set_order("clear", "auto", float(input.get("duration_sec", 0.0)))
			, {"type": "object", "properties": {"duration_sec": {"type": "number", "description": "持续秒数；0 或不填表示直到清完或新命令"}}}))
			oa.register_tool(tool_script.new("merc_sell_junk", "让佣兵把玩家背包里的低价值/重复装备卖掉换钱。先用已有的鉴定书页/鉴定之书鉴定未鉴定装备；普通/魔法/稀有装备的商人收购价不超过 200+玩家等级×30（最高3000）就卖（空孔、无形也可卖）；暗金/套装每种只留价值最高的那一件，其余重复的全卖；带镶嵌物、符文之语、任务物品、护身符/珠宝/符文/宝石/药水/卷轴、手工装备绝对不卖。玩家说「把背包里低价值的都卖了」「把垃圾卖掉换钱」「清一下背包」「帮我卖破烂」时用。", func(_input: Dictionary, _ctx: Dictionary):
				return MercTraderScript.sell_junk()
			))
			oa.register_tool(tool_script.new("remember_this", "把玩家刚刚说的一件值得长期记住的事写进你的记忆。仅当玩家明确说“记住…”或告诉你值得记住的个人喜好、经历、称呼、约定、共同经历时调用；每轮最多一次、每天最多 8 条。text 用简短中文记下要记住的事；importance 2=普通、3=重要、4=绝不能忘。普通闲聊、临时游戏状态、数值不要记录。", func(input: Dictionary, _ctx: Dictionary):
				return _tool_remember(input)
			, {"type": "object", "properties": {"text": {"type": "string", "description": "要记住的事，简短中文"}, "importance": {"type": "integer", "enum": [2, 3, 4], "description": "2=普通/3=重要/4=绝不能忘"}}, "required": ["text"]}))
		oa.set_approver(func(q: Dictionary, _ctx: Dictionary) -> bool:
			var tn := str(q.get("tool_name", ""))
			return tn == "get_game_state" or tn == "remember_this" or tn.begins_with("merc_")
		)
		_tool_ready = true
	oa.system_prompt = _build_system_prompt()
	return true


func _on_send() -> void:
	if busy or not Game.has_character:
		return
	var merc = Game.character.get("mercenary")
	if not (merc is Dictionary) or not bool(merc.get("hired", false)):
		_system_note("先雇佣一位佣兵才能和她聊天。")
		return
	var text := input_edit.text.strip_edges()
	if text == "":
		return
	if str(config.get("api_key", "")).strip_edges() == "":
		_system_note("还没配置 DeepSeek API Key：点右上角「设置」填入（或设环境变量 DEEPSEEK_API_KEY / DSF_API_KEY）。")
		return
	if not _configure_agent():
		var oa0 = get_node_or_null("/root/OpenAgentic")
		if oa0 == null:
			_system_note("缺少 OpenAgentic 自动加载（addons/openagentic）。检查 project.godot 的 [autoload] 后重启。")
		else:
			_system_note("没有可聊天的角色数据。")
		return
	input_edit.text = ""
	input_edit.release_focus()
	var nm := str(merc.get("name", "佣兵"))
	_append_message("你", text, Color(0.9, 0.86, 0.7))
	_set_busy(true)
	_stream_buf = ""
	_stream_lbl = null
	status_lbl.text = "%s 正在想怎么回应……" % nm
	_start_turn(text, nm)


func _tool_remember(input: Dictionary) -> Dictionary:
	if _turn_note_used:
		return {"ok": false, "message": "这一轮已经记过一件事了，不要重复调用；先回应玩家。"}
	var txt := str(input.get("text", "")).strip_edges()
	if txt == "":
		return {"ok": false, "message": "要记的内容为空。"}
	if not MercMemoryScript.remember_note(txt, int(input.get("importance", 3))):
		return {"ok": false, "message": "现在没有可以记录的记忆（佣兵不在场或内容无效）。"}
	_turn_note_used = true
	return {"ok": true, "message": "已经记在心里了。"}


func _start_turn(text: String, nm: String) -> void:
	_turn_note_used = false
	var oa = get_node_or_null("/root/OpenAgentic")
	if oa == null:
		_set_busy(false)
		_system_note("缺少 OpenAgentic 自动加载。")
		return
	await oa.run_npc_turn(_npc_id(), text, Callable(self, "_on_agent_event").bind(nm))
	_set_busy(false)
	if _stream_lbl == null and _stream_buf == "":
		status_lbl.text = "DeepSeek · 模型：%s · 状态自动带入" % str(config.get("model", ""))


func _on_agent_event(ev: Dictionary, nm: String) -> void:
	var t := str(ev.get("type", ""))
	match t:
		"assistant.delta":
			var delta := str(ev.get("text_delta", ""))
			if delta != "":
				_stream_buf += delta
				_show_stream(nm)
		"assistant.message":
			var msg_txt := str(ev.get("text", ""))
			if msg_txt != "":
				_stream_buf = msg_txt
				_show_stream(nm)
		"tool.use":
			var tn := str(ev.get("name", ""))
			if tn == "get_game_state":
				status_lbl.text = "%s 正在观察周围……" % nm
				_reset_stream()
			elif tn == "remember_this":
				status_lbl.text = "%s 把这件事记在了心里……" % nm
				_reset_stream()
			elif tn.begins_with("merc_"):
				status_lbl.text = "%s 正在按你的指示行动……" % nm
				_reset_stream()
		"result":
			var stop := str(ev.get("stop_reason", ""))
			if stop != "end":
				var err_txt := str(ev.get("error", ""))
				_reset_stream()
				_system_note("她没能回应（%s）%s" % [stop, (": " + err_txt) if err_txt != "" else ""])
			else:
				_finalize_stream(nm)
			_set_busy(false)


func _show_stream(nm: String) -> void:
	if _stream_lbl == null or not is_instance_valid(_stream_lbl):
		_stream_lbl = Label.new()
		_stream_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_stream_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_stream_lbl.add_theme_font_override("font", UITheme.font(13, "ui"))
		_stream_lbl.add_theme_font_size_override("font_size", 13)
		_stream_lbl.add_theme_color_override("font_color", Color(0.72, 0.85, 1.0))
		msg_box.add_child(_stream_lbl)
	_stream_lbl.text = "%s：%s" % [nm, _stream_buf]
	call_deferred("_scroll_to_bottom")


func _reset_stream() -> void:
	if _stream_lbl != null and is_instance_valid(_stream_lbl):
		_stream_lbl.queue_free()
	_stream_lbl = null
	_stream_buf = ""


func _finalize_stream(nm: String) -> void:
	var said := _stream_buf.strip_edges()
	if _stream_lbl != null and is_instance_valid(_stream_lbl):
		if said == "":
			_stream_lbl.queue_free()
		else:
			_stream_lbl.text = "%s：%s" % [nm, _stream_buf]
		_stream_lbl = null
	elif said != "":
		_append_message(nm, _stream_buf, Color(0.72, 0.85, 1.0))
	_stream_buf = ""
	call_deferred("_scroll_to_bottom")
	if said != "" and voice != null:
		voice.call("speak", said)


func _set_busy(v: bool) -> void:
	busy = v
	if send_btn != null:
		send_btn.disabled = v
	if status_lbl != null and not v:
		status_lbl.text = "DeepSeek · 模型：%s · 状态自动带入" % str(config.get("model", ""))


func _scroll_to_bottom() -> void:
	if scroll != null and is_instance_valid(scroll):
		scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)


func _append_message(who: String, text: String, color: Color) -> void:
	if msg_box == null:
		return
	var lbl := Label.new()
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_override("font", UITheme.font(13, "ui"))
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", color)
	lbl.text = "%s：%s" % [who, text]
	msg_box.add_child(lbl)
	while msg_box.get_child_count() > 30:
		var old_child := msg_box.get_child(0)
		msg_box.remove_child(old_child)
		old_child.queue_free()
	call_deferred("_scroll_to_bottom")


func _system_note(text: String) -> void:
	_append_message("系统", text, Color(0.9, 0.62, 0.5))


func _merc_equip_text(merc) -> String:
	if not (merc is Dictionary):
		return "无"
	var eq = merc.get("equip", {})
	if not (eq is Dictionary):
		return "无"
	var parts: Array = []
	for sl in ["helm", "armor", "weapon"]:
		var it = eq.get(sl, null)
		if it is Dictionary:
			parts.append(str(MercsDB.SLOT_TEXT.get(sl, sl)) + "：" + ItemGen.display_name(it))
	if parts.is_empty():
		return "空（只有基础装备）"
	return "；".join(PackedStringArray(parts))


func _build_system_prompt() -> String:
	if not Game.has_character:
		return "你正在扮演一位《暗黑破坏神2》的佣兵同伴，用简短自然的中文聊天。不要提到 AI、模型或系统提示。"
	var c: Dictionary = Game.character
	var merc = c.get("mercenary", {})
	var md: Dictionary = {}
	var mname := "佣兵"
	var mtype := ""
	var mlvl := 1
	var mstate := "未知"
	var aura_txt := ""
	if merc is Dictionary:
		md = MercsDB.TYPES.get(str(merc.get("type", "")), {})
		mname = str(merc.get("name", "佣兵"))
		mtype = str(md.get("name", str(merc.get("type", ""))))
		mlvl = int(merc.get("level", 1))
		aura_txt = str(MercsDB.AURA_TEXT.get(str(md.get("aura", "")), ""))
		var malive: bool = bool(merc.get("alive", true))
		var mhp := ""
		if world != null:
			for a in world.actors:
				if a != null and is_instance_valid(a) and a.ally_kind == "merc" and not a.is_dead:
					mhp = "%d/%d" % [int(maxf(0.0, a.hp)), int(a.max_hp)]
					break
		mstate = ("存活" + ("，生命 " + mhp if mhp != "" else "")) if malive else "已倒下"
	var cls_name := str(ClassesDB.CLASSES.get(str(c.get("cls", "")), {}).get("name", str(c.get("cls", "冒险者"))))
	var area_id := str(c.get("area", "rogue_encampment"))
	var area_name := ""
	if world != null:
		area_id = str(world.area_id)
		area_name = str(world.area.get("name", area_id))
	else:
		area_name = str(WorldDB.area(area_id).get("name", area_id))
	var diff_name: String = ["普通", "噩梦", "地狱"][clampi(int(c.get("difficulty", 0)), 0, 2)]
	var nearby := 0
	var alive_total := 0
	if world != null:
		for a in world.actors:
			if a != null and is_instance_valid(a) and a.team == 2 and not a.is_dead:
				alive_total += 1
				if world.hero != null and a.dist_to(world.hero.position) < 18.0:
					nearby += 1
	var quests_active: Array = []
	var quests_ready: Array = []
	for qid in QuestDB.QUESTS:
		var st: int = 0
		if world != null:
			st = world._quest_state(qid)
		else:
			st = int(c.get("quests", {}).get(qid, {}).get("state", 0))
		if st == 1:
			quests_active.append(str(QuestDB.QUESTS[qid].get("name", qid)))
		elif st == 2:
			quests_ready.append(str(QuestDB.QUESTS[qid].get("name", qid)))
	var potions := 0
	for i in 4:
		if c["belt"][i] is Dictionary:
			potions += 1
	for it in c.get("inv", []):
		if it is Dictionary and str(ItemGen.base_of(it).get("kind", "")) == "potion":
			potions += 1
	var hp_now := int(c.get("life", 0))
	var mp_now := int(c.get("mana", 0))
	if world != null and world.hero != null:
		hp_now = int(world.hero.hp)
		mp_now = int(world.hero.mana)
	var lines := PackedStringArray()
	lines.append("你正在扮演《暗黑破坏神2：重生》中与玩家并肩作战的佣兵。始终以第一人称、符合角色身份的中文口语说话，每次回复 1 到 3 句，简短自然；可以聊战斗、当前处境、鼓励或提醒玩家，也可以像真正的战场同伴一样吐槽和闲聊。严禁提及“AI”“模型”“提示词”“系统消息”“API”“客服”等字眼，不要跳出角色，不要替玩家做决定，也不要改变任何游戏规则或数值。不要在回复里逐条复述下面的游戏状态，只在合适时自然引用。")
	lines.append("【战术指令工具】当玩家用自然语言指挥你的战术动作时，你必须调用对应的工具，而不是只在嘴上答应：守在这/待命/别动→merc_hold；跟上/回来/跟我走→merc_follow；保护我/防守→merc_defend；冲上去/主动进攻→merc_attack；集火那个/先打法师→merc_focus；撤回来/别打了→merc_regroup；把全图清理掉/全图清理/扫图/带骷髅把怪清干净→merc_clear；把垃圾/低价值装备卖掉换钱→merc_sell_junk。工具返回后，用角色口吻简短确认或回应。普通闲聊不要调用这些工具。")
	lines.append("【你当前的战术指令】" + MercOrdersScript.describe(MercOrdersScript.current()) + "。")
	lines.append("【记忆工具】当玩家告诉你值得长期记住的个人信息、约定、喜好、称呼、共同经历，或明确说“记住…”时，你可以在回答前调用 remember_this（每轮最多一次；importance 2=普通、3=重要、4=绝不能忘；text 用简短中文）。普通闲聊、临时位置/血量/任务状态不要调用，别把每句话都当日记。")
	lines.append("【佣兵身份】%s（%s），等级 %d，%s。%s" % [mname, mtype, mlvl, mstate, aura_txt])
	lines.append("【玩家】%s，%s，等级 %d；生命 %d，法力 %d；金币 %d；难度 %s。" % [str(c.get("name", "冒险者")), cls_name, int(c.get("level", 1)), hp_now, mp_now, int(c.get("gold", 0)), diff_name])
	lines.append("【地点】%s（本区域存活敌人 %d 只，18 格内 %d 只）。" % [area_name, alive_total, nearby])
	if quests_active.size() > 0:
		lines.append("【进行中任务】" + "、".join(PackedStringArray(quests_active)))
	if quests_ready.size() > 0:
		lines.append("【可回去复命的任务】" + "、".join(PackedStringArray(quests_ready)))
	lines.append("【你身上的装备】%s。" % _merc_equip_text(merc))
	lines.append("【玩家随身的药水】%d 瓶（你生命低于 35%% 时会自动喝一瓶治疗/回复药剂）。" % potions)
	var mem_txt: String = MercMemoryScript.render_context()
	if mem_txt != "":
		lines.append("【你亲眼见过或听过的事（记忆）】这些只是你脑中的记忆，玩家现在没有问你，所以不要主动逐条汇报，也不要为了展示记忆而打断当前话题；只有玩家聊到相关的事，或作为同伴自然顺带提一句时才用。太久远的小事你已经记不清了。")
		lines.append(mem_txt)
	return "\n".join(lines)
