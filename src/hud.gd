## The expedition's HUD (docs/CONCEPT.md, 화면 구성) and its two screens. HUD: his hp at the top left, the segment's
## progress at the top middle (a bar for the wave's time, until the boss is up, and five marks, the done ones gold and
## this one lit), the boss's hp and name at the bottom middle. The card screen while the world picks (World.offer): three cards with
## their art-3 icons (card_<id>), names, levels and what they do, the one in focus framed; keys 1 2 3 or a click take
## one, R draws again. The result screen once the expedition is over: won or fallen, how far, kills, time, the cards
## taken; a press starts a new one (src/main.gd). Words are Labels (C1) in the pixel font; it reads the world only (D4).
extends Node2D

const Config := preload("res://src/sim/config.gd")
const Sprites := preload("res://src/art/sprites.gd")
const Painter := preload("res://src/art/painter.gd")
const Story := preload("res://src/story.gd")

const HP_AT := Vector2(20.0, 18.0) # the first hp mark's middle
const HP_GAP := 18.0
const HP_SIZE := 6.0 # half a mark's height
const BAR := Rect2(380.0, 14.0, 200.0, 6.0) # the wave's time
const MARK_GAP := 14.0
const MARK_SIZE := 3.0
const MARK_Y := 30.0
## The boss's hp is at the bottom middle, its name over it: at the top a boss standing by the field's upper edge was
## behind its own bar. The bottom middle is clear of the skills (left) and the touch buttons (right).
const BOSS_BAR := Rect2(330.0, 520.0, 300.0, 7.0)
const BOSS_NAME_Y := 502.0
const NAME_BACK := Color(0.1, 0.09, 0.15, 0.6)
const CARD_SIZE := Vector2(200.0, 150.0)
const CARD_GAP := 24.0
const CARD_Y := 170.0
const ICON_SCALE := 4 # a card's 16x16 icon drawn this many times its size
const RESULT_ICON := 2
const INK := Color("#1b1726")
const RED := Color("#e0483a")
const EMPTY := Color("#3a3550")
const GOLD := Color("#ffd96b")
const PAPER := Color("#f3ecdc")
const PANEL := Color("#2a2433")
const DIM := Color(0.05, 0.04, 0.08, 0.6)
const WON := Color(1.0, 0.85, 0.45, 0.22)
const FELL := Color(0.25, 0.02, 0.05, 0.55)
const SMALL := 10
const BIG := 12
const HUGE := 16
const FONT_FILES := { SMALL: "res://assets/fonts/Galmuri9.woff", BIG: "res://assets/fonts/Galmuri11-Bold.woff", HUGE: "res://assets/fonts/Galmuri14.woff" }
const WHY := { "elite": "정예를 쓰러뜨렸다", "segment": "구간을 지났다", "shrine": "성황당 돌탑에 빌었다" }
const KINDS := { "stat": "수치", "rule": "규칙", "build": "빌드", "support": "보조", "combo": "결합" }
const OUTLINE := 2
const GEAR_ART := { "fan": "fan", "norigae": "norigae", "knife": "eunjangdo", "bell": "bells" }
const GRADE_ART := { 0.0: "low", 0.5: "mid", 1.0: "high" }
const UNDER := Color(0.2, 0.16, 0.32, 0.72) # the choice screen fades toward 저승 어귀
const CHOICE_SIZE := Vector2(250.0, 74.0) # 돌아가기 / 더 깊이 가기
const CHOICE_Y := 404.0
const RIFT_SCALE := 3
const SPRITES_FILE := "res://src/art/sprites.gd"
const FONT_OK := "# fonts-ok"

static var _fonts := {}

