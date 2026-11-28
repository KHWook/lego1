## Scenes for the sound (stage 7): the situation picks its loop in one place, a change waits for the beat, the dense
## layer comes in below 30% of his life, the music steps back for a boss and for a boss's or an elite's warning and is
## quieter than the effects, an effect sounds once a step however often it happened, each gear and spirit has its
## own, listening leaves the world as it was (the replay and the golden), and the samples: the same each time, the
## same made a little at a time, not clipped, a loop running from its end into its start. The game's loops are made
## only SHORT pulses long here (short()), so that verify stays quick; tools/sound_wav.gd makes them whole.
extends RefCounted

const World := preload("res://src/sim/world.gd")
const Enemy := preload("res://src/sim/enemy.gd")
const Build := preload("res://src/sim/build.gd")
const Bot := preload("res://src/bot.gd")
const Profile := preload("res://src/sim/profile.gd")
const Replay := preload("res://tools/replay_test.gd")
const Music := preload("res://src/audio/music.gd")
const Sfx := preload("res://src/audio/sfx.gd")
const Sound := preload("res://src/audio/sound.gd")
const Synth := preload("res://src/audio/synth.gd")

const FRAME := 1.0 / 60.0
const SHORT := 12 # pulses of a game loop made here: one 굿거리 or 자진모리 cycle

static var _shorts := {} # loop -> its short sample, made once for all the scenes
static var _effects := {} # effect -> its sample


static func scenes() -> Array:
	return [_situations, _sources, _beat, _tight, _duck, _louder, _once, _gear, _spirits, _warns, _ticks, _laugh, _stings,
		_names, _unmoved, _setting, _same, _pieces, _seam, _clip, _instruments, _tuned, _underworld]


static func run() -> Array:
	var out := []
	for scene in scenes():
		out.append_array(scene.call())
	return out


## A loop's row cut to its first SHORT pulses, as a loop of its own.
static func short(name: String) -> Dictionary:
	var r: Dictionary = Music.row(name).duplicate(true)
	r.pulses = mini(r.pulses, SHORT)
	return r


static func _short(name: String) -> AudioStreamWAV:
	if not _shorts.has(name):
		_shorts[name] = _make(name, short(name))
	return _shorts[name]


static func _effect(name: String) -> AudioStreamWAV:
	if not _effects.has(name):
		_effects[name] = Sfx.make(name)
	return _effects[name]


## What a sample measures: samples, peak, RMS (dB), its last and first values, the biggest step between two inside.
static func level(stream: AudioStreamWAV) -> Dictionary:
	var d: PackedByteArray = stream.data # once: the property hands back a copy each time it is read
	var n: int = d.size() / 2
	var peak := 0.0
	var sum := 0.0
	var step := 0.0
	var was := 0.0
	for i in n:
		var v: float = d.decode_s16(i * 2) / 32767.0
		peak = maxf(peak, absf(v))
		sum += v * v
		if i > 0:
			step = maxf(step, absf(v - was))
		was = v
	return { "samples": n, "peak": peak, "rms_db": linear_to_db(sqrt(sum / maxi(n, 1))),
		"first": d.decode_s16(0) / 32767.0, "last": was, "biggest_step": step }


static func _make(name: String, row: Dictionary = {}) -> AudioStreamWAV:
	var m = Music.maker(name, row)
	m.work(-1)
	return m.stream


static func _world(build := "검객") -> World:
	var w := World.new(1, Build.parse(build).build)
	w.enemies = []
	w.events = []
	return w


## Plays frames of the music for secs; returns every loop started, with the clock (s) it started at.
static func _play(m, secs: float, situation: String, life := 1.0, from := 0.0) -> Array:
	var out := []
	var t := from
	while t < from + secs - 0.0001:
		t += FRAME
		for name in m.frame(FRAME, situation, life, true):
			out.append([name, t])
	return out


# --- The music ---------------------------------------------------------------------------------------------------

