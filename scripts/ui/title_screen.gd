extends CanvasLayer
## Title screen + character creation.

var main = null
var root: Control
var bg: TextureRect
var page := "menu"
var page_root: Control
var sel_cls := "amazon"
var name_edit: LineEdit
var hardcore_cb: CheckBox
var sel_buttons := {}
var _pages: Dictionary = {}


func _ready() -> void:
	layer = 6
	_build()
	visible = false


func open() -> void:
	page = "menu"
	_show("menu")
	visible = true


func _build() -> void:
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	bg = TextureRect.new()
	bg.texture = Assets.tex("title_bg.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)
	var shade := ColorRect.new()
	shade.color = Color(0.01, 0.008, 0.01, 0.42)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)
	var left_fade := ColorRect.new()
	left_fade.color = Color(0.02, 0.015, 0.012, 0.55)
	left_fade.anchor_left = 0.0
	left_fade.anchor_top = 0.0
	left_fade.anchor_right = 0.42
	left_fade.anchor_bottom = 1.0
	left_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(left_fade)
	var logo := TextureRect.new()
	logo.texture = Assets.tex("logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.position = Vector2(64, 48)
	logo.size = Vector2(640, 221)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(logo)
	var sub := Label.new()
	sub.text = "重 制 版  ·  程 序 化 3D"
	sub.add_theme_font_override("font", UITheme.font(24, "serif"))
	sub.add_theme_font_size_override("font_size", 24)
	sub.add_theme_color_override("font_color", Color(0.82, 0.7, 0.46))
	sub.position = Vector2(76, 272)
	root.add_child(sub)
	# bottom hints
	var hint := Label.new()
	hint.text = "左键 移动/攻击   ·   右键 技能   ·   Q W E R 技能   ·   1-4 药水   ·   Tab 地图   ·   I 背包   ·   C 属性   ·   T 技能   ·   J 任务   ·   O 佣兵   ·   Enter 聊天   ·   按住 V 说话   ·   Esc 菜单   ·   按住 Alt 显示名称   ·   L 常显\n全部美术、模型、音乐与音效均由代码程序化生成 · Godot 4.7 Forward+"
	hint.add_theme_font_override("font", UITheme.font(16, "ui"))
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", Color(0.62, 0.58, 0.5))
	hint.position = Vector2(70, 830)
	root.add_child(hint)
	page_root = Control.new()
	page_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(page_root)


func _clear_page() -> void:
	for c in page_root.get_children():
		c.queue_free()
	_pages.clear()


func _show(p: String) -> void:
	page = p
	_clear_page()
	match p:
		"menu":
			_build_menu()
		"slots":
			_build_slots()
		"new":
			_build_new()


func _build_menu() -> void:
	var vb := VBoxContainer.new()
	vb.position = Vector2(94, 400)
	vb.add_theme_constant_override("separation", 14)
	vb.custom_minimum_size = Vector2(360, 0)
	page_root.add_child(vb)
	var has_save := false
	for s in 8:
		if not Game.slot_info(s).is_empty():
			has_save = true
			break
	if has_save:
		var b0 := _menu_btn("继 续 游 戏")
		b0.pressed.connect(func(): _show("slots"))
		vb.add_child(b0)
	var b1 := _menu_btn("新 的 冒 险")
	b1.pressed.connect(func():
		sel_cls = "amazon"
		_show("new")
	)
	vb.add_child(b1)
	var b2 := _menu_btn("退 出")
	b2.pressed.connect(func(): get_tree().quit())
	vb.add_child(b2)


func _menu_btn(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(360, 62)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font", UITheme.font(30, "serif_bold"))
	b.add_theme_font_size_override("font_size", 30)
	b.add_theme_color_override("font_color", Color(0.88, 0.8, 0.62))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.9, 0.6))
	b.add_theme_color_override("font_pressed_color", Color(1.0, 0.95, 0.75))
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	var hov := StyleBoxFlat.new()
	hov.bg_color = Color(1.0, 0.85, 0.5, 0.10)
	hov.border_color = Color(1.0, 0.85, 0.5, 0.5)
	hov.border_width_left = 3
	b.add_theme_stylebox_override("hover", hov)
	b.add_theme_stylebox_override("pressed", hov)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b