## A boss's coming (화면 분위기 판, art A20's portrait_<boss>): the first time a boss stands on the field the fight
## holds INTRO steps while a band shows its portrait and its name; a press after INTRO_FIRM steps ends it at once.
## The world is not stepped meanwhile (main.gd), so it is a pause, not a rule: the replay and the golden never see it.
const INTRO := 96
const INTRO_FIRM := 14 # a press this early is taken for the fight's, not for skipping
const INTRO_IN := 16 # steps the band, the portrait and the name take to come in
const INTRO_BAND := Rect2(0.0, 158.0, 960.0, 204.0)
const INTRO_BACK := Color(0.05, 0.04, 0.08, 0.82)
const INTRO_FACE_X := 700.0 # the portrait's middle, come in
const INTRO_NAME_AT := Vector2(150.0, 232.0)
const INTRO_SLIDE := 60.0 # px the portrait and the name slide as they come in
const INTRO_KEYS := ["attack", "skill", "dodge"]

var intro := "" # the boss being shown, or ""
var intro_t := 0 # steps it has been shown

var world
var returned := {} # what the expedition brought home (Profile.return_from), for the result screen
var focus := 0 # the card in focus on the card screen
var textures := {}
var labels: Array = [] # Labels made as they are needed, reused each frame
var used := 0


static func font(size: int) -> Font:
	if not _fonts.has(size):
		var f := FontFile.new()
		if f.load_dynamic_font(FONT_FILES[size]) != OK:
			f = null
		if f != null:
			f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
			f.hinting = TextServer.HINTING_NONE
			f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
			f.allow_system_fallback = true
		_fonts[size] = f
	return _fonts[size]


## A4: every character in a string in src/ that is not plain ASCII is in each pixel font, so no word falls back to
## another font. src/art/sprites.gd's strings are pixel grids, never shown, and a line marked FONT_OK is skipped
## (the selftest's own missing character). Plus its own bad/good pair.
static func font_problems() -> Array:
	var out := []
	if not missing("가·").is_empty() or missing("ก").is_empty(): # fonts-ok: the selftest's missing character
		out.append("[A4] selftest: the font check does not tell a covered character from a missing one.")
	var strings := RegEx.create_from_string("\"[^\"]*\"")
	for path in _scripts("res://src"):
		if path == SPRITES_FILE:
			continue
		for line in FileAccess.get_file_as_string(path).split("\n"):
			if line.contains(FONT_OK):
				continue
			for m in strings.search_all(line):
				for c in missing(m.get_string()):
					out.append("%s: [A4] '%s' (U+%04X) is not in the pixel font. Fix: use another character." % [path, c, c.unicode_at(0)])
	return out


static func missing(text: String) -> Array:
	var out := []
	for i in text.length():
		var c := text.unicode_at(i)
		if c <= 0x7e or out.has(char(c)):
			continue
		for size in FONT_FILES:
			var f := font(size)
			if f == null or not f.has_char(c):
				out.append(char(c))
				break
	return out


static func _scripts(dir: String) -> Array:
	var out := []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for sub in d.get_directories():
		out.append_array(_scripts(dir.path_join(sub)))
	return out


## The boss on the field that has not been met yet, or null: one that is a boss, alive, and not in met (which
## main.gd keeps for the expedition, by the body). Marks it met.
static func newly_met(w, met: Dictionary):
	for e in w.enemies:
		if e.boss and not e.dead and not met.has(e.get_instance_id()):
			met[e.get_instance_id()] = true
			return e
	return null


## Whether a boss's coming is over after t steps with these presses: its time is up, or a press came after INTRO_FIRM.
static func intro_over(t: int, pressed: Dictionary) -> bool:
	return t >= INTRO or (t >= INTRO_FIRM and INTRO_KEYS.any(func(k): return pressed.has(k)))


## The picture of someone's face (art A20), or "" where art has not drawn it.
static func portrait(who: String) -> String:
	var name := "portrait_%s" % who
	return name if Sprites.SPRITES.has(name) else ""


func show_intro(kind: String, t: int) -> void:
	intro = kind
	intro_t = t
	queue_redraw()


