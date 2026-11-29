## Boot, and the only bridge between the engine and the simulation. It turns key, pad and touch events into
## InputFrames, steps the world on Godot's fixed physics tick (D5), and shows the world by reading it (D4):
## src/art/painter.gd paints it. Words go in Control nodes such as Label, never into the world (C1).
## Touches become the same actions as keys in src/touch.gd, which main.gd merges in here. The window's scaling is
## src/screen.gd's rule. It also says which seed each run is played on (fresh_seed, or --seed=N, or the bot's 1).
## Flags (after --): --bot lets the bot fight, --seed=N plays seed N, --sharp keeps the scaling whole (Screen),
## --build=검객,큰부채,화2,방울,목1 picks the character and his gear and spirits (src/sim/build.gd),
## --auto attacks without the key held (the setting of docs/CONCEPT.md, 조작; on by itself with a touch screen).
extends Node2D

const World := preload("res://src/sim/world.gd")
const InputFrame := preload("res://src/sim/input_frame.gd")
const Config := preload("res://src/sim/config.gd")
const Bot := preload("res://src/bot.gd")
const Painter := preload("res://src/art/painter.gd")
const Touch := preload("res://src/touch.gd")
const Screen := preload("res://src/screen.gd")
const Effects := preload("res://src/art/effects.gd")
const Hud := preload("res://src/hud.gd")
const Build := preload("res://src/sim/build.gd")
const Save := preload("res://src/save.gd")
const Menu := preload("res://src/menu.gd")
const Sound := preload("res://src/audio/sound.gd")
const Motion := preload("res://src/art/motion.gd")
const Light := preload("res://src/art/light.gd")
const Weather := preload("res://src/art/weather.gd")

## docs/CONCEPT.md, 조작. Esc pauses outside the world, so it is not here.
const KEYS := {
	KEY_LEFT: "left", KEY_A: "left", KEY_RIGHT: "right", KEY_D: "right",
	KEY_UP: "up", KEY_W: "up", KEY_DOWN: "down", KEY_S: "down",
	KEY_J: "attack", KEY_K: "skill", KEY_SPACE: "dodge",
	KEY_1: "pick_1", KEY_2: "pick_2", KEY_3: "pick_3", KEY_R: "reroll",
}
const PAUSE_KEYS := [KEY_ESCAPE]
## The pad by position (Godot names the buttons as on an Xbox pad: A at the bottom, X at the left, Y at the top).
const PAD := {
	JOY_BUTTON_DPAD_LEFT: "left", JOY_BUTTON_DPAD_RIGHT: "right", JOY_BUTTON_DPAD_UP: "up", JOY_BUTTON_DPAD_DOWN: "down",
	JOY_BUTTON_X: "attack", JOY_BUTTON_Y: "skill", JOY_BUTTON_A: "dodge",
}
const PAD_PAUSE := JOY_BUTTON_START
const PAD_DEAD := 0.3 # how far the pad's left stick leans before it steers
const PAD_DEAD_STOP := 0.2 # once steering, it stops only below this
const SEED_MOST := 999999 # a run's seed is 1 to this: few enough digits to read and to type after --seed=
const STIR_BITS := 0x7fffffff # fresh_seed mixes on 31 bits, so that its products stay inside an int
const PAUSED_DIM := Color(0.05, 0.04, 0.08, 0.45)
const AGAIN_AFTER := 60 # steps an ending shows before a press starts the segment again
const BOT_AGAIN_AFTER := 180 # and before the demo bot starts the next seed by itself
const AGAIN_KEYS := ["attack", "skill", "dodge"]

