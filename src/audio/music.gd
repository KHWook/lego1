## The music: 국악풍 loops written below as notes on a 장단's pulses and made into samples once, at the start, a little
## each frame (Maker.work), from the instruments in src/audio/synth.gd. No audio files yet.
## A situation (situation(): the inn, the first segments, the deep ones, the boss, the underworld, the choice after
## the boss) is played by the loop SOURCES names, in one place, so that a recording can take a loop's place later
## (a "res://" path there is loaded instead of made). A change of situation waits for the playing loop's next beat.
## Below 30% of his life a denser 장구 layer (TIGHT) comes in over the fight's loops. Stings play once: a resonance
## set off, an elite, the return home, his fall. The music steps back for a moment when a boss comes or a boss or elite
## warns (DUCKS), and is quieter than the effects (src/audio/sound.gd: MUSIC_DB under SFX_DB).
## View only (D4): it reads the world and nothing in the world reads it.
extends RefCounted

const Synth := preload("res://src/audio/synth.gd")

const RATE := 16000 # the loops are soft and below 8 kHz; a lower rate makes them in less time
const CHUNK := 256 # samples made between two looks at the clock
const FADE_IN := 0.25 # s a loop takes to come in on its beat
const FADE_OUT := 1.2 # s the loop before it takes to go
const TIGHT_BELOW := 0.3 # the dense layer comes in when his life is below this share of its most
const TIGHT_FADE := 0.8 # s it takes to come in or go
const DUCKS := ["boss", "warn"] # the effects the music steps back for: a boss arriving, a boss or an elite about to strike
const DUCK := 0.3 # how much of the music is left while it steps back
const DUCK_TIME := 0.9 # s; it comes back over the last third

## 평조 (bright: sol la do re mi) and 계면조 (dark: la do re mi sol), as semitones over the tonic.
const SCALES := { "pyeong": [0, 2, 5, 7, 9], "gyemyeon": [0, 3, 5, 7, 10] }
## A drum token -> [instrument, loudness share]. Anything else in a seq is a scale degree (0 the tonic, 5 an octave up,
## negative below), "." a rest, "-" holds the note before it one step longer.
const HITS := { "D": ["deong", 1.0], "K": ["gung", 1.0], "T": ["chae", 1.0], "g": ["chae", 0.45], "X": ["kkwaeng", 1.0],
	"x": ["kkwaeng", 0.45], "J": ["jing", 1.0], "j": ["jing", 0.55] }