func _intro() -> void:
	var come: float = clampf(float(intro_t) / INTRO_IN, 0.0, 1.0)
	var ease_in: float = 1.0 - (1.0 - come) * (1.0 - come)
	var band := Rect2(INTRO_BAND.position.x, INTRO_BAND.get_center().y - INTRO_BAND.size.y * ease_in / 2.0, INTRO_BAND.size.x, INTRO_BAND.size.y * ease_in)
	draw_rect(band, INTRO_BACK)
	draw_rect(Rect2(band.position, Vector2(band.size.x, 1.0)), GOLD)
	draw_rect(Rect2(band.position.x, band.end.y - 1.0, band.size.x, 1.0), GOLD)
	var face := portrait(intro)
	if face != "":
		var tex := _texture(face)
		var at := Vector2(INTRO_FACE_X - tex.get_width() / 2.0 + INTRO_SLIDE * (1.0 - ease_in), INTRO_BAND.end.y - tex.get_height())
		draw_texture(tex, at.round(), Color(1, 1, 1, ease_in))
	if come >= 1.0:
		var at2 := INTRO_NAME_AT
		_label(Config.ENEMIES[intro].name, at2, HUGE, GOLD)
		_label(Config.PLACES[world.ground_place()].name, at2 + Vector2(0.0, 26.0), SMALL, PAPER)
		draw_rect(Rect2(at2 + Vector2(0.0, 22.0), Vector2(120.0, 1.0)), GOLD)


func show_world(w) -> void:
	world = w
	focus = clampi(focus, 0, 1 if w.phase == "choice" else maxi(0, w.offer.size() - 1))
	queue_redraw()


## Which card of the offer a click at pos is on (from 0), or -1.
func card_at(pos: Vector2) -> int:
	if world != null and world.phase == "choice":
		for i in 2:
			if choice_rect(i).has_point(pos):
				return i
		return -1
	if world == null or world.phase != "pick":
		return -1
	for i in world.offer.size():
		if card_rect(i, world.offer.size()).has_point(pos):
			return i
	return -1


static func card_rect(i: int, count: int) -> Rect2:
	var total := count * CARD_SIZE.x + (count - 1) * CARD_GAP
	return Rect2(Vector2((Config.VIEW.x - total) / 2.0 + i * (CARD_SIZE.x + CARD_GAP), CARD_Y), CARD_SIZE)


func _texture(name: String) -> ImageTexture:
	if not textures.has(name):
		textures[name] = ImageTexture.create_from_image(Sprites.image(name))
	return textures[name]


func _label(text: String, at: Vector2, size: int, colour := PAPER, width := 0.0, centre := false) -> void:
	var l: Label
	if used < labels.size():
		l = labels[used]
	else:
		l = Label.new()
		l.add_theme_color_override("font_outline_color", INK)
		l.add_theme_constant_override("outline_size", OUTLINE)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		add_child(l)
		labels.append(l)
	used += 1
	var f := font(size)
	if f != null:
		l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	l.text = wrap_words(text, size, width) if width > 0.0 else text
	l.position = at
	l.size = Vector2(width, 0.0)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF # the lines are broken here (wrap_words), between words only
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centre else HORIZONTAL_ALIGNMENT_LEFT
	l.visible = true


## text broken into lines no wider than width in the size's font, only at its spaces: a Korean word (어절) is never
## cut in two, which the engine's own wrapping did ("인연 2" / "배"). A word wider than the width keeps its own line.
static func wrap_words(text: String, size: int, width: float) -> String:
	var f := font(size)
	if f == null or width <= 0.0:
		return text
	var lines := []
	for para in text.split("\n"):
		var line := ""
		for word in para.split(" "):
			var longer: String = word if line == "" else line + " " + word
			if line != "" and f.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
				lines.append(line)
				line = word
			else:
				line = longer
		lines.append(line)
	return "\n".join(lines)


## How wide a line of text is in the size's font.
static func text_width(text: String, size: int) -> float:
	var f := font(size)
	return f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x if f != null else text.length() * size * 0.6