func _build_slots() -> void:
	var dim := UICommon.dim_background()
	page_root.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page_root.add_child(cc)
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UITheme.panel_box())
	pc.custom_minimum_size = Vector2(1080, 0)
	cc.add_child(pc)
	var inner := PanelContainer.new()
	inner.add_theme_stylebox_override("panel", UITheme.dark_box())
	pc.add_child(inner)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 22)
	inner.add_child(margin)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	margin.add_child(vb)
	vb.add_child(UICommon.heading("读取存档"))
	vb.add_child(UITheme.divider())
	for s in 8:
		var info: Dictionary = Game.slot_info(s)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		vb.add_child(row)
		if info.is_empty():
			var el := UITheme.label("（空存档位）", 17, UITheme.FAINT)
			el.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(el)
			continue
		var cd: Dictionary = ClassesDB.CLASSES.get(str(info["cls"]), {})
		var when: String = Game.save_time_text(int(info.get("saved_at", 0)))
		var kind_txt: String = Game.save_kind_text(str(info.get("save_kind", "manual")))
		var txt := "%s  —  %s · 等级 %d%s · %s · %s" % [str(info.get("name", "?")), str(cd.get("name", str(info["cls"]))), int(info.get("level", 1)), " · 专家模式" if bool(info.get("hardcore", false)) else "", str(WorldDB.area(str(info.get("area", ""))).get("name", str(info.get("area", "")))), kind_txt]
		if when != "":
			txt += " · " + when
		var slot: int = s
		var b := UITheme.button(txt, 18, 0, 44)
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func():
			if main:
				main.continue_game(slot)
		)
		row.add_child(b)
		var del := UITheme.small_button("删除", 15, 64, 34)
		del.focus_mode = Control.FOCUS_NONE
		del.pressed.connect(func():
			Game.delete_slot(slot)
			_show("slots")
		)
		row.add_child(del)
	vb.add_child(UITheme.divider())
	var back := UITheme.button("返回", 19, 140, 42)
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(func(): _show("menu"))
	vb.add_child(back)