static func _situations() -> Array:
	var out := []
	var w := _world()
	if Music.situation(w, true) != "inn" or Music.situation(null, false) != "inn":
		out.append("the inn's screens play the inn's music")
	if Music.situation(w, false) != "early":
		out.append("the first segment plays the early music, not %s" % Music.situation(w, false))
	w.segment = 3
	if Music.situation(w, false) != "deep":
		out.append("segment 4 (depth %d) plays the deep music, not %s" % [w.segs()[3].depth, Music.situation(w, false)])
	var b := Enemy.new(w.player.pos + Vector2(100, 0), 1, "dokkaebi")
	b.boss = true
	w.enemies.append(b)
	if Music.situation(w, false) != "boss":
		out.append("a boss on the field plays the boss music")
	b.dead = true
	if Music.situation(w, false) != "deep":
		out.append("a fallen boss's music stops with him")
	w.phase = "won"
	if Music.situation(w, false) != "ending":
		out.append("an ending plays no loop (its sting is heard)")
	return out


## Every situation's source is a loop that is made, a recording's path, or quiet; the stage 6 names are there.
static func _sources() -> Array:
	var out := []
	for s in ["inn", "early", "deep", "boss", "underworld", "choice", "ending"]:
		if not Music.SOURCES.has(s):
			out.append("no source for the situation %s" % s)
	for s in Music.SOURCES:
		var src: String = Music.SOURCES[s]
		if src != "" and not Music.LOOPS.has(src) and not src.begins_with("res://"):
			out.append("%s's source %s is no loop" % [s, src])
		if Music.LOOPS.has(src) and not Music.MAKE_ORDER.has(src):
			out.append("%s's loop %s is never made" % [s, src])
	for loop in Music.TIGHT:
		var t: String = Music.TIGHT[loop]
		if Music.length(t) != Music.length(loop) or Music.beat_time(t) != Music.beat_time(loop):
			out.append("the dense layer %s is not as long as %s, or not on its beat" % [t, loop])
	for name in Music.LOOPS.keys() + Music.STINGS.keys():
		if not Music.MAKE_ORDER.has(name):
			out.append("%s is never made" % name)
	return out


## A change of situation comes in on the playing loop's next beat, not at once.
static func _beat() -> Array:
	var out := []
	var m = Music.new()
	var first := _play(m, 0.1, "inn")
	if first.is_empty() or first[0][0] != "inn" or first[0][1] > FRAME + 0.0001:
		out.append("nothing playing: the inn's loop starts at once (%s)" % [first])
	var b: float = Music.beat_time("inn")
	_play(m, 0.3, "inn", 1.0, 0.1) # 0.4 s in: 0.43 s before its next beat
	var next := _play(m, 1.0, "early", 1.0, 0.4)
	if next.is_empty() or next[0][0] != "early":
		out.append("the early loop never came in (%s)" % [next])
	elif absf(next[0][1] - (first[0][1] + b)) > FRAME * 1.5:
		out.append("the early loop came in at %.3f s, not on the inn's next beat at %.3f s" % [next[0][1], first[0][1] + b])
	if next.size() < 2 or next[1][0] != Music.TIGHT.early:
		out.append("the early loop's dense layer does not start with it, in step (%s)" % [next])
	_play(m, 2.0, "early", 1.0, 1.4)
	if m.levels.inn > 0.0 or m.levels.early < 1.0:
		out.append("the inn's loop has not gone, or the early one not come, after 2 s (%.2f, %.2f)" % [m.levels.inn, m.levels.early])
	var back := _play(m, 0.05, "early", 1.0, 3.4)
	if not back.is_empty():
		out.append("the same situation starts its loop again (%s)" % [back])
	var off = Music.new()
	_play(off, 0.5, "inn")
	off.frame(FRAME, "inn", 1.0, false)
	for i in 120:
		off.frame(FRAME, "inn", 1.0, false)
	if off.gain("inn") > 0.0:
		out.append("the music setting off leaves the loop sounding")
	return out


