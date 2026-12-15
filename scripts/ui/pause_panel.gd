extends Control
## Pause / settings menu with a save-slot picker page.

const SLOT_COUNT := 8

var ui = null
var world = null
var main_page: VBoxContainer
var save_page: VBoxContainer
var save_rows: VBoxContainer
var autosave_check: CheckButton
var _confirm_slot := -1


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UITheme.panel_box())
	pc.custom_minimum_size = Vector2(820, 0)
	cc.add_child(pc)
	var inner := PanelContainer.new()
	inner.add_theme_stylebox_override("panel", UITheme.dark_box())
	pc.add_child(inner)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	inner.add_child(margin)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	margin.add_child(vb)
	var title := UITheme.label("游戏暂停", 34, UITheme.GOLD_HI, "serif_bold")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	var tmpl := UITheme.label("DIABLO II · 重生", 16, UITheme.DIM)
	tmpl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(tmpl)
	vb.add_child(UITheme.divider())
	# ---------------- main page ----------------
	main_page = VBoxContainer.new()
	main_page.add_theme_constant_override("separation", 10)
	vb.add_child(main_page)
	for pair in [["music", "音乐音量"], ["sfx", "音效音量"]]:
		var key: String = str(pair[0])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		main_page.add_child(row)
		var lbl := UITheme.label(str(pair[1]), 18, UITheme.BONE)
		lbl.custom_minimum_size = Vector2(100, 0)
		row.add_child(lbl)
		var sl := HSlider.new()
		sl.min_value = 0
		sl.max_value = 100
		sl.step = 1
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.value = float(Game.settings.get(key, 0.65 if key == "music" else 0.8)) * 100.0
		sl.custom_minimum_size = Vector2(240, 24)
		row.add_child(sl)
		var val_lbl := UITheme.label("%d%%" % int(sl.value), 17, UITheme.GOLD)
		val_lbl.custom_minimum_size = Vector2(50, 0)
		val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(val_lbl)
		sl.value_changed.connect(func(v: float):
			val_lbl.text = "%d%%" % int(v)
			Game.settings[key] = v / 100.0
			if key == "music":
				Audio.set_music_volume(v / 100.0)
			else:
				Audio.set_sfx_volume(v / 100.0)
			Game.save_settings()
		)
	autosave_check = CheckButton.new()
	autosave_check.text = "自动保存（每 60 秒 / 切换区域时）"
	autosave_check.focus_mode = Control.FOCUS_NONE
	autosave_check.button_pressed = bool(Game.settings.get("autosave", true))
	autosave_check.add_theme_font_override("font", UITheme.font(16, "ui"))
	autosave_check.add_theme_font_size_override("font_size", 16)
	autosave_check.add_theme_color_override("font_color", UITheme.BONE)
	autosave_check.toggled.connect(func(on: bool):
		Game.settings["autosave"] = on
		Game.save_settings())
	main_page.add_child(autosave_check)
	main_page.add_child(UITheme.divider())
	var b_resume := UITheme.button("继续游戏", 21, 0, 46)
	b_resume.focus_mode = Control.FOCUS_NONE
	b_resume.pressed.connect(func(): ui.close_panel("pause"))
	main_page.add_child(b_resume)
	var b_save := UITheme.button("保存游戏", 21, 0, 46)
	b_save.focus_mode = Control.FOCUS_NONE
	b_save.pressed.connect(func():
		Audio.sfx("ui_click", 0.05, -8.0)
		_show_save_page())
	main_page.add_child(b_save)
	var b_title := UITheme.button("返回标题画面", 21, 0, 46)
	b_title.focus_mode = Control.FOCUS_NONE
	b_title.pressed.connect(func(): ui.return_to_title())
	main_page.add_child(b_title)
	var b_quit := UITheme.button("退出游戏", 21, 0, 46)
	b_quit.focus_mode = Control.FOCUS_NONE
	b_quit.pressed.connect(func():
		if Game.has_character:
			Game.save_game(Game.current_slot)
		get_tree().quit()
	)
	main_page.add_child(b_quit)
	# ---------------- save slot page ----------------
	save_page = VBoxContainer.new()
	save_page.add_theme_constant_override("separation", 8)
	save_page.visible = false
	vb.add_child(save_page)
	var sh := UITheme.label("保存游戏 — 选择存档位", 24, UITheme.GOLD_HI, "serif_bold")
	sh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	save_page.add_child(sh)
	var sh2 := UITheme.label("点击存档位保存；已有存档的槽位要再点一次确认覆盖；保存后自动保存也写入该槽位。", 14, UITheme.DIM)
	sh2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sh2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	save_page.add_child(sh2)
	save_page.add_child(UITheme.divider())
	save_rows = VBoxContainer.new()
	save_rows.add_theme_constant_override("separation", 6)
	save_page.add_child(save_rows)
	save_page.add_child(UITheme.divider())
	var back := UITheme.button("返回", 19, 160, 42)
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(func(): _show_main_page())
	save_page.add_child(back)


