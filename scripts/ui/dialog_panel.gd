extends Control
## NPC dialogue: quests, heal, trade, gamble, mercenary, travel, identify.

var ui = null
var world = null
var npc: Actor = null
var npc_id := ""
var def: Dictionary = {}
var page := "root"
var line_text := ""
var line_color := Color(0.92, 0.88, 0.78)
var stock: Array = []
var stock_sig := ""
# UI refs
var panel: PanelContainer
var title_label: Label
var subtitle_label: Label
var text_label: RichTextLabel
var options_vb: VBoxContainer
var scroll: ScrollContainer
var content_vb: VBoxContainer
var f_big: Font
var f_mid: Font
var f_small: Font
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	rng.randomize()
	f_big = UITheme.font(28, "serif_bold")
	f_mid = UITheme.font(19, "ui")
	f_small = UITheme.font(15, "ui")
	add_child(UICommon.dim_background())
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UITheme.panel_box())
	pc.custom_minimum_size = Vector2(900, 0)
	cc.add_child(pc)
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.dark_box())
	pc.add_child(panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 26)
	margin.add_theme_constant_override("margin_right", 26)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	panel.add_child(margin)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	margin.add_child(vb)
	var head := HBoxContainer.new()
	vb.add_child(head)
	var hv := VBoxContainer.new()
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(hv)
	title_label = UITheme.label("", 30, UITheme.GOLD_HI, "serif_bold")
	hv.add_child(title_label)
	subtitle_label = UITheme.label("", 16, UITheme.DIM)
	hv.add_child(subtitle_label)
	var close := UITheme.small_button("关闭 (Esc)", 15, 100, 30)
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(func(): ui.close_panel("dialog"))
	head.add_child(close)
	vb.add_child(UITheme.divider())
	text_label = RichTextLabel.new()
	text_label.bbcode_enabled = true
	text_label.fit_content = true
	text_label.scroll_active = false
	text_label.custom_minimum_size = Vector2(840, 60)
	text_label.add_theme_font_override("normal_font", UITheme.font(19, "ui"))
	text_label.add_theme_font_size_override("normal_font_size", 19)
	text_label.add_theme_color_override("default_color", UITheme.BONE)
	vb.add_child(text_label)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(840, 0)
	vb.add_child(scroll)
	content_vb = VBoxContainer.new()
	content_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_vb.add_theme_constant_override("separation", 4)
	scroll.add_child(content_vb)


func set_npc(actor) -> void:
	npc = actor
	npc_id = str(actor.npc_id) if actor != null else ""
	def = QuestDB.NPCS.get(npc_id, {})
	page = "root"
	line_text = str(def.get("greet", "……"))
	line_color = Color(0.92, 0.88, 0.78)
	stock_sig = ""
	refresh()


func _service_names() -> Array:
	return def.get("services", [])


func refresh() -> void:
	if def.is_empty():
		return
	title_label.text = str(def.get("name", ""))
	subtitle_label.text = str(def.get("title", ""))
	text_label.text = "[color=%s]%s[/color]" % [UICommon.hex(line_color), line_text]
	for ch in content_vb.get_children():
		ch.queue_free()
	match page:
		"root":
			_build_root()
		"shop":
			_build_shop()
		"gamble":
			_build_gamble()
		"travel":
			_build_travel()
		"merc":
			_build_merc()
	scroll.custom_minimum_size = Vector2(840, 0)
	call_deferred("_fit_scroll")


func _fit_scroll() -> void:
	if not is_inside_tree():
		return
	var h: float = content_vb.get_combined_minimum_size().y
	scroll.custom_minimum_size = Vector2(840, clampf(h + 4.0, 40.0, 470.0))


func _opt_btn(text: String, cb: Callable, color: Color = UITheme.BONE) -> Button:
	var b := UITheme.button(text, 19, 0, 40)
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_color_override("font_color", color)
	b.pressed.connect(cb)
	content_vb.add_child(b)
	return b


