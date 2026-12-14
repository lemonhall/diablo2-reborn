class_name ActorModel
extends Node3D
## Procedurally animated 3D actor model (rigid-part skeleton + procedural poses).

var kind := "humanoid"
var rig: Dictionary = {}
var base: Dictionary = {}
var extra: Dictionary = {}
var weapon_type := "none"
var move_amp := 0.0
var move_target := 0.0
var phase := 0.0
var t := 0.0
var action := ""
var action_t := 0.0
var action_dur := 0.45
var action_style := ""
var dead := false
var dead_t := 0.0
var hover := 0.0
var meshes: Array[MeshInstance3D] = []
var _flash_t := 0.0
var _flash_mat: StandardMaterial3D
var _flash_active := false
var idle_speed := 1.0


func register_meshes(n: Node) -> void:
	if n is MeshInstance3D:
		meshes.append(n)
	for c in n.get_children():
		register_meshes(c)


func set_move(v: float) -> void:
	move_target = clampf(v, 0.0, 1.0)


func play_action(a: String, duration: float = 0.45, style: String = "") -> void:
	if dead:
		return
	action = a
	action_t = duration
	action_dur = duration
	action_style = style


func hit_flash() -> void:
	_flash_t = 0.12


func die() -> void:
	if dead:
		return
	dead = true
	dead_t = 0.0
	action = ""


func revive() -> void:
	dead = false
	dead_t = 0.0
	rotation.x = 0.0
	position.y = 0.0
	scale = Vector3.ONE * float(base.get("scale", 1.0))
	_flash_t = 0.0


func _process(delta: float) -> void:
	t += delta
	# flash
	if _flash_t > 0.0:
		_flash_t -= delta
		if not _flash_active:
			_flash_active = true
			_flash_mat = MatLib.solid(Color(1.0, 0.75, 0.7), 0.6, 0.0, 2.4)
			for m in meshes:
				if is_instance_valid(m):
					m.material_overlay = _flash_mat
	elif _flash_active:
		_flash_active = false
		for m in meshes:
			if is_instance_valid(m):
				m.material_overlay = null
	if dead:
		dead_t += delta
		var k := clampf(dead_t / 0.45, 0.0, 1.0)
		k = k * k * (3.0 - 2.0 * k)
		rotation.x = -PI * 0.5 * k
		position.y = -0.05 * k
		return
	if action != "":
		action_t -= delta
		if action_t <= 0.0:
			action = ""
	move_amp = move_toward(move_amp, move_target, delta * 5.0)
	phase += delta * 9.0 * (0.35 + move_amp) * idle_speed
	match kind:
		"humanoid":
			_anim_humanoid(delta)
		"spider":
			_anim_spider(delta)
		"quad":
			_anim_quad(delta)
		"worm":
			_anim_worm(delta)
		"bird":
			_anim_bird(delta)


func _action_progress() -> float:
	if action == "" or action_dur <= 0.0:
		return -1.0
	return clampf(1.0 - action_t / action_dur, 0.0, 1.0)


