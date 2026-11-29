## Done = this passes (G1): rule checks, the checks' own selftest, the sprite grids (A1) and the names the painter
## needs (A2), the fight's timing against the frames (A3), the art's measured rules against their baseline (A5-A7;
## A8, the screen's, runs windowed from ./verify: tools/screen_art.gd), the walking, the rules scenes and the controls, and the
## deterministic replay against the golden. ./verify --balance shows how the bot fares over many seeds instead.
## Run through ./verify (or ./verify --check for everything but the replay, ./verify --update-golden to re-record on purpose).
extends SceneTree

const Checks := preload("res://tools/checks.gd")
const Replay := preload("res://tools/replay_test.gd")
const WalkTest := preload("res://tools/walk_test.gd")
const TouchTest := preload("res://tools/touch_test.gd")
const RulesTest := preload("res://tools/rules_test.gd")
const PartsTest := preload("res://tools/parts_test.gd")
const ExpeditionTest := preload("res://tools/expedition_test.gd")
const LoopTest := preload("res://tools/loop_test.gd")
const ContentTest := preload("res://tools/content_test.gd")
const SoundTest := preload("res://tools/sound_test.gd")

const UnderworldTest := preload("res://tools/underworld_test.gd")
const ObjectsTest := preload("res://tools/objects_test.gd")
const ArenaTest := preload("res://tools/arena_test.gd")
const SmoothTest := preload("res://tools/smooth_test.gd")
const LookTest := preload("res://tools/look_test.gd")
const DrawTest := preload("res://tools/draw_test.gd")
const Hud := preload("res://src/hud.gd")
const Balance := preload("res://tools/balance.gd")
const Build := preload("res://src/sim/build.gd")
const Variety := preload("res://tools/variety.gd")
const Progress := preload("res://tools/progress.gd")
const Sprites := preload("res://src/art/sprites.gd")
const Painter := preload("res://src/art/painter.gd")
const ArtChecks := preload("res://tools/art_checks.gd")


## Hears every script error while verify runs (G5). A GDScript function that hits a runtime error stops and hands
## back an empty value: a test that crashed returns [] and looks like a test that holds. So an error counts as a
## failure here, whatever part of verify it happened in.
class ScriptErrors extends Logger:
	var seen: Array[String] = []
	var _lock := Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != ERROR_TYPE_SCRIPT:
			return
		_lock.lock()
		seen.append("%s:%d in %s(): %s" % [file, line, function, rationale if rationale != "" else code])
		_lock.unlock()

	func _log_message(_message: String, _error: bool) -> void:
		pass


