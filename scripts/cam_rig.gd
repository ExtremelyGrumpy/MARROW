class_name PitCam
extends Node3D
## Fixed angled WC3-style camera. Gently drifts toward the player,
## shakes on big hits, and slowly orbits while nobody is fighting.

var target: Node3D = null
var cam: Camera3D = null

const OFFSET := Vector3(0, 25.0, 13.0)
const LOOK := Vector3(0, 0.4, 0.9)

var _shake := 0.0
var _t := 0.0

func setup() -> void:
	cam = Camera3D.new()
	cam.fov = 45.0
	add_child(cam)
	cam.position = OFFSET
	cam.current = true
	Events.shake.connect(add_shake)

func add_shake(amount: float) -> void:
	_shake = minf(1.2, _shake + amount)

func _process(delta: float) -> void:
	_t += delta
	_shake = maxf(0.0, _shake - delta * 1.8)
	if target != null and is_instance_valid(target):
		rotation.y = lerp_angle(rotation.y, 0.0, minf(1.0, delta * 3.0))
		var p := target.global_position
		var look := LOOK + Vector3(p.x, 0, p.z) * 0.22
		cam.position = OFFSET
		cam.look_at(look, Vector3.UP)
	else:
		rotation.y += delta * 0.07
		cam.position = OFFSET
		cam.look_at(LOOK, Vector3.UP)
	if _shake > 0.0:
		cam.position += Vector3(randf_range(-1, 1), randf_range(-0.4, 0.4), randf_range(-1, 1)) * 0.28 * _shake
