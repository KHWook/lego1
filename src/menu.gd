## The screens between expeditions (docs/CONCEPT.md, 화면 구성): the inn, the expedition prep, the bag, the codex and
## the settings. It reads and changes the profile through Profile's own rules (unlock, merge, melt, reroll, the
## loadout) and asks main.gd to save after each change (changed) and to set off (depart).
## The inn is A4's yard (Sprites.inn_scene) with its three people at twice their size on FOLK_SPOTS; a person tapped
## opens their line of unlocks. The prep screen's characters are picked by their pictures, and its slots open a list
## from the bag to tap (no dragging). Words are Labels (C1).
## Everything is tapped or clicked (touch comes as a mouse click); Esc goes back.
extends Node2D

const Config := preload("res://src/sim/config.gd")
const Sprites := preload("res://src/art/sprites.gd")
const Painter := preload("res://src/art/painter.gd")
const UNPICKED := Color(0.62, 0.6, 0.68) # a character not picked, on the prep screen
const Story := preload("res://src/story.gd")
const Hud := preload("res://src/hud.gd")

signal changed # the profile changed: save it
signal depart # the prep screen's 출발

const INK := Color("#1b1726")
const PAPER := Color("#f3ecdc")
const GOLD := Color("#ffd96b")
const PANEL := Color(0.16, 0.13, 0.2, 0.94)
const DIM := Color(0.06, 0.05, 0.09, 0.82)
const GREY := Color("#8a8494")
const RED := Color("#e0483a")
const SMALL := 10
const BIG := 12
const HUGE := 16
const FEET := Vector2(20.0, 42.0)
const FOLK_SCALE := 2 # the inn's people are drawn at twice their size (a whole multiple, so they stay sharp): they are its buttons
## Where each stands (feet), for that size: 주모 before the porch, 보부상 by the 평상, 노도사 under the persimmon (A5's
## spots, Sprites.INN_SPOTS, moved out so the bigger bodies do not crowd each other or the eaves).
const FOLK_SPOTS := [Vector2(318.0, 268.0), Vector2(176.0, 338.0), Vector2(70.0, 262.0)]
const FACES := { "jumo": "jumo", "bob": "bobusang", "old": "nodosa" } # the inn's people's portraits (art A20: portrait_<this>)
const FACE_STAND_IN := Vector2(110.0, 132.0) # until art has drawn one
const FOLK_HIT := Rect2(-44.0, -92.0, 88.0, 112.0) # a person's tap area round their feet (their name under them)
const TOP_BUTTONS := ["codex", "bag", "settings"]
const TOP_NAMES := { "codex": "도감", "bag": "가방", "settings": "설정" }
const BUTTON := Vector2(64.0, 22.0)
const DEPART := Rect2(400.0, 486.0, 160.0, 32.0)
const LINE_PANEL := Rect2(470.0, 60.0, 460.0, 226.0) # right of the yard, clear of the people's spots (A5)
const TALK_BOX := Rect2(470.0, 300.0, 460.0, 120.0) # under the line: the talk
const CODEX_PAGES := ["신령과 신물", "요괴"]
const CODEX_SAY := Rect2(120.0, 420.0, 720.0, 56.0) # what the codex says of the entry tapped
const BACK := Rect2(20.0, 500.0, 90.0, 24.0)
const RESON_BOX := Rect2(600.0, 300.0, 340.0, 170.0) # the prep screen's resonance box: the nearest resonances and the co-op
const SLOT := 40.0 # a slot box on the prep and bag screens (ui_slot drawn 2x)
const BAG_AT := Vector2(40.0, 112.0)
const FILTERS := ["all", "spirit", "gear"]
const FILTER_NAMES := { "all": "전체", "spirit": "정령", "gear": "장비" }
const SORTS := ["old", "new", "kind", "level"]
const SORT_NAMES := { "old": "들어온 순", "new": "새것", "kind": "종류", "level": "레벨·등급" }
const BAG_COLUMNS := 10
const GEAR_ART := { "fan": "fan", "norigae": "norigae", "knife": "eunjangdo", "bell": "bells" } # gear ids -> art-4 names
const GRADE_ART := { 0.0: "low", 0.5: "mid", 1.0: "high" }
const GRADE_NAMES := { 0.0: "하", 0.5: "중", 1.0: "상" }

var profile
var screen := "inn" # "inn", "prep", "bag", "codex", "settings"
var person := "" # the inn person whose line is open, or ""
var picking = null # the prep screen's open list: { slot: 0 | 1 | "support", part: "gear" | "spirit" }, or null
var selected := 0 # the bag item tapped, or 0
var mode := "" # the bag's: "" or "merge" or "reroll" (waiting for the second item), "trait" (choosing a trait)
var second := 0 # the second item of a merge, while its trait is chosen
var note := "" # a line the bag shows after an action
var codex_page := 0 # 0: spirits, gear forms and resonances; 1: yokai
var codex_pick := "" # the codex entry tapped: a spirit, gear or yokai id (src/story.gd CODEX)
var bag_filter := "all" # the bag's: which type it shows
var bag_kind := "" # and which kind of it ("" for all)
var bag_sort := "old"
var steps := 0
var textures := {}
var labels: Array = []
var used := 0
var inn: ImageTexture


func _ready() -> void:
	inn = ImageTexture.create_from_image(Sprites._compose({ "size": Sprites.INN_SIZE, "layers": Sprites.inn_scene() }))