## The dense 장구 layer comes in below 30% of his life, over the fight's loops only.
static func _tight() -> Array:
	var out := []
	for life in [0.31, 0.3, 0.29, 0.1]:
		var m = Music.new()
		_play(m, 2.0, "early", life)
		var want := 1.0 if life < Music.TIGHT_BELOW else 0.0
		if absf(m.gain(Music.TIGHT.early) - want) > 0.001:
			out.append("at %d%% of his life the dense layer is %.2f, not %.0f" % [roundi(life * 100), m.gain(Music.TIGHT.early), want])
	var inn = Music.new()
	_play(inn, 2.0, "inn", 0.1)
	if inn.tight > 0.0:
		out.append("the inn's loop takes a dense layer")
	var w := _world()
	w.player.hp = 1
	w.player.max_hp = 5
	if absf(Music.life(w) - 0.2) > 0.0001:
		out.append("his life share reads %.2f, not 0.2" % Music.life(w))
	return out


## A boss's coming and a boss's or elite's warning make the music step back by more than 10 dB, and it comes back.
static func _duck() -> Array:
	var out := []
	var m = Music.new()
	_play(m, 1.0, "boss")
	var full: float = m.gain("boss")
	for s in Music.DUCKS:
		m.sounded([s])
		m.frame(FRAME, "boss", 1.0, true)
		if linear_to_db(m.gain("boss")) > linear_to_db(full) - 10.0:
			out.append("the music steps back only %.1f dB for %s" % [linear_to_db(full) - linear_to_db(m.gain("boss")), s])
		_play(m, Music.DUCK_TIME, "boss")
		if m.gain("boss") < full - 0.001:
			out.append("the music is not back %.1f s after %s" % [Music.DUCK_TIME, s])
	m.sounded(["hit", "kill", "telegraph"])
	m.frame(FRAME, "boss", 1.0, true)
	if m.gain("boss") < full - 0.001:
		out.append("the music steps back for a plain hit or a small yokai's warning")
	return out


## The loudest of the music (loops at MUSIC_DB, stings at STING_DB) is quieter than the warnings at SFX_DB.
static func _louder() -> Array:
	var out := []
	if not (Sound.MUSIC_DB < Sound.STING_DB and Sound.STING_DB < Sound.SFX_DB):
		out.append("the music is not under the stings, or the stings not under the effects")
	var quiet := INF
	for s in Music.DUCKS:
		quiet = minf(quiet, level(_effect(s)).peak)
	var loudest := 0.0
	var loud_name := ""
	for name in Music.LOOPS:
		var p: float = level(_short(name)).peak
		if p > loudest:
			loudest = p
			loud_name = name
	var music_db := linear_to_db(loudest) + Sound.MUSIC_DB
	var warn_db := linear_to_db(quiet) + Sound.SFX_DB
	if music_db >= warn_db:
		out.append("the loudest loop (%s, %.1f dB) is not under the quietest warning (%.1f dB)" % [loud_name, music_db, warn_db])
	return out


# --- The effects ---------------------------------------------------------------------------------------------------

## The same effect many times in one step is one effect.
static func _once() -> Array:
	var out := []
	var w := _world()
	var ears = Sfx.Ears.new()
	ears.listen(w)
	w.events = [{ "kind": "hit", "element": "", "pos": Vector2.ZERO }, { "kind": "hit", "element": "", "pos": Vector2.ONE },
		{ "kind": "kill", "pos": Vector2.ZERO }, { "kind": "kill", "pos": Vector2.ONE }, { "kind": "hit", "element": "", "pos": Vector2.ZERO }]
	var got: Array = ears.listen(w).sounds
	if got != ["hit", "kill"]:
		out.append("three hits and two kills in a step sound %s, not one hit and one kill" % [got])
	w.events = [{ "kind": "hit", "element": "", "pos": Vector2.ZERO }]
	if ears.listen(w).sounds != ["hit"]:
		out.append("a hit on the next step is not heard again")
	return out


