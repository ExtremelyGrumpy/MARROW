class_name PitWorld
extends Node3D
## Builds the Marrow Pit: floor, glowing veins, the dragon's rib canopy,
## the wall with gates, captor stands, spine, braziers, lighting.

var root: Node3D = null
var cam: PitCam = null
var crowd: PitCrowd = null
var gates: Array = []
var mine_spots: Array = []
var flickers: Array = []  # OmniLight3D

var _bone_mat := StandardMaterial3D.new()
var _ash_mat := StandardMaterial3D.new()
var _rust_mat := StandardMaterial3D.new()
var _dark_mat := StandardMaterial3D.new()
var _vein_mat := StandardMaterial3D.new()

func build() -> Dictionary:
	_mats()
	_build_environment()
	_build_floor()
	_build_veins()
	_build_wall_and_gates()
	_build_ribs()
	_build_stands()
	_build_spine()
	_build_braziers()
	_build_center()
	_build_ground_body()
	crowd = PitCrowd.new()
	add_child(crowd)
	crowd.build()
	cam = PitCam.new()
	add_child(cam)
	cam.setup()
	root = Node3D.new()
	root.name = "Units"
	add_child(root)
	gates = [Vector3(0, 0, 16.4), Vector3(16.4, 0, 0), Vector3(0, 0, -16.4), Vector3(-16.4, 0, 0)]
	mine_spots = [Vector3(10.5, 0, 10.5), Vector3(-10.5, 0, 10.5), Vector3(10.5, 0, -10.5), Vector3(-10.5, 0, -10.5)]
	return {"flickers": flickers}

func _mats() -> void:
	_bone_mat.albedo_color = Color(0.85, 0.80, 0.70)
	_bone_mat.roughness = 0.85
	_ash_mat.albedo_color = Color(0.42, 0.39, 0.36)
	_ash_mat.roughness = 0.95
	_rust_mat.albedo_color = Color(0.45, 0.25, 0.15)
	_rust_mat.roughness = 0.9
	_dark_mat.albedo_color = Color(0.14, 0.11, 0.09)
	_dark_mat.roughness = 1.0
	_vein_mat.albedo_color = Color(0.35, 0.15, 0.03)
	_vein_mat.emission_enabled = true
	_vein_mat.emission = Color(1.0, 0.5, 0.1)
	_vein_mat.emission_energy_multiplier = 1.1

func _mesh(parent: Node3D, mesh: Mesh, mat: StandardMaterial3D, pos: Vector3, yaw := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	parent.add_child(mi)
	mi.position = pos
	mi.rotation.y = yaw
	return mi

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.045, 0.035, 0.028)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.25, 0.18, 0.12)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_bloom = 0.05
	env.fog_enabled = true
	env.fog_light_color = Color(0.10, 0.07, 0.05)
	env.fog_density = 0.012
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(0.55, 0.55, 0.65)
	sun.light_energy = 0.35
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)
	sun.rotation_degrees = Vector3(-52, 145, 0)

func _build_floor() -> void:
	var outer := CylinderMesh.new()
	outer.top_radius = 25.0
	outer.bottom_radius = 25.0
	outer.height = 0.2
	_mesh(self, outer, _dark_mat, Vector3(0, -0.11, 0))
	var pit := CylinderMesh.new()
	pit.top_radius = 17.5
	pit.bottom_radius = 17.5
	pit.height = 0.2
	_mesh(self, pit, _ash_mat, Vector3(0, -0.08, 0))
	var inner := CylinderMesh.new()
	inner.top_radius = 16.2
	inner.bottom_radius = 16.2
	inner.height = 0.1
	_mesh(self, inner, _rust_mat, Vector3(0, -0.02, 0))

func _build_veins() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7  # deterministic pit
	var seg := BoxMesh.new()
	seg.size = Vector3(1, 0.03, 1)
	for v in 12:
		var p := Vector2(rng.randf_range(-13, 13), rng.randf_range(-13, 13))
		var ang := rng.randf() * TAU
		for s in rng.randi_range(4, 8):
			var next_ang := ang + rng.randf_range(-0.9, 0.9)
			var step := rng.randf_range(1.6, 3.4)
			var np := p + Vector2(cos(next_ang), sin(next_ang)) * step
			if np.length() > 14.0:
				break
			var len := p.distance_to(np)
			var m := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(len, 0.03, rng.randf_range(0.14, 0.3))
			m.mesh = bm
			m.material_override = _vein_mat
			add_child(m)
			var mid := (p + np) * 0.5
			m.position = Vector3(mid.x, 0.005, mid.y)
			m.rotation.y = -atan2(np.y - p.y, np.x - p.x)
			p = np
			ang = next_ang
	for i in 5:
		var a := rng.randf() * TAU
		var r := rng.randf_range(4.0, 13.0)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.55, 0.15)
		l.omni_range = 9.0
		l.light_energy = 1.1
		l.position = Vector3(cos(a) * r, 1.4, sin(a) * r)
		add_child(l)
		flickers.append(l)

