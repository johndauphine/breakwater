extends Node
## The web build uses Godot's low-latency sample path. Exterior reflections
## and stereo early returns are part of the recordings, not runtime effects.

const BANK := {
	"shot": preload("res://sound/shot.wav"),
	"enemy": preload("res://sound/enemy.wav"),
	"impact": preload("res://sound/impact.wav"),
	"chip": preload("res://sound/chip.wav"),
	"damage": preload("res://sound/damage.wav"),
	"hit": preload("res://sound/hit.wav"),
	"step": preload("res://sound/step.wav"),
	"grit": preload("res://sound/grit.wav"),
	"heel": preload("res://sound/heel.wav"),
	"jump": preload("res://sound/jump.wav"),
	"land": preload("res://sound/land.wav"),
	"out": preload("res://sound/out.wav"),
	"in": preload("res://sound/in.wav"),
	"bolt": preload("res://sound/bolt.wav"),
	"confirm": preload("res://sound/confirm.wav"),
	"win": preload("res://sound/win.wav"),
	"loss": preload("res://sound/loss.wav"),
	"title": preload("res://sound/title.wav"),
	"coast": preload("res://sound/coast.wav")
}
const LEVEL := {
	"shot": -9.2, "enemy": -8.1, "impact": -12.0, "chip": -12.8,
	"damage": -9.1, "hit": -12.4, "step": -16.7, "grit": -16.7,
	"heel": -16.7, "jump": -17., "land": -12.2, "out": -13.2,
	"in": -11.9, "bolt": -10.4, "confirm": -16.1,
	"win": -10.8, "loss": -10.5, "title": -13.1, "coast": -17.2
}
const TUNING := {
	"shot": .032, "enemy": .087, "impact": .16, "chip": .14,
	"step": .069, "grit": .071, "heel": .063, "damage": .073,
	"land": .056, "jump": .041, "out": .025, "in": .022, "bolt": .014
}

var _sea := AudioStreamPlayer.new()
var _score := AudioStreamPlayer.new()
var _beds: Array[AudioStreamPlayer] = []
var _world: Array[AudioStreamPlayer3D] = []
var _bed_id := 0
var _world_id := 0
var _step_id := 0
var _rng := RandomNumberGenerator.new()
var _unlocked := not OS.has_feature("web")
var _title_pending := false
var _ambient_enabled := false
var _wash: Tween

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_sea.stream = BANK.coast
	_score.volume_db = LEVEL.title
	add_child(_sea)
	add_child(_score)
	for i in 18:
		var local := AudioStreamPlayer.new()
		_beds.append(local)
		add_child(local)
	for i in 22:
		var spatial := AudioStreamPlayer3D.new()
		spatial.max_distance = 82.
		spatial.unit_size = 10.
		spatial.max_db = -7.
		spatial.top_level = true
		_world.append(spatial)
		add_child(spatial)
	set_process_input(not _unlocked)

func _input(event: InputEvent) -> void:
	if not _unlocked and event.is_pressed() and (event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventJoypadButton):
		_unlock()

func _unlock() -> void:
	_unlocked = true
	set_process_input(false)
	if _title_pending:
		_title_pending = false
		play("title")
	if _ambient_enabled and not _sea.playing:
		ambient(true)

func ambient(enabled: bool) -> void:
	_ambient_enabled = enabled
	if not _unlocked:
		return
	if _wash and _wash.is_valid():
		_wash.kill()
	_wash = create_tween()
	if enabled:
		if not _sea.playing:
			_sea.volume_db = -60.
			_sea.play()
		_wash.tween_property(_sea,"volume_db",LEVEL.coast,.54)
		if _score.playing and _score.stream == BANK.title:
			_score.volume_db = -18.5
	else:
		_wash.tween_property(_sea,"volume_db",-55.,.25)
		_wash.tween_callback(_sea.stop)

func play(cue: String, at: Vector3 = Vector3.ZERO) -> void:
	if not BANK.has(cue):
		return
	if not _unlocked:
		if cue == "title":
			_title_pending = true
			return
		# A UI button may consume the first input before this node sees it.
		_unlock()
	if cue == "step":
		_step_id = (_step_id + _rng.randi_range(1,2))%3
		cue = ["step","grit","heel"][_step_id]
	elif cue == "impact" and _rng.randf()<.28:
		cue = "chip"
	var variance: float = TUNING.get(cue, 0.)
	var pitch := _rng.randf_range(1.-variance,1.+variance)
	var db: float = LEVEL[cue]
	if at != Vector3.ZERO:
		var source := _world[_world_id]
		_world_id = (_world_id + 1) % _world.size()
		source.stop()
		source.global_position = at
		source.stream = BANK[cue]
		source.volume_db = db
		source.pitch_scale = pitch
		source.play()
		return
	var player: AudioStreamPlayer
	if cue in ["title","win","loss"]:
		player = _score
		if cue == "title" and _ambient_enabled:
			db = -18.5
	else:
		player = _beds[_bed_id]
		_bed_id = (_bed_id+1)%_beds.size()
	player.stop()
	player.stream = BANK[cue]
	player.volume_db = db
	player.pitch_scale = pitch
	player.play()
func _exit_tree() -> void:
	if _wash and _wash.is_valid():
		_wash.kill()
	_score.stop()
	_sea.stop()
	for voice in _beds:
		voice.stop()
	for voice in _world:
		voice.stop()