## A loop: pulse (pulses a minute), beat (pulses a beat: where a change of situation may come in), pulses (its length),
## scale and tonic (MIDI), and voices. A voice: inst, vol, step (pulses between two tokens), hold (pulses a note lasts,
## before its instrument's own tail), seq (tokens, repeated to the loop's end).
## 굿거리 and 자진모리 are 12 pulses (four beats of three), 휘모리 8 (four of two), 진양조 24 (four of six).
const LOOPS := {
	# 주막: 굿거리, 평조. 가야금 and 대금.
	"inn": { "pulse": 216.0, "beat": 3, "pulses": 48, "scale": "pyeong", "tonic": 55, "voices": [
		{ "inst": "drum", "vol": 0.34, "step": 1, "hold": 1, "seq": "D . g T . K . . T K g T" },
		{ "inst": "gayageum", "vol": 0.5, "step": 1, "hold": 3, "seq": "5 . 6 7 . . 6 . 5 3 . . 4 . 3 2 . . 3 . . 1 . . 5 . 6 7 . 8 7 . 6 5 . . 3 . 4 3 . 2 1 . . 0 . ." },
		{ "inst": "daegeum", "vol": 0.16, "step": 3, "hold": 3, "seq": "7 - - 6 5 - 6 - 7 - 8 7 6 - 5 -" },
		{ "inst": "bass", "vol": 0.3, "step": 12, "hold": 12, "seq": "-5 -3 -5 -2" },
	] },
	# 원정 초반: 자진모리, 평조. 장구 and 가야금.
	"early": { "pulse": 300.0, "beat": 3, "pulses": 48, "scale": "pyeong", "tonic": 55, "voices": [
		{ "inst": "drum", "vol": 0.42, "step": 1, "hold": 1, "seq": "D . K . K T . K . T K ." },
		{ "inst": "gayageum", "vol": 0.42, "step": 1, "hold": 2, "seq": "5 . 5 6 . 7 6 . 5 3 . 5 6 . 6 7 . 8 7 . 6 5 . 3 5 . 5 6 . 7 8 . 7 6 . 5 3 . 5 3 . 2 1 . 2 0 . ." },
		{ "inst": "bass", "vol": 0.34, "step": 6, "hold": 5, "seq": "-5 -5 -3 -3 -5 -5 -2 -5" },
	] },
	# 깊은 구간(4~5): 자진모리, 계면조. 장구 and 대금.
	"deep": { "pulse": 300.0, "beat": 3, "pulses": 48, "scale": "gyemyeon", "tonic": 50, "voices": [
		{ "inst": "drum", "vol": 0.42, "step": 1, "hold": 1, "seq": "D . K . K T . K . T K ." },
		{ "inst": "daegeum", "vol": 0.17, "step": 3, "hold": 3, "seq": "8 - 7 6 5 - - - 6 - 7 8 7 - 5 -" },
		{ "inst": "gayageum", "vol": 0.3, "step": 3, "hold": 2, "seq": "0 . 3 . 0 . 2 . 0 . 4 3 2 . 1 ." },
		{ "inst": "bass", "vol": 0.36, "step": 6, "hold": 5, "seq": "-5 -5 -4 -4 -5 -5 -3 -2" },
	] },
	# 보스: 휘모리, 계면조. 꽹과리, 징, 장구.
	"boss": { "pulse": 440.0, "beat": 2, "pulses": 64, "scale": "gyemyeon", "tonic": 50, "voices": [
		{ "inst": "drum", "vol": 0.42, "step": 1, "hold": 1, "seq": "D . T . K . T ." },
		{ "inst": "drum", "vol": 0.2, "step": 1, "hold": 1, "seq": "X . x X . x X x" },
		{ "inst": "drum", "vol": 0.42, "step": 32, "hold": 1, "seq": "J" },
		{ "inst": "bass", "vol": 0.36, "step": 4, "hold": 3, "seq": "-5 -5 -5 -4 -5 -5 -3 -4 -5 -5 -5 -4 -2 -3 -4 -4" },
		{ "inst": "daegeum", "vol": 0.1, "step": 8, "hold": 7, "seq": "8 9 8 7 8 9 10 9" },
	] },
	# 저승 어귀: 진양조, 계면조. 징의 긴 울림, 대금 숨소리.
	"underworld": { "pulse": 96.0, "beat": 6, "pulses": 24, "scale": "gyemyeon", "tonic": 50, "voices": [
		{ "inst": "drum", "vol": 0.42, "step": 12, "hold": 1, "seq": "J j" },
		{ "inst": "drum", "vol": 0.22, "step": 1, "hold": 1, "seq": "D . . . . . . . . . . . . . . . . . K . . g T ." },
		{ "inst": "daegeum", "vol": 0.15, "step": 3, "hold": 3, "seq": "5 - - 4 3 - - - 4 - 3 2 0 - - -" },
		{ "inst": "bass", "vol": 0.28, "step": 12, "hold": 12, "seq": "-5 -4" },
	] },
	# The dense layers: as long as the loop they lie over, and started with it.
	"tight_jajin": { "pulse": 300.0, "beat": 3, "pulses": 48, "scale": "pyeong", "tonic": 55, "voices": [
		{ "inst": "drum", "vol": 0.3, "step": 1, "hold": 1, "seq": "g T g T g T g T g T g T" },
		{ "inst": "drum", "vol": 0.26, "step": 1, "hold": 1, "seq": ". . K . . K . . K . K K" },
	] },
	"tight_hwimori": { "pulse": 440.0, "beat": 2, "pulses": 64, "scale": "gyemyeon", "tonic": 50, "voices": [
		{ "inst": "drum", "vol": 0.28, "step": 1, "hold": 1, "seq": "g T g T g T g T" },
		{ "inst": "drum", "vol": 0.24, "step": 1, "hold": 1, "seq": ". K . . . K . K" },
	] },
}
## A sting is a loop played once (its notes do not wrap round its end).
const STINGS := {
	# 공명 발동: a bright run up on the 가야금.
	"resonance": { "pulse": 480.0, "beat": 1, "pulses": 12, "scale": "pyeong", "tonic": 67, "voices": [
		{ "inst": "gayageum", "vol": 0.5, "step": 1, "hold": 6, "seq": "0 1 2 3 5 . . . . . . ." },
		{ "inst": "drum", "vol": 0.3, "step": 4, "hold": 1, "seq": "D . ." },
	] },
	# 정예 등장: the 꽹과리 calls, the 징 answers.
	"elite": { "pulse": 400.0, "beat": 1, "pulses": 16, "scale": "gyemyeon", "tonic": 50, "voices": [
		{ "inst": "drum", "vol": 0.35, "step": 1, "hold": 1, "seq": "X x X x X X . . . . . . . . . ." },
		{ "inst": "drum", "vol": 0.45, "step": 6, "hold": 1, "seq": "J . ." },
	] },
	# 귀환 성공: 평조, the 가야금 rising and the 대금 over it.
	"return": { "pulse": 240.0, "beat": 1, "pulses": 24, "scale": "pyeong", "tonic": 55, "voices": [
		{ "inst": "gayageum", "vol": 0.46, "step": 1, "hold": 4, "seq": "5 6 7 8 . . 7 . 8 . . . 10 . . . . . . . . . . ." },
		{ "inst": "daegeum", "vol": 0.16, "step": 6, "hold": 6, "seq": "7 8 10 ." },
		{ "inst": "drum", "vol": 0.34, "step": 6, "hold": 1, "seq": "D K D ." },
	] },
	# 쓰러짐: the 징 and the 대금 falling, 계면조.
	"fell": { "pulse": 120.0, "beat": 1, "pulses": 12, "scale": "gyemyeon", "tonic": 50, "voices": [
		{ "inst": "drum", "vol": 0.5, "step": 12, "hold": 1, "seq": "J" },
		{ "inst": "daegeum", "vol": 0.16, "step": 2, "hold": 2, "seq": "8 7 5 - - ." },
	] },
}
## The one place a situation picks its music: situation -> a loop of LOOPS (made here), a "res://" path (a recording,
## loaded), or "" (quiet). The choice after the first boss plays the underworld's loop (stage 6).
const SOURCES := { "inn": "inn", "early": "early", "deep": "deep", "boss": "boss", "underworld": "underworld",
	"choice": "underworld", "ending": "" }
