## The sound effects, made in code the way the sprites are text: each sound is a few layers written below and made
## into a sample when the game starts. No audio files.
## Ears listens to the world after each step (world.events, E1) and says which effects and which stings it sounded:
## one of each name a step however many times it happened (a sweep that cuts five is one cut), and some no more
## often than GAPS. View only (D4): nothing in the world reads it.
extends RefCounted

const Config := preload("res://src/sim/config.gd")

const RATE := 22050
const ATTACK := 0.004 # s each layer takes to swell in, so it starts without a click
## A sound is layers laid over one another: { kind, at (s from the start), secs, vol, ... }.
##   tone   wave ("sine", "tri", "square"), f0 -> f1 (Hz, gliding), decay (1/s; without it, it fades over its length)
##   noise  c0 -> c1 (how bright, Hz), high (only what is above it), flutter (Hz: torn into flaps, paper or leaves)
##   metal  f0 and ratios (inharmonic partials: bells, iron), decay
##   crackle  pops a second (fire, ice)
##   voice  f0 -> f1 through two formants (Hz): a sung syllable
## shape "swell" rises and falls over the layer (a sweep through the air) instead of starting at once.
const SOUNDS := {
	# his attacks, by the gear in the slot (a slot without gear: the character's own)
	"sword": [{ "kind": "noise", "at": 0.0, "secs": 0.13, "vol": 0.34, "c0": 900.0, "c1": 4200.0, "shape": "swell" }],
	"fan": [{ "kind": "noise", "at": 0.0, "secs": 0.3, "vol": 0.4, "c0": 500.0, "c1": 2600.0, "shape": "swell" },
		{ "kind": "tone", "at": 0.02, "secs": 0.26, "vol": 0.05, "wave": "sine", "f0": 320.0, "f1": 760.0, "shape": "swell" }],
	"bell": [{ "kind": "metal", "at": 0.0, "secs": 0.22, "vol": 0.22, "f0": 2600.0, "ratios": [1.0, 1.41, 1.93, 2.6], "decay": 18.0 },
		{ "kind": "metal", "at": 0.05, "secs": 0.2, "vol": 0.17, "f0": 3150.0, "ratios": [1.0, 1.41, 1.93], "decay": 20.0 },
		{ "kind": "metal", "at": 0.1, "secs": 0.18, "vol": 0.12, "f0": 2850.0, "ratios": [1.0, 1.41, 1.93], "decay": 22.0 }],
	"norigae": [{ "kind": "tone", "at": 0.0, "secs": 0.09, "vol": 0.2, "wave": "tri", "f0": 1800.0, "f1": 1800.0, "decay": 40.0 },
		{ "kind": "tone", "at": 0.04, "secs": 0.09, "vol": 0.16, "wave": "tri", "f0": 2150.0, "f1": 2150.0, "decay": 40.0 },
		{ "kind": "tone", "at": 0.09, "secs": 0.1, "vol": 0.13, "wave": "tri", "f0": 1600.0, "f1": 1600.0, "decay": 40.0 },
		{ "kind": "noise", "at": 0.0, "secs": 0.14, "vol": 0.12, "c0": 1500.0, "c1": 3500.0, "shape": "swell" }],
	"knife": [{ "kind": "noise", "at": 0.0, "secs": 0.09, "vol": 0.6, "c0": 6000.0, "c1": 3000.0, "high": true },
		{ "kind": "metal", "at": 0.02, "secs": 0.2, "vol": 0.2, "f0": 4200.0, "ratios": [1.0, 1.5], "decay": 28.0 }],
	"arrow": [{ "kind": "noise", "at": 0.0, "secs": 0.07, "vol": 0.3, "c0": 3000.0, "c1": 8000.0, "shape": "swell" },
		{ "kind": "tone", "at": 0.0, "secs": 0.05, "vol": 0.1, "wave": "tri", "f0": 900.0, "f1": 500.0 }],
	"talisman": [{ "kind": "noise", "at": 0.0, "secs": 0.24, "vol": 0.34, "c0": 2600.0, "c1": 1800.0, "flutter": 34.0, "shape": "swell" }],
	# what a blow sounds like on what it carries
	"hit": [{ "kind": "tone", "at": 0.0, "secs": 0.1, "vol": 0.45, "wave": "sine", "f0": 190.0, "f1": 60.0, "decay": 30.0 },
		{ "kind": "noise", "at": 0.0, "secs": 0.03, "vol": 0.3, "c0": 2200.0, "c1": 1200.0 }],
	"hit_fire": [{ "kind": "crackle", "at": 0.0, "secs": 0.32, "vol": 0.4, "rate": 70.0 },
		{ "kind": "noise", "at": 0.0, "secs": 0.32, "vol": 0.22, "c0": 500.0, "c1": 900.0, "shape": "swell" },
		{ "kind": "tone", "at": 0.0, "secs": 0.08, "vol": 0.25, "wave": "sine", "f0": 170.0, "f1": 70.0, "decay": 30.0 }],
	"hit_water": [{ "kind": "tone", "at": 0.0, "secs": 0.07, "vol": 0.36, "wave": "sine", "f0": 480.0, "f1": 1500.0, "decay": 30.0 },
		{ "kind": "tone", "at": 0.04, "secs": 0.06, "vol": 0.16, "wave": "sine", "f0": 900.0, "f1": 1750.0, "decay": 35.0 },
		{ "kind": "tone", "at": 0.0, "secs": 0.08, "vol": 0.2, "wave": "sine", "f0": 160.0, "f1": 70.0, "decay": 30.0 }],
	"hit_wood": [{ "kind": "noise", "at": 0.0, "secs": 0.36, "vol": 0.3, "c0": 1200.0, "c1": 3600.0, "flutter": 14.0, "shape": "swell" },
		{ "kind": "tone", "at": 0.0, "secs": 0.08, "vol": 0.22, "wave": "sine", "f0": 170.0, "f1": 70.0, "decay": 30.0 }],
	"hit_metal": [{ "kind": "metal", "at": 0.0, "secs": 0.36, "vol": 0.26, "f0": 1400.0, "ratios": [1.0, 1.37, 2.08, 2.9], "decay": 13.0 },
		{ "kind": "noise", "at": 0.0, "secs": 0.03, "vol": 0.3, "c0": 5000.0, "c1": 3000.0, "high": true }],
	"kill": [{ "kind": "noise", "at": 0.0, "secs": 0.18, "vol": 0.4, "c0": 3000.0, "c1": 300.0 },
		{ "kind": "tone", "at": 0.0, "secs": 0.1, "vol": 0.15, "wave": "square", "f0": 160.0, "f1": 50.0 }],
	"chain": [{ "kind": "metal", "at": 0.0, "secs": 0.15, "vol": 0.16, "f0": 2300.0, "ratios": [1.0, 1.52, 2.2], "decay": 25.0 }],
	"freeze": [{ "kind": "metal", "at": 0.0, "secs": 0.3, "vol": 0.14, "f0": 3200.0, "ratios": [1.0, 1.33, 1.8], "decay": 12.0 },
		{ "kind": "crackle", "at": 0.0, "secs": 0.25, "vol": 0.3, "rate": 90.0 }],
	"thaw": [{ "kind": "crackle", "at": 0.0, "secs": 0.18, "vol": 0.22, "rate": 60.0 }],
	"burst": [{ "kind": "noise", "at": 0.0, "secs": 0.25, "vol": 0.35, "c0": 1600.0, "c1": 400.0 },
		{ "kind": "tone", "at": 0.0, "secs": 0.18, "vol": 0.3, "wave": "sine", "f0": 140.0, "f1": 55.0, "decay": 16.0 }],
	"rain": [{ "kind": "noise", "at": 0.0, "secs": 0.42, "vol": 0.28, "c0": 4000.0, "c1": 2500.0, "flutter": 22.0, "shape": "swell" }],
	"seal": [{ "kind": "tone", "at": 0.0, "secs": 0.4, "vol": 0.2, "wave": "sine", "f0": 220.0, "f1": 330.0, "shape": "swell" },
		{ "kind": "noise", "at": 0.0, "secs": 0.22, "vol": 0.2, "c0": 2600.0, "c1": 1800.0, "flutter": 34.0 }],
	# him
	"hurt": [{ "kind": "tone", "at": 0.0, "secs": 0.18, "vol": 0.3, "wave": "square", "f0": 260.0, "f1": 90.0 },
		{ "kind": "noise", "at": 0.0, "secs": 0.06, "vol": 0.3, "c0": 1500.0, "c1": 800.0 }],
	"roll": [{ "kind": "noise", "at": 0.0, "secs": 0.16, "vol": 0.2, "c0": 900.0, "c1": 400.0, "shape": "swell" }],
	"dash": [{ "kind": "noise", "at": 0.0, "secs": 0.18, "vol": 0.34, "c0": 1200.0, "c1": 5000.0, "shape": "swell" }],
	"healed": [{ "kind": "tone", "at": 0.0, "secs": 0.1, "vol": 0.18, "wave": "tri", "f0": 520.0, "f1": 780.0 },
		{ "kind": "tone", "at": 0.08, "secs": 0.16, "vol": 0.18, "wave": "tri", "f0": 780.0, "f1": 1040.0 }],
	"shield": [{ "kind": "metal", "at": 0.0, "secs": 0.3, "vol": 0.22, "f0": 900.0, "ratios": [1.0, 1.5, 2.2], "decay": 10.0 }],
	"ally_up": [{ "kind": "tone", "at": 0.0, "secs": 0.2, "vol": 0.16, "wave": "tri", "f0": 440.0, "f1": 660.0 }],
	"ally_hurt": [{ "kind": "tone", "at": 0.0, "secs": 0.12, "vol": 0.18, "wave": "square", "f0": 300.0, "f1": 140.0 }],
	"ally_fell": [{ "kind": "tone", "at": 0.0, "secs": 0.4, "vol": 0.2, "wave": "tri", "f0": 440.0, "f1": 180.0 }],
	# them
	"boss": [{ "kind": "metal", "at": 0.0, "secs": 1.8, "vol": 0.5, "f0": 110.0, "ratios": [1.0, 1.006, 2.02, 2.97], "decay": 1.4 },
		{ "kind": "noise", "at": 0.0, "secs": 0.6, "vol": 0.3, "c0": 250.0, "c1": 120.0 }],
	"warn": [{ "kind": "metal", "at": 0.0, "secs": 0.12, "vol": 0.36, "f0": 1150.0, "ratios": [1.0, 1.52, 2.11, 2.73], "decay": 18.0 },
		{ "kind": "metal", "at": 0.13, "secs": 0.14, "vol": 0.36, "f0": 1150.0, "ratios": [1.0, 1.52, 2.11, 2.73], "decay": 18.0 }],
	"telegraph": [{ "kind": "tone", "at": 0.0, "secs": 0.07, "vol": 0.14, "wave": "tri", "f0": 700.0, "f1": 640.0 }],
	"dokkaebi": [{ "kind": "noise", "at": 0.0, "secs": 0.04, "vol": 0.12, "c0": 3000.0, "c1": 3000.0, "high": true },
		{ "kind": "voice", "at": 0.02, "secs": 0.12, "vol": 0.13, "f0": 380.0, "f1": 430.0, "formants": [320.0, 2400.0] },
		{ "kind": "noise", "at": 0.17, "secs": 0.04, "vol": 0.12, "c0": 3000.0, "c1": 3000.0, "high": true },
		{ "kind": "voice", "at": 0.19, "secs": 0.14, "vol": 0.13, "f0": 440.0, "f1": 360.0, "formants": [320.0, 2400.0] }],
	"smash": [{ "kind": "noise", "at": 0.0, "secs": 0.25, "vol": 0.42, "c0": 500.0, "c1": 100.0 },
		{ "kind": "tone", "at": 0.0, "secs": 0.2, "vol": 0.4, "wave": "sine", "f0": 80.0, "f1": 40.0, "decay": 12.0 }],
	"fire": [{ "kind": "noise", "at": 0.0, "secs": 0.5, "vol": 0.24, "c0": 700.0, "c1": 1100.0, "shape": "swell" },
		{ "kind": "crackle", "at": 0.0, "secs": 0.5, "vol": 0.25, "rate": 40.0 }],
	"throw": [{ "kind": "noise", "at": 0.0, "secs": 0.2, "vol": 0.2, "c0": 1500.0, "c1": 600.0, "shape": "swell" }],
	"dive": [{ "kind": "noise", "at": 0.0, "secs": 0.4, "vol": 0.34, "c0": 3000.0, "c1": 400.0 },
		{ "kind": "tone", "at": 0.05, "secs": 0.06, "vol": 0.14, "wave": "sine", "f0": 600.0, "f1": 1400.0, "decay": 30.0 }],
	"emerge": [{ "kind": "noise", "at": 0.0, "secs": 0.4, "vol": 0.34, "c0": 500.0, "c1": 3200.0, "shape": "swell" }],
	"grab": [{ "kind": "noise", "at": 0.0, "secs": 0.25, "vol": 0.28, "c0": 2500.0, "c1": 500.0 }],
	"blown": [{ "kind": "noise", "at": 0.0, "secs": 0.5, "vol": 0.3, "c0": 600.0, "c1": 1800.0, "shape": "swell" }],
	"harden": [{ "kind": "metal", "at": 0.0, "secs": 0.35, "vol": 0.24, "f0": 700.0, "ratios": [1.0, 1.41, 2.3], "decay": 9.0 }],
	"shards": [{ "kind": "metal", "at": 0.0, "secs": 0.25, "vol": 0.2, "f0": 1700.0, "ratios": [1.0, 1.29, 1.83], "decay": 16.0 },
		{ "kind": "crackle", "at": 0.0, "secs": 0.2, "vol": 0.25, "rate": 80.0 }],
	"eat": [{ "kind": "noise", "at": 0.0, "secs": 0.3, "vol": 0.3, "c0": 400.0, "c1": 300.0, "flutter": 25.0 }],
	# 저승 어귀 (stage 6)
	"chasa_chain": [{ "kind": "noise", "at": 0.0, "secs": 0.22, "vol": 0.22, "c0": 1800.0, "c1": 900.0, "shape": "swell" },
		{ "kind": "metal", "at": 0.04, "secs": 0.12, "vol": 0.16, "f0": 1900.0, "ratios": [1.0, 1.43, 2.17], "decay": 26.0 },
		{ "kind": "metal", "at": 0.1, "secs": 0.12, "vol": 0.16, "f0": 2100.0, "ratios": [1.0, 1.43, 2.17], "decay": 26.0 },
		{ "kind": "metal", "at": 0.16, "secs": 0.14, "vol": 0.15, "f0": 1750.0, "ratios": [1.0, 1.43, 2.17], "decay": 24.0 }],
	"mark_land": [{ "kind": "metal", "at": 0.0, "secs": 1.0, "vol": 0.36, "f0": 196.0, "ratios": [1.0, 1.006, 2.4, 3.1], "decay": 3.0 },
		{ "kind": "noise", "at": 0.0, "secs": 0.2, "vol": 0.34, "c0": 900.0, "c1": 200.0 }],
	"scatter": [{ "kind": "noise", "at": 0.0, "secs": 0.3, "vol": 0.16, "c0": 2400.0, "c1": 6000.0, "shape": "swell" },
		{ "kind": "tone", "at": 0.0, "secs": 0.28, "vol": 0.12, "wave": "sine", "f0": 900.0, "f1": 2400.0 }],
	"pounce": [{ "kind": "noise", "at": 0.0, "secs": 0.5, "vol": 0.24, "c0": 200.0, "c1": 900.0, "shape": "swell" },
		{ "kind": "voice", "at": 0.05, "secs": 0.45, "vol": 0.1, "f0": 110.0, "f1": 150.0, "formants": [400.0, 900.0] }],
	# the expedition
	"segment": [{ "kind": "tone", "at": 0.0, "secs": 0.3, "vol": 0.34, "wave": "sine", "f0": 100.0, "f1": 58.0, "decay": 8.0 },
		{ "kind": "noise", "at": 0.0, "secs": 0.05, "vol": 0.2, "c0": 1500.0, "c1": 900.0 }],
	"drop": [{ "kind": "tone", "at": 0.0, "secs": 0.14, "vol": 0.18, "wave": "tri", "f0": 1100.0, "f1": 1100.0, "decay": 25.0 },
		{ "kind": "tone", "at": 0.06, "secs": 0.18, "vol": 0.16, "wave": "tri", "f0": 1650.0, "f1": 1650.0, "decay": 22.0 }],
	"offer": [{ "kind": "metal", "at": 0.0, "secs": 0.5, "vol": 0.14, "f0": 1800.0, "ratios": [1.0, 2.0, 3.01], "decay": 6.0 }],
	"took": [{ "kind": "tone", "at": 0.0, "secs": 0.06, "vol": 0.2, "wave": "tri", "f0": 660.0, "f1": 660.0 },
		{ "kind": "tone", "at": 0.06, "secs": 0.12, "vol": 0.2, "wave": "tri", "f0": 990.0, "f1": 990.0 }],
}
## Sounds heard no more often than this many seconds (a crowd of 도깨비 does not laugh at once).
const GAPS := { "dokkaebi": 1.5, "telegraph": 0.15 }
## A small yokai's wind-up ticks only when it is on screen and among the TICK_NEAREST on-screen yokai nearest him
## (a crowd does not tick at once; the tick says "dodge", so the near ones keep it).
const TICK_NEAREST := 3
const SCREEN := Rect2(Vector2.ZERO, Config.VIEW)
## His main attack and his skill sound like the gear in their slot (by its form); a slot without one sounds like the
## character's own ("" for one whose own sound is its shot, rain or seal: the world tells those).
const FORM_SOUNDS := { "wide": "fan", "multi": "norigae", "pierce": "knife", "fast": "bell" }
const OWN := { "swordsman": "sword", "archer": "", "dosa": "" }
const SHOTS := { "archer": "arrow", "dosa": "talisman" } # what a character's shot sounds like
## The yokai that laugh as they wind up.
const LAUGH := ["dokkaebi"]
## The yokai whose wind-up has a sound of its own (on top of the tick), heard as the tick is: near him on screen.
const WIND_UP := { "eod": "pounce" }
## Events that sound as themselves (their kind is a name above).
const AS_ITSELF := ["kill", "chain", "freeze", "thaw", "burst", "rain", "seal", "hurt", "roll", "dash", "healed", "shield",
	"ally_up", "ally_hurt", "ally_fell", "boss", "smash", "fire", "throw", "dive", "emerge", "grab", "blown", "harden", "shards",
	"eat", "segment", "drop", "offer", "took", "chasa_chain", "mark_land", "scatter"]
