class_name AnimSprite
extends Node2D
## Frame-animated character sprite driven by the generated char atlas.

signal anim_finished

var sprite: Sprite2D
var shadow: Sprite2D
var meta: Dictionary = {}
var char_name := ""
var anim_name := "idle"
var dir_idx := 2
var frame_i := 0
var _t := 0.0
var fps := 4.0
var nframes := 1
var loop := true
var speed_scale := 1.0
var finished := false
var _rows_total := 25
var _fw := 104
var _fh := 120


func setup(cname: String, scale_f: float = 1.0, tint: Color = Color.WHITE) -> void:
	char_name = cname
	meta = Assets.char_meta(cname)
	if meta.is_empty():
		return
	_fw = int(meta["fw"]); _fh = int(meta["fh"])
	_rows_total = 0
	var anims: Dictionary = meta["anims"]
	for a in anims:
		_rows_total = max(_rows_total, int(anims[a]["start"]) + 5)
	shadow = Sprite2D.new()
	var si: Dictionary = Assets.fx_info("shadow")
	if not si.is_empty():
		shadow.texture = Assets.tex(si["file"])
		shadow.region_enabled = true
		shadow.region_rect = Rect2(si["x"], si["y"], si["w"], si["h"])
		shadow.centered = true
		shadow.position = Vector2(0, -2)
		shadow.scale = Vector2(0.62 * scale_f, 0.62 * scale_f)
		shadow.modulate = Color(1, 1, 1, 0.75)
	add_child(shadow)
	sprite = Sprite2D.new()
	sprite.texture = Assets.tex(meta["file"])
	sprite.hframes = 4
	sprite.vframes = _rows_total
	sprite.centered = false
	var foot_y := 112.0
	sprite.position = Vector2(-_fw * 0.5 * scale_f, -foot_y * scale_f)
	sprite.scale = Vector2(scale_f, scale_f)
	sprite.modulate = tint
	add_child(sprite)
	play("idle", true, true)


func play(anim: String, loop_: bool = true, restart: bool = false, speed: float = 1.0) -> void:
	if meta.is_empty():
		return
	if not meta["anims"].has(anim):
		anim = "idle"
	if anim == anim_name and not restart and not finished and loop == loop_:
		speed_scale = speed
		return
	anim_name = anim
	var a: Dictionary = meta["anims"][anim]
	nframes = int(a["n"])
	fps = float(a["fps"])
	loop = loop_
	speed_scale = speed
	frame_i = 0
	_t = 0.0
	finished = false
	_apply_frame()


func set_dir(dir8: int) -> void:
	dir8 = ((dir8 % 8) + 8) % 8
	if dir_idx != dir8:
		dir_idx = dir8
		_apply_frame()


func set_dir_from_vec(v: Vector2) -> void:
	if v.length_squared() < 0.0001:
		return
	# 0=E,1=SE,2=S,3=SW,4=W,5=NW,6=N,7=NE
	var ang := atan2(v.y, v.x)
	var idx := int(round(ang / (PI / 4.0)))
	set_dir(idx)


func _apply_frame() -> void:
	if meta.is_empty() or sprite == null:
		return
	var a: Dictionary = meta["anims"][anim_name]
	var local_info: Array = Assets.DIR_LOCAL[dir_idx]
	var row: int = int(a["start"]) + int(local_info[0])
	var col: int = frame_i % 4
	sprite.frame_coords = Vector2i(col, row)
	sprite.flip_h = bool(local_info[1])


func _process(delta: float) -> void:
	if meta.is_empty() or finished or nframes <= 1:
		return
	_t += delta * fps * speed_scale
	var fi := int(_t)
	if fi >= nframes:
		if loop:
			fi = fi % nframes
			_t = fmod(_t, float(nframes))
		else:
			fi = nframes - 1
			if not finished:
				finished = true
				anim_finished.emit()
	if fi != frame_i:
		frame_i = fi
		_apply_frame()


func set_tint(c: Color) -> void:
	if sprite:
		sprite.modulate = c


func set_flash(c: Color) -> void:
	if sprite:
		sprite.modulate = c