## Each gear sounds its own on his main attack and his skill; a slot without gear sounds like the character.
static func _gear() -> Array:
	var out := []
	var cases := { "검객": "sword", "검객,큰부채": "fan", "검객,방울": "bell", "검객,삼작노리개": "norigae", "검객,은장도": "knife" }
	for b in cases:
		var w := _world(b)
		var ears = Sfx.Ears.new()
		ears.listen(w)
		w.events = [{ "kind": "swing", "pos": w.player.pos, "dir": Vector2.RIGHT }]
		var got: Array = ears.listen(w).sounds
		if got != [cases[b]]:
			out.append("%s's attack sounds %s, not %s" % [b, got, cases[b]])
	for c in { "궁수": "arrow", "도사": "talisman" }.keys():
		var w := _world(c)
		var ears = Sfx.Ears.new()
		ears.listen(w)
		w.events = [{ "kind": "shot", "pos": w.player.pos, "dir": Vector2.RIGHT }]
		var want: String = "arrow" if c == "궁수" else "talisman"
		if ears.listen(w).sounds != [want]:
			out.append("%s's shot does not sound %s (편전 휙, 부적 펄럭)" % [c, want])
	var w := _world("검객,-,-,방울")
	var ears = Sfx.Ears.new()
	ears.listen(w)
	w.player.charges -= 1
	w.player.action = "skill"
	if not ears.listen(w).sounds.has("bell"):
		out.append("a skill with a bell in its slot does not ring")
	return out


## A blow carrying a spirit sounds like it: fire burns, water drips, wood rustles, metal rings.
static func _spirits() -> Array:
	var out := []
	for el in ["", "fire", "water", "wood", "metal"]:
		var w := _world()
		var ears = Sfx.Ears.new()
		ears.listen(w)
		w.events = [{ "kind": "hit", "element": el, "pos": Vector2.ZERO }]
		var want: String = "hit" if el == "" else "hit_" + el
		if ears.listen(w).sounds != [want]:
			out.append("a hit with %s sounds %s" % [el if el != "" else "no spirit", want])
	var names := ["hit_fire", "hit_water", "hit_wood", "hit_metal", "hit"]
	for i in names.size():
		for j in range(i + 1, names.size()):
			if _effect(names[i]).data == _effect(names[j]).data:
				out.append("%s and %s are the same sound" % [names[i], names[j]])
	return out


## A boss's or an elite's warning is the warning that ducks the music; a small yokai's is a soft tick.
static func _warns() -> Array:
	var out := []
	for who in ["plain", "elite", "boss"]:
		var w := _world()
		var e := Enemy.new(w.player.pos + Vector2(80, 0), 1, "gama")
		e.elite = who == "elite"
		e.boss = who == "boss"
		w.enemies.append(e)
		var ears = Sfx.Ears.new()
		ears.listen(w)
		w.events = [{ "kind": "telegraph", "pos": e.pos, "steps": 30, "enemy": "gama" }]
		var got: Array = ears.listen(w).sounds
		var want := "telegraph" if who == "plain" else "warn"
		if got != [want]:
			out.append("a %s's warning sounds %s, not %s" % [who, got, want])
	return out