var world
var painter
var touch
var bot = null # set by --bot: the bot plays instead of the player
var held_keys := {}
var held_pad := {}
var pending := {} # presses since the last step; each counts for exactly one step (D6)
var pad_heading := -1 # the way the pad's left stick steers, one of Config.STICK_DIRECTIONS, or -1
var paused := false
var sharp := false
var seed_value := 1
var seed_fixed := false
var auto := false # --auto, or a touch screen: attack without holding the key
var effects
var met := {} # the bosses this expedition has shown the coming of (Hud.newly_met), by the body
var intro_kind := "" # the boss whose coming is being shown: the world waits
var intro_t := 0
var warns: Node2D # the warnings: over the ground, under the bodies, and out of the field's light (src/art/light.gd)
var over: Node2D # the bodies and what flies, and the screen's effects
var air: Node2D # the place's air (src/art/weather.gd): rain, ash, sparks, over the bodies and out of the light
var light # src/art/light.gd: the place's colour, the lights and the glow
var hud
var ended := 0 # steps since the segment ended
var build: Dictionary # --build=...: the character and what is in his two slots (src/sim/build.gd)
## Dev flags for looking at the late expedition; the replay and the tools never pass through here. --segment=N starts
## at segment N; --fast=K steps the demo bot's world K times a frame; --shot=path saves the screen to path once the
## world has run --shot-at=S steps (or at the first offer: --shot-at=offer; while an elite or the boss warns: elite,
## boss) and quits.
var start_segment := 0
var fast := 1
var shot := ""
var shot_at := ""
var shot_warns := 0 # --shot-at=boss:N: the warnings of the boss (or elite) begun so far
var shot_warned := false
var runs_first := 0 # --runs=N: the demo bot plays N expeditions, then the menu opens (on --screen=...)
var screen_first := "inn"
var save_file # src/save.gd
var profile # src/sim/profile.gd: what lasts between expeditions
var menu # src/menu.gd
var in_menu := false
var build_flag := false # --build=... plays that build instead of the loadout's
var returned := {} # what the expedition just over brought home (Profile.return_from), once it is over
var sound # src/audio/sound.gd: it listens to the world and plays
var motion # src/art/motion.gd: where things are drawn between two steps, and the view's lean
var shake := Vector2.ZERO # how far the last step shook the screen (Effects.offset)


func _ready() -> void:
	var args := OS.get_cmdline_user_args()

	for a in args:
		if a.begins_with("--seed="):
			seed_value = int(a.substr(7))
			seed_fixed = true
	sharp = args.has("--sharp")
	if args.has("--bot"):
		bot = Bot.new()
		seed_fixed = true
	if not seed_fixed:
		seed_value = fresh_seed(Time.get_ticks_usec(), int(Time.get_unix_time_from_system()))
	build = Build.basic()
	for a in args:
		if a.begins_with("--build="):
			var read := Build.parse(a.substr(8))
			if read.error != "":
				push_warning("--build: %s; playing the plain swordsman" % read.error)
			build = read.build
			build_flag = true
	for a in args:
		if a.begins_with("--segment="):
			start_segment = clampi(int(a.substr(10)) - 1, 0, 4)
		if a.begins_with("--fast="):
			fast = maxi(1, int(a.substr(7)))
		if a.begins_with("--shot="):
			shot = a.substr(7)
		if a.begins_with("--shot-at="):
			shot_at = a.substr(10)
		if a.begins_with("--runs="):
			runs_first = int(a.substr(7))
		if a.begins_with("--screen="):
			screen_first = a.substr(9)
	save_file = Save.new()
	save_file.saves = bot == null and shot == "" and DisplayServer.get_name() != "headless"
	profile = save_file.read(seed_value)
	for a in args:
		if a.begins_with("--place=") and Config.PLACES.has(a.substr(8)):
			profile.loadout.place = a.substr(8)
	sharp = sharp or profile.settings.sharp
	world = World.new(seed_value, the_build(), true, profile.world_options())
	if start_segment > 0:
		world.begin_segment(start_segment)
	painter = Painter.new()
	effects = Effects.new()
	motion = Motion.new()
	auto = args.has("--auto") or profile.settings.auto
	touch = Touch.new()
	touch.pause_pressed.connect(_toggle_pause)
	warns = Node2D.new()
	var unlit := CanvasItemMaterial.new()
	unlit.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	warns.material = unlit
	warns.draw.connect(func(): if not in_menu: painter.draw(warns, world, motion, Painter.WARNS))
	add_child(warns)
	over = Node2D.new()
	over.draw.connect(_draw_over)
	add_child(over)
	air = Node2D.new()
	air.material = unlit
	air.draw.connect(func(): if not in_menu: Weather.draw(air, world.ground_place(), world.steps - motion.lag()))
	add_child(air)
	light = Light.new()
	add_child(light)
	var layer := CanvasLayer.new() # the controls stay over the field
	hud = Hud.new()
	layer.add_child(hud)
	layer.add_child(touch)
	menu = Menu.new()
	menu.changed.connect(func(): save_file.save(profile))
	menu.depart.connect(start)
	layer.add_child(menu)
	add_child(layer)
	sound = Sound.new()
	add_child(sound)
	menu.visible = false
	if bot == null and not build_flag and shot == "" and start_segment == 0:
		_to_menu("inn")
	RenderingServer.set_default_clear_color(Screen.BAND)
	get_tree().root.size_changed.connect(_fit)
	_fit()