func _back_row() -> void:
	var hb := HBoxContainer.new()
	content_vb.add_child(hb)
	var b := UITheme.small_button("返回", 16, 90, 34)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func():
		page = "root"
		stock = []
		line_text = str(def.get("greet", "……"))
		refresh()
	)
	hb.add_child(b)


func _set_line(txt: String, col: Color = Color(0.92, 0.88, 0.78)) -> void:
	line_text = txt
	line_color = col
	page = "root"
	refresh()


func _build_root() -> void:
	if npc_id == "cain_tristram":
		_opt_btn("救出迪卡德·凯恩", func():
			world.on_interact_cain(npc)
			ui.close_panel("dialog")
		, UITheme.GOLD_HI)
		return
	# --- quests
	for qid in QuestDB.QUESTS:
		var q: Dictionary = QuestDB.QUESTS[qid]
		var st: int = world._quest_state(qid)
		if str(q.get("turnin", "")) == npc_id and st == 2:
			var qn: String = str(q["name"])
			_opt_btn("复命：" + qn, func():
				var done_text: String = str(q.get("done_text", "多谢你。"))
				world.turn_in_quest(qid)
				_set_line(done_text, Color(0.8, 0.9, 0.7))
			, UITheme.GOLD_HI)
		elif str(q.get("giver", "")) == npc_id and st == 0 and world.can_start_quest(qid):
			var qn2: String = str(q["name"])
			_opt_btn("接受任务：" + qn2, func():
				world.start_quest(qid)
				_set_line(str(q.get("start_text", "")), UITheme.GOLD_HI)
			, UITheme.YELLOW)
		elif str(q.get("giver", "")) == npc_id and st == 1:
			var qn3: String = str(q["name"])
			_opt_btn("询问任务：" + qn3, func():
				_set_line(str(q.get("progress_text", "")), UITheme.BONE)
			, UITheme.DIM)
	# --- services
	var svcs: Array = _service_names()
	for svc in svcs:
		match str(svc):
			"heal":
				var cost: int = _heal_cost()
				_opt_btn("治疗我（%d 金币）" % cost, func(): _do_heal(cost))
			"trade_magic", "trade_gear":
				_opt_btn("我要交易（买卖物品）", func():
					page = "shop"
					stock = []
					refresh()
				)
			"gamble":
				_opt_btn("赌一把（神秘物品）", func():
					page = "gamble"
					refresh()
				)
			"merc":
				_opt_btn("佣兵事务", func():
					page = "merc"
					refresh()
				)
			"travel":
				_opt_btn("远行（前往其他城镇）", func():
					page = "travel"
					refresh()
				)
			"identify":
				_opt_btn("鉴定我的物品（免费）", func():
					Game.identify_all_free()
					_set_line("让我看看……嗯，都鉴定清楚了。", Color(0.85, 0.9, 0.75))
				)
			"lore":
				_opt_btn("听听故事", func(): _set_line(_lore_line(), Color(0.86, 0.82, 0.72)))
			"rescue_cain":
				_opt_btn("救出凯恩", func():
					world.on_interact_cain(npc)
					ui.close_panel("dialog")
				, UITheme.GOLD_HI)
			"rescue_anya":
				_opt_btn("用解冻药剂救醒她", func():
					if world.on_interact_frozen_anya(npc):
						ui.close_panel("dialog")
					else:
						_set_line("她需要一瓶解冻药剂……哈洛加斯的马拉有卖。", UITheme.YELLOW)
				, UITheme.GOLD_HI)
			"rescue_barbarian":
				_opt_btn("解开束缚，救出他", func():
					if world.on_interact_barbarian(npc):
						ui.close_panel("dialog")
					else:
						_set_line("……他只是警惕地看着你。", UITheme.DIM)
				, UITheme.GOLD_HI)
			"imbue_item":
				_opt_btn("注入一件白色装备（每难度一次）", func():
					if Game.imbue_first():
						_set_line("注入完成。希望它配得上你的征战。", Color(0.85, 0.9, 0.75))
					else:
						_set_line("……现在没有能注入的白色装备。", UITheme.DIM)
				)
			"socket_service":
				_opt_btn("为一件装备打孔（每难度一次）", func():
					if Game.socket_service_first():
						_set_line("孔打好了。符文会让它更强。", Color(0.85, 0.9, 0.75))
					else:
						_set_line("……没有能打孔的装备。", UITheme.DIM)
				)
			"personalize":
				_opt_btn("为一件物品命名（每难度一次）", func():
					if Game.personalize_first():
						_set_line("愿这个名字随你征战。", Color(0.85, 0.9, 0.75))
					else:
						_set_line("……没有能命名的物品。", UITheme.DIM)
				)
			"talk":
				_opt_btn("结束对话", func(): ui.close_panel("dialog"))
			_:
				pass
	if svcs.is_empty():
		_opt_btn("结束对话", func(): ui.close_panel("dialog"))


