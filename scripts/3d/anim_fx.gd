class_name AnimFX
extends Node3D
## Generic animator for props: spin / bob / pulse children (portals, waypoints, orbs).

var spin_speed := 0.0
var bob_amp := 0.0
var bob_speed := 1.5
var pulse_light_energy := 0.0
var pulse_light_speed := 2.0
var pulse_scale := 0.0
var pulse_speed := 2.5
var _base_y := 0.0
var _base_scale := 1.0
var _phase := 0.0
var _lights: Array = []
var _light_base: Array = []
var _pulse_nodes: Array = []


func _ready() -> void:
	_base_y = position.y
	_base_scale = scale.x
	_phase = randf() * 10.0
	for c in get_children():
		if c is Light3D:
			_lights.append(c)
			_light_base.append(c.light_energy)
		if c.has_meta("pulse"):
			_pulse_nodes.append(c)


func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	if spin_speed != 0.0:
		rotate_y(spin_speed * delta)
	if bob_amp != 0.0:
		position.y = _base_y + sin(t * bob_speed + _phase) * bob_amp
	for i in _lights.size():
		var l = _lights[i]
		if is_instance_valid(l):
			l.light_energy = float(_light_base[i]) * (0.8 + 0.2 * sin(t * pulse_light_speed + _phase))
	for n in _pulse_nodes:
		if is_instance_valid(n) and pulse_scale != 0.0:
			n.scale = Vector3.ONE * (1.0 + sin(t * pulse_speed + _phase) * pulse_scale)