## The dense layer each loop takes below TIGHT_BELOW (none for the inn and the underworld).
const TIGHT := { "early": "tight_jajin", "deep": "tight_jajin", "boss": "tight_hwimori" }
## The order the loops are made in: what is heard first comes first.
const MAKE_ORDER := ["inn", "early", "tight_jajin", "deep", "boss", "tight_hwimori", "resonance", "elite", "return", "fell", "underworld"]

var playing := "" # the loop heard now (SOURCES' value), "" for none
var clock := 0.0 # s since it started
var waiting := "" # the loop to come in on the next beat
var wait := 0.0 # s until then
var levels := {} # loop -> how much of it sounds, 0 to 1 (before the duck)
var tight := 0.0 # how far the dense layer is in, 0 to 1
var duck_left := 0.0 # s the music still steps back for
var heard := false # a key, click or touch has come: a browser lets a page sound only after that


func _init() -> void:
	for name in LOOPS:
		levels[name] = 0.0
	for situation in SOURCES:
		if SOURCES[situation].begins_with("res://"):
			levels[SOURCES[situation]] = 0.0


## The situation the world is in. in_menu: the inn's screens are up.
static func situation(w, in_menu: bool) -> String:
	if in_menu or w == null:
		return "inn"
	if w.phase == "won" or w.phase == "dead":
		return "ending"
	if w.phase == "choice": # 보스 뒤 선택: the rift is open
		return "choice"
	if w.deep: # 저승 어귀, its 저승차사 too
		return "underworld"
	for e in w.enemies:
		if e.boss and not e.dead:
			return "boss"
	if w.segs()[w.segment].depth >= 1:
		return "deep"
	return "early"