func _anim_humanoid(_delta: float) -> void:
	var hips: Node3D = rig.get("hips")
	var torso: Node3D = rig.get("torso")
	var head: Node3D = rig.get("head")
	if hips == null or torso == null:
		return
	var arm_l: Node3D = rig.get("arm_l"); var arm_r: Node3D = rig.get("arm_r")
	var fore_l: Node3D = rig.get("fore_l"); var fore_r: Node3D = rig.get("fore_r")
	var hand_l: Node3D = rig.get("hand_l"); var hand_r: Node3D = rig.get("hand_r")
	var leg_l: Node3D = rig.get("leg_l"); var leg_r: Node3D = rig.get("leg_r")
	var shin_l: Node3D = rig.get("shin_l"); var shin_r: Node3D = rig.get("shin_r")
	var foot_l: Node3D = rig.get("foot_l"); var foot_r: Node3D = rig.get("foot_r")
	var sw := sin(phase) * move_amp
	var cw := cos(phase) * move_amp
	var hunch: float = float(base.get("hunch", 0.0))
	var breathe := sin(t * 1.7 + float(base.get("phase", 0.0))) * idle_speed
	# ---- legs
	leg_l.rotation.x = -sw * 0.62
	leg_r.rotation.x = sw * 0.62
	shin_l.rotation.x = maxf(0.0, cw) * 0.85 * move_amp + 0.06
	shin_r.rotation.x = maxf(0.0, -cw) * 0.85 * move_amp + 0.06
	foot_l.rotation.x = -shin_l.rotation.x * 0.5
	foot_r.rotation.x = -shin_r.rotation.x * 0.5
	# ---- hips & torso
	hips.position.y = float(base.get("hips_y", 0.95)) + absf(sin(phase)) * 0.035 * move_amp + breathe * 0.008
	hips.rotation.y = sin(phase) * 0.07 * move_amp
	hips.rotation.x = 0.04 * move_amp + hunch * 0.35
	torso.rotation.x = hunch * 0.55 + 0.035 * move_amp + breathe * 0.018
	torso.rotation.y = -sin(phase) * 0.1 * move_amp
	torso.rotation.z = sin(phase) * 0.02 * move_amp
	if head:
		head.rotation.x = -hunch * 0.5 + sin(t * 1.3 + 1.0) * 0.03
		head.rotation.y = sin(t * 0.6 + float(base.get("phase", 0.0))) * 0.12 * (1.0 - move_amp * 0.7)
	# ---- arms rest
	var arm_l_rest := -0.18 - 0.35 * hunch
	var arm_r_rest := -0.28
	var fore_l_rest := -0.55
	var fore_r_rest := -1.0
	if weapon_type in ["bow", "crossbow"]:
		arm_l_rest = -0.55; fore_l_rest = -0.35
		arm_r_rest = -0.45; fore_r_rest = -0.85
	arm_l.rotation.x = arm_l_rest + sw * 0.35
	arm_r.rotation.x = arm_r_rest - sw * 0.22
	arm_l.rotation.z = 0.1
	arm_r.rotation.z = -0.1
	fore_l.rotation.x = fore_l_rest + maxf(0.0, sw) * 0.2
	fore_r.rotation.x = fore_r_rest
	arm_l.rotation.y = 0.0; arm_r.rotation.y = 0.0
	# ---- actions
	var p := _action_progress()
	if p >= 0.0:
		if action == "attack":
			var a_rest := arm_r.rotation.x
			var dir_sign := 1.0
			if weapon_type in ["staff", "wand", "bow", "crossbow"] or action_style == "cast":
				# ranged / spell attack: raise weapon arm forward
				var raise := sin(minf(p * 1.5, 1.0) * PI * 0.5)
				var settle := 1.0 - smoothstep(0.75, 1.0, p)
				arm_r.rotation.x = lerpf(a_rest, -1.75, raise * settle)
				fore_r.rotation.x = lerpf(fore_r_rest, -0.25, raise * settle)
				arm_l.rotation.x = lerpf(arm_l.rotation.x, -1.35, raise * settle)
				fore_l.rotation.x = lerpf(fore_l_rest, -0.4, raise * settle)
				torso.rotation.x += 0.08 * raise
			else:
				# melee swing
				var windup := 0.35
				var strike_end := 0.62
				if p < windup:
					var k := p / windup
					arm_r.rotation.x = lerpf(a_rest, -2.75, k)
					fore_r.rotation.x = lerpf(fore_r_rest, -0.5, k)
					torso.rotation.y = lerpf(0.0, -0.5, k)
					torso.rotation.x -= 0.12 * k
				elif p < strike_end:
					var k2 := (p - windup) / (strike_end - windup)
					var e := k2 * k2
					arm_r.rotation.x = lerpf(-2.75, 0.65, e)
					fore_r.rotation.x = lerpf(-0.5, -0.1, e)
					torso.rotation.y = lerpf(-0.5, 0.45, e)
					torso.rotation.x += lerpf(-0.12, 0.3, e)
					hips.position.y -= 0.05 * e
				else:
					var k3 := (p - strike_end) / (1.0 - strike_end)
					arm_r.rotation.x = lerpf(0.65, a_rest, k3)
					fore_r.rotation.x = lerpf(-0.1, fore_r_rest, k3)
					torso.rotation.y = lerpf(0.45, 0.0, k3)
					torso.rotation.x += lerpf(0.3, 0.0, k3)
				arm_l.rotation.x = lerpf(arm_l.rotation.x, -0.7, sin(p * PI))
				fore_l.rotation.x = lerpf(fore_l.rotation.x, -1.3, sin(p * PI))
		elif action == "cast":
			var raise2 := sin(minf(p * 1.7, 1.0) * PI * 0.5) * (1.0 - smoothstep(0.78, 1.0, p))
			arm_r.rotation.x = lerpf(arm_r.rotation.x, -2.2, raise2)
			fore_r.rotation.x = lerpf(fore_r.rotation.x, -0.35, raise2)
			arm_l.rotation.x = lerpf(arm_l.rotation.x, -2.0, raise2)
			fore_l.rotation.x = lerpf(fore_l.rotation.x, -0.45, raise2)
			arm_l.rotation.z = 0.25 * raise2
			arm_r.rotation.z = -0.25 * raise2
			torso.rotation.x -= 0.1 * raise2
		elif action == "hit":
			var k4 := sin(p * PI)
			torso.rotation.x -= 0.35 * k4
			if head:
				head.rotation.x -= 0.25 * k4
			hips.position.y -= 0.04 * k4
	# ---- staff/wand upright compensation
	if hand_r and weapon_type in ["staff", "wand"]:
		hand_r.rotation.x = -(arm_r.rotation.x + fore_r.rotation.x) * 0.9
		hand_r.rotation.z = 0.0
	elif hand_l and weapon_type in ["staff", "wand"]:
		hand_l.rotation.x = -(arm_l.rotation.x + fore_l.rotation.x) * 0.9
	if action == "attack" and weapon_type in ["bow", "crossbow"]:
		var p2 := _action_progress()
		# bow arm steady forward, draw arm pulls back then releases
		arm_l.rotation.x = -1.45
		fore_l.rotation.x = -0.1
		var pull := sin(minf(p2 / 0.6, 1.0) * PI * 0.5)
		var rel := 1.0 - smoothstep(0.62, 0.8, p2)
		arm_r.rotation.x = lerpf(arm_r_rest, -1.35 - 0.25 * pull, rel)
		fore_r.rotation.x = lerpf(fore_r_rest, -1.9 * pull, rel)
	# ---- cape / wing idle
	if rig.has("cape"):
		var cape: Node3D = rig["cape"]
		cape.rotation.x = -0.12 - move_amp * 0.25 + sin(t * 2.0) * 0.03 + sw * 0.04
	if rig.has("wings_l") and rig.has("wings_r"):
		var wl: Node3D = rig["wings_l"]; var wr: Node3D = rig["wings_r"]
		var flap := sin(t * 2.2) * 0.08 * (1.0 + move_amp)
		wl.rotation.z = 0.35 + flap
		wr.rotation.z = -0.35 - flap
	if rig.has("tail"):
		var tail: Node3D = rig["tail"]
		tail.rotation.y = sin(t * 2.5 + phase * 0.5) * 0.35


