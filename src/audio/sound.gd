## The players of the music and the effects: main.gd adds one, calls after_step(world) after each step it runs and
## frame() every drawn frame, and that is all it knows of sound. It makes the effects at once (they are short) and
## the music a few milliseconds a frame (Music.Maker), the loop heard first first. A run without a screen makes no
## music (makes_music). The first key, click or touch lets a browser page sound (_input).
extends Node

const Music := preload("res://src/audio/music.gd")
const Sfx := preload("res://src/audio/sfx.gd")

const SFX_DB := -8.0 # the effects
const MUSIC_DB := -18.0 # the loops, well under the effects (a warning is heard over them)
const STING_DB := -13.0 # a sting: over the loops, still under the effects
const WORK_USEC := 3000 # the most of a frame spent making the music, until it is all made
const VOICES := 4 # how many of one effect may sound over one another

var music = Music.new()
var ears = Sfx.Ears.new()
var effects := {} # name -> AudioStreamPlayer
var players := {} # loop or sting name -> AudioStreamPlayer (none in a run without a screen)
var makers: Array = [] # Music.Maker still making, the next first
var due := {} # loops asked to start before their sample was made: they start once it is
var music_on := true
var web := false


## Whether the music is made and played: not in a run without a screen, which has no one to hear it.
static func makes_music(headless: bool) -> bool:
	return not headless


func _ready() -> void:
	web = OS.has_feature("web")
	for name in Sfx.SOUNDS:
		var p := AudioStreamPlayer.new()
		p.stream = Sfx.make(name)
		p.volume_db = SFX_DB
		p.max_polyphony = VOICES
		add_child(p)
		effects[name] = p
	if not makes_music(DisplayServer.get_name() == "headless"):
		return
	for name in Music.MAKE_ORDER:
		var p := AudioStreamPlayer.new()
		p.volume_db = -80.0 if Music.LOOPS.has(name) else STING_DB
		add_child(p)
		players[name] = p
		makers.append(Music.maker(name))
	for situation in Music.SOURCES:
		var src: String = Music.SOURCES[situation]
		if src.begins_with("res://") and not players.has(src):
			var p := AudioStreamPlayer.new()
			p.stream = load(src)
			p.volume_db = -80.0
			add_child(p)
			players[src] = p


## Any press is the first input a browser waits for before a page may sound.
func _input(event: InputEvent) -> void:
	if event.is_pressed() and (event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventJoypadButton):
		music.heard = true


## After each world step: its effects, each once, and its stings (when the music is on).
func after_step(w) -> void:
	var got: Dictionary = ears.listen(w)
	music.sounded(got.sounds)
	if not music.may_play(web):
		return
	for name in got.sounds:
		effects[name].play()
	for name in got.stings if music_on else []:
		var p: AudioStreamPlayer = players.get(name)
		if p != null and p.stream != null:
			p.play()


## Every drawn frame: a little more of the music made, then each loop turned to what the situation asks for.
## w: the world (null before one); in_menu: the inn's screens are up; on: the setting that keeps the music.
func frame(delta: float, w, in_menu: bool, on: bool) -> void:
	music_on = on
	if players.is_empty():
		return
	if not makers.is_empty() and makers[0].work(Time.get_ticks_usec() + WORK_USEC):
		var made = makers.pop_front()
		players[made.name].stream = made.stream
		if due.has(made.name):
			due.erase(made.name)
			if music.playing == made.name or Music.TIGHT.get(music.playing, "") == made.name:
				players[made.name].play()
	var started: Array = music.frame(delta, Music.situation(w, in_menu), Music.life(w), on)
	if not music.may_play(web):
		return
	for name in started:
		var p: AudioStreamPlayer = players[name]
		if p.stream == null:
			due[name] = true
		else:
			p.play()
	for name in players:
		if Music.STINGS.has(name):
			continue
		var p: AudioStreamPlayer = players[name]
		p.volume_db = MUSIC_DB + linear_to_db(maxf(music.gain(name), 0.0001))
		if music.heard_of(name) <= 0.0 and p.playing and not started.has(name):
			p.stop()
