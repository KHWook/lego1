## The instruments, made in code: each note is a Note that writes its own samples a stretch at a time (run), so that
## a long one (the 징's tail) never takes a whole frame to make. No audio files.
##   gayageum  a plucked string: a burst of noise run round a delay line one period long (Karplus-Strong), with an
##             all-pass for the fraction of a sample, so it is in tune
##   daegeum   a sine with two overtones, a slow vibrato that grows in, and breath (soft noise, more at the start)
##   gung      장구 궁편 (쿵): a low skin, its pitch falling;  chae 채편 (덕): a bright crack;  deong 덩: both
##   kkwaeng   꽹과리: inharmonic partials over a click, short;  jing 징: low partials that beat, a long tail
##   bass      a soft low sine under it all
## The same note with the same seed is the same samples (the noise is a small generator of its own, never the
## world's rng: sound is view only, D4).
extends RefCounted

const INSTRUMENTS := ["gayageum", "daegeum", "gung", "chae", "deong", "kkwaeng", "jing", "bass", "noise"]
## 꽹과리 and 징: [ratio to the base, loudness, how fast it dies (1/s)]. Two partials a hair apart beat (the 징's 우웅).
const KKWAENG := [[1.0, 1.0, 14.0], [1.012, 0.6, 16.0], [1.52, 0.7, 18.0], [2.11, 0.5, 22.0], [2.73, 0.4, 26.0], [3.37, 0.25, 30.0]]
const JING := [[1.0, 1.0, 0.9], [1.006, 0.8, 0.95], [2.02, 0.35, 1.6], [2.97, 0.22, 2.4], [4.1, 0.12, 3.5]]
## The pitch a drum, a 꽹과리 or a 징 sounds at when its note gives none (Hz).
const OWN_PITCH := { "kkwaeng": 1150.0, "jing": 140.0 }


## How long an instrument rings past the beats it is held, in seconds (a plucked string dies by itself; a 징 rings).
static func tail(inst: String) -> float:
	match inst:
		"jing":
			return 2.5
		"gayageum":
			return 0.6
		"kkwaeng", "gung", "chae", "deong":
			return 0.3
	return 0.15