func _anim_spider(_delta: float) -> void:
	var body: Node3D = rig.get("body")
	if body == null:
		return
	var hunch := sin(t * 1.5) * 0.02
	body.position.y = float(base.get("body_y", 0.85)) + hunch + absf(sin(phase)) * 0.02 * move_amp
	body.rotation.x = 0.05 * move_amp + hunch * 0.3
	body.rotation.z = sin(phase) * 0.04 * move_amp
	var legs: Array = extra.get("legs", [])
	for L in legs:
		var j1: Node3D = L[0]; var j2: Node3D = L[1]
		var side: float = L[2]; var idx: float = L[3]
		var ph := phase * 1.0 + (idx * 1.6) + (side * 0.8) + (PI if int(idx) % 2 == 1 else 0.0)
		var swing := sin(ph) * move_amp
		var lift := maxf(0.0, cos(ph)) * move_amp
		j1.rotation.y = float(base.get("leg_yaw", 0.0)) + swing * 0.28 * side
		j1.rotation.z = (float(base.get("leg_spread", 0.8)) - lift * 0.35) * -side
		j2.rotation.z = (-0.9 + lift * 0.5) * -side
	var p := _action_progress()
	if p >= 0.0 and action == "attack":
		var lunge := sin(p * PI)
		body.position.z = 0.45 * lunge
		body.rotation.x += 0.25 * lunge
	else:
		body.position.z = 0.0