func open(p, which := "inn") -> void:
	profile = p
	screen = which
	person = ""
	picking = null
	selected = p.bag[0].id if which == "bag" and not p.bag.is_empty() else 0
	mode = ""
	visible = true
	queue_redraw()


func _process(_delta: float) -> void:
	if visible:
		steps += 1
		queue_redraw()


func _texture(name: String) -> ImageTexture:
	if not textures.has(name):
		textures[name] = ImageTexture.create_from_image(Sprites.image(name))
	return textures[name]


## The icon of a bag item: a spirit's orb at its level, a gear piece's icon in its grade's frame.
static func icon(it: Dictionary, frame := 0) -> String:
	if it.type == "spirit":
		return "orb_%s%d_%d" % [it.kind, clampi(it.level, 1, 3), frame]
	return "gear_%s_%s" % [GEAR_ART[it.kind], GRADE_ART.get(it.grade, "low")]


## A bag item's name and what it has, in words.
static func describe(it: Dictionary) -> String:
	if it.type == "spirit":
		return "%s령 %d레벨 · %s" % [Config.SPIRITS[it.kind].name, it.level, Config.TRAITS[it.trait].name]
	var line := "%s · %s %s" % [Config.GEAR[it.kind].name, Config.OPTIONS[it.option].name, GRADE_NAMES.get(it.grade, "하")]
	if it.get("option2", "") != "": # from 저승 어귀: two options
		line += " · %s %s" % [Config.OPTIONS[it.option2].name, GRADE_NAMES.get(it.get("grade2", 0.0), "하")]
	return line


func _label(text: String, at: Vector2, size: int, colour := PAPER, width := 0.0, centre := false) -> void:
	var l: Label
	if used < labels.size():
		l = labels[used]
	else:
		l = Label.new()
		l.add_theme_color_override("font_outline_color", INK)
		l.add_theme_constant_override("outline_size", 2)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		add_child(l)
		labels.append(l)
	used += 1
	var f := Hud.font(size)
	if f != null:
		l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	l.text = Hud.wrap_words(text, size, width) if width > 0.0 else text
	l.position = at
	l.size = Vector2(width, 0.0)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF # Hud.wrap_words breaks the lines, between words only
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centre else HORIZONTAL_ALIGNMENT_LEFT
	l.visible = true


func _button(r: Rect2, text: String, on := true, lit := false) -> void:
	draw_rect(r.grow(1.0), GOLD if lit else INK)
	draw_rect(r, PANEL if on else Color(PANEL, 0.5))
	_label(text, Vector2(r.position.x, r.position.y + (r.size.y - 14.0) / 2.0), BIG if r.size.y >= 28.0 else SMALL, PAPER if on else GREY, r.size.x, true)


## A character to pick on the prep screen: their picture standing in the button (the one picked breathes, the others
## stand still and dimmer), their name beside it.
func _character(r: Rect2, id: String, lit: bool) -> void:
	draw_rect(r.grow(1.0), GOLD if lit else INK)
	draw_rect(r, PANEL)
	var art: String = Config.CHARACTERS[id].art
	var frame: int = Painter.frame_at(Painter.TIMINGS[art].idle, steps, true) if lit else 0
	draw_texture(_texture(Painter.BODY % [art, "down", "idle", frame]), r.position + Vector2(2.0, (r.size.y - Sprites.MD_SIZE.y) / 2.0).round(), Color.WHITE if lit else UNPICKED)
	_label(Config.CHARACTERS[id].name, Vector2(r.position.x + Sprites.MD_SIZE.x, r.position.y + (r.size.y - 14.0) / 2.0), SMALL, PAPER if lit else GREY, r.size.x - Sprites.MD_SIZE.x, true)


# --- Where things are (also what a tap asks) -------------------------------------------------------------------

static func top_button(i: int) -> Rect2:
	return Rect2(Vector2(Config.VIEW.x - 20.0 - (TOP_BUTTONS.size() - i) * (BUTTON.x + 8.0), 16.0), BUTTON)


static func folk_rect(who: String) -> Rect2:
	var feet: Vector2 = FOLK_SPOTS[Config.FOLK[who].spot]
	return Rect2(feet + FOLK_HIT.position, FOLK_HIT.size)


## The unlock rows of an open line, in order.
static func line_of(who: String) -> Array:
	var ids: Array = Config.UNLOCKS.keys().filter(func(id): return Config.UNLOCKS[id].who == who)
	ids.sort_custom(func(a, b): return Config.UNLOCKS[a].order < Config.UNLOCKS[b].order)
	return ids


static func unlock_button(i: int) -> Rect2:
	return Rect2(LINE_PANEL.end.x - 90.0, LINE_PANEL.position.y + 66.0 + i * 40.0, 74.0, 24.0)


static func place_rect(i: int) -> Rect2:
	return Rect2(30.0, 90.0 + i * 54.0, 200.0, 44.0)


static func character_rect(i: int) -> Rect2:
	return Rect2(270.0 + i * 92.0, 74.0, 84.0, 50.0) # tall enough for the character's picture


## The prep screen's slot boxes: main attack and skill rows (gear, spirit), then the support's gear.
static func slot_rect(slot, part: String) -> Rect2:
	if typeof(slot) == TYPE_STRING:
		return Rect2(Vector2(470.0, 380.0), Vector2(SLOT, SLOT))
	return Rect2(Vector2(470.0 + (0 if part == "gear" else 56.0), 150.0 + slot * 70.0), Vector2(SLOT, SLOT))