## A seed for a run a person starts: two clocks mixed, 1 to SEED_MOST.
static func fresh_seed(ticks: int, unix: int) -> int:
	var h := ((ticks & STIR_BITS) * 31 + (unix & STIR_BITS)) & STIR_BITS
	h = ((h ^ (h >> 15)) * 2246822519) & STIR_BITS
	return 1 + (h ^ (h >> 13)) % SEED_MOST


func _fit() -> void:
	get_tree().root.content_scale_stretch = Screen.stretch_for(Vector2(get_tree().root.size), sharp)


func _toggle_pause() -> void:
	paused = not paused


## The action a key gives, or "".
static func key_action(keycode: int) -> String:
	return KEYS.get(keycode, "")


## The action a pad button gives, or "".
static func pad_action(button: int) -> String:
	return PAD.get(button, "")


## The way a pad stick leaning this way steers (InputFrame.stick), given the way it steered last.
static func pad_steer(lean: Vector2, was: int) -> int:
	return Touch.direction(lean, was, PAD_DEAD, PAD_DEAD_STOP)


func _unhandled_input(event: InputEvent) -> void:
	if in_menu:
		return
	if (world.phase == "pick" or world.phase == "choice") and bot == null and _picking(event):
		return
	var k := event as InputEventKey
	var b := event as InputEventJoypadButton
	if k != null:
		if k.echo:
			return
		if k.pressed and PAUSE_KEYS.has(k.keycode):
			_toggle_pause()
			return
		_press(held_keys, key_action(k.keycode), k.pressed)
	elif b != null:
		if b.pressed and b.button_index == PAD_PAUSE:
			_toggle_pause()
			return
		_press(held_pad, pad_action(b.button_index), b.pressed)


## A key or button went down or up: down is pressed for one step (D6) unless it was already held.
func _press(held: Dictionary, action: String, down: bool) -> void:
	if action == "":
		return
	if not down:
		held.erase(action)
		return
	if not held.has(action):
		pending[action] = true
	held[action] = true


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		held_keys.clear()
		held_pad.clear()
		pad_heading = -1
		if touch != null:
			touch.release()


## What a frame holds once the auto-attack setting is applied: attack held, as if the key were.
static func with_auto(f: InputFrame, on: bool) -> InputFrame:
	if on:
		f.held["attack"] = true
	return f


## Whether a new expedition starts now: its ending (won or fallen) has shown long enough and a person pressed attack,
## skill or
## dodge, or the demo bot has watched it a while.
static func asks_again(phase: String, ended_steps: int, pressed: Dictionary, is_bot: bool) -> bool:
	if phase != "won" and phase != "dead":
		return false
	if is_bot:
		return ended_steps >= BOT_AGAIN_AFTER
	return ended_steps >= AGAIN_AFTER and AGAIN_KEYS.any(func(a): return pressed.has(a))


func _physics_process(_delta: float) -> void:
	touch.mode = "paused" if paused else "play"
	pad_heading = pad_steer(Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)), pad_heading)
	var f := InputFrame.new()
	f.held = held_keys.duplicate()
	f.held.merge(held_pad)
	f.held.merge(touch.held())
	f.stick = touch.steer() if touch.steer() >= 0 else pad_heading
	pending.merge(touch.take())
	f.pressed = pending
	pending = {}
	motion.hold() # unless the world steps below, nothing is between two places
	if paused or in_menu: # held keys count again once it goes on
		return
	if (world.phase == "won" or world.phase == "dead") and returned.is_empty():
		_home()
	ended = ended + 1 if world.phase == "won" or world.phase == "dead" else 0
	if asks_again(world.phase, ended, f.pressed, bot != null):
		_again()
		return
	if _shot_now(): # hold still for --shot
		return
	if intro_kind != "": # a boss's coming: the world waits, and the presses are not the fight's
		intro_t += 1
		if Hud.intro_over(intro_t, f.pressed) or (bot != null and fast > 1):
			intro_kind = ""
		hud.show_intro(intro_kind, intro_t)
		return
	if bot != null:
		for i in fast:
			world.step(bot.frame(world))
			if _shot_now():
				break
			if world.phase != "fight":
				break
	else:
		world.step(with_auto(f, auto or touch.on))
	effects.step(world)
	sound.after_step(world)
	motion.capture(world)
	if fast > 1: # several steps at once: there is no one step to draw between
		motion.hold()
	shake = effects.offset()
	hud.show_world(world)
	var came = Hud.newly_met(world, met)
	if came != null and (shot == "" or shot_at == "intro"):
		intro_kind = came.kind
		intro_t = 0
		hud.show_intro(intro_kind, 0)