## A small yokai's wind-up ticks only on screen and among the three on-screen yokai nearest him; still no more
## often than GAPS. A boss's or elite's warning is heard whatever its distance.
static func _ticks() -> Array:
	var out := []
	var w := _world()
	var at: Vector2 = w.player.pos
	# five on screen, 40 px apart going out, and one off screen nearer than all but the first
	for i in 5:
		w.enemies.append(Enemy.new(at + Vector2(40.0 * (i + 1), 0.0), i + 1, "gama"))
	var off := Enemy.new(Vector2(-30.0, at.y), 6, "gama")
	w.enemies.append(off)
	var ears = Sfx.Ears.new()
	ears.listen(w)
	var heard := []
	for i in w.enemies.size():
		for k in 20: # long enough apart that the 0.15 s limit is not what stops it
			w.events = []
			ears.listen(w)
		var e = w.enemies[i]
		w.events = [{ "kind": "telegraph", "pos": e.pos, "steps": 24, "enemy": e.kind }]
		heard.append(ears.listen(w).sounds.has("telegraph"))
	if heard != [true, true, true, false, false, false]:
		out.append("the wind-up ticks of the 1st..5th nearest on screen and one off screen are %s, not the nearest three only" % [heard])
	w.enemies[0].dead = true
	for k in 20:
		w.events = []
		ears.listen(w)
	w.events = [{ "kind": "telegraph", "pos": w.enemies[3].pos, "steps": 24, "enemy": "gama" }]
	if not ears.listen(w).sounds.has("telegraph"):
		out.append("with the nearest one dead, the 4th nearest is not among the three that tick")
	w.enemies[4].elite = true
	w.events = [{ "kind": "telegraph", "pos": w.enemies[4].pos, "steps": 24, "enemy": "gama" }]
	if ears.listen(w).sounds != ["warn"]:
		out.append("a far elite's warning is not heard")
	w.events = [{ "kind": "telegraph", "pos": w.enemies[1].pos, "steps": 24, "enemy": "gama" },
		{ "kind": "telegraph", "pos": w.enemies[2].pos, "steps": 24, "enemy": "gama" }]
	ears.listen(w)
	w.events = [{ "kind": "telegraph", "pos": w.enemies[1].pos, "steps": 24, "enemy": "gama" }]
	if ears.listen(w).sounds.has("telegraph"):
		out.append("a tick comes again within %.2f s" % Sfx.GAPS.telegraph)
	return out


## A 도깨비 laughs (히히) as it winds up, but a crowd of them no more often than GAPS says.
static func _laugh() -> Array:
	var out := []
	var w := _world()
	var ears = Sfx.Ears.new()
	ears.listen(w)
	var heard := 0
	for i in 120: # two seconds, one winding up every step
		w.events = [{ "kind": "telegraph", "pos": Vector2(i, 0), "steps": 24, "enemy": "dokkaebi" }]
		if ears.listen(w).sounds.has("dokkaebi"):
			heard += 1
	if heard != 2:
		out.append("a 도깨비 winding up every step for 2 s laughs %d times, not 2 (one each %.1f s)" % [heard, Sfx.GAPS.dokkaebi])
	return out


## The stings: an elite coming, the return, his fall, and a resonance set off for the first time.
static func _stings() -> Array:
	var out := []
	var w := _world()
	var ears = Sfx.Ears.new()
	ears.listen(w)
	for kind in Sfx.STING_EVENTS:
		w.events = [{ "kind": kind, "pos": Vector2.ZERO }]
		if ears.listen(w).stings != [Sfx.STING_EVENTS[kind]]:
			out.append("%s plays no %s sting" % [kind, Sfx.STING_EVENTS[kind]])
	w.events = []
	w.resonated["fire_wide"] = true
	if ears.listen(w).stings != ["resonance"]:
		out.append("a resonance set off plays no sting")
	if not ears.listen(w).stings.is_empty():
		out.append("the resonance sting plays again on the next step")
	return out


## Every name the ears can give is a sound (or a sting) that is made.
static func _names() -> Array:
	var out := []
	var names: Array = Sfx.FORM_SOUNDS.values() + Sfx.SHOTS.values() + Sfx.AS_ITSELF + ["warn", "telegraph", "dokkaebi", "hit", "sword"]
	for el in ["fire", "water", "wood", "metal"]:
		names.append("hit_" + el)
	for n in names:
		if not Sfx.SOUNDS.has(n):
			out.append("the ears may sound %s, which is not made" % n)
	for s in Sfx.STING_EVENTS.values() + ["resonance"]:
		if not Music.STINGS.has(s):
			out.append("the sting %s is not made" % s)
	return out


## Listening changes nothing in the world: a run heard step by step is the same run, hash for hash (the replay and
## the golden stay as they were).
static func _unmoved() -> Array:
	var out := []
	var runs := []
	for listening in [false, true]:
		var w := World.new(5, Build.parse("궁수,방울,화2,큰부채,금1").build)
		var bot = Bot.new()
		var ears = Sfx.Ears.new()
		var m = Music.new()
		var marks := []
		for s in 1800:
			w.step(bot.frame(w))
			if listening:
				m.sounded(ears.listen(w).sounds)
				m.frame(FRAME, Music.situation(w, false), Music.life(w), true)
			if s % 60 == 0:
				marks.append(Replay.digest(w))
		runs.append(marks)
	if runs[0] != runs[1]:
		out.append("a run that is listened to is not the same run as one that is not")
	return out