func _draw() -> void:
	used = 0
	if world != null:
		_bars()
		if world.phase == "pick":
			_cards()
		elif world.phase == "choice":
			_choice()
		elif world.phase == "won" or world.phase == "dead":
			_result()
		if intro != "":
			_intro()
	for i in range(used, labels.size()):
		labels[i].visible = false


func _bars() -> void:
	var p = world.player
	for i in p.max_hp:
		_diamond(HP_AT + Vector2(HP_GAP * i, 0.0), HP_SIZE, RED if i < p.hp else EMPTY)
	var seg: Dictionary = world.segs()[world.segment]
	var boss_up: bool = world.enemies.any(func(e): return e.boss)
	if not boss_up: # the wave's time is over once the boss is up: its bar would only hide what stands at the top
		draw_rect(BAR.grow(1.0), INK)
		draw_rect(BAR, EMPTY)
		draw_rect(Rect2(BAR.position, Vector2(BAR.size.x * clampf(world.seg_time / seg.length, 0.0, 1.0), BAR.size.y)), PAPER)
	var count: int = world.segs().size()
	var left := BAR.get_center().x - MARK_GAP * (count - 1) / 2.0
	for i in count:
		var c := GOLD if i < world.segment else (PAPER if i == world.segment else EMPTY)
		_diamond(Vector2(left + MARK_GAP * i, MARK_Y), MARK_SIZE + (1.0 if i == count - 1 else 0.0), c)
	for e in world.enemies:
		if e.boss:
			draw_rect(BOSS_BAR.grow(1.0), INK)
			draw_rect(BOSS_BAR, EMPTY)
			draw_rect(Rect2(BOSS_BAR.position, Vector2(BOSS_BAR.size.x * maxf(e.hp, 0.0) / e.max_hp, BOSS_BAR.size.y)), RED)
			var wide := text_width(e.T.name, SMALL) + 16.0
			draw_rect(Rect2(BOSS_BAR.get_center().x - wide / 2.0, BOSS_NAME_Y - 1.0, wide, 15.0), NAME_BACK) # so the name reads over whatever is under it
			_label(e.T.name, Vector2(BOSS_BAR.position.x, BOSS_NAME_Y), SMALL, PAPER, BOSS_BAR.size.x, true)


func _cards() -> void:
	draw_rect(Rect2(Vector2.ZERO, Config.VIEW), DIM)
	_label("성황당 돌탑의 축복" if world.offer_why == "shrine" else "강화 카드", Vector2(0.0, 96.0), HUGE, GOLD, Config.VIEW.x, true)
	_label(WHY.get(world.offer_why, ""), Vector2(0.0, 122.0), SMALL, PAPER, Config.VIEW.x, true)
	var n: int = world.offer.size()
	for i in n:
		var id: String = world.offer[i]
		var r := card_rect(i, n)
		draw_rect(r.grow(2.0), GOLD if i == focus else INK)
		draw_rect(r, PANEL)
		var blessing: bool = Config.BLESSINGS.has(id) # the 성황당 돌탑's (맵 상호작용)
		var filler: bool = Config.FILLERS.has(id) or blessing
		var row: Dictionary = Config.BLESSINGS[id] if blessing else (Config.FILLERS[id] if filler else Config.CARDS[id])
		var icon_at := Vector2(r.position.x + (r.size.x - 16 * ICON_SCALE) / 2.0, r.position.y + 10.0)
		if not filler:
			draw_texture_rect(_texture("card_" + id), Rect2(icon_at, Vector2(16, 16) * ICON_SCALE), false)
		else:
			draw_rect(Rect2(icon_at, Vector2(16, 16) * ICON_SCALE), INK)
		var lv: int = 0 if filler else world.card(id) + 1
		var head: String = row.name + ("  Lv %d" % lv if not filler and world.max_level(id) > 1 else "")
		_label("%d" % (i + 1), r.position + Vector2(6.0, 4.0), BIG, GOLD)
		_label(head, Vector2(r.position.x, icon_at.y + 16 * ICON_SCALE + 6.0), BIG, PAPER, r.size.x, true)
		var text: String = row.text if filler else row.text[lv - 1]
		var kind: String = ("축복" if blessing else "덤") if filler else KINDS[row.kind] + (" · 희귀" if row.get("rare", false) else "")
		_label(text, Vector2(r.position.x + 8.0, icon_at.y + 16 * ICON_SCALE + 24.0), SMALL, PAPER, r.size.x - 16.0, true)
		_label(kind, Vector2(r.position.x, r.end.y - 16.0), SMALL, GOLD if row.get("rare", false) else EMPTY.lightened(0.4), r.size.x, true)
	var hint := "1 2 3 또는 클릭: 고르기 · ← →, J: 고르기" + ("" if world.offer_why == "shrine" else " · R: 다시 뽑기 (%d)" % world.rerolls)
	_label(hint, Vector2(0.0, CARD_Y + CARD_SIZE.y + 24.0), SMALL, PAPER, Config.VIEW.x, true)