## The build of the next expedition: --build's, else the loadout's (Profile.build).
func the_build() -> Dictionary:
	return build if build_flag else profile.build()


## A new expedition from the loadout: the bot's next seed, the same seed again with --seed=N, else a fresh one.
func start() -> void:
	met = {}
	intro_kind = ""
	hud.show_intro("", 0)
	if bot != null:
		seed_value += 1
	elif not seed_fixed:
		seed_value = fresh_seed(Time.get_ticks_usec(), int(Time.get_unix_time_from_system()))
	auto = auto or profile.settings.auto
	sharp = profile.settings.sharp or OS.get_cmdline_user_args().has("--sharp")
	_fit()
	world = World.new(seed_value, the_build(), true, profile.world_options())
	effects = Effects.new()
	motion = Motion.new()
	shake = Vector2.ZERO
	ended = 0
	returned = {}
	hud.returned = {}
	in_menu = false
	menu.visible = false
	hud.visible = true


func _to_menu(which: String) -> void:
	in_menu = true
	hud.visible = false
	var parts := which.split("/") # "inn/jumo" opens the inn with her line open (for --screen)
	menu.open(profile, parts[0])
	if parts.size() > 1:
		menu.person = parts[1]


## An expedition just ended: it is brought home (Profile.return_from) and saved, once.
func _home() -> void:
	returned = profile.return_from(world)
	hud.returned = returned
	if bot != null:
		Bot.spend(profile)
	save_file.save(profile)


## After an ending: the demo bot sets off again (or, after --runs, opens the menu); a person goes to the inn.
func _again() -> void:
	if bot != null and (runs_first == 0 or profile.runs < runs_first):
		start()
	else:
		_to_menu(screen_first if bot != null else "inn")


## Every frame the screen shows, which may be more often than the world steps: the field is drawn again, as far
## between the last two steps as this frame is (Motion.blend). The field shakes and leans as one, by whole pixels, so
## nothing on it trembles against the rest; the HUD and the controls are on their own layer.
func _process(delta: float) -> void:
	motion.blend = Engine.get_physics_interpolation_fraction()
	position = (shake - motion.view()).round()
	queue_redraw()
	warns.queue_redraw()
	over.queue_redraw()
	air.queue_redraw()
	light.visible = not in_menu
	if not in_menu:
		light.show_world(world, motion, effects)
	touch.frame()
	sound.frame(delta, world, in_menu, profile.settings.music)
	if shot != "" and _shot_now():
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot)
		print("shot: saved ", shot)
		get_tree().quit()
		shot = ""


