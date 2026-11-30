class_name PitCrowd
extends Node3D
## The captors in their stands. They bob harder as the Roar builds
## and leap when someone dies interestingly.

var _seats: Array = []  # {node, base_y, phase}
var _base := 0.2
var _excite := 0.0
var _t := 0.0

func build() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	var mat_a := StandardMaterial3D.new()
	mat_a.albedo_color = Color(0.16, 0.13, 0.11)
	var mat_b := StandardMaterial3D.new()
	mat_b.albedo_color = Color(0.28, 0.20, 0.14)
	var mat_c := StandardMaterial3D.new()
	mat_c.albedo_color = Color(0.10, 0.09, 0.09)
	var mats := [mat_a, mat_b, mat_c]
	for tier in 3:
		var r := 19.0 + tier * 1.7
		var y := 3.0 + tier * 1.5
		for i in 30:
			var ang := rng.randf() * TAU
			var n := Node3D.new()
			add_child(n)
			var mesh := MeshInstance3D.new()
			var cm := CapsuleMesh.new()
			var h := rng.randf_range(1.0, 1.4)
			cm.radius = 0.22
			cm.height = h
			mesh.mesh = cm
			mesh.material_override = mats[rng.randi() % 3]
			n.add_child(mesh)
			mesh.position.y = h * 0.5
			var rr := r + rng.randf_range(-0.4, 0.4)
			n.position = Vector3(sin(ang) * rr, y, cos(ang) * rr)
			_seats.append({"node": n, "base_y": y, "phase": rng.randf() * TAU})

func pulse(x: float) -> void:
	_excite = minf(1.6, _excite + x)

func random_stand_pos() -> Vector3:
	if _seats.is_empty():
		return Vector3(0, 3, 19)
	var s: Dictionary = _seats[randi() % _seats.size()]
	var n: Node3D = s["node"]
	return n.global_position + Vector3(0, 1.2, 0)

func set_base(x: float) -> void:
	_base = x

func _process(delta: float) -> void:
	_t += delta
	_excite = maxf(0.0, _excite - delta * 0.5)
	var level := clampf(_base + _excite, 0.0, 1.7)
	for s in _seats:
		var n: Node3D = s["node"]
		var speed := 2.0 + 4.0 * level
		var bob := absf(sin(_t * speed + float(s["phase"])))
		n.position.y = float(s["base_y"]) + bob * 0.14 * (0.3 + level)