func _build_wall_and_gates() -> void:
	var gate_angles := [0.0, PI * 0.5, PI, PI * 1.5]
	for i in 40:
		var ang := TAU * i / 40.0
		var near_gate := false
		for ga in gate_angles:
			if absf(angle_difference(ang, ga)) < 0.24:
				near_gate = true
		if near_gate:
			continue
		var h := 2.6 + fmod(float(i) * 0.37, 1.0)
		var bm := BoxMesh.new()
		bm.size = Vector3(2.5, h, 0.9)
		var mat := _ash_mat if i % 3 != 0 else _rust_mat
		var mi := _mesh(self, bm, mat, Vector3(sin(ang) * 16.8, h * 0.5, cos(ang) * 16.8), ang + PI * 0.5)
		mi.rotation.z = randf_range(-0.02, 0.02)
	for ga in gate_angles:
		var dir := Vector3(sin(ga), 0, cos(ga))
		var side := Vector3(cos(ga), 0, -sin(ga))
		var center := dir * 16.8
		var pillar_mesh := BoxMesh.new()
		pillar_mesh.size = Vector3(0.9, 3.6, 0.9)
		_mesh(self, pillar_mesh, _bone_mat, center + side * 2.3 + Vector3(0, 1.8, 0), ga)
		_mesh(self, pillar_mesh, _bone_mat, center - side * 2.3 + Vector3(0, 1.8, 0), ga)
		var lintel := BoxMesh.new()
		lintel.size = Vector3(5.6, 0.7, 1.0)
		_mesh(self, lintel, _bone_mat, center + Vector3(0, 3.9, 0), ga + PI * 0.5)
		# marrow lantern over the gate
		var lantern := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.22
		sm.height = 0.44
		lantern.mesh = sm
		lantern.material_override = _vein_mat
		lantern.position = center + Vector3(0, 3.2, 0)
		add_child(lantern)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.55, 0.15)
		l.omni_range = 7.0
		l.light_energy = 1.0
		l.position = center + Vector3(0, 3.0, 0)
		add_child(l)
		flickers.append(l)

func _build_ribs() -> void:
	# Each rib is an arc from wall to wall over the pit, like a ribcage roof.
	# Ribs on the camera's side are skipped so the canopy frames, not blocks.
	for i in 8:
		var base_ang := TAU * i / 8.0 + 0.2
		if absf(angle_difference(base_ang, 0.0)) < 0.9:
			continue
		var sweep := deg_to_rad(randf_range(95.0, 130.0))
		var height := randf_range(13.0, 16.0)
		var dip := randf_range(8.0, 10.0)
		var steps := 16
		var prev := Vector3.ZERO
		for s in steps + 1:
			var f := float(s) / steps
			var ang := base_ang - sweep * 0.5 + sweep * f
			var r := 17.8 - dip * pow(sin(PI * f), 0.85)
			var y := pow(sin(PI * f), 1.15) * height
			var p := Vector3(sin(ang) * r, y, cos(ang) * r)
			if s > 0:
				var seg_len := prev.distance_to(p)
				var cm := CylinderMesh.new()
				var thick := lerpf(0.55, 0.3, f)
				cm.top_radius = thick * 0.85
				cm.bottom_radius = thick
				cm.height = seg_len
				cm.radial_segments = 7
				var mi := MeshInstance3D.new()
				mi.mesh = cm
				mi.material_override = _bone_mat
				add_child(mi)
				var mid := (prev + p) * 0.5
				mi.position = mid
				mi.look_at(p, Vector3.UP)
				mi.rotate_object_local(Vector3.RIGHT, PI * 0.5)
				mi.rotation.y += randf_range(-0.04, 0.04)
			prev = p
	# vertebrae hanging from the two biggest ribs
	for i in 5:
		var vs := SphereMesh.new()
		vs.radius = 0.9 - i * 0.1
		vs.height = 1.8 - i * 0.2
		var mi := _mesh(self, vs, _bone_mat, Vector3(0, 13.0 - i * 0.9, -6.0 - i * 3.0))
		mi.scale = Vector3(1.0, 0.8, 1.0)