static func support_rect(i: int) -> Rect2:
	return Rect2(270.0 + i * 92.0, 326.0, 84.0, 50.0)


static func list_rect(i: int) -> Rect2:
	return Rect2(Vector2(680.0, 90.0 + i * 30.0), Vector2(250.0, 26.0))


static func bag_rect(i: int) -> Rect2:
	return Rect2(BAG_AT + Vector2((i % BAG_COLUMNS) * (SLOT + 6.0), (i / BAG_COLUMNS) * (SLOT + 6.0)), Vector2(SLOT, SLOT))


static func bag_action(i: int) -> Rect2:
	return Rect2(620.0 + i * 104.0, 420.0, 96.0, 26.0)


static func toggle_rect(i: int) -> Rect2:
	return Rect2(330.0, 150.0 + i * 50.0, 300.0, 34.0)


## The bag items a prep slot's list offers: that part's type (gear or spirit).
func choices(part: String) -> Array:
	return profile.bag.filter(func(it): return it.type == part)


# --- Taps ------------------------------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	var click := event as InputEventMouseButton
	var k := event as InputEventKey
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		tap(click.position)
		get_viewport().set_input_as_handled()
	elif k != null and k.pressed and not k.echo and k.keycode == KEY_ESCAPE:
		back()
		get_viewport().set_input_as_handled()


func back() -> void:
	if picking != null:
		picking = null
	elif mode != "":
		mode = ""
	elif person != "":
		person = ""
	elif screen != "inn":
		screen = "inn"
	queue_redraw()


## What a tap at pos does on the screen up now.
func tap(pos: Vector2) -> void:
	match screen:
		"inn":
			_tap_inn(pos)
		"prep":
			_tap_prep(pos)
		"bag":
			_tap_bag(pos)
		"codex", "settings":
			_tap_other(pos)
	queue_redraw()


func _tap_inn(pos: Vector2) -> void:
	if person != "":
		var ids := line_of(person)
		for i in ids.size():
			if unlock_button(i).has_point(pos) and profile.unlock(ids[i]):
				note = "%s 열림" % Config.UNLOCKS[ids[i]].name
				changed.emit()
				return
		if not LINE_PANEL.has_point(pos):
			person = ""
		return
	for i in TOP_BUTTONS.size():
		if top_button(i).has_point(pos):
			screen = TOP_BUTTONS[i]
			selected = profile.bag[0].id if screen == "bag" and not profile.bag.is_empty() else 0
			mode = ""
			note = ""
			return
	if DEPART.has_point(pos):
		screen = "prep"
		return
	for who in Config.FOLK:
		if folk_rect(who).has_point(pos):
			person = who
			var talk = talk_of(profile, who)
			if talk != null and not profile.talks_read.has(talk.id): # opening it reads it
				profile.talks_read.append(talk.id)
				changed.emit()
			return


func _tap_prep(pos: Vector2) -> void:
	if picking != null:
		var list := choices(picking.part)
		for i in list.size() + 1:
			if list_rect(i).has_point(pos):
				set_slot(picking.slot, picking.part, 0 if i == list.size() else list[i].id)
				picking = null
				changed.emit()
				return
		picking = null
		return
	if BACK.has_point(pos):
		screen = "inn"
		return
	if DEPART.has_point(pos):
		if Config.PLACE_LIST[profile.loadout.place].open:
			depart.emit()
		return
	var places: Array = Config.PLACE_LIST.keys()
	for i in places.size():
		if place_rect(i).has_point(pos) and Config.PLACE_LIST[places[i]].open and profile.places().has(places[i]):
			profile.loadout.place = places[i]
			changed.emit()
			return
	var chars: Array = profile.characters()
	for i in chars.size():
		if character_rect(i).has_point(pos):
			profile.loadout.character = chars[i]
			changed.emit()
			return
		if support_rect(i).has_point(pos):
			profile.loadout.support = chars[i]
			changed.emit()
			return
	for slot in [0, 1, "support"]:
		for part in (["gear"] if typeof(slot) == TYPE_STRING else ["gear", "spirit"]):
			if slot_rect(slot, part).has_point(pos):
				picking = { "slot": slot, "part": part }
				return


## Puts an item (or nothing: 0) in a prep slot. An item already in another slot moves here.
func set_slot(slot, part: String, id: int) -> void:
	if id != 0:
		for s in profile.loadout.slots:
			if s[part] == id:
				s[part] = 0
		if part == "gear" and profile.loadout.support_gear == id:
			profile.loadout.support_gear = 0
	if typeof(slot) == TYPE_STRING:
		profile.loadout.support_gear = id
	else:
		profile.loadout.slots[slot][part] = id


