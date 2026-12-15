extends Control
## Waypoint travel list.

var ui = null
var world = null
var list_vb: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(UICommon.dim_background())
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UITheme.panel_box())
	pc.custom_minimum_size = Vector2(640, 0)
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
	var head := HBoxContainer.new()
	vb.add_child(head)
	head.add_child(UICommon.heading("传送小站"))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	var close := UITheme.small_button("关闭 (Esc)", 15, 100, 30)
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(func(): ui.close_panel("waypoint"))
	head.add_child(close)
	vb.add_child(UITheme.label("选择一个已发现的传送小站目的地：", 17, UITheme.DIM))
	vb.add_child(UITheme.divider())
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(580, 420)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sc)
	list_vb = VBoxContainer.new()
	list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_vb.add_theme_constant_override("separation", 4)
	sc.add_child(list_vb)


func refresh() -> void:
	for ch in list_vb.get_children():
		ch.queue_free()
	var wps: Array = Game.character.get("waypoints", [])
	var by_act := {}
	for wid in wps:
		var a: Dictionary = WorldDB.area(str(wid))
		if a.is_empty():
			continue
		var act: int = int(a["act"])
		if not by_act.has(act):
			by_act[act] = []
		by_act[act].append(a)
	var last_act := -1
	for act in by_act.keys():
		var _a2: Dictionary = WorldDB.area(str(by_act[act][0]["id"]))
		if act != last_act:
			var h := UITheme.label("第 %s 幕 · %s" % [_cn_num(int(act)), str(WorldDB.ACT_NAMES.get(int(act), ""))], 20, UITheme.GOLD_HI, "serif_bold")
			list_vb.add_child(h)
			last_act = act
		for a in by_act[act]:
			var aid: String = str(a["id"])
			var b := UITheme.button(str(a["name"]) + ("  （当前所在）" if aid == world.area_id else ""), 20, 560, 42)
			b.focus_mode = Control.FOCUS_NONE
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.disabled = aid == world.area_id
			b.pressed.connect(func():
				ui.close_panel("waypoint")
				ui.close_all()
				world.travel_to(aid)
			)
			list_vb.add_child(b)


func _cn_num(n: int) -> String:
	return ["零", "一", "二", "三", "四", "五"][clampi(n, 0, 5)]