## His life as a share of its most (1 when there is no world).
static func life(w) -> float:
	if w == null or w.player.max_hp <= 0:
		return 1.0
	return float(w.player.hp) / w.player.max_hp


static func row(name: String) -> Dictionary:
	return LOOPS[name] if LOOPS.has(name) else STINGS[name]


## Seconds one beat of a loop takes (a recording, without a row of its own: half a second).
static func beat_time(name: String) -> float:
	if not LOOPS.has(name):
		return 0.5
	return LOOPS[name].beat * 60.0 / LOOPS[name].pulse


## Seconds from clock (s into a loop) to its next beat; 0 on one, and 0 when nothing plays.
static func to_beat(name: String, at: float) -> float:
	if name == "":
		return 0.0
	var b := beat_time(name)
	var into := fmod(at, b)
	return 0.0 if into < 0.001 or b - into < 0.001 else b - into


## Call every drawn frame with the situation, his life share and whether the music is on. Returns the loops to
## start from their beginning now (with their dense layers): the one coming in on this beat.
func frame(delta: float, situation_: String, life_: float, on: bool) -> Array:
	var started := []
	clock += delta
	var want: String = SOURCES.get(situation_, "")
	if want == playing:
		waiting = ""
	elif waiting != want:
		waiting = want
		wait = to_beat(playing, clock)
	else:
		wait -= delta
	if waiting == want and want != playing and wait <= 0.0:
		playing = want
		waiting = ""
		clock = 0.0
		if playing != "":
			started.append(playing)
			if TIGHT.has(playing):
				started.append(TIGHT[playing])
	for name in levels:
		var to := 1.0 if on and name == playing else 0.0
		levels[name] = move_toward(levels[name], to, delta / (FADE_IN if to > levels[name] else FADE_OUT))
	var dense := on and TIGHT.has(playing) and life_ < TIGHT_BELOW
	tight = move_toward(tight, 1.0 if dense else 0.0, delta / TIGHT_FADE)
	duck_left = maxf(0.0, duck_left - delta)
	return started


## Call after each world step with the effects it sounded (src/audio/sfx.gd): a warning among them makes the music
## step back for DUCK_TIME, so that it is heard over it.
func sounded(sounds: Array) -> void:
	if sounds.any(func(s): return DUCKS.has(s)):
		duck_left = DUCK_TIME


## How much of the music is left by the duck now, DUCK to 1.
func ducked() -> float:
	return lerpf(1.0, DUCK, clampf(duck_left / (DUCK_TIME / 3.0), 0.0, 1.0))


## What a loop's player is turned to now, 0 to 1. A dense layer follows the loop it lies over.
func gain(name: String) -> float:
	return heard_of(name) * (tight if TIGHT.values().has(name) else 1.0) * ducked()


## How far a loop is in before the duck (a dense layer: as far as the loop it lies over). At 0 its player may stop.
func heard_of(name: String) -> float:
	if TIGHT.values().has(name):
		var over := 0.0
		for loop in TIGHT:
			if TIGHT[loop] == name:
				over = maxf(over, levels[loop])
		return over
	return levels.get(name, 0.0)


## Whether anything may sound yet: a page in a browser only after the first press.
func may_play(web: bool) -> bool:
	return heard or not web


## How many samples a loop or a sting is.
static func length(name: String) -> int:
	var r := row(name)
	return int(round(r.pulses * 60.0 / r.pulse * RATE))


## The whole sample in one go (the tools and the tests; the game uses a Maker over many frames).
static func make(name: String) -> AudioStreamWAV:
	var m := maker(name)
	m.work(-1)
	return m.stream


## A Maker for a loop or a sting; row_: a row to make instead of the one name has (as a loop: the tests' own).
static func maker(name: String, row_: Dictionary = {}) -> Maker:
	var r: Dictionary = row_ if not row_.is_empty() else row(name)
	return Maker.new(name, notes(r), int(round(r.pulses * 60.0 / r.pulse * RATE)), LOOPS.has(name) or not row_.is_empty())