func _build_stands() -> void:
	var seg_mat := _dark_mat
	for tier in 3:
		var r := 19.0 + tier * 1.7
		var y := 2.0 + tier * 1.5
		for i in 36:
			var ang := TAU * i / 36.0
			var bm := BoxMesh.new()
			bm.size = Vector3(2.9, 1.4, 1.9)
			_mesh(self, bm, seg_mat, Vector3(sin(ang) * r, y, cos(ang) * r), ang + PI * 0.5)

func _build_spine() -> void:
	# The dragon's severed tail, curled against the far wall.
	var tail := [
		Vector3(0, 1.2, -21.5), Vector3(2.5, 2.0, -20.5), Vector3(5.0, 2.6, -18.0),
		Vector3(6.0, 3.0, -14.5), Vector3(4.5, 3.2, -11.5), Vector3(1.5, 3.0, -10.5),
	]
	for i in tail.size():
		var p: Vector3 = tail[i]
		var vs := SphereMesh.new()
		var rad := 1.6 - i * 0.18
		vs.radius = rad
		vs.height = rad * 2.0
		_mesh(self, vs, _bone_mat, p)
		var spike := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 0.3 - i * 0.03
		cm.height = 1.4
		spike.mesh = cm
		spike.material_override = _bone_mat
		spike.position = p + Vector3(0, rad + 0.5, 0)
		add_child(spike)

func _build_braziers() -> void:
	for ga in [PI * 0.25, PI * 0.75, PI * 1.25, PI * 1.75]:
		var dir := Vector3(sin(ga), 0, cos(ga))
		var pos := dir * 15.4
		var bowl := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.55
		cm.bottom_radius = 0.3
		cm.height = 1.1
		bowl.mesh = cm
		bowl.material_override = _dark_mat
		add_child(bowl)
		bowl.position = pos + Vector3(0, 0.55, 0)
		var fire := CPUParticles3D.new()
		fire.amount = 14
		fire.lifetime = 0.7
		fire.direction = Vector3.UP
		fire.spread = 12.0
		fire.gravity = Vector3(0, 3.0, 0)
		fire.initial_velocity_min = 1.2
		fire.initial_velocity_max = 2.4
		fire.scale_amount_min = 0.14
		fire.scale_amount_max = 0.3
		fire.color = Color(1.0, 0.55, 0.12, 0.9)
		var qm := QuadMesh.new()
		qm.size = Vector2.ONE
		var fmat := StandardMaterial3D.new()
		fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fmat.vertex_color_use_as_albedo = true
		fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		qm.material = fmat
		fire.mesh = qm
		add_child(fire)
		fire.position = pos + Vector3(0, 1.25, 0)
		fire.emitting = true
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.6, 0.2)
		l.omni_range = 8.0
		l.light_energy = 1.3
		l.position = pos + Vector3(0, 1.8, 0)
		add_child(l)
		flickers.append(l)

func _build_center() -> void:
	var pool := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 2.0
	cm.bottom_radius = 2.0
	cm.height = 0.06
	pool.mesh = cm
	var pool_mat := StandardMaterial3D.new()
	pool_mat.albedo_color = Color(0.35, 0.15, 0.03)
	pool_mat.emission_enabled = true
	pool_mat.emission = Color(1.0, 0.5, 0.1)
	pool_mat.emission_energy_multiplier = 0.55
	pool.material_override = pool_mat
	add_child(pool)
	pool.position = Vector3(0, 0.015, 0)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 2.5
	tm.outer_radius = 3.0
	ring.mesh = tm
	ring.material_override = _bone_mat
	add_child(ring)
	ring.position = Vector3(0, 0.08, 0)
	for i in 5:
		var ang := TAU * i / 5.0 + 0.4
		var spike := MeshInstance3D.new()
		var sm := CylinderMesh.new()
		sm.top_radius = 0.0
		sm.bottom_radius = 0.18
		sm.height = 1.5
		spike.mesh = sm
		spike.material_override = _bone_mat
		add_child(spike)
		spike.position = Vector3(sin(ang) * 4.6, 0.75, cos(ang) * 4.6)
		spike.rotation.z = randf_range(-0.25, 0.25)

func _build_ground_body() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(44, 1.0, 44)
	cs.shape = shape
	body.add_child(cs)
	add_child(body)
	body.position = Vector3(0, -0.5, 0)
