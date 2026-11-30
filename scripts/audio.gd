extends Node
## Sound playback for the generated WAVs in res://assets/sfx.
## All files are optional: missing ones are simply skipped.

var streams := {}
var pool: Array = []
var ambient: AudioStreamPlayer = null
var crowd: AudioStreamPlayer = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var names := ["swing", "hit", "coin", "marrow", "die", "hurt", "cast", "roar",
		"horn", "boss_roar", "click", "potion", "bomb", "round", "victory",
		"death", "build"]
	for n in names:
		var path := "res://assets/sfx/%s.wav" % n
		if ResourceLoader.exists(path):
			streams[n] = load(path)
	for i in 12:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(p)
		pool.append(p)
	ambient = _make_loop("ambient", -16.0)
	crowd = _make_loop("crowd", -60.0)

func _make_loop(n: String, vol: float) -> AudioStreamPlayer:
	var path := "res://assets/sfx/%s.wav" % n
	if not ResourceLoader.exists(path):
		return null
	var s: AudioStreamWAV = load(path)
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = int(s.data.size() / 2.0)  # 16-bit mono frames
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = vol
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(p)
	p.play()
	return p

func play(n: String, vol_db := 0.0, pitch := 1.0, jitter := 0.05) -> void:
	if not streams.has(n):
		return
	for p in pool:
		if not p.playing:
			p.stream = streams[n]
			p.volume_db = vol_db
			p.pitch_scale = pitch * randf_range(1.0 - jitter, 1.0 + jitter)
			p.play()
			return

func play_at(n: String, pos: Vector3, vol_db := 0.0) -> void:
	if not streams.has(n):
		return
	var scene := get_tree().current_scene
	if scene == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = streams[n]
	p.volume_db = vol_db
	p.unit_size = 14.0
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	scene.add_child(p)
	p.global_position = pos
	p.play()
	p.finished.connect(p.queue_free)

## 0..1 — the murmur of the stands rises with the Roar meter.
func set_crowd(level: float) -> void:
	if crowd:
		crowd.volume_db = lerpf(-60.0, -8.0, clampf(level, 0.0, 1.0))
