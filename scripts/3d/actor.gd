class_name Actor
extends Node3D
## Runtime actor: hero, monster, ally (merc / summon) or NPC.

var id := ""
var display_name := ""
var team := 2                # 0 hero, 1 ally, 2 enemy, 3 npc
var model: ActorModel
var max_hp := 1.0
var hp := 1.0
var max_mana := 0.0
var mana := 0.0
var level := 1
var radius := 0.45
var height := 1.8
var speed := 3.0
var base_speed := 3.0
var aggro_range := 9.0
var attack_range := 1.7
var is_ranged := false
var proj_fx := "arrow"
var proj_speed := 26.0
var proj_dmg_pct := 1.0
var attack_cd_base := 1.1
var attack_cd := 0.0
var dmg := [2.0, 5.0]
var ar := 10.0
var defense := 0.0
var xp_value := 0
var xp_to_next := 0
var state := "idle"
var target: Actor = null
var home := Vector3.ZERO
var path: Array = []
var move_goal := Vector3.ZERO
var has_move_target := false
var repath_t := 0.0
var retarget_t := 0.0
var is_dead := false
var dead_t := 0.0
var unique := false
var champion := false
var boss := false
var unique_title := ""
var affixes: Array = []
var type_def := {}
var abilities: Array = []
var cooldowns: Dictionary = {}
var statuses: Dictionary = {}
var flee_t := 0.0
var aggro_cd := 0.0
var special_t := 2.0
var spell_cd := 0.0
var spin_t := 0.0
var spin_tick := 0.0
var spin_skill := ""
var spin_dir := Vector3.ZERO
var spin_level := 1
var spin_vals: Dictionary = {}
var charge_target: Actor = null
var charge_t := 0.0
var charge_from := Vector3.ZERO
var charge_skill := ""
var body_scale := 1.0
var sprite_name := ""
var tint := Color.WHITE
# allies / npc
var ally_kind := ""
var ally_expire := 0.0
var npc_id := ""
var follow_dist := 2.6
var on_interact: Callable
# visuals
var hp_bar_bg: Sprite3D
var hp_bar_fill: Sprite3D
var name_label: Label3D
var bar_t := 0.0
var hp_bar_width := 0.9
var glow_light: OmniLight3D
var corpse_kind := ""
var yaw_target := 0.0
var yaw_speed := 10.0
# hero-specific (only used when team == 0)
var buffs: Dictionary = {}          # source -> {"mods": Dictionary, "t": float}
var active_aura := ""
var aura_tick := 0.0
var aura_targets_t := 0.0
var skill_cds: Dictionary = {}
var last_hit_by: Actor = null
var last_hit_t := 0.0
var interact_pending: Dictionary = {}
var move_marker_t := 0.0
var _white_tex: Texture2D


static func make_bar_sprite(color: Color, width: float, height: float) -> Sprite3D:
	var img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	img.fill(color)
	var tex := ImageTexture.create_from_image(img)
	var sp := Sprite3D.new()
	sp.texture = tex
	sp.pixel_size = 1.0
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.shaded = false
	sp.no_depth_test = true
	sp.fixed_size = false
	sp.scale = Vector3(width, height, 1.0)
	sp.render_priority = 8
	return sp


func setup_bars() -> void:
	var y := height * 1.08 + 0.32
	hp_bar_bg = make_bar_sprite(Color(0.02, 0.02, 0.02, 0.85), 1.0, 0.085)
	hp_bar_bg.position = Vector3(0, y, 0)
	hp_bar_bg.visible = false
	add_child(hp_bar_bg)
	hp_bar_fill = make_bar_sprite(Color(0.86, 0.12, 0.1, 1.0), 0.98, 0.06)
	hp_bar_fill.position = Vector3(0, y, 0)
	hp_bar_fill.visible = false
	hp_bar_fill.render_priority = 9
	add_child(hp_bar_fill)
	hp_bar_width = clampf(0.7 + radius * 0.9, 0.7, 1.9)
	name_label = Label3D.new()
	name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_label.no_depth_test = true
	name_label.font = UITheme.font(40, "ui_bold")
	name_label.font_size = 40
	name_label.pixel_size = 0.0032
	name_label.outline_size = 12
	name_label.outline_modulate = Color(0, 0, 0, 0.9)
	name_label.position = Vector3(0, y + 0.24, 0)
	name_label.visible = false
	name_label.render_priority = 10
	add_child(name_label)


