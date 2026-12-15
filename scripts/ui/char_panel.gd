extends Control
## Character stats panel with attribute point spending.

var ui = null
var world = null
var info_label: Label
var points_label: Label
var attr_labels: Dictionary = {}
var add_btns: Dictionary = {}
var stats_label: Label
var merc_label: Label
var portrait: TextureRect


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(UICommon.dim_background())
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UITheme.panel_box())
	cc.add_child(pc)
	var inner := PanelContainer.new()
	inner.add_theme_stylebox_override("panel", UITheme.dark_box())
	pc.add_child(inner)
	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(900, 0)
	vb.add_theme_constant_override("separation", 10)
	inner.add_child(vb)
	var top := HBoxContainer.new()
	vb.add_child(top)
	top.add_child(UICommon.heading("角色属性"))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	var close := UITheme.small_button("关闭 (Esc)", 15, 100, 30)
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(func(): ui.close_panel("char"))
	top.add_child(close)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 26)
	vb.add_child(body)
	# ---------------- left column
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(270, 0)
	left.add_theme_constant_override("separation", 6)
	body.add_child(left)
	var pr := CenterContainer.new()
	left.add_child(pr)
	var pf := PanelContainer.new()
	pf.add_theme_stylebox_override("panel", UITheme.gold_box())
	pr.add_child(pf)
	portrait = TextureRect.new()
	portrait.custom_minimum_size = Vector2(150, 150)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pf.add_child(portrait)
	info_label = UITheme.label("", 18, UITheme.BONE)
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(info_label)
	left.add_child(UITheme.divider())
	points_label = UITheme.label("", 19, UITheme.YELLOW)
	left.add_child(points_label)
	var attr_names := [["str", "力量"], ["dex", "敏捷"], ["vit", "体力"], ["energy", "精力"]]
	for a in attr_names:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		left.add_child(row)
		var nm := UITheme.label(str(a[1]), 19, UITheme.GOLD)
		nm.custom_minimum_size = Vector2(70, 0)
		row.add_child(nm)
		var val := UITheme.label("0", 20, UITheme.BONE, "ui_bold")
		val.custom_minimum_size = Vector2(60, 0)
		row.add_child(val)
		attr_labels[a[0]] = val
		var b := UITheme.small_button("+", 20, 34, 30)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_on_add.bind(str(a[0])))
		row.add_child(b)
		add_btns[a[0]] = b
	# ---------------- right column
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	body.add_child(right)
	stats_label = UITheme.label("", 18, UITheme.BONE)
	stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats_label.add_theme_constant_override("line_spacing", 4)
	right.add_child(stats_label)
	right.add_child(UITheme.divider())
	merc_label = UITheme.label("", 17, Color(0.7, 0.82, 1.0))
	merc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(merc_label)


func _on_add(stat: String) -> void:
	if Game.add_stat(stat, 1):
		Audio.sfx("ui_click", 0.05, -8.0)
		refresh()
	else:
		ui.hud.add_message("没有可分配的属性点")


func refresh() -> void:
	if not Game.has_character:
		return
	var c: Dictionary = Game.character
	var cd: Dictionary = ClassesDB.CLASSES[c["cls"]]
	var d: Dictionary = c.get("derived", {})
	if portrait.texture == null:
		portrait.texture = Assets.tex(str(cd.get("portrait", "portrait_hero_paladin.png")))
	var pt: float = float(c.get("stats", {}).get("playtime", 0.0))
	var secs: int = int(pt)
	info_label.text = "%s\n%s · 等级 %d\n金币 %d · 击杀 %d\n游戏时间 %d:%02d" % [str(c["name"]), str(cd["name"]), int(c["level"]), int(c["gold"]), int(c.get("stats", {}).get("kills", 0)), int(secs / 3600.0), int(secs / 60.0) % 60]
	points_label.text = "剩余属性点：%d\n剩余技能点：%d" % [int(c["stat_points"]), int(c["skill_points"])]
	for k in attr_labels:
		(attr_labels[k] as Label).text = str(int(d.get(k, c.get(k, 0))))
		(add_btns[k] as Button).disabled = int(c["stat_points"]) <= 0
	var wd: Array = d.get("weapon_dmg", [0.0, 0.0])
	var lines: Array = []
	lines.append("生命 %d / %d    法力 %d / %d" % [int(d.get("life", 0)), int(d.get("life", 0)), int(d.get("mana", 0)), int(d.get("mana", 0))])
	lines.append("耐力 %d    生命回复 %.2f/秒    法力回复 %.2f/秒" % [int(d.get("stamina", 0)), float(d.get("life_regen", 0.0)), float(d.get("mana_regen", 0.0))])
	lines.append("伤害 %d - %d    攻击准确率 %d    防御 %d" % [int(wd[0]), int(wd[1]), int(d.get("ar", 0)), int(d.get("def", 0))])
	lines.append("格挡几率 %d%%    暴击 %.1f%%    闪避 %.1f%%    攻击速度 %.0f%%" % [int(d.get("block", 0.0)), float(d.get("crit", 0.0)), float(d.get("dodge", 0.0)), (float(d.get("ias", 0.0)) + 100.0)])
	lines.append("攻击间隔 %.2f 秒    施法间隔 %.2f 秒    移动速度 %.0f%%" % [float(d.get("attack_cd", 1.0)), float(d.get("cast_cd", 0.5)), float(d.get("walk_speed", 0.0)) / 285.0 * 100.0])
	lines.append("生命偷取 %.1f%%    法力偷取 %.1f%%    魔法装备 %.0f%%    金钱 %.0f%%" % [float(d.get("life_leech", 0.0)), float(d.get("mana_leech", 0.0)), float(d.get("mf", 0.0)), float(d.get("gf", 0.0))])
	lines.append("火焰抗性 %d%%    冰冷抗性 %d%%    闪电抗性 %d%%    毒素抗性 %d%%" % [int(d.get("res_fire", 0)), int(d.get("res_cold", 0)), int(d.get("res_light", 0)), int(d.get("res_poison", 0))])
	if float(d.get("all_skills", 0)) > 0 or float(d.get("fire_mastery", 0)) > 0 or float(d.get("lightning_mastery", 0)) > 0:
		lines.append("全技能 +%d    火焰掌握 +%.0f%%    闪电掌握 +%.0f%%" % [int(d.get("all_skills", 0)), float(d.get("fire_mastery", 0)), float(d.get("lightning_mastery", 0))])
	if bool(d.get("has_shield", false)):
		lines.append("已装备盾牌：格挡 %d%%" % int(d.get("block", 0)))
	stats_label.text = "\n".join(lines)
	# mercenary
	var merc = c.get("mercenary")
	if merc is Dictionary:
		merc_label.text = "佣兵：%s · 等级 %d · %s" % [str(merc.get("name", "雇佣兵")), int(merc.get("level", 1)), ("生命 %d / %d" % [int(merc.get("hp", 0)), int(merc.get("max_hp", 0))]) if bool(merc.get("alive", true)) else "已倒下（找佣兵队长复活）"]
	else:
		merc_label.text = "佣兵：尚未雇佣（完成“血渡鸦”任务后可雇佣罗格弓箭手）"