## Whether --shot's moment has come.
func _shot_now() -> bool:
	if shot == "":
		return false
	if shot_at == "menu":
		return in_menu and menu.screen == screen_first.split("/")[0]
	if in_menu:
		return false
	if shot_at == "offer":
		return world.phase == "pick"
	if shot_at == "intro": # a boss's coming, come in
		return intro_kind != "" and intro_t >= Hud.INTRO_IN + 8
	if shot_at.begins_with("object:"): # an object answering a blow (맵 상호작용)
		var k := shot_at.substr(7)
		if k == "shrine":
			return world.phase == "pick" and world.offer_why == "shrine"
		if world.props.any(func(o): return o.kind == k and ((o.state == "warn" and o.t <= 6) or (o.state == "lit" and o.t < o.get_meta("r", o.T).lit - 30))):
			return true
		if k == "cauldron":
			return world.zones.any(func(z): return z.what == "spill" and z.left < z.get("total", 9999) and world.props.any(func(o): return o.kind == "cauldron" and o.state == "cool" and o.t < o.T.cool - 40))
		return (k == "jar" or k == "pool" or k == "bellows") and world.events.any(func(e): return e.kind == "object" and e.get("what", "") == "" and e.pos != null and world.props.any(func(o): return o.kind == k and o.pos == e.pos))
	if shot_at.begins_with("arena:"): # a boss using its ground (보스전의 지형): crash, coiled, wrap, erased, douse
		var ev := shot_at.substr(6)
		if ev == "crash": # a boss's rush run into the ground (not an elite's)
			return world.events.any(func(e): return e.kind == ev) and world.enemies.any(func(e): return e.boss and e.stunned > 0)
		return world.events.any(func(e): return e.kind == ev)
	if shot_at.begins_with("view:"): # 이무기 by the view rule: crawl (on the ground), rear (halfway up for its jet), jet (reared, firing)
		var v := shot_at.substr(5)
		if v == "dive": # under the water, its shadow well grown
			return world.enemies.any(func(e): return e.kind == "imugi" and e.hidden and e.t > e.attack.telegraph - 8)
		if v == "circle" or v == "ring": # a round warning nearly run out
			return world.enemies.any(func(e): return e.warning() and e.t > e.attack.telegraph - 6 and e.warns.any(func(w): return w.shape == v))
		return world.enemies.any(func(e): return e.kind == "imugi" and not e.hidden and (
			(v == "crawl" and e.state == "walk" and e.vel != Vector2.ZERO and world.seg_time > 6.0 and e.pos.distance_to(world.player.pos) < 300.0)
			or (e.state == "attack" and e.attack.do == "jet" and ((v == "rear" and e.t == Painter.IMU_REAR / 2) or (v == "jet" and e.t == e.attack.telegraph + 2)))))
	if shot_at == "choice":
		return world.phase == "choice"
	if shot_at.begins_with("deep:"): # some way into 저승 어귀's Nth segment
		return world.deep and world.segment == int(shot_at.substr(5)) - 1 and world.seg_time > 25.0 and world.enemies.size() >= 3
	if shot_at == "hon":
		return world.enemies.filter(func(e): return e.kind == "hon").size() >= 2
	if shot_at == "eod": # an 어둑시니 grown to its third stage or more
		return world.enemies.any(func(e): return e.kind == "eod" and e.stage >= 3)
	if shot_at.begins_with("chasa:"): # 저승차사 in that attack: chain (flying or holding), write (the mark up), or the place's cast
		var id := shot_at.substr(6)
		if id == "write":
			return not world.marks.is_empty() and world.marks[0].left < world.marks[0].total - 40
		return world.enemies.any(func(e): return e.kind == "chasa" and e.state == "attack" and (e.attack.id == id or (id == "cast" and e.attack.motion == "cast")) and e.t > e.attack.telegraph - 6 and e.t < e.attack.telegraph + 8)
	if shot_at == "resonance": # 들불's flames burning in several places at once
		return world.zones.filter(func(z): return z.what == "fire_trail").size() >= 4
	if shot_at.begins_with("boss:") and Config.ENEMIES.has(shot_at.substr(5)): # that boss beside him (bosssize shots)
		return world.enemies.any(func(e): return e.kind == shot_at.substr(5) and e.pos.distance_to(world.player.pos) < 260.0 and world.seg_time > 2.0) # that boss beside him
	var who := shot_at.split(":")[0]
	if who == "boss" or who == "elite":
		var warns: bool = world.enemies.any(func(e): return (e.boss if who == "boss" else e.elite) and e.warning())
		if warns and not shot_warned:
			shot_warns += 1
		shot_warned = warns
		return warns and shot_warns >= (int(shot_at.split(":")[1]) if shot_at.contains(":") else 1)
	return world.steps >= int(shot_at)


func _draw() -> void:
	if in_menu:
		return
	painter.draw(self, world, motion, Painter.GROUND)
	Weather.draw_clouds(self, world.ground_place(), world.steps - motion.lag())


## The bodies and the screen's effects, on their own node over the warnings.
func _draw_over() -> void:
	if in_menu:
		return
	painter.draw(over, world, motion, Painter.OVER)
	effects.draw(over, motion.lag())
	if paused:
		over.draw_rect(Rect2(Vector2.ZERO, Config.VIEW), PAUSED_DIM)


## While the card screen is up: ← → (A D) move the focus, J, Space or Enter take the card in focus, a click takes the
## card under it; each as the same pick_N a number key gives (the world, the bot and the replay know only that).
## True when the event was one of these.
func _picking(event: InputEvent) -> bool:
	var k := event as InputEventKey
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		var i: int = hud.card_at(click.position)
		if i >= 0:
			pending["pick_%d" % (i + 1)] = true
		return true
	if k == null or not k.pressed or k.echo:
		return false
	match k.keycode:
		KEY_LEFT, KEY_A:
			hud.focus = posmod(hud.focus - 1, 2 if world.phase == "choice" else world.offer.size())
		KEY_RIGHT, KEY_D:
			hud.focus = posmod(hud.focus + 1, 2 if world.phase == "choice" else world.offer.size())
		KEY_J, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
			pending["pick_%d" % (hud.focus + 1)] = true
		_:
			return false
	hud.queue_redraw()
	return true