## The notes of a row: [inst, MIDI (or 0 for a drum), first sample, samples, vol], loudest drums by HITS.
static func notes(r: Dictionary) -> Array:
	var out := []
	var pulse_samples: float = 60.0 / r.pulse * RATE
	var scale: Array = SCALES[r.scale]
	for v in r.voices:
		if v.vol <= 0.0:
			continue
		var seq: PackedStringArray = v.seq.split(" ", false)
		var i := 0
		var p := 0
		while p < r.pulses:
			var tok: String = seq[i % seq.size()]
			if tok != "." and tok != "-":
				var held: int = v.hold
				var k := i + 1
				while seq[k % seq.size()] == "-" and p + (k - i) * v.step < r.pulses:
					held += v.step
					k += 1
				var inst: String = v.inst
				var midi := 0.0
				var vol: float = v.vol
				if HITS.has(tok):
					inst = HITS[tok][0]
					vol *= HITS[tok][1]
				else:
					var d := int(tok)
					midi = r.tonic + 12 * floori(d / 5.0) + scale[posmod(d, 5)]
				var count := int(round(held * pulse_samples + Synth.tail(inst) * RATE))
				out.append([inst, midi, int(round(p * pulse_samples)), count, vol])
			i += 1
			p += v.step
	return out


## Builds one loop or sting a little at a time: work() until it says it is done, then stream holds the sample. A loop's
## notes wrap round its end, so that its last sample runs into its first. A note played again (the same instrument,
## pitch and length) is made once and laid down again.
class Maker:
	var name: String
	var loops: bool
	var count: int
	var mix := PackedFloat32Array()
	var notes: Array
	var made := {} # "inst/midi/samples" -> the note's samples
	var note := 0 # the note being laid down
	var making = null # the Synth.Note being made for it, or null
	var laid := 0 # samples of it laid down so far
	var packed := 0
	var data := PackedByteArray()
	var stream: AudioStreamWAV = null

	## Made by maker(): the row's notes, its length in samples, and whether it is a loop.
	func _init(name_: String, notes_: Array, count_: int, loops_: bool) -> void:
		name = name_
		notes = notes_
		count = count_
		loops = loops_
		mix.resize(count)
		mix.fill(0.0)
		data.resize(count * 2)

	## Makes samples until the clock (Time.get_ticks_usec) passes until_usec; with a negative until_usec, all of them.
	## True once the sample is whole.
	func work(until_usec: int) -> bool:
		while stream == null:
			if note < notes.size():
				_note()
			elif packed < count:
				var stop := mini(count, packed + CHUNK)
				for i in range(packed, stop):
					data.encode_s16(i * 2, int(clampf(mix[i], -1.0, 1.0) * 32767.0))
				packed = stop
			else:
				stream = AudioStreamWAV.new()
				stream.format = AudioStreamWAV.FORMAT_16_BITS
				stream.mix_rate = RATE
				stream.stereo = false
				stream.data = data
				if loops:
					stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
					stream.loop_begin = 0
					stream.loop_end = count
			if until_usec >= 0 and Time.get_ticks_usec() >= until_usec:
				break
		return stream != null

	## A CHUNK more of the note at hand: made first (once for all its copies), then laid into the mix.
	func _note() -> void:
		var n: Array = notes[note]
		var key := "%s/%s/%d" % [n[0], n[1], n[3]]
		if not made.has(key):
			if making == null:
				var pitch: float = Synth.hz(n[1]) if n[1] > 0.0 else 0.0
				making = Synth.Note.new(n[0], pitch, n[3], 1.0, RATE, key.hash())
			if making.run(making.at + CHUNK):
				made[key] = making.out
				making = null
			return
		var src: PackedFloat32Array = made[key]
		var from: int = n[2]
		var vol: float = n[4]
		var stop := mini(src.size(), laid + CHUNK)
		for i in range(laid, stop):
			var j := from + i
			if j >= count:
				if not loops:
					break
				j %= count
			mix[j] += src[i] * vol
		laid = stop
		if laid >= src.size():
			note += 1
			laid = 0