## The music setting is kept in the profile's file; a file from before it has the music on.
static func _setting() -> Array:
	var out := []
	var p = Profile.new(1)
	if not p.settings.music:
		out.append("a new profile has the music off")
	p.settings.music = false
	var back = Profile.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	if back.settings.music:
		out.append("the music turned off is on again after the profile is saved and read")
	var d: Dictionary = p.to_dict()
	d.settings.erase("music")
	if not Profile.from_dict(d).settings.music:
		out.append("a profile from before the setting has the music off")
	return out


# --- The samples ---------------------------------------------------------------------------------------------------

## The same name makes the same sample every time (its noise is seeded from its name).
static func _same() -> Array:
	var out := []
	if _make("resonance").data != _make("resonance").data:
		out.append("the resonance sting is not the same twice")
	if Sfx.make("talisman").data != Sfx.make("talisman").data:
		out.append("the talisman's flutter is not the same twice")
	return out


## Made a chunk at a time (as the game does, over frames) it is the same bytes as made at once.
static func _pieces() -> Array:
	var out := []
	var whole := _short("early")
	var m = Music.maker("early", short("early"))
	var calls := 0
	while not m.work(0): # one chunk a call: the clock is always past 0
		calls += 1
	if m.stream.data != whole.data:
		out.append("the early loop made a chunk at a time is not the one made at once")
	if calls < 10:
		out.append("the early loop was made in %d pieces: it is not made a little at a time" % calls)
	if whole.data.size() / 2 != int(round(short("early").pulses * 60.0 / short("early").pulse * Music.RATE)):
		out.append("the early loop is not as long as its pulses")
	return out


## A note that rings past a loop's end comes round to its start, so the loop runs on without a jump.
static func _seam() -> Array:
	var out := []
	var row := { "pulse": 240.0, "beat": 1, "pulses": 8, "scale": "pyeong", "tonic": 55, "voices": [
		{ "inst": "daegeum", "vol": 0.3, "step": 1, "hold": 3, "seq": ". . . . . . . 2" }] }
	var s := _make("seam", row)
	var l := level(s)
	if absf(l.first) < 0.01:
		out.append("the 대금 note past the end does not come round to the start (first sample %.4f)" % l.first)
	if absf(l.first - l.last) > l.biggest_step + 0.0001:
		out.append("the seam jumps %.4f, more than any step inside (%.4f)" % [absf(l.first - l.last), l.biggest_step])
	if s.loop_mode != AudioStreamWAV.LOOP_FORWARD or s.loop_end != l.samples:
		out.append("a loop is not made to loop over all of it")
	if Music.maker("fell").loops:
		out.append("a sting loops")
	return out


## Nothing is clipped: every effect and every loop's first cycle peaks under full scale.
static func _clip() -> Array:
	var out := []
	for name in Sfx.SOUNDS:
		var l := level(_effect(name))
		if l.peak >= 0.999:
			out.append("the effect %s clips (peak %.3f)" % [name, l.peak])
		if l.peak < 0.02:
			out.append("the effect %s is all but silent (peak %.3f)" % [name, l.peak])
	for name in Music.LOOPS:
		var l := level(_short(name))
		if l.peak >= 0.999:
			out.append("the loop %s clips (peak %.3f)" % [name, l.peak])
	return out