func _result() -> void:
	var won: bool = world.phase == "won"
	draw_rect(Rect2(Vector2.ZERO, Config.VIEW), WON if won else FELL)
	var box := Rect2(280.0, 140.0, 400.0, 260.0)
	draw_rect(box.grow(2.0), GOLD if won else INK)
	draw_rect(box, PANEL)
	_label("원정 성공" if won else "쓰러졌다", Vector2(box.position.x, box.position.y + 16.0), HUGE, GOLD if won else RED, box.size.x, true)
	var reached: String = "%s를 쓰러뜨렸다" % Config.ENEMIES[world.segs().back().boss].name if won else "%d구간에서 (%d구간 중)" % [world.segment + 1, world.segs().size()]
	_label(reached, Vector2(box.position.x, box.position.y + 50.0), BIG, PAPER, box.size.x, true)
	var secs: int = int(world.time)
	_label("처치 %d · 시간 %d:%02d" % [world.kills, secs / 60, secs % 60], Vector2(box.position.x, box.position.y + 74.0), SMALL, PAPER, box.size.x, true)
	var ids: Array = world.cards.keys()
	var x0: float = box.get_center().x - ids.size() * (16 * RESULT_ICON + 6) / 2.0
	for i in ids.size():
		var at := Vector2(x0 + i * (16 * RESULT_ICON + 6), box.position.y + 110.0)
		draw_texture_rect(_texture("card_" + ids[i]), Rect2(at, Vector2(16, 16) * RESULT_ICON), false)
		if world.card(ids[i]) > 1:
			_label("%d" % world.card(ids[i]), at + Vector2(16 * RESULT_ICON - 6, 16 * RESULT_ICON - 8), SMALL, GOLD)
	if not returned.is_empty():
		var kept: Array = returned.kept
		var x1: float = box.get_center().x - kept.size() * 22.0 / 2.0
		for i in kept.size():
			var it: Dictionary = kept[i]
			var name: String = "orb_%s%d_0" % [it.kind, clampi(it.level, 1, 3)] if it.type == "spirit" else "gear_%s_%s" % [GEAR_ART[it.kind], GRADE_ART.get(it.grade, "low")]
			draw_texture_rect(_texture(name), Rect2(Vector2(x1 + i * 22.0, box.position.y + 150.0), Vector2(18.0, 18.0)), false)
		var got: String = "가방을 모두 가져왔다" if returned.won else "하나만 남았다"
		_label("%s (%d개) · 인연 +%d" % [got, kept.size(), returned.inyeon], Vector2(box.position.x, box.position.y + 174.0), SMALL, GOLD, box.size.x, true)
		var p: Dictionary = returned.parts
		_label("구간 %d · 보스 %d · 도감 새 칸 %d · 공명 %d" % [p.segment, p.boss, p.codex, p.get("resonance", 0)], Vector2(box.position.x, box.position.y + 192.0), SMALL, PAPER, box.size.x, true)
	if world.deep and world.bosses >= 2: # 저승차사 fell: its words (the first time through a place, it says it will come back)
		var first: bool = not returned.is_empty() and returned.new.any(func(n): return n[0] == "secret" and n[1] == Config.SECRETS[world.options.place][0])
		_label(Story.CHASA.first if first else Story.CHASA.again, Vector2(box.position.x, box.position.y + 212.0), SMALL, RED, box.size.x, true)
	_label("J · Space · 터치: 주막으로", Vector2(box.position.x, box.end.y - 26.0), SMALL, GOLD, box.size.x, true)