func _tap_bag(pos: Vector2) -> void:
	if BACK.has_point(pos):
		screen = "inn"
		mode = ""
		return
	for i in FILTERS.size():
		if filter_rect(i).has_point(pos):
			bag_filter = FILTERS[i]
			bag_kind = ""
			return
	if kind_rect().has_point(pos):
		var kinds := _kinds()
		bag_kind = "" if kinds.is_empty() else (kinds[0] if bag_kind == "" else ("" if kinds.find(bag_kind) == kinds.size() - 1 else kinds[kinds.find(bag_kind) + 1]))
		return
	if sort_rect().has_point(pos):
		bag_sort = SORTS[(SORTS.find(bag_sort) + 1) % SORTS.size()]
		return
	if mode == "trait":
		for i in 2:
			if bag_action(i).has_point(pos):
				var keep: int = selected if i == 0 else second
				if profile.merge(selected, second, keep):
					note = "합쳤다: %s" % describe(profile.item(selected))
					changed.emit()
				mode = ""
				return
		mode = ""
		return
	var shown := shown_bag()
	for i in shown.size():
		if bag_rect(i).has_point(pos):
			var id: int = shown[i].id
			if mode == "merge":
				if profile.can_merge(selected, id):
					second = id
					mode = "trait"
				else:
					note = "같은 정령, 같은 레벨이어야 합친다 (상한 %d레벨)" % profile.spirit_cap()
					mode = ""
			elif mode == "reroll":
				if profile.reroll(selected, id):
					note = "다시 뽑았다: %s" % describe(profile.item(selected))
					changed.emit()
				else:
					note = "같은 장비가 하나 더 있어야 한다 (끼고 있지 않은 것)"
				mode = ""
			else:
				selected = id
				note = ""
			return
	var it = profile.item(selected)
	if it == null:
		return
	if bag_action(0).has_point(pos) and it.type == "spirit":
		mode = "merge"
		note = "합칠 정령을 고른다"
	elif bag_action(1).has_point(pos) and it.type == "spirit":
		if profile.release(selected):
			note = "돌려보냈다: 인연 +%d" % Config.LOOT.release
			selected = 0
			changed.emit()
		else:
			note = "끼고 있는 정령은 돌려보내지 못한다"
	elif bag_action(1).has_point(pos) and it.type == "gear":
		if profile.melt(selected):
			note = "녹였다: 인연 +%d" % Config.LOOT.melt
			selected = 0
			changed.emit()
		else:
			note = "끼고 있는 장비는 녹이지 못한다"
	elif bag_action(2).has_point(pos) and it.type == "gear":
		mode = "reroll"
		note = "옵션을 다시 뽑는 데 쓸 같은 장비를 고른다"


func _tap_other(pos: Vector2) -> void:
	if BACK.has_point(pos):
		screen = "inn"
		return
	if screen == "codex":
		_tap_codex(pos)
		return
	if screen == "settings":
		var keys: Array = profile.settings.keys()
		for i in keys.size():
			if toggle_rect(i).has_point(pos):
				profile.settings[keys[i]] = not profile.settings[keys[i]]
				changed.emit()


# --- Drawing ---------------------------------------------------------------------------------------------------

func _draw() -> void:
	used = 0
	if profile != null:
		match screen:
			"inn":
				_inn()
			"prep":
				_prep()
			"bag":
				_bag()
			"codex":
				_codex()
			"settings":
				_settings()
	for i in range(used, labels.size()):
		labels[i].visible = false


func _points() -> void:
	draw_texture_rect(_texture("ui_inyeon"), Rect2(20.0, 18.0, 24.0, 22.0), false)
	_label("인연 %d" % profile.inyeon, Vector2(50.0, 20.0), BIG, GOLD)


func _inn() -> void:
	draw_texture(inn, Vector2.ZERO)
	for who in Config.FOLK:
		var feet: Vector2 = FOLK_SPOTS[Config.FOLK[who].spot]
		var talking: bool = who == person
		var timing: Array = Sprites.FOLK_TIMING["talk" if talking else "idle"]
		var total := 0
		for d in timing:
			total += d
		var t := posmod(steps + Config.FOLK[who].spot * 11, total)
		var frame := 0
		var end := 0
		for i in timing.size():
			end += timing[i]
			if t < end:
				frame = i
				break
		var tex := _texture("%s_%s%d" % [Config.FOLK[who].art, "talk" if talking else "idle", frame])
		draw_texture_rect(tex, Rect2((feet - FEET * FOLK_SCALE).round(), tex.get_size() * FOLK_SCALE), false)
		_label(Config.FOLK[who].name, feet + Vector2(-40.0, 4.0), SMALL, GOLD if profile.next_in_line(who) != "" and profile.can_unlock(profile.next_in_line(who)) else PAPER, 80.0, true)
	_points()
	for i in TOP_BUTTONS.size():
		_button(top_button(i), TOP_NAMES[TOP_BUTTONS[i]])
	_button(DEPART, "원정 떠나기", true, true)
	_label("원정 %d번 · 성공 %d번" % [profile.runs, profile.wins], Vector2(20.0, 46.0), SMALL, PAPER)
	var fresh: Array = talks_ready(profile).map(func(t): return Config.FOLK[t.who].name)
	if not fresh.is_empty(): # 새 대화 알림 (화면 구성): who has something to say
		var names := []
		for n in fresh:
			if not names.has(n):
				names.append(n)
		_label("새 이야기: " + " · ".join(names), Vector2(0.0, 438.0), BIG, GOLD, Config.VIEW.x, true)
	if note != "":
		_label(note, Vector2(0.0, 456.0), SMALL, GOLD, Config.VIEW.x, true)
	if person != "":
		_line(person)