func _initialize() -> void:
	var errors := ScriptErrors.new()
	OS.add_logger(errors)
	var args := OS.get_cmdline_user_args()
	if args.has("--balance"):
		var b := {}
		for a in args:
			if a.begins_with("--build="):
				var read := Build.parse(a.substr(8))
				if read.error != "":
					printerr("balance: --build: " + read.error)
					quit(1)
					return
				b = read.build
		var place := "sutgamagol"
		for a in args:
			if a.begins_with("--place="):
				place = a.substr(8)
		print(Balance.run(b, Balance.SEEDS, place))
		print("verify: PASS")
		quit(0)
		return
	if args.has("--progress"):
		print(Progress.run())
		print("verify: PASS")
		quit(0)
		return
	if args.has("--variety"):
		print(Variety.run())
		print("verify: PASS")
		quit(0)
		return
	var failed := false
	var v := Checks.run()
	for line in v:
		printerr(line)
	var self_fails := Checks.selftest()
	for line in self_fails:
		printerr("selftest: " + line)
	if v.is_empty() and self_fails.is_empty():
		print("check: all rules pass (selftest ok)")
	else:
		failed = true
	var art: Array = Sprites.problems() + Painter.problems()
	for line in art:
		printerr("art: " + line)
	if art.is_empty():
		print("art: %d sprites are well formed; the painter's %d frames are drawn; the fight keeps time with them" % [Sprites.names().size(), Painter.names().size()])
	else:
		failed = true
	var checked := ArtChecks.run(args.has("--update-art-baseline"))
	for line in checked.fails:
		printerr("art: " + line)
	var art_self := ArtChecks.selftest()
	for line in art_self:
		printerr("art selftest: " + line)
	if checked.fails.is_empty() and art_self.is_empty():
		print(checked.summary + " (selftest ok)")
	else:
		failed = true
	var walk: Array = WalkTest.run()
	for line in walk:
		printerr("walk: " + line)
	if walk.is_empty():
		print("walk: keys, stick and the field's edge move the swordsman as told; the painter shows 8 ways and every motion at its frames' lengths")
	else:
		failed = true
	var touches: Array = TouchTest.run()
	for line in touches:
		printerr("controls: " + line)
	if touches.is_empty():
		print("controls: the stick, the buttons, the keys and the pad give the actions; screens scale as the rule says")
	else:
		failed = true
	var rules: Array = RulesTest.run()
	for line in rules:
		printerr("rules: " + line)
	if rules.is_empty():
		print("rules: every scene holds (%d scenes)" % RulesTest.scenes().size())
	else:
		failed = true
	var parts: Array = PartsTest.run()
	for line in parts:
		printerr("parts: " + line)
	if parts.is_empty():
		print("parts: forms, spirits, levels, traits, options, hardness, builds and the resonance slot do what they say (%d tests)" % PartsTest.parts().size())
	else:
		failed = true
	var exp: Array = ExpeditionTest.run()
	for line in exp:
		printerr("expedition: " + line)
	if exp.is_empty():
		print("expedition: segments, elites, the boss, the cards and their rules, the 숯가마골 yokai, armor and affinity hold (%d scenes)" % ExpeditionTest.scenes().size())
	else:
		failed = true
	var loop: Array = LoopTest.run()
	for line in loop:
		printerr("loop: " + line)
	if loop.is_empty():
		print("loop: the profile and its file, drops, the return, unlocks, the bag, the ★ cards and the menus hold (%d scenes)" % LoopTest.scenes().size())
	else:
		failed = true
	var content: Array = ContentTest.run()
	for line in content:
		printerr("content: " + line)
	if content.is_empty():
		print("content: 물안개 나루 and 쇠부리터's yokai, the tiers, the support character, the resonances and the inn's release, filter and sort hold (%d scenes)" % ContentTest.scenes().size())
	else:
		failed = true
	var sound: Array = SoundTest.run()
	for line in sound:
		printerr("sound: " + line)
	if sound.is_empty():
		print("sound: situations pick their loops on the beat, the dense layer, the duck, effects once a step, gear and spirits, the setting and the samples hold (%d scenes)" % SoundTest.scenes().size())

	var deep: Array = UnderworldTest.run()
	for line in deep:
		printerr("underworld: " + line)
	if deep.is_empty():
		print("underworld: the choice, 저승 어귀, 혼, 어둑시니, 저승차사, the deep rewards, the talks and the file hold (%d scenes)" % UnderworldTest.scenes().size())
	else:
		failed = true
	var objs: Array = ObjectsTest.run()
	for line in objs:
		printerr("objects: " + line)
	if objs.is_empty():
		print("objects: where they stand, the 장독, 숯가마, 물웅덩이, 풀무, 쇳물 통, 돌장승 and 돌탑, by the spirit that strikes them, hold (%d scenes)" % ObjectsTest.scenes().size())
	else:
		failed = true
	var arena: Array = ArenaTest.run()
	for line in arena:
		printerr("arena: " + line)
	if arena.is_empty():
		print("arena: the bosses' ground: solid, 화마's rush and the 물독, 이무기's pools and 말뚝, the wall and the 풀무, 저승차사's 장승 and light, the bot hiding, hold (%d scenes)" % ArenaTest.scenes().size())
	else:
		failed = true
	var look: Array = LookTest.run()
	for line in look:
		printerr("look: " + line)
	if look.is_empty():
		print("look: each place's colour, the lights of what burns and glows, the heaviest of a crowd, each place's air, the cloud shadows, the decorations, a boss's coming and the faces hold, and the world does not know (%d scenes)" % LookTest.scenes().size())
	else:
		failed = true
	var smooth: Array = SmoothTest.run()
	for line in smooth:
		printerr("smooth: " + line)
	if smooth.is_empty():
		print("smooth: bodies and shots between two steps, jumps shown where they land, the held facing, the view's lean, 이무기's sliding body, the squash and the bob hold, and the world does not know (%d scenes)" % SmoothTest.scenes().size())
	else:
		failed = true
	var draws: Array = await DrawTest.run(self)
	for line in draws:
		printerr("draw: " + line)
	if draws.is_empty():
		print("draw: the bot's fights in every place are drawn whole, ground to HUD (%d pictures; a script error in one fails verify)" % DrawTest.pictures())
	else:
		failed = true
	var fonts: Array = Hud.font_problems()
	for line in fonts:
		printerr("fonts: " + line)
	if fonts.is_empty():
		print("fonts: every character the game writes is in the pixel font (selftest ok)")
	else:
		failed = true
	if not args.has("--check"):
		var r := Replay.run(args.has("--update-golden"))
		if r[0]:
			print(r[1])
		else:
			printerr(r[1])
			failed = true
	OS.remove_logger(errors)
	for e in errors.seen:
		printerr("script error: " + e)
	if not errors.seen.is_empty():
		printerr("script: %d runtime error(s) above; the part that hit one stopped early, so its result does not count (G5). Make that code not error, do not catch it." % errors.seen.size())
		failed = true
	print("verify: " + ("FAIL" if failed else "PASS"))
	quit(1 if failed else 0)