func _build_new() -> void:
	var dim := UICommon.dim_background()
	page_root.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page_root.add_child(cc)
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UITheme.panel_box())
	pc.custom_minimum_size = Vector2(1240, 0)
	cc.add_child(pc)
	var inner := PanelContainer.new()
	inner.add_theme_stylebox_override("panel", UITheme.dark_box())
	pc.add_child(inner)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	inner.add_child(margin)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	margin.add_child(vb)
	vb.add_child(UICommon.heading("选择你的英雄"))
	vb.add_child(UITheme.divider())
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 22)
	vb.add_child(body)
	# left: class portraits
	var left := HBoxContainer.new()
	left.add_theme_constant_override("separation", 10)
	body.add_child(left)
	sel_buttons.clear()
	for cid in ClassesDB.ORDER:
		var cd: Dictionary = ClassesDB.CLASSES[cid]
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 4)
		left.add_child(cell)
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(132, 132)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.icon = Assets.tex(str(cd["portrait"]))
		b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		var hov := StyleBoxFlat.new()
		hov.bg_color = Color(1, 1, 1, 0.08)
		hov.set_border_width_all(2)
		hov.border_color = Color(1, 0.85, 0.45, 0.5)
		b.add_theme_stylebox_override("hover", hov)
		b.add_theme_stylebox_override("pressed", hov)
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		var cid_s: String = str(cid)
		b.pressed.connect(func():
			sel_cls = cid_s
			_refresh_new_detail()
			_refresh_sel_buttons()
		)
		cell.add_child(b)
		sel_buttons[cid] = b
		var nl := UITheme.label(str(cd["name"]), 20, UITheme.GOLD, "ui_bold")
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(nl)
		cell.add_child(UITheme.label(str(cd["en"]), 14, UITheme.DIM))
	# right: detail box
	var right := PanelContainer.new()
	right.add_theme_stylebox_override("panel", UITheme.dark_box())
	right.custom_minimum_size = Vector2(460, 0)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	var rmargin := MarginContainer.new()
	rmargin.add_theme_constant_override("margin_left", 16)
	rmargin.add_theme_constant_override("margin_right", 16)
	rmargin.add_theme_constant_override("margin_top", 12)
	rmargin.add_theme_constant_override("margin_bottom", 12)
	right.add_child(rmargin)
	var detail_vb := VBoxContainer.new()
	detail_vb.add_theme_constant_override("separation", 8)
	rmargin.add_child(detail_vb)
	var dname := UITheme.label("", 30, UITheme.GOLD_HI, "serif_bold")
	dname.name = "dname"
	detail_vb.add_child(dname)
	var ddesc := Label.new()
	ddesc.name = "ddesc"
	ddesc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ddesc.add_theme_font_override("font", UITheme.font(18, "ui"))
	ddesc.add_theme_font_size_override("font_size", 18)
	ddesc.add_theme_color_override("font_color", UITheme.BONE)
	ddesc.custom_minimum_size = Vector2(420, 0)
	detail_vb.add_child(ddesc)
	var dstat := Label.new()
	dstat.name = "dstat"
	dstat.add_theme_font_override("font", UITheme.font(17, "ui"))
	dstat.add_theme_font_size_override("font_size", 17)
	dstat.add_theme_color_override("font_color", Color(0.78, 0.8, 0.86))
	dstat.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dstat.custom_minimum_size = Vector2(420, 0)
	detail_vb.add_child(dstat)
	var dtree := Label.new()
	dtree.name = "dtree"
	dtree.add_theme_font_override("font", UITheme.font(17, "ui"))
	dtree.add_theme_font_size_override("font_size", 17)
	dtree.add_theme_color_override("font_color", Color(0.75, 0.7, 0.6))
	dtree.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dtree.custom_minimum_size = Vector2(420, 0)
	detail_vb.add_child(dtree)
	# bottom row: name, hardcore, start
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 12)
	vb.add_child(bottom)
	bottom.add_child(UITheme.label("角色名：", 19, UITheme.GOLD))
	name_edit = LineEdit.new()
	name_edit.text = ""
	name_edit.placeholder_text = "输入角色名"
	name_edit.max_length = 14
	name_edit.custom_minimum_size = Vector2(220, 40)
	name_edit.add_theme_font_override("font", UITheme.font(20, "ui"))
	name_edit.add_theme_font_size_override("font_size", 20)
	bottom.add_child(name_edit)
	hardcore_cb = CheckBox.new()
	hardcore_cb.text = "专家模式（死亡后永久删除）"
	hardcore_cb.add_theme_font_override("font", UITheme.font(18, "ui"))
	hardcore_cb.add_theme_font_size_override("font_size", 18)
	hardcore_cb.add_theme_color_override("font_color", Color(0.9, 0.6, 0.5))
	bottom.add_child(hardcore_cb)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(sp)
	var back := UITheme.button("返回", 19, 110, 44)
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(func(): _show("menu"))
	bottom.add_child(back)
	var start := UITheme.button("开始冒险", 22, 180, 46)
	start.focus_mode = Control.FOCUS_NONE
	start.pressed.connect(_on_start_pressed)
	bottom.add_child(start)
	_refresh_new_detail()
	_refresh_sel_buttons()


func _refresh_sel_buttons() -> void:
	for cid in sel_buttons.keys():
		var b: Button = sel_buttons[cid]
		b.modulate = Color(1.0, 1.0, 1.0) if cid == sel_cls else Color(0.56, 0.52, 0.5)


func _refresh_new_detail() -> void:
	var cd: Dictionary = ClassesDB.CLASSES.get(sel_cls, {})
	var right := page_root.find_child("dname", true, false)
	var ddesc := page_root.find_child("ddesc", true, false)
	var dstat := page_root.find_child("dstat", true, false)
	var dtree := page_root.find_child("dtree", true, false)
	if right:
		(right as Label).text = "%s  ·  %s" % [str(cd.get("name", "")), str(cd.get("en", ""))]
	if ddesc:
		(ddesc as Label).text = str(cd.get("desc", ""))
	if dstat:
		(dstat as Label).text = "初始属性：力量 %d  敏捷 %d  体力 %d  精力 %d\n生命 %d  法力 %d  耐力 %d" % [int(cd.get("str", 0)), int(cd.get("dex", 0)), int(cd.get("vit", 0)), int(cd.get("energy", 0)), int(cd.get("life", 0)), int(cd.get("mana", 0)), int(cd.get("stamina", 0))]
	if dtree:
		var tnames: Array = []
		for t in cd.get("trees", []):
			tnames.append(str(t["name"]))
		(dtree as Label).text = "技能系：" + "  /  ".join(tnames)


func _on_start_pressed() -> void:
	var cname: String = name_edit.text.strip_edges()
	if cname == "":
		cname = str(ClassesDB.CLASSES[sel_cls]["name"]) + "勇士"
	if main:
		main.start_new_game(sel_cls, cname, hardcore_cb.button_pressed)