func refresh() -> void:
	if autosave_check != null:
		autosave_check.set_pressed_no_signal(bool(Game.settings.get("autosave", true)))
	_show_main_page()


func on_close() -> void:
	_confirm_slot = -1


func _show_main_page() -> void:
	_confirm_slot = -1
	if main_page != null:
		main_page.visible = true
	if save_page != null:
		save_page.visible = false


func _show_save_page() -> void:
	_confirm_slot = -1
	if main_page != null:
		main_page.visible = false
	if save_page != null:
		save_page.visible = true
	_rebuild_save_rows()


func _slot_time_text(ts: int) -> String:
	if ts <= 0:
		return ""
	var tz = Time.get_time_zone_from_system()
	var bias: int = int(tz.get("bias", 0)) if tz is Dictionary else 0
	return Time.get_datetime_string_from_unix_time(ts + bias * 60, true).substr(5, 11)


func _rebuild_save_rows() -> void:
	if save_rows == null:
		return
	for ch in save_rows.get_children():
		ch.queue_free()
	for s in SLOT_COUNT:
		var info: Dictionary = Game.slot_info(s)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		save_rows.add_child(row)
		var txt := ""
		if info.is_empty():
			txt = "存档位 %d — （空存档位）" % (s + 1)
		else:
			var cd: Dictionary = ClassesDB.CLASSES.get(str(info.get("cls", "")), {})
			var when: String = _slot_time_text(int(info.get("saved_at", 0)))
			txt = "存档位 %d — %s · %s · 等级 %d · %s" % [s + 1, str(info.get("name", "?")), str(cd.get("name", str(info.get("cls", "?")))), int(info.get("level", 1)), str(WorldDB.area(str(info.get("area", ""))).get("name", str(info.get("area", "?"))))]
			if when != "":
				txt += " · " + when
			if s == Game.current_slot:
				txt += " · 当前"
			if _confirm_slot == s:
				txt = "再点一次确认覆盖 — " + txt
		var b := UITheme.button(txt, 17, 0, 42)
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_on_save_slot_pressed.bind(s))
		row.add_child(b)


func _on_save_slot_pressed(s: int) -> void:
	if not Game.has_character:
		return
	var info: Dictionary = Game.slot_info(s)
	if not info.is_empty() and s != Game.current_slot and _confirm_slot != s:
		_confirm_slot = s
		_rebuild_save_rows()
		if ui != null and ui.hud != null:
			ui.hud.add_message("存档位 %d 已有存档，再点一次确认覆盖" % (s + 1))
		Audio.sfx("ui_deny", 0.05, -8.0)
		return
	_confirm_slot = -1
	var stats: Dictionary = Game.character.get("stats", {})
	stats["manual_saves"] = int(stats.get("manual_saves", 0)) + 1
	Game.character["stats"] = stats
	if Game.save_game(s):
		Game.current_slot = s
		if ui != null and ui.hud != null:
			ui.hud.add_message("已保存到存档位 %d（%s）" % [s + 1, str(Game.character.get("name", "?"))])
		Audio.sfx("ui_click", 0.05, -8.0)
		_rebuild_save_rows()
	else:
		if ui != null and ui.hud != null:
			ui.hud.add_message("保存失败")
		Audio.sfx("ui_deny", 0.05, -8.0)