## Events that play a sting (src/audio/music.gd STINGS).
const STING_EVENTS := { "elite": "elite", "won": "return", "fell": "fell" }


## The whole sample of one sound.
static func make(name: String) -> AudioStreamWAV:
	var layers: Array = SOUNDS[name]
	var total := 0.0
	for l in layers:
		total = maxf(total, l.at + l.secs)
	var count := int(ceil(total * RATE))
	var mix := PackedFloat32Array()
	mix.resize(count)
	mix.fill(0.0)
	for k in layers.size():
		_layer(mix, layers[k], ("%s/%d" % [name, k]).hash())
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		data.encode_s16(i * 2, int(clampf(mix[i], -1.0, 1.0) * 32767.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = data
	return s


static func _layer(mix: PackedFloat32Array, l: Dictionary, seed_value: int) -> void:
	var from := int(round(l.at * RATE))
	var n := int(round(l.secs * RATE))
	var rnd := (seed_value & 0x7fffffff) | 1
	var phase := 0.0
	var phases := PackedFloat32Array()
	var ratios: Array = l.get("ratios", [])
	phases.resize(ratios.size())
	var lp := 0.0
	var flap := 1.0
	var flap_left := 0.0
	var crack := 0.0
	var b1 := [0.0, 0.0] # the voice's two formants: two-pole resonators
	var b2 := [0.0, 0.0]
	var dt := 1.0 / RATE
	for i in n:
		var t := i * dt
		var k := float(i) / n
		var v := 0.0
		rnd = (rnd * 1103515245 + 12345) & 0x7fffffff
		var white := rnd / 1073741824.0 - 1.0
		match l.kind:
			"tone":
				var f: float = l.f0 * pow(l.f1 / l.f0, k)
				phase = fmod(phase + f * dt, 1.0)
				match l.wave:
					"sine":
						v = sin(TAU * phase)
					"tri":
						v = 4.0 * absf(phase - 0.5) - 1.0
					"square":
						v = 1.0 if phase < 0.5 else -1.0
			"noise":
				var c: float = l.c0 * pow(l.c1 / l.c0, k)
				lp = lerpf(lp, white, clampf(TAU * c / RATE, 0.0, 1.0))
				v = (white - lp) if l.get("high", false) else lp * 1.8
				if l.has("flutter"):
					flap_left -= dt
					if flap_left <= 0.0:
						flap = 0.25 + 0.75 * absf(white)
						flap_left = 1.0 / l.flutter
					v *= flap
			"metal":
				for j in ratios.size():
					phases[j] = fmod(phases[j] + l.f0 * ratios[j] * dt, 1.0)
					v += sin(TAU * phases[j]) / (1.0 + j * 0.6)
				v *= 0.6
			"crackle":
				if absf(white) < l.rate * dt: # a pop, now and then
					crack = 1.0 if white > 0.0 else -1.0
				crack *= 0.82
				v = crack
			"voice":
				var f: float = l.f0 * pow(l.f1 / l.f0, k)
				phase = fmod(phase + f * dt, 1.0)
				var src := (phase * 2.0 - 1.0) + white * 0.15 # a buzz with some breath
				var fm: Array = l.formants
				for j in 2:
					var w: float = TAU * fm[j] / RATE
					var r := 0.94
					var y: float = src * (1.0 - r) + 2.0 * r * cos(w) * b1[j] - r * r * b2[j]
					b2[j] = b1[j]
					b1[j] = y
					v += y * (0.9 if j == 0 else 0.6)
		var env := 1.0
		if l.get("shape", "") == "swell":
			env = sin(PI * k)
		elif l.has("decay"):
			env = exp(-t * l.decay) * minf(1.0, (1.0 - k) / 0.1)
		else:
			env = (1.0 - k) * (1.0 - k)
		env *= minf(1.0, t / ATTACK)
		var j := from + i
		if j < mix.size():
			mix[j] += v * l.vol * env


## Listens to the world after each step: which effects and stings the step sounded.
class Ears:
	var world = null # the world heard last: a new one (a new expedition) starts the count again
	var charges := 0 # his skill charges after the last step: one fewer is a skill set off
	var resonated := 0 # how many resonances had been set off
	var clock := 0.0 # s of steps heard
	var last := {} # sound -> clock when it last played (GAPS)

	## { sounds: [names, each once], stings: [names] } for the step just run.
	func listen(w) -> Dictionary:
		if w != world:
			world = w
			charges = w.player.charges
			resonated = w.resonated.size()
		clock += Config.STEP
		var sounds := []
		var stings := []
		for e in w.events:
			for s in _heard(w, e):
				_add(sounds, s)
			if STING_EVENTS.has(e.kind):
				_add(stings, STING_EVENTS[e.kind])
		var p = w.player
		if p.charges < charges and p.action == "skill":
			var own: String = FORM_SOUNDS.get(p.skills[1].form, "")
			if own != "":
				_add(sounds, own)
		charges = p.charges
		if w.resonated.size() > resonated:
			_add(stings, "resonance")
		resonated = w.resonated.size()
		var kept := []
		for s in sounds:
			if GAPS.has(s) and last.has(s) and clock - last[s] < GAPS[s] - 0.0001:
				continue
			last[s] = clock
			kept.append(s)
		return { "sounds": kept, "stings": stings }

	func _add(to: Array, name: String) -> void:
		if name != "" and not to.has(name):
			to.append(name)

	## The effects one event sounds.
	func _heard(w, e: Dictionary) -> Array:
		match e.kind:
			"swing":
				var who = _who(w, e.pos)
				var form: String = who.skills[0].form
				return [FORM_SOUNDS[form] if FORM_SOUNDS.has(form) else OWN.get(who.character, "sword")]
			"shot":
				return [SHOTS.get(_who(w, e.pos).character, "arrow")]
			"hit":
				var el: String = e.get("element", "")
				return ["hit_" + el if SOUNDS.has("hit_" + el) else "hit"]
			"telegraph":
				var out := []
				var en = null
				for x in w.enemies:
					if x.pos == e.pos and x.kind == e.enemy:
						en = x
				if en != null and (en.boss or en.elite):
					out.append("warn")
				elif en != null and _near(w, en):
					out.append("telegraph")
				if WIND_UP.has(e.enemy) and en != null and _near(w, en): # 어둑시니 draws in its breath
					out.append(WIND_UP[e.enemy])
				if LAUGH.has(e.enemy):
					out.append("dokkaebi")
				return out
		return [e.kind] if AS_ITSELF.has(e.kind) else []

	## Whether a yokai is on screen and among the TICK_NEAREST on-screen living yokai nearest him.
	func _near(w, en) -> bool:
		if not SCREEN.has_point(en.pos):
			return false
		var d: float = en.pos.distance_squared_to(w.player.pos)
		var nearer := 0
		for x in w.enemies:
			if x != en and not x.dead and SCREEN.has_point(x.pos) and x.pos.distance_squared_to(w.player.pos) < d:
				nearer += 1
		return nearer < TICK_NEAREST

	## Him, or the support character when it was the support at that place.
	func _who(w, at: Vector2):
		if w.ally != null and w.ally.pos == at and w.player.pos != at:
			return w.ally
		return w.player