func _diamond(at: Vector2, half: float, color: Color) -> void:
	var outline := PackedVector2Array([at + Vector2(0, -half - 1), at + Vector2(half + 1, 0), at + Vector2(0, half + 1), at + Vector2(-half - 1, 0)])
	draw_colored_polygon(outline, INK)
	var inner := PackedVector2Array([at + Vector2(0, -half), at + Vector2(half, 0), at + Vector2(0, half), at + Vector2(-half, 0)])
	draw_colored_polygon(inner, color)


## The two answers of the choice screen: 0 돌아가기, 1 더 깊이 가기.
static func choice_rect(i: int) -> Rect2:
	return Rect2(Vector2(Config.VIEW.x / 2.0 - CHOICE_SIZE.x - 12.0 + i * (CHOICE_SIZE.x + 24.0), CHOICE_Y), CHOICE_SIZE)


## 보스 뒤 선택 (docs/CONCEPT.md, 화면 구성): the screen fades toward 저승 어귀, the rift opens over it, the whole bag
## is laid out (what is at stake), then 돌아가기 or 더 깊이 가기.
func _choice() -> void:
	draw_rect(Rect2(Vector2.ZERO, Config.VIEW), UNDER)
	var rift := _texture("rift%d" % Painter.frame_at(Sprites.RIFT_TIMING, world.steps, true))
	var rs: Vector2 = rift.get_size() * RIFT_SCALE
	draw_texture_rect(rift, Rect2(Vector2((Config.VIEW.x - rs.x) / 2.0, 70.0), rs), false)
	_label("%s를 쓰러뜨렸다" % Config.ENEMIES[world.segs().back().boss].name, Vector2(0.0, 40.0), HUGE, GOLD, Config.VIEW.x, true)
	var loot: Array = world.loot
	_label("가방 (%d개)" % loot.size(), Vector2(0.0, 206.0), BIG, PAPER, Config.VIEW.x, true)
	var per_row := 12
	for i in loot.size():
		var it: Dictionary = loot[i]
		var at := Vector2(Config.VIEW.x / 2.0 - mini(loot.size(), per_row) * 30.0 / 2.0 + (i % per_row) * 30.0, 228.0 + (i / per_row) * 30.0)
		var name: String = "orb_%s%d_0" % [it.kind, clampi(it.level, 1, 3)] if it.type == "spirit" else "gear_%s_%s" % [GEAR_ART[it.kind], GRADE_ART.get(it.grade, "low")]
		draw_texture_rect(_texture(name), Rect2(at, Vector2(26.0, 26.0)), false)
	var say := [["돌아가기", "가방을 모두 가져간다"], ["더 깊이 가기", "저승 어귀 3구간과 저승차사\n보상의 질과 인연 2배 · 쓰러지면 1개만 남는다"]]
	for i in 2:
		var r := choice_rect(i)
		draw_rect(r.grow(2.0), GOLD if i == focus else INK)
		draw_rect(r, PANEL)
		_label("%d  %s" % [i + 1, say[i][0]], r.position + Vector2(0.0, 8.0), BIG, GOLD if i == 1 else PAPER, r.size.x, true)
		_label(say[i][1], r.position + Vector2(10.0, 30.0), SMALL, PAPER, r.size.x - 20.0, true)
	_label("1 2 또는 클릭: 고르기 · ← →, J: 고르기", Vector2(0.0, CHOICE_Y + CHOICE_SIZE.y + 16.0), SMALL, PAPER, Config.VIEW.x, true)