func _heal_cost() -> int:
	var lvl: int = int(Game.character["level"])
	return 25 + lvl * 6


func _do_heal(cost: int) -> void:
	var hero: Actor = world.hero
	if hero == null:
		return
	if hero.hp >= hero.max_hp - 0.5 and hero.mana >= hero.max_mana - 0.5 and hero.statuses.is_empty():
		_set_line("你看起来气色不错，不需要治疗。")
		return
	if not Game.gold_spend(cost):
		_set_line("金币不够。治疗需要 %d 金币。" % cost, UITheme.RED)
		return
	hero.hp = hero.max_hp
	hero.mana = hero.max_mana
	hero.statuses.clear()
	world._sync_hero_fields()
	Audio.sfx("heal", 0.03, -6.0)
	world._heal_fx(hero)
	_set_line("伤痛已经离你而去。愿光明与你同在。", Color(0.8, 0.92, 0.8))


func _lore_line() -> String:
	var lines := [
		"很久以前，黑暗流放者被放逐到了西方……他们带来的，是燃烧地狱的意志。",
		"恐惧之王、毁灭之王、憎恨之王——三大魔神，如今只有一个被封印在灵魂石中。",
		"赫拉迪姆的贤者们曾经守护着这些灵魂石，可如今，守望者已所剩无几。",
		"在沙漠深处，有一座失落的古城，那里藏着比黄金更危险的东西。",
		"崔斯特瑞姆的大教堂之下，黑暗正在苏醒。",
	]
	return lines[rng.randi_range(0, lines.size() - 1)]


# ===========================================================================
# shop
# ===========================================================================
func _build_stock() -> void:
	stock.clear()
	var lvl: int = int(Game.character["level"]) + 2
	var tiers := ["potion_minor_heal", "potion_light_heal", "potion_heal", "potion_greater_heal", "potion_super_heal"]
	var mtiers := ["potion_minor_mana", "potion_light_mana", "potion_mana", "potion_greater_mana", "potion_super_mana"]
	var ti: int = int(clampf(float(lvl - 1) / 6.0, 0.0, 4.0))
	if _service_names().has("trade_magic"):
		stock.append(ItemGen.make_consumable(tiers[ti], 1))
		stock.append(ItemGen.make_consumable(mtiers[ti], 1))
		stock.append(ItemGen.make_consumable("potion_rejuv", 1))
		stock.append(ItemGen.make_consumable("scroll_tp", 3))
		stock.append(ItemGen.make_consumable("scroll_id", 3))
		for _i in 6:
			var it := ItemGen.make_random(lvl + rng.randi_range(-1, 2), [], rng, 30.0)
			if not it.is_empty():
				if rng.randf() < 0.55:
					it["identified"] = false
				stock.append(it)
	else:
		stock.append(ItemGen.make_consumable(tiers[ti], 1))
		stock.append(ItemGen.make_consumable(mtiers[ti], 1))
		stock.append(ItemGen.make_consumable("scroll_tp", 2))
		for _i in 8:
			var it2 := ItemGen.make_random(lvl + rng.randi_range(-1, 2), [], rng, 10.0)
			if not it2.is_empty():
				if rng.randf() < 0.35:
					it2["identified"] = false
				stock.append(it2)
	stock_sig = "built"


