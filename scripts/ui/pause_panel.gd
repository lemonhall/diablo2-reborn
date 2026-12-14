extends Control
## Pause / settings menu.

var ui = null
var world = null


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
	pc.custom_minimum_size = Vector2(520, 0)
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
	# --- volume sliders
	for pair in [["music", "音乐音量"], ["sfx", "音效音量"]]:
		var key: String = str(pair[0])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		vb.add_child(row)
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
	vb.add_child(UITheme.divider())
	var b_resume := UITheme.button("继续游戏", 21, 0, 46)
	b_resume.focus_mode = Control.FOCUS_NONE
	b_resume.pressed.connect(func(): ui.close_panel("pause"))
	vb.add_child(b_resume)
	var b_save := UITheme.button("保存游戏", 21, 0, 46)
	b_save.focus_mode = Control.FOCUS_NONE
	b_save.pressed.connect(func():
		Game.save_game(Game.current_slot)
		ui.hud.add_message("游戏已保存")
		Audio.sfx("ui_click", 0.05, -8.0)
	)
	vb.add_child(b_save)
	var b_title := UITheme.button("返回标题画面", 21, 0, 46)
	b_title.focus_mode = Control.FOCUS_NONE
	b_title.pressed.connect(func(): ui.return_to_title())
	vb.add_child(b_title)
	var b_quit := UITheme.button("退出游戏", 21, 0, 46)
	b_quit.focus_mode = Control.FOCUS_NONE
	b_quit.pressed.connect(func():
		if Game.has_character:
			Game.save_game(Game.current_slot)
		get_tree().quit()
	)
	vb.add_child(b_quit)


func refresh() -> void:
	pass
