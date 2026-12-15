extends Control
## Horadric Cube panel: gem / rune upgrades, socketing, crafted items, rerolls, token.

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
	pc.custom_minimum_size = Vector2(920, 0)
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
	vb.add_theme_constant_override("separation", 8)
	margin.add_child(vb)
	var head := HBoxContainer.new()
	vb.add_child(head)
	head.add_child(UICommon.heading("赫拉迪克方块"))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	var close := UITheme.small_button("关闭 (Esc)", 15, 100, 30)
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(func(): ui.close_panel("craft"))
	head.add_child(close)
	vb.add_child(UITheme.label("配方直接在背包中消耗材料。宝石/符文升级、打孔、橙色合成、洗词缀与洗点令牌都从这里操作。", 15, UITheme.DIM))
	vb.add_child(UITheme.divider())
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(860, 520)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sc)
	list_vb = VBoxContainer.new()
	list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_vb.add_theme_constant_override("separation", 8)
	sc.add_child(list_vb)


func _section(title: String, desc: String, btn_text: String, cb: Callable) -> void:
	var box := VBoxContainer.new()
	list_vb.add_child(box)
	var row := HBoxContainer.new()
	box.add_child(row)
	var l := UITheme.label(title, 18, UITheme.GOLD_HI)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var b := UITheme.small_button(btn_text, 14, 150, 30)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func():
		cb.call()
		refresh()
	)
	row.add_child(b)
	box.add_child(UITheme.label(desc, 14, UITheme.DIM))


func refresh() -> void:
	for ch in list_vb.get_children():
		ch.queue_free()
	_section("符文升级", "3 个相同的符文 → 下一级符文（从背包自动取）。", "升级符文", func(): Game.cube_upgrade_runes())
	_section("宝石升级", "3 个相同的宝石 → 上一档宝石。", "升级宝石", func(): Game.cube_upgrade_gems())
	_section("打孔配方", "武器：Tal + Amn + 完美红宝石；防具/头盔/盾：Ral + Thul + 完美紫水晶。给背包第一件可打孔的白色/超强装备加 1 孔。", "打孔", func(): Game.cube_socket_first())
	_section("救赎令牌", "五章 Boss 的精华 → 救赎令牌；令牌右键使用可重置属性点与技能点。", "合成令牌", func(): Game.cube_make_token())
	# base upgrades
	var ups: Array = Game.cube_upgrade_candidates()
	if not ups.is_empty():
		list_vb.add_child(UITheme.label("底材升级（白色 / 超强装备）", 18, UITheme.GOLD_HI))
		for uit in ups:
			var urow := HBoxContainer.new()
			list_vb.add_child(urow)
			var ubase: Dictionary = ItemGen.base_of(uit)
			var uspec: Array = ItemsDB.BASE_UPGRADES[str(uit.get("base", ""))]
			var unb: Dictionary = ItemsDB.BASES.get(str(uspec[0]), {})
			var ul := UITheme.label("%s → %s" % [str(ubase.get("name", "")), str(unb.get("name", ""))], 15, UITheme.BONE)
			ul.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			urow.add_child(ul)
			var ub := UITheme.small_button("升级底材", 14, 120, 28)
			ub.focus_mode = Control.FOCUS_NONE
			var target_u: Dictionary = uit
			ub.pressed.connect(func():
				if Game.cube_upgrade_base(target_u):
					refresh()
			)
			urow.add_child(ub)
		list_vb.add_child(UITheme.label("武器：Ral+Sol+完美绿宝石（扩展→精英用 Lum+Pul+完美绿宝石）；防具/头盔/盾：Tal+Shael+完美钻石（扩展→精英用 Ko+Um+完美钻石）。", 13, UITheme.DIM))
	var hdr := UITheme.label("橙色合成（魔法装备 + 珠宝 + 符文 + 完美宝石）", 18, UITheme.GOLD_HI)
	list_vb.add_child(hdr)
	var items: Array = Game.cube_eligible_magic_items()
	if items.is_empty():
		list_vb.add_child(UITheme.label("背包里没有魔法装备。", 14, UITheme.DIM))
	else:
		for it in items:
			var row := HBoxContainer.new()
			list_vb.add_child(row)
			var l2 := UITheme.label(ItemGen.display_name(it), 15, ItemGen.rarity_color(it))
			l2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(l2)
			var b2 := UITheme.small_button("合成橙装", 14, 120, 28)
			b2.focus_mode = Control.FOCUS_NONE
			var target_it: Dictionary = it
			b2.pressed.connect(func():
				if Game.cube_craft(target_it):
					refresh()
			)
			row.add_child(b2)
			var b3 := UITheme.small_button("洗词缀", 14, 100, 28)
			b3.focus_mode = Control.FOCUS_NONE
			b3.pressed.connect(func():
				if Game.cube_reroll_magic(target_it):
					refresh()
			)
			row.add_child(b3)
	list_vb.add_child(UITheme.label("洗词缀消耗 3 个完美宝石（任意一种）。", 13, UITheme.DIM))
