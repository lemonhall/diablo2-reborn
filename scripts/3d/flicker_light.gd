class_name FlickerLight
extends OmniLight3D
## Torch / fire light with organic flicker.

var base_energy := 2.0
var phase := 0.0
var speed := 7.0


func _ready() -> void:
	phase = randf() * 10.0
	set_process(true)


func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	light_energy = base_energy * (0.84 + 0.11 * sin(t * speed + phase) + 0.07 * sin(t * speed * 2.3 + phase * 1.7) + 0.04 * sin(t * speed * 5.1 + phase))