func _anim_quad(_delta: float) -> void:
	var body: Node3D = rig.get("body")
	if body == null:
		return
	body.position.y = float(base.get("body_y", 0.55)) + sin(t * 2.0) * 0.015 + absf(sin(phase)) * 0.02 * move_amp
	body.rotation.x = sin(phase * 2.0) * 0.03 * move_amp
	var legs: Array = extra.get("legs", [])
	for L in legs:
		var j: Node3D = L[0]; var idx: int = L[1]; var front: float = L[2]; var side: float = L[3]
		var ph := phase + (0.0 if side > 0 else PI) + (PI if front > 0 else 0.0)
		j.rotation.x = -sin(ph) * 0.55 * move_amp
	if rig.has("head"):
		var head: Node3D = rig["head"]
		head.rotation.x = sin(t * 1.4) * 0.06
	if rig.has("tail"):
		var tail: Node3D = rig["tail"]
		tail.rotation.y = sin(t * 3.0 + phase) * 0.4
	var p := _action_progress()
	if p >= 0.0 and action == "attack":
		body.position.z = sin(p * PI) * 0.35
		body.rotation.x = sin(p * PI) * 0.2


func _anim_worm(_delta: float) -> void:
	var segs: Array = extra.get("segments", [])
	var n := segs.size()
	var p := _action_progress()
	var lunge := sin(p * PI) * 0.5 if (p >= 0.0 and action == "attack") else 0.0
	for i in n:
		var seg: Node3D = segs[i]
		var f := float(i) / float(max(1, n - 1))
		var z := lerpf(-1.1, 1.1, f) + lunge * f
		var x := sin(t * 3.0 - f * 4.5) * 0.22 * (0.5 + 0.5 * sin(phase * 0.8 + f * 2.0)) * (0.4 + move_amp) + sin(t * 1.5 - f * 2.0) * 0.06
		seg.position = Vector3(x, 0.42 + sin(t * 3.0 - f * 4.5 + 1.2) * 0.05 * (0.4 + move_amp) + (1.0 - f) * 0.12, z)
		seg.rotation.y = cos(t * 3.0 - f * 4.5) * 0.35 * (0.4 + move_amp)
		seg.rotation.x = sin(p * PI) * 0.3 if p >= 0.0 else 0.0


func _anim_bird(_delta: float) -> void:
	var body: Node3D = rig.get("body")
	if body == null:
		return
	var flap_speed := 9.0 * (0.5 + move_amp)
	var flap := sin(t * flap_speed) * 0.65
	body.position.y = float(base.get("body_y", 1.6)) + sin(t * 2.0) * 0.12 + sin(phase) * 0.03 * move_amp
	body.rotation.x = 0.25 * move_amp
	if rig.has("wing_l"):
		(rig["wing_l"] as Node3D).rotation.z = 0.2 + flap
	if rig.has("wing_r"):
		(rig["wing_r"] as Node3D).rotation.z = -0.2 - flap
	if rig.has("tail"):
		(rig["tail"] as Node3D).rotation.x = sin(t * 3.0) * 0.1
	var p := _action_progress()
	if p >= 0.0 and action == "attack":
		body.rotation.x += sin(p * PI) * 0.5
		body.position.z = sin(p * PI) * 0.5
	else:
		body.position.z = 0.0