## A person's line: their unlocks in order, on a rope of beads (open, or not yet), each with its cost and, for the
## next one, a button to buy it; under it, the newest talk they have opened (src/story.gd).
func _line(who: String) -> void:
	draw_rect(LINE_PANEL.grow(2.0), GOLD)
	draw_rect(LINE_PANEL, PANEL)
	_label(Config.FOLK[who].name, LINE_PANEL.position + Vector2(16.0, 10.0), HUGE, GOLD)
	_label(Config.FOLK[who].line, LINE_PANEL.position + Vector2(16.0, 36.0), SMALL, PAPER, LINE_PANEL.size.x - 32.0)
	var ids := line_of(who)
	var rope := _texture("ui_rope")
	for i in ids.size():
		var row: Dictionary = Config.UNLOCKS[ids[i]]
		var y: float = LINE_PANEL.position.y + 70.0 + i * 40.0
		var open: bool = profile.unlocked.has(ids[i])
		if i < ids.size() - 1:
			for k in 5:
				draw_texture_rect(rope, Rect2(LINE_PANEL.position.x + 22.0, y + 14.0 + k * 5.0, 2.0, 8.0), false)
		draw_texture_rect(_texture("ui_bead_open" if open else "ui_bead_locked"), Rect2(LINE_PANEL.position.x + 16.0, y, 16.0, 16.0), false)
		_label(row.name, Vector2(LINE_PANEL.position.x + 42.0, y), BIG, PAPER if open else GREY)
		var what: String = "열림" if open else "인연 %d" % row.cost
		_label(what, Vector2(LINE_PANEL.position.x + 180.0, y + 2.0), SMALL, GOLD if open else PAPER)
		if not open and profile.next_in_line(who) == ids[i]:
			_button(unlock_button(i), "열기", profile.can_unlock(ids[i]), profile.can_unlock(ids[i]))
	var talk = talk_of(profile, who)
	var face := Hud.portrait(FACES.get(who, who))
	var face_size: Vector2 = Vector2(_texture(face).get_size()) if face != "" else FACE_STAND_IN
	var face_at := Vector2(TALK_BOX.position.x + 8.0, TALK_BOX.end.y - face_size.y) # the person stands at the talk's left, their shoulders on its bottom edge
	if talk != null: # the talk this person has opened (the newest), under the line
		draw_rect(TALK_BOX.grow(2.0), GOLD)
		draw_rect(TALK_BOX, PANEL)
		_label("
".join(talk.lines), TALK_BOX.position + Vector2(face_size.x + 24.0, 12.0), SMALL, PAPER, TALK_BOX.size.x - face_size.x - 40.0)
	else: # no talk yet: a plate behind the portrait alone
		draw_rect(Rect2(face_at, face_size).grow(6.0), GOLD)
		draw_rect(Rect2(face_at, face_size).grow(4.0), PANEL)
	if face != "":
		draw_texture(_texture(face), face_at.round())
	else:
		draw_rect(Rect2(face_at, face_size), INK)


func _prep() -> void:
	draw_texture(inn, Vector2.ZERO)
	draw_rect(Rect2(Vector2.ZERO, Config.VIEW), DIM)
	_label("원정 준비", Vector2(0.0, 20.0), HUGE, GOLD, Config.VIEW.x, true)
	_points()
	_label("장소", Vector2(30.0, 70.0), BIG, GOLD)
	var places: Array = Config.PLACE_LIST.keys()
	for i in places.size():
		var id: String = places[i]
		var r := place_rect(i)
		var known: bool = profile.places().has(id)
		var can: bool = known and Config.PLACE_LIST[id].open
		draw_rect(r.grow(1.0), GOLD if profile.loadout.place == id else INK)
		draw_rect(r, PANEL if can else Color(PANEL, 0.5))
		_label(Config.PLACE_LIST[id].name, r.position + Vector2(10.0, 4.0), BIG, PAPER if can else GREY)
		var sub := "잘 나오는 것: %s령, %s" % [Config.SPIRITS[Config.PLACE_LIST[id].spirit].name, Config.GEAR[Config.PLACE_LIST[id].gear].name]
		if profile.deep_open.has(id): # its boss has fallen: 저승 어귀 opens through it
			sub += " · 저승 어귀" + (" (비결)" if profile.chasa_down.has(id) else "")
		_label(sub if can else ("열림 · 5단계부터 갈 수 있다" if known else "보부상에게서 연다"), r.position + Vector2(10.0, 24.0), SMALL, PAPER if can else GREY)
		if not known:
			draw_texture_rect(_texture("ui_lock"), Rect2(r.end.x - 26.0, r.position.y + 10.0, 20.0, 22.0), false)
	_label("주 캐릭터", Vector2(270.0, 56.0), BIG, GOLD)
	var chars: Array = profile.characters()
	for i in chars.size():
		_character(character_rect(i), chars[i], profile.loadout.character == chars[i])
	for slot in 2:
		_label(["주 공격", "보조 기술"][slot], Vector2(270.0, 160.0 + slot * 70.0), BIG, PAPER)
		for part in ["gear", "spirit"]:
			_slot_box(slot_rect(slot, part), profile.loadout.slots[slot][part], picking != null and picking.slot is int and picking.slot == slot and picking.part == part)
		var line := []
		for part in ["gear", "spirit"]:
			var it = profile.item(profile.loadout.slots[slot][part])
			if it != null:
				line.append(describe(it))
		_label(" / ".join(line) if not line.is_empty() else "비어 있음 (기본형)", Vector2(270.0, 182.0 + slot * 70.0), SMALL, PAPER, 190.0)
	_label("보조 캐릭터", Vector2(270.0, 308.0), BIG, PAPER)
	for i in chars.size():
		_character(support_rect(i), chars[i], profile.loadout.support == chars[i])
	_label("보조의 장비", Vector2(270.0, 390.0), SMALL, PAPER)
	_slot_box(slot_rect("support", "gear"), profile.loadout.support_gear, picking != null and typeof(picking.slot) == TYPE_STRING)
	var reson := RESON_BOX
	draw_rect(reson.grow(1.0), INK)
	draw_rect(reson, Color(PANEL, 0.8))
	_label("공명", reson.position + Vector2(10.0, 6.0), BIG, GOLD)
	var rs: Array = profile.resonance_status()
	var coop_line = null
	if not rs.is_empty() and rs[-1].key.begins_with("coop:"):
		coop_line = rs.pop_back()
	for i in mini(4, rs.size()):
		var r: Dictionary = rs[i]
		var y := reson.position.y + 32.0 + i * 22.0
		_label(r.name, Vector2(reson.position.x + 10.0, y), SMALL, PAPER if r.have > 0 else GREY)
		_label("완성" if r.done else "재료 %d/3" % r.have, Vector2(reson.position.x + 120.0, y), SMALL, GOLD if r.done else (PAPER if r.have > 0 else GREY))
		if r.done:
			_label(Config.RESONANCES[r.key].text, Vector2(reson.position.x + 180.0, y), SMALL, PAPER, 140.0)
	var cy := reson.position.y + 32.0 + 4 * 22.0 + 6.0
	if coop_line != null:
		_label("협공 %s: %s" % [coop_line.name, Config.COOPS[coop_line.key.trim_prefix("coop:")].text], Vector2(reson.position.x + 10.0, cy), SMALL, GOLD, reson.size.x - 20.0)
	else:
		_label("협공: 보조 캐릭터를 다르게 고르면 생긴다", Vector2(reson.position.x + 10.0, cy), SMALL, GREY, reson.size.x - 20.0)
	_button(BACK, "돌아가기")
	_button(DEPART, "출발", Config.PLACE_LIST[profile.loadout.place].open, true)
	if picking != null:
		_list(choices(picking.part))


func _slot_box(r: Rect2, id: int, lit: bool) -> void:
	draw_texture_rect(_texture("ui_slot_selected" if lit else "ui_slot"), r, false)
	var it = profile.item(id)
	if it != null:
		draw_texture_rect(_texture(icon(it, (steps / 10) % 4)), Rect2(r.position + Vector2(4.0, 2.0), Vector2(32.0, 36.0) if it.type == "spirit" else Vector2(32.0, 32.0)), false)


## The list a prep slot opened: the bag's items of that type, then 비우기.
func _list(items: Array) -> void:
	var box := Rect2(670.0, 60.0, 270.0, 30.0 * (items.size() + 1) + 40.0)
	draw_rect(box.grow(2.0), GOLD)
	draw_rect(box, PANEL)
	_label("가방에서 고르기", Vector2(box.position.x + 10.0, box.position.y + 6.0), SMALL, GOLD)
	for i in items.size() + 1:
		var r := list_rect(i)
		if i == items.size():
			_button(r, "비우기")
			continue
		var it: Dictionary = items[i]
		draw_rect(r, Color(INK, 0.6))
		draw_texture_rect(_texture(icon(it)), Rect2(r.position + Vector2(4.0, 3.0), Vector2(20.0, 20.0)), false)
		_label(describe(it) + (" (끼는 중)" if profile.equipped(it.id) else ""), r.position + Vector2(30.0, 5.0), SMALL, PAPER)


func _bag() -> void:
	draw_texture(inn, Vector2.ZERO)
	draw_rect(Rect2(Vector2.ZERO, Config.VIEW), DIM)
	_label("가방", Vector2(0.0, 20.0), HUGE, GOLD, Config.VIEW.x, true)
	_points()
	_bag_bar()
	var shown := shown_bag()
	for i in shown.size():
		var it: Dictionary = shown[i]
		var r := bag_rect(i)
		var lit: bool = it.id == selected or (mode == "trait" and it.id == second)
		draw_texture_rect(_texture("ui_slot_selected" if lit else "ui_slot"), r, false)
		draw_texture_rect(_texture(icon(it, (steps / 10 + i) % 4)), Rect2(r.position + Vector2(4.0, 2.0), Vector2(32.0, 36.0) if it.type == "spirit" else Vector2(32.0, 32.0)), false)
		if profile.equipped(it.id):
			draw_rect(Rect2(r.end - Vector2(8.0, 8.0), Vector2(6.0, 6.0)), GOLD)
	if profile.bag.is_empty():
		_label("비어 있다. 원정에서 혼불과 장비를 가져온다", BAG_AT + Vector2(0.0, 10.0), BIG, PAPER)
	var it = profile.item(selected)
	var panel := Rect2(600.0, 80.0, 330.0, 320.0)
	draw_rect(panel, Color(INK, 0.6))
	if it != null:
		draw_texture_rect(_texture(icon(it, (steps / 10) % 4)), Rect2(panel.position + Vector2(130.0, 16.0), Vector2(64.0, 72.0) if it.type == "spirit" else Vector2(64.0, 64.0)), false)
		_label(describe(it), panel.position + Vector2(0.0, 100.0), BIG, PAPER, panel.size.x, true)
		var says: String = ("개성: " + Config.TRAITS[it.trait].name) if it.type == "spirit" else "형태: %s" % Config.FORMS[Config.GEAR[it.kind].form].name
		_label(says, panel.position + Vector2(0.0, 124.0), SMALL, GOLD, panel.size.x, true)
		if profile.equipped(it.id):
			_label("원정 준비에서 끼고 있다", panel.position + Vector2(0.0, 146.0), SMALL, PAPER, panel.size.x, true)
	if mode == "trait":
		var a = profile.item(selected)
		var b = profile.item(second)
		_label("남길 개성을 고른다", Vector2(600.0, 396.0), SMALL, GOLD)
		_button(bag_action(0), Config.TRAITS[a.trait].name, true, true)
		_button(bag_action(1), Config.TRAITS[b.trait].name, true, true)
	elif it != null:
		_button(bag_action(0), "합치기", it.type == "spirit", mode == "merge")
		if it.type == "spirit":
			_button(bag_action(1), "돌려보내기 (+%d)" % Config.LOOT.release, profile.can_release(it.id))
		else:
			_button(bag_action(1), "녹이기 (+%d)" % Config.LOOT.melt, profile.can_melt(it.id))
		_button(bag_action(2), "다시 뽑기", it.type == "gear", mode == "reroll")
	if note != "":
		_label(note, Vector2(0.0, 460.0), SMALL, GOLD, Config.VIEW.x, true)
	_button(BACK, "돌아가기")


func _codex() -> void:
	draw_texture(inn, Vector2.ZERO)
	draw_rect(Rect2(Vector2.ZERO, Config.VIEW), DIM)
	_label("도감", Vector2(0.0, 20.0), HUGE, GOLD, Config.VIEW.x, true)
	for i in CODEX_PAGES.size():
		_button(codex_tab(i), CODEX_PAGES[i], true, codex_page == i)
	if codex_pick != "":
		draw_rect(CODEX_SAY, Color(PANEL, 0.9))
		_label(Story.CODEX.get(codex_pick, ""), CODEX_SAY.position + Vector2(12.0, 8.0), SMALL, PAPER, CODEX_SAY.size.x - 24.0)
	if codex_page == 1:
		_yokai()
		_button(BACK, "돌아가기")
		return
	var rows := [["정령", "spirit", Config.SPIRITS.keys()], ["장비 형태", "form", Config.FORMS.keys()], ["공명", "", []]]
	for r in rows.size():
		var y := 100.0 + r * 120.0
		_label(rows[r][0], Vector2(120.0, y), BIG, GOLD)
		for i in rows[r][2].size():
			var id: String = rows[r][2][i]
			var at := Vector2(280.0 + i * 120.0, y - 10.0)
			var seen: bool = profile.codex[rows[r][1]].has(id)
			var name := "orb_%s1_0" % id if r == 0 else "gear_icon_%s" % GEAR_ART[_gear_of(id)]
			draw_texture_rect(_texture(name if seen else "ui_codex_empty"), Rect2(at, Vector2(48.0, 48.0)), false)
			var label: String = (Config.SPIRITS[id].name + "령" if r == 0 else Config.FORMS[id].name) if seen else "?"
			_label(label, at + Vector2(-20.0, 52.0), SMALL, PAPER, 88.0, true)
	var all: Array = Config.RESONANCES.keys() + Config.COOPS.keys().map(func(k): return "coop:" + k)
	for i in all.size():
		var key: String = all[i]
		var seen: bool = profile.codex.resonance.has(key)
		var nm: String = (Config.COOPS[key.trim_prefix("coop:")].name if key.begins_with("coop:") else Config.RESONANCES[key].name)
		var at := Vector2(280.0 + (i % 5) * 130.0, 330.0 + (i / 5) * 26.0)
		var shown: String = ("협공 " if key.begins_with("coop:") else "") + nm if seen else ("비결: " + _parts(key) if profile.secrets.has(key) else "?")
		_label(shown, at, SMALL, GOLD if seen else (PAPER if profile.secrets.has(key) else GREY), 124.0)
	_button(BACK, "돌아가기")


static func _gear_of(form: String) -> String:
	for g in Config.GEAR:
		if Config.GEAR[g].form == form:
			return g
	return "fan"


func _settings() -> void:
	draw_texture(inn, Vector2.ZERO)
	draw_rect(Rect2(Vector2.ZERO, Config.VIEW), DIM)
	_label("설정", Vector2(0.0, 20.0), HUGE, GOLD, Config.VIEW.x, true)
	var names := { "sharp": "선명하게 (정수 배율만)", "auto": "주 공격 자동", "music": "음악 (효과음은 그대로)" }
	var keys: Array = profile.settings.keys()
	for i in keys.size():
		_button(toggle_rect(i), "%s: %s" % [names.get(keys[i], keys[i]), "켬" if profile.settings[keys[i]] else "끔"], true, profile.settings[keys[i]])
	_button(BACK, "돌아가기")


static func filter_rect(i: int) -> Rect2:
	return Rect2(40.0 + i * 70.0, 70.0, 64.0, 24.0)


static func kind_rect() -> Rect2:
	return Rect2(260.0, 70.0, 120.0, 24.0)


static func sort_rect() -> Rect2:
	return Rect2(390.0, 70.0, 130.0, 24.0)


## The kinds the bag's filter steps through: the spirits or the gear pieces (none for 전체).
func _kinds() -> Array:
	match bag_filter:
		"spirit":
			return Config.SPIRITS.keys()
		"gear":
			return Config.GEAR.keys()
	return []


## The bag as the filter and the sort show it (자는 동안 정한 것: 종류·레벨로 거르고 정렬).
func shown_bag() -> Array:
	var out: Array = profile.bag.filter(func(it): return (bag_filter == "all" or it.type == bag_filter) and (bag_kind == "" or it.kind == bag_kind))
	match bag_sort:
		"kind":
			out.sort_custom(func(a, b): return a.type < b.type or (a.type == b.type and (a.kind < b.kind or (a.kind == b.kind and a.id < b.id))))
		"level":
			out.sort_custom(func(a, b): return _rank(a) > _rank(b) or (_rank(a) == _rank(b) and a.id < b.id))
		"new":
			out.sort_custom(func(a, b): return a.id > b.id)
	return out


static func _rank(it: Dictionary) -> float:
	return it.level if it.type == "spirit" else 1.0 + it.grade * 2.0


func _bag_bar() -> void:
	for i in FILTERS.size():
		_button(filter_rect(i), FILTER_NAMES[FILTERS[i]], true, bag_filter == FILTERS[i])
	var kname := "모두"
	if bag_kind != "":
		kname = Config.SPIRITS[bag_kind].name + "령" if bag_filter == "spirit" else Config.GEAR[bag_kind].name
	_button(kind_rect(), "종류: " + kname, bag_filter != "all")
	_button(sort_rect(), "정렬: " + SORT_NAMES[bag_sort])


# --- The story (stage 6: src/story.gd) ------------------------------------------------------------------------

## The talks that have opened (Story.TALKS: their when is met) and not been read yet, in their order.
static func talks_ready(p) -> Array:
	return Story.TALKS.filter(func(t): return opened(p, t) and not p.talks_read.has(t.id))


## Whether a talk's when is met: its unlock bought, that many expeditions home, 저승차사 downed through that many places.
static func opened(p, t: Dictionary) -> bool:
	var w: Dictionary = t.when
	if w.has("unlock") and not p.unlocked.has(w.unlock):
		return false
	if p.runs < w.get("runs", 0) or p.chasa_down.size() < w.get("chasa", 0):
		return false
	return true


## The talk a person shows when tapped: their first unread one that has opened, else the last they have read, or null.
static func talk_of(p, who: String):
	var mine: Array = Story.TALKS.filter(func(t): return t.who == who and opened(p, t))
	for t in mine:
		if not p.talks_read.has(t.id):
			return t
	return mine.back() if not mine.is_empty() else null


static func codex_tab(i: int) -> Rect2:
	return Rect2(330.0 + i * 156.0, 50.0, 140.0, 24.0)


## A codex entry's box: on the first page the spirit (row 0) or gear form (row 1) at i; on the yokai page the i-th.
static func codex_rect(row: int, i: int) -> Rect2:
	if row == 2:
		return Rect2(140.0 + (i % 5) * 140.0, 100.0 + (i / 5) * 100.0, 120.0, 80.0)
	return Rect2(Vector2(280.0 + i * 120.0, 90.0 + row * 120.0), Vector2(48.0, 48.0))


## The yokai in the codex's order (Config.ENEMIES, the 혼 aside).
static func yokai() -> Array:
	return Config.ENEMIES.keys().filter(func(k): return k != "hon")


func _tap_codex(pos: Vector2) -> void:
	for i in CODEX_PAGES.size():
		if codex_tab(i).has_point(pos):
			codex_page = i
			codex_pick = ""
			return
	if codex_page == 1:
		var ks := yokai()
		for i in ks.size():
			if codex_rect(2, i).has_point(pos) and profile.codex.yokai.has(ks[i]):
				codex_pick = ks[i]
		return
	for i in Config.SPIRITS.size():
		var id: String = Config.SPIRITS.keys()[i]
		if codex_rect(0, i).has_point(pos) and profile.codex.spirit.has(id):
			codex_pick = id
	for i in Config.FORMS.size():
		var form: String = Config.FORMS.keys()[i]
		if codex_rect(1, i).has_point(pos) and profile.codex.form.has(form):
			codex_pick = _gear_of(form)


## The codex's yokai page: each yokai met (downed and brought home) by name, the rest "?"; one tapped says its line.
func _yokai() -> void:
	var ks := yokai()
	for i in ks.size():
		var r := codex_rect(2, i)
		var seen: bool = profile.codex.yokai.has(ks[i])
		draw_rect(r, Color(PANEL, 0.7) if seen else Color(INK, 0.5))
		_label(Config.ENEMIES[ks[i]].name if seen else "?", r.position + Vector2(0.0, 30.0), BIG, GOLD if codex_pick == ks[i] else (PAPER if seen else GREY), r.size.x, true)


## A resonance's parts in words, for its secret (공명 비결): character · gear · spirit.
static func _parts(key: String) -> String:
	var p: PackedStringArray = key.split("/")
	return "%s·%s·%s" % [Config.CHARACTERS[p[0]].name, Config.GEAR[p[1]].name, Config.SPIRITS[p[2]].name]