## Every instrument sounds, a drum without a note too (a 꽹과리 or 징 given no pitch rings at its own).
static func _instruments() -> Array:
	var out := []
	for inst in Synth.INSTRUMENTS:
		var pitch := 0.0 if ["gung", "chae", "deong", "kkwaeng", "jing"].has(inst) else 220.0
		var n = Synth.Note.new(inst, pitch, int(Music.RATE * 0.5), 1.0, Music.RATE, 7)
		n.run(n.count)
		var peak := 0.0
		var late := 0.0 # what is left after the first 20 ms: a click alone is not the instrument
		for i in n.count:
			peak = maxf(peak, absf(n.out[i]))
			if i > Music.RATE * 0.02:
				late = maxf(late, absf(n.out[i]))
		if late < 0.1:
			out.append("the %s rings only %.3f after its first 20 ms (peak %.3f)" % [inst, late, peak])
		if peak > 1.5:
			out.append("the %s peaks at %.2f: too loud for its share of a mix" % [inst, peak])
	return out


## The 가야금 (a plucked delay line, tuned by an all-pass) and the 대금 sound at their notes: the strongest repeat of
## the sound is one period of the note, within 1%.
static func _tuned() -> Array:
	var out := []
	for inst in ["gayageum", "daegeum"]:
		for midi in [50, 62, 74]:
			var hz := Synth.hz(midi)
			var n = Synth.Note.new(inst, hz, int(Music.RATE * 0.4), 1.0, Music.RATE, 3)
			n.run(n.count)
			var period: float = Music.RATE / hz
			var best := 0.0
			var best_lag := 0.0
			var from := int(Music.RATE * 0.1)
			for lag in range(int(period * 0.9), int(period * 1.1) + 2):
				var sum := 0.0
				for i in range(from, from + 2000):
					sum += n.out[i] * n.out[i + lag]
				if sum > best:
					best = sum
					best_lag = lag
			# between whole lags: the peak of a parabola through the best one and its neighbours
			var a := 0.0
			var c := 0.0
			for i in range(from, from + 2000):
				a += n.out[i] * n.out[i + int(best_lag) - 1]
				c += n.out[i] * n.out[i + int(best_lag) + 1]
			var shift := 0.5 * (a - c) / (a - 2.0 * best + c) if absf(a - 2.0 * best + c) > 0.000001 else 0.0
			var heard := Music.RATE / (best_lag + shift)
			if absf(heard / hz - 1.0) > 0.01:
				out.append("the %s's MIDI %d sounds at %.1f Hz, not %.1f Hz" % [inst, midi, heard, hz])
	return out


## 저승 어귀 (stage 6): its loop plays while he is deep (저승차사 too) and on the choice after the first boss; its
## effects sound: 저승차사's chain, its name landing, a 혼 scattering, 어둑시니 drawing in its breath (only when near).
static func _underworld() -> Array:
	var out := []
	var w := World.new(1, Build.basic(), true, { "place": "soebu" })
	w.phase = "choice"
	if Music.situation(w, false) != "choice" or Music.SOURCES.choice != Music.SOURCES.underworld:
		out.append("the choice after the first boss does not play the underworld's loop")
	w.go_deep()
	w.enemies = []
	if Music.situation(w, false) != "underworld":
		out.append("저승 어귀 plays %s, not the underworld" % Music.situation(w, false))
	w.enemies.append(w._come("chasa", Vector2(400, 200), 1.0))
	w.enemies[0].boss = true
	if Music.situation(w, false) != "underworld":
		out.append("저승차사 plays the boss loop, not the underworld's")
	var ears = Sfx.Ears.new()
	ears.listen(w)
	for kind in ["chasa_chain", "mark_land", "scatter"]:
		w.events = [{ "kind": kind, "pos": Vector2(400, 200) }]
		if not ears.listen(w).sounds.has(kind):
			out.append("%s is not heard" % kind)
	var near = w._come("eod", w.player.pos + Vector2(40, 0), 1.0)
	w.events = [{ "kind": "telegraph", "pos": near.pos, "steps": 36, "enemy": "eod" }]
	if not ears.listen(w).sounds.has("pounce"):
		out.append("an 어둑시니 winding up near him is not heard")
	var far = w._come("eod", Vector2(-200, -200), 1.0)
	w.events = [{ "kind": "telegraph", "pos": far.pos, "steps": 36, "enemy": "eod" }]
	if ears.listen(w).sounds.has("pounce"):
		out.append("an 어둑시니 winding up off screen is heard")
	return out