func refresh_bars(dt: float, show_always: bool = false) -> void:
	if hp_bar_bg == null:
		return
	if bar_t > 0.0:
		bar_t -= dt
	var show: bool = show_always or bar_t > 0.0
	if is_dead:
		show = false
	hp_bar_bg.visible = show
	hp_bar_fill.visible = show
	name_label.visible = show and display_name != ""
	if show:
		var frac: float = clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)
		hp_bar_bg.scale = Vector3(hp_bar_width, 0.085, 1.0)
		hp_bar_fill.scale = Vector3(hp_bar_width * 0.96 * frac, 0.058, 1.0)
		var col: Color = Color(0.86, 0.12, 0.1, 1.0)
		if team == 1:
			col = Color(0.2, 0.6, 1.0, 1.0)
		elif team == 3:
			col = Color(0.3, 0.85, 0.4, 1.0)
		elif unique or boss:
			col = Color(1.0, 0.7, 0.2, 1.0)
		if _bar_col != col:
			_bar_col = col
			_set_bar_color(col)


var _bar_col: Color = Color(1, 1, 1)
var _bar_tex_cache: Dictionary = {}


func _set_bar_color(col: Color) -> void:
	var img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	img.fill(col)
	hp_bar_fill.texture = ImageTexture.create_from_image(img)


func _tint_tex(_c: Color) -> Texture2D:
	return null


func flash_bars() -> void:
	bar_t = 4.0


func face_point(p: Vector3) -> void:
	var d := p - global_position
	d.y = 0.0
	if d.length_squared() > 0.0004:
		yaw_target = atan2(d.x, d.z)


func _process(delta: float) -> void:
	# smooth turning towards the desired yaw
	rotation.y = lerp_angle(rotation.y, yaw_target, 1.0 - exp(-yaw_speed * delta))


func dist_to(p: Vector3) -> float:
	var dx := p.x - global_position.x
	var dz := p.z - global_position.z
	return sqrt(dx * dx + dz * dz)


func reset_path() -> void:
	path.clear()
	has_move_target = false
	if model:
		model.set_move(0.0)


func clear_statuses() -> void:
	statuses.clear()


func has_status(sname: String) -> bool:
	return statuses.has(sname) and float(statuses[sname].get("t", 0.0)) > 0.0


func speed_multiplier() -> float:
	var mult := 1.0
	for sname in ["chill", "slow", "freeze", "stun", "decrepify"]:
		if has_status(sname):
			var st: Dictionary = statuses[sname]
			mult *= 1.0 - clampf(float(st.get("pct", 30.0)) / 100.0, 0.0, 0.95)
			if sname in ["freeze", "stun"]:
				mult = 0.0
	return maxf(mult, 0.0)


func attack_interval_mult() -> float:
	var mult := 1.0
	for sname in ["chill", "slow", "decrepify", "freeze", "stun"]:
		if has_status(sname):
			var st: Dictionary = statuses[sname]
			mult *= 1.0 + clampf(float(st.get("pct", 30.0)) / 100.0, 0.0, 0.95) * 0.8
			if sname in ["freeze", "stun"]:
				mult = 100.0
	return mult


func can_act() -> bool:
	if is_dead:
		return false
	for sname in ["freeze", "stun"]:
		if has_status(sname):
			return false
	return true


func cure_poison() -> void:
	statuses.erase("poison")


func cure_freeze() -> void:
	statuses.erase("chill")
	statuses.erase("freeze")