func _build_shop() -> void:
	if stock_sig != "built":
		_build_stock()
	var hdr := UITheme.label("出售（点击购买）  —  你的金币：%d" % int(Game.character["gold"]), 17, UITheme.DIM)
	content_vb.add_child(hdr)
	scroll.custom_minimum_size = Vector2(840, 300)
	for i in stock.size():
		var it: Dictionary = stock[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.custom_minimum_size = Vector2(800, 40)
		var ic := TextureRect.new()
		ic.texture = Assets.icon(ItemGen.icon_name(it))
		ic.custom_minimum_size = Vector2(34, 34)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(ic)
		var nm := Label.new()
		nm.text = ItemGen.display_name(it) + (" ×%d" % int(it.get("qty", 1)) if int(it.get("qty", 1)) > 1 else "")
		nm.add_theme_font_override("font", UITheme.font(17, "ui"))
		nm.add_theme_font_size_override("font_size", 17)
		nm.add_theme_color_override("font_color", ItemGen.rarity_color(it))
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(nm)
		var price := Label.new()
		price.text = "%d 金" % ItemGen.item_value(it)
		price.add_theme_font_override("font", UITheme.font(16, "ui"))
		price.add_theme_font_size_override("font_size", 16)
		price.add_theme_color_override("font_color", UITheme.GOLD)
		price.custom_minimum_size = Vector2(80, 0)
		price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(price)
		var idx: int = i
		var buy := UITheme.small_button("购买", 15, 66, 30)
		buy.focus_mode = Control.FOCUS_NONE
		buy.pressed.connect(func(): _buy(idx))
		row.add_child(buy)
		content_vb.add_child(row)
		content_vb.add_child(UITheme.divider())
	# sell section
	content_vb.add_child(UITheme.label("出售我的物品（点击出售）", 17, UITheme.DIM))
	scroll.custom_minimum_size = Vector2(840, 360)
	for it2 in Game.character["inv"].duplicate():
		if not (it2 is Dictionary):
			continue
		if str(ItemGen.base_of(it2).get("kind", "")) == "quest" or str(it2.get("base", "")) == "scroll_resistance":
			continue
		var row2 := HBoxContainer.new()
		row2.add_theme_constant_override("separation", 8)
		row2.custom_minimum_size = Vector2(800, 40)
		var ic2 := TextureRect.new()
		ic2.texture = Assets.icon(ItemGen.icon_name(it2))
		ic2.custom_minimum_size = Vector2(34, 34)
		ic2.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic2.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row2.add_child(ic2)
		var nm2 := Label.new()
		nm2.text = ItemGen.display_name(it2) + (" ×%d" % int(it2.get("qty", 1)) if int(it2.get("qty", 1)) > 1 else "")
		nm2.add_theme_font_override("font", UITheme.font(17, "ui"))
		nm2.add_theme_font_size_override("font_size", 17)
		nm2.add_theme_color_override("font_color", ItemGen.rarity_color(it2))
		nm2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row2.add_child(nm2)
		var price2 := Label.new()
		var sp: int = ItemGen.sell_value(it2)
		price2.text = "%d 金" % sp
		price2.add_theme_font_override("font", UITheme.font(16, "ui"))
		price2.add_theme_font_size_override("font_size", 16)
		price2.add_theme_color_override("font_color", UITheme.GOLD)
		price2.custom_minimum_size = Vector2(80, 0)
		price2.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row2.add_child(price2)
		var sell := UITheme.small_button("出售", 15, 66, 30)
		sell.focus_mode = Control.FOCUS_NONE
		sell.pressed.connect(func(): _sell(it2))
		row2.add_child(sell)
		content_vb.add_child(row2)
		content_vb.add_child(UITheme.divider())
	_back_row()


func _buy(idx: int) -> void:
	if idx < 0 or idx >= stock.size():
		return
	var it: Dictionary = stock[idx]
	var price: int = ItemGen.item_value(it)
	if not Game.gold_spend(price):
		ui.hud.add_message("金币不足")
		Audio.sfx("ui_deny", 0.05, -8.0)
		return
	if not Game.add_item(it, "inv"):
		Game.gold_add(price)
		ui.hud.add_message("背包已满")
		return
	stock.remove_at(idx)
	Audio.sfx("gold", 0.05, -8.0)
	ui.hud.add_message("买下了 %s" % ItemGen.display_name(it))
	refresh()


func _sell(it: Dictionary) -> void:
	if not (it is Dictionary) or not Game.character["inv"].has(it):
		return
	if str(ItemGen.base_of(it).get("kind", "")) == "quest" or str(it.get("base", "")) == "scroll_resistance":
		ui.hud.add_message("任务物品不能出售")
		return
	if not it.get("identified", true):
		ui.hud.add_message("未鉴定的物品商人不会收购")
		return
	var sp: int = ItemGen.sell_value(it)
	Game.character["inv"].erase(it)
	if str(ItemGen.base_of(it).get("kind", "")) == "charm":
		Game.recalc_stats(false)
	Game.gold_add(sp)
	Game.inventory_changed.emit()
	Audio.sfx("gold", 0.05, -8.0)
	ui.hud.add_message("卖出了 %s，得到 %d 金币" % [ItemGen.display_name(it), sp])
	refresh()


# ===========================================================================
# gamble
# ===========================================================================
func _build_gamble() -> void:
	var lvl: int = int(Game.character["level"])
	var base_cost: int = 350 + lvl * 70
	content_vb.add_child(UITheme.label("挑一件神秘物品，付钱之后才能知道是什么。", 17, UITheme.DIM))
	_opt_btn("武器（%d 金币）" % base_cost, func(): _gamble(["weapon"], base_cost))
	_opt_btn("护甲/头盔/盾（%d 金币）" % base_cost, func(): _gamble(["armor", "helm", "shield"], base_cost))
	_opt_btn("饰品：戒指与护身符（%d 金币）" % (base_cost + 100), func(): _gamble(["ring", "amulet"], base_cost + 100))
	_back_row()


func _gamble(kinds: Array, cost: int) -> void:
	if not Game.gold_spend(cost):
		ui.hud.add_message("金币不足")
		Audio.sfx("ui_deny", 0.05, -8.0)
		return
	var lvl: int = int(Game.character["level"])
	var it := {}
	if kinds.has("ring") or kinds.has("amulet"):
		var rar: String = "magic"
		if rng.randf() < 0.12:
			rar = "rare"
		it = _make_accessory(str(kinds[0]) if rng.randf() < 0.5 else "amulet", lvl, rar)
	else:
		it = ItemGen.make_random(lvl + rng.randi_range(-1, 3), kinds, rng, 60.0)
	if it.is_empty():
		Game.gold_add(cost)
		ui.hud.add_message("商人今天没有合适的货")
		return
	it["identified"] = false
	if not Game.add_item(it, "inv"):
		Game.gold_add(cost)
		ui.hud.add_message("背包已满")
		return
	Audio.sfx("gold", 0.05, -8.0)
	_set_line("拿去看看吧……希望你的运气比上一位客人好。", Color(0.9, 0.85, 0.7))


func _make_accessory(kind: String, lvl: int, rarity: String) -> Dictionary:
	var bases: Array = []
	for bid in ItemsDB.BASES:
		if str(ItemsDB.BASES[bid].get("kind", "")) == kind and int(ItemsDB.BASES[bid].get("lvl", 1)) <= lvl + 2:
			bases.append(bid)
	if bases.is_empty():
		return {}
	var base_id: String = str(bases[rng.randi_range(0, bases.size() - 1)])
	if rarity == "rare":
		return ItemGen.make_rare(base_id, lvl + 2, rng)
	return ItemGen.make_magic(base_id, lvl + 2, rng)


# ===========================================================================
# mercenary
# ===========================================================================
func _build_merc() -> void:
	var nd: Dictionary = QuestDB.NPCS.get(npc_id, {})
	var act: int = int(nd.get("act", 1))
	var unlocked: bool = bool(Game.character["unlocks"].get("merc", false))
	if not unlocked:
		var q1s: int = world._quest_state("q1_den") if world != null else 0
		var q2s: int = world._quest_state("q2_raven") if world != null else 0
		if q2s == 2:
			content_vb.add_child(UITheme.label("血鸦已经倒下了。先点上面的「复命：姐妹们的墓地」交掉任务，再来谈雇佣的事。", 18, UITheme.GOLD))
		elif q2s == 1:
			content_vb.add_child(UITheme.label("血鸦还活着，她在埋骨之地（从冰冷之原过去）等你。击败她后回来找卡夏复命。", 18, UITheme.DIM))
		elif q1s < 3:
			content_vb.add_child(UITheme.label("先证明你的实力：去邪恶洞窟清掉所有怪物，回来找阿卡拉复命；之后卡夏才会让你去处理血鸦。", 18, UITheme.DIM))
		else:
			content_vb.add_child(UITheme.label("去营地找卡夏，接受「姐妹们的墓地」任务，解决血鸦后回来复命，就能雇佣佣兵了。", 18, UITheme.DIM))
		_back_row()
		return
	var merc = Game.character.get("mercenary")
	var has_merc: bool = merc is Dictionary and bool(merc.get("hired", false))
	if has_merc:
		var md: Dictionary = MercsDB.TYPES.get(str(merc.get("type", "rogue_fire")), {})
		var lvl: int = int(merc.get("level", Game.character["level"]))
		var alive: bool = bool(merc.get("alive", true))
		content_vb.add_child(UITheme.label("%s · %s（%d 级）" % [str(merc.get("name", "佣兵")), str(md.get("name", "佣兵")), lvl], 19, UITheme.GOLD_HI))
		var info: String = ""
		var aura: String = str(md.get("aura", ""))
		if aura != "":
			info = str(MercsDB.AURA_TEXT.get(aura, "")) + "。"
		info += " 正在与你并肩作战。" if alive else " 他已经倒下了，需要复活。"
		content_vb.add_child(UITheme.label(info, 16, UITheme.DIM))
		_opt_btn("打开佣兵装备面板（O 键）", func(): ui.open_merc(), UITheme.YELLOW)
		_opt_btn("和佣兵聊聊天", func(): ui.focus_chat(), UITheme.YELLOW)
		if alive:
			content_vb.add_child(UITheme.divider())
			content_vb.add_child(UITheme.label("佣兵装备（头盔 / 护甲 / 武器，只能使用非职业专属装备）：", 16, UITheme.BONE))
			if not (merc.get("equip") is Dictionary):
				merc["equip"] = {"helm": null, "armor": null, "weapon": null}
			var mtype: String = str(merc.get("type", "rogue_fire"))
			for slot in MercsDB.EQUIP_SLOTS:
				var cur = merc["equip"].get(slot, null)
				var srow := HBoxContainer.new()
				content_vb.add_child(srow)
				var slbl := UITheme.label("%s：%s" % [str(MercsDB.SLOT_TEXT.get(slot, slot)), ("（空）" if not (cur is Dictionary) else ItemGen.display_name(cur))], 15, (UITheme.BONE if not (cur is Dictionary) else ItemGen.rarity_color(cur)))
				slbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				srow.add_child(slbl)
				if cur is Dictionary:
					var ub := UITheme.small_button("卸下", 13, 64, 26)
					ub.focus_mode = Control.FOCUS_NONE
					var slot_u: String = str(slot)
					ub.pressed.connect(func():
						Game.merc_unequip(slot_u)
						refresh()
					)
					srow.add_child(ub)
				for it in Game.merc_equip_candidates(str(slot), mtype):
					var irow := HBoxContainer.new()
					content_vb.add_child(irow)
					var il := UITheme.label("    + " + ItemGen.display_name(it), 14, ItemGen.rarity_color(it))
					il.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					irow.add_child(il)
					var eb := UITheme.small_button("装备", 13, 56, 24)
					eb.focus_mode = Control.FOCUS_NONE
					var target: Dictionary = it
					var slot_s: String = str(slot)
					eb.pressed.connect(func():
						if Game.merc_equip(slot_s, target):
							refresh()
					)
					irow.add_child(eb)
		else:
			var rcost: int = MercsDB.revive_cost(str(merc.get("type", "rogue_fire")), lvl)
			_opt_btn("复活佣兵（%d 金币）" % rcost, func(): _revive_merc(rcost))
		_opt_btn("解雇佣兵", func():
			Game.dismiss_mercenary()
			refresh()
		)
		content_vb.add_child(UITheme.divider())
	# hire list (act 5 requires the rescue quest)
	var can_hire: bool = true
	if act == 5 and int(Game.character["quests"].get("q22_rescue", {}).get("state", 0)) < 3:
		can_hire = false
		content_vb.add_child(UITheme.label("先完成“营救山中的野蛮人”，我才好把战士们交给你。", 16, UITheme.DIM))
	if can_hire:
		content_vb.add_child(UITheme.label(("替换并雇佣新佣兵（旧佣兵的装备会放回背包）：" if has_merc else "雇佣一位佣兵："), 17, UITheme.BONE))
		var lvl_c: int = int(Game.character["level"])
		for t in MercsDB.types_for_act(act):
			var md2: Dictionary = MercsDB.TYPES[t]
			var cost: int = MercsDB.hire_cost(str(t), lvl_c)
			var desc: String = str(md2.get("name", t))
			var aura2: String = str(md2.get("aura", ""))
			if aura2 != "":
				desc += " — " + str(MercsDB.AURA_TEXT.get(aura2, ""))
			var tt: String = str(t)
			_opt_btn("雇佣 %s（%d 金币）" % [desc, cost], func():
				if Game.hire_mercenary(tt):
					refresh()
				else:
					_set_line("金币不足，或者背包没有空间放下旧佣兵的装备。", Color(0.9, 0.5, 0.4))
			)
	_back_row()


func _revive_merc(cost: int) -> void:
	if Game.revive_mercenary(cost):
		_set_line("他/她又能站起来了。这一次可别再让佣兵倒下。", Color(0.8, 0.88, 1.0))
	else:
		_set_line("金币不足（需要 %d）。" % cost, Color(0.9, 0.5, 0.4))
	refresh()


# ===========================================================================
# travel
# ===========================================================================
func _build_travel() -> void:
	content_vb.add_child(UITheme.label("想去哪座城镇？", 18, UITheme.DIM))
	var wps: Array = Game.character.get("waypoints", [])
	var seen := {}
	for wid in wps:
		var a: Dictionary = WorldDB.area(str(wid))
		if a.is_empty() or str(a.get("kind", "")) != "town":
			continue
		if wid == world.area_id:
			continue
		seen[wid] = true
		var bid: String = str(wid)
		_opt_btn("%s — %s（%d 金币）" % [str(WorldDB.ACT_NAMES.get(int(a["act"]), "")), str(a["name"]), 50], func(): _travel(bid))
	if seen.is_empty():
		content_vb.add_child(UITheme.label("你还没有发现其他城镇的传送小站。", 17, UITheme.DIM))
	_back_row()


func _travel(town_id: String) -> void:
	if not Game.gold_spend(50):
		ui.hud.add_message("金币不足")
		return
	ui.close_panel("dialog")
	world.travel_to(town_id)