## One note of one instrument: pitch in Hz (the noise: how bright, Hz), count samples at rate, vol 0 to 1.
class Note:
	var inst: String
	var pitch: float
	var count: int
	var vol: float
	var rate: float
	var seed_value: int
	var at := 0 # the next sample to make
	var out := PackedFloat32Array()
	# state
	var s := 1 # the noise generator
	var phase := 0.0
	var phases := PackedFloat32Array()
	var line := PackedFloat32Array() # the string's delay line
	var head := 0
	var last := 0.0
	var ap_c := 0.0
	var ap_x := 0.0
	var ap_y := 0.0
	var lp := 0.0
	var lp2 := 0.0
	var damp := 0.996

	func _init(inst_: String, pitch_: float, count_: int, vol_: float, rate_: float, seed_: int) -> void:
		inst = inst_
		pitch = pitch_ if pitch_ > 0.0 else OWN_PITCH.get(inst_, 0.0)
		count = count_
		vol = vol_
		rate = rate_
		seed_value = seed_
		s = (seed_ & 0x7fffffff) | 1
		out.resize(count)
		if inst == "gayageum":
			var period: float = rate / pitch
			# the loop is the line less half a sample (the average of its two oldest) plus the all-pass's fraction
			var n := int(floor(period + 0.5 - 0.1))
			var frac: float = period + 0.5 - n
			ap_c = (1.0 - frac) / (1.0 + frac)
			line.resize(n)
			var b := 0.0
			for i in n:
				b = lerpf(b, _noise(), 0.55) # a little soft: a finger, not a pick
				line[i] = b
			# a low note rings longer, as a long string does
			damp = clampf(0.9965 + (220.0 - pitch) * 0.00001, 0.993, 0.9985)
		elif inst == "kkwaeng" or inst == "jing":
			phases.resize(KKWAENG.size())

	## A new noise level, -1 to 1 (a linear congruential generator: small, fast, the same from the same seed).
	func _noise() -> float:
		s = (s * 1103515245 + 12345) & 0x7fffffff
		return s / 1073741824.0 - 1.0

	## Makes samples until there are upto of them (or all). True once the note is whole.
	func run(upto: int) -> bool:
		var stop := mini(count, upto)
		var dt := 1.0 / rate
		for i in range(at, stop):
			var t := i * dt
			var v := 0.0
			match inst:
				"gayageum":
					var x: float = line[head]
					var nxt: float = line[(head + 1) % line.size()]
					var avg := damp * 0.5 * (x + nxt)
					var y := ap_c * avg + ap_x - ap_c * ap_y
					ap_x = avg
					ap_y = y
					line[head] = y
					head = (head + 1) % line.size()
					v = x * minf(1.0, t / 0.002)
				"daegeum":
					var vib := sin(TAU * 5.2 * t) * 0.011 * clampf((t - 0.25) / 0.5, 0.0, 1.0)
					phase = fmod(phase + pitch * (1.0 + vib) * dt, 1.0)
					var p := TAU * phase
					var tone := sin(p) + 0.32 * sin(2.0 * p) + 0.1 * sin(3.0 * p)
					lp = lerpf(lp, _noise(), 0.25)
					var breath := lp * (0.5 + 0.5 * sin(p)) * (0.35 * exp(-t * 9.0) + 0.12)
					v = (tone * 0.75 + breath) * minf(1.0, t / 0.07)
				"gung":
					v = _gung(t, dt)
				"chae":
					v = _chae(t, dt)
				"deong":
					v = 0.8 * _gung(t, dt) + 0.6 * _chae(t, dt)
				"kkwaeng":
					for k in KKWAENG.size():
						var r: Array = KKWAENG[k]
						phases[k] = fmod(phases[k] + pitch * r[0] * dt, 1.0)
						v += sin(TAU * phases[k]) * r[1] * exp(-t * r[2])
					v = v * 0.4 + _noise() * exp(-t * 120.0) * 0.5
				"jing":
					for k in JING.size():
						var r: Array = JING[k]
						phases[k] = fmod(phases[k] + pitch * r[0] * dt, 1.0)
						v += sin(TAU * phases[k]) * r[1] * exp(-t * r[2])
					lp = lerpf(lp, _noise(), 0.05)
					v = (v * 0.45 + lp * exp(-t * 30.0) * 0.6) * minf(1.0, t / 0.03) * (1.0 + 0.25 * minf(1.0, t / 0.25))
				"bass":
					phase = fmod(phase + pitch * dt, 1.0)
					v = (sin(TAU * phase) + 0.18 * sin(2.0 * TAU * phase)) * minf(1.0, t / 0.02) * exp(-t * 1.6)
				"noise":
					lp = lerpf(lp, _noise(), clampf(pitch / rate * 6.0, 0.01, 1.0))
					v = lp
			var left := float(count - i) / rate
			out[i] = v * vol * minf(1.0, left / 0.02) # every note ends without a click
		at = stop
		return at >= count

	## 궁편: a low skin, its pitch falling from 100 to 58 Hz, and the thump of the hand.
	func _gung(t: float, dt: float) -> float:
		var f := 58.0 + 42.0 * exp(-t * 18.0)
		phase = fmod(phase + f * dt, 1.0)
		lp = lerpf(lp, _noise(), 0.08)
		return sin(TAU * phase) * exp(-t * 6.5) + lp * exp(-t * 60.0) * 1.2

	## 채편: the stick's crack (bright noise) over a short skin tone.
	func _chae(t: float, dt: float) -> float:
		var n := _noise()
		lp2 = lerpf(lp2, n, 0.5)
		var bright := n - lp2
		var f := 360.0 + 140.0 * exp(-t * 40.0)
		var p := fmod(t * f, 1.0)
		return bright * exp(-t * 55.0) * 0.9 + sin(TAU * p) * exp(-t * 28.0) * 0.45


## A MIDI note number's pitch in Hz (69 is the A of 440 Hz).
static func hz(midi: float) -> float:
	return 440.0 * pow(2.0, (midi - 69.0) / 12.0)
