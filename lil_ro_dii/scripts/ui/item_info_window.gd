class_name ItemInfoWindow
extends GameWindow
## Right-click an item to see its details (RO-style item description window),
## in the Dynamic Item Info look: the icon inside its grade's coloured rim, a
## hero stat (ATK / DEF / HP), info chips (refine, grade, type, weight, level)
## and the scrolling description with the compounded cards and random options.

const GRADE_RIMS := {
	"D": Color(0.435, 0.749, 0.541),
	"C": Color(0.357, 0.607, 0.909),
	"B": Color(0.709, 0.541, 0.902),
	"A": Color(0.933, 0.69, 0.267),
}

var _icon: TextureRect
var _rim: StyleBoxFlat
var _dii_title: Label
var _hero_num: Label
var _hero_unit: Label
var _chips: HFlowContainer
var _text: RichTextLabel


func _init() -> void:
	super("Item", Vector2(360, 240))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	body.add_child(row)
	var plate := PanelContainer.new()
	plate.custom_minimum_size = Vector2(76, 76)
	_rim = StyleBoxFlat.new()
	_rim.bg_color = Color(1, 1, 1, 0.1) if UITheme.DARK else Color(1, 1, 1, 0.85)
	_rim.border_color = Color(0.62, 0.72, 0.92)
	_rim.set_border_width_all(2)
	_rim.set_corner_radius_all(8)
	plate.add_theme_stylebox_override("panel", _rim)
	row.add_child(plate)
	_icon = TextureRect.new()
	_icon.custom_minimum_size = Vector2(68, 68)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.mouse_filter = Control.MOUSE_FILTER_STOP
	_icon.gui_input.connect(_on_icon_input)
	plate.add_child(_icon)
	var head := VBoxContainer.new()
	head.add_theme_constant_override("separation", 2)
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(head)
	_dii_title = Label.new()
	_dii_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dii_title.add_theme_font_size_override("font_size", 13)
	head.add_child(_dii_title)
	_hero_num = Label.new()
	_hero_num.add_theme_font_size_override("font_size", 22)
	_hero_num.visible = false
	head.add_child(_hero_num)
	_hero_unit = Label.new()
	_hero_unit.add_theme_font_size_override("font_size", 13)
	_hero_unit.visible = false
	head.add_child(_hero_unit)
	_chips = HFlowContainer.new()
	_chips.add_theme_constant_override("h_separation", 3)
	_chips.add_theme_constant_override("v_separation", 3)
	head.add_child(_chips)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.fit_content = true
	_text.custom_minimum_size = Vector2(320, 60)
	body.add_child(_text)


## A long description scrolls inside the window (owner 2026-11-29: "make long item descriptions live inside a
## scrolling window instead of making it take the whole screen"): the text is as tall as it needs up to
## TEXT_MAX_H (or 45 % of the screen, if that is less) and scrolls beyond that, with the mouse wheel or its bar.
const TEXT_MAX_H := 300.0


func _fit_text() -> void:
	var limit := minf(TEXT_MAX_H, get_viewport_rect().size.y * 0.45) if is_inside_tree() else TEXT_MAX_H
	_text.fit_content = true
	_text.scroll_active = false
	_text.custom_minimum_size = Vector2(320, 60)
	if _text.get_content_height() > limit:
		_text.fit_content = false
		_text.scroll_active = true
		_text.custom_minimum_size = Vector2(332, limit)       # (room for the scroll bar)
		_text.scroll_to_line(0)


var _slots_box: Control
var _shown_key := ""
var _shown_id := ""
var _illust: GameWindow
var _illust_tex: TextureRect


## RO: right-clicking a card's icon in its description opens the card's illustration.
func _on_icon_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		_icon.accept_event()
		if GameDB.card_illust(_shown_id) != null:
			show_card_art(_shown_id)


func show_card_art(id: String) -> void:
	var tex := GameDB.card_illust(id)
	if tex == null:
		return
	if _illust == null:
		_illust = GameWindow.new("Card", Vector2(316, 446))
		_illust_tex = TextureRect.new()
		_illust_tex.custom_minimum_size = Vector2(300, 400)
		_illust_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_illust_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_illust_tex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_illust_tex.mouse_filter = Control.MOUSE_FILTER_STOP
		_illust_tex.gui_input.connect(func(ev: InputEvent) -> void:      # a click on the art closes it
			if ev is InputEventMouseButton and ev.pressed:
				_illust_tex.accept_event()
				_illust.close())
		_illust.body.add_child(_illust_tex)
		get_parent().add_child(_illust)
	_illust.set_title(GameDB.item_name(id))
	_illust_tex.texture = tex
	_illust.open()          # (a plain window shares a remembered spot: placed after opening)
	var vp := get_viewport_rect().size
	_illust.position = Vector2(clampf(position.x + size.x + 8.0, 0.0, maxf(0.0, vp.x - 330.0)), clampf(position.y, 0.0, maxf(0.0, vp.y - 470.0)))


## `e`: the inventory / storage entry when known (cards, enchant, refine).
func show_item(id: String, refine := 0, e := {}) -> void:
	if e.is_empty():
		e = {"id": id, "refine": refine}
	# a second right-click on the same item closes its info again (owner 2026-10-17)
	var key := "%s|%s|%s" % [id, e.get("uid", ""), refine]
	if visible and key == _shown_key:
		close()
		_shown_key = ""
		return
	_shown_key = key
	_shown_id = id
	var d := GameDB.item(id)
	set_title(PlayerData.full_name(e))
	_dii_title.text = PlayerData.full_name(e)
	_icon.texture = GameDB.icon(id)
	_icon.tooltip_text = "Right-click: card illustration" if GameDB.card_illust(id) != null else ""
	_show_grade(e)
	_show_hero(id, refine, d)
	_show_chips(id, refine, e, d)
	_text.text = GameDB.describe(id, refine)
	for u in Array(e.get("cards", [])) + GameDB.stones(e):
		_text.text += "\n[color=#c9a8ff]%s:[/color] %s" % [GameDB.item_name(String(u)), GameDB.bonus_summary(String(u))]
	_text.text += RandOpts.describe(e)
	_fit_text()
	if _slots_box:
		_slots_box.queue_free()
		_slots_box = null
	if GameDB.is_equip(id):
		_slots_box = slot_row(e)
		body.add_child(_slots_box)
	open()
	reset_size()


## The grade's colour also rims the icon: D green, C blue, B violet, A gold.
func _show_grade(e: Dictionary) -> void:
	var g := GameDB.grade_letter(int(e.get("grade", 0)))
	if GRADE_RIMS.has(g):
		_rim.border_color = GRADE_RIMS[g]
		_rim.set_border_width_all(3)
	else:
		_rim.border_color = Color(0.62, 0.72, 0.92)
		_rim.set_border_width_all(2)


## The window's headline number: ATK for a weapon, DEF for armour, HP healed for
## a consumable (the refine bonus included, as the description states it).
func _show_hero(id: String, refine: int, d: Dictionary) -> void:
	var num := 0
	var unit := ""
	match String(d.get("type", "etc")):
		"weapon":
			num = int(d.get("atk", 0))
			unit = "ATK"
		"armor":
			num = int(d.get("def", 0))
			unit = "DEF"
		"usable":
			var u: Dictionary = d.get("use", {})
			if String(u.get("type", "")) == "heal":
				var hp: Array = u.get("hp", [])
				if hp.size() > 1 and int(hp[1]) > 0:
					num = int(hp[1])
					unit = "HP"
	if num > 0 and unit != "":
		if refine > 0 and String(d.get("type", "")) in ["weapon", "armor"]:
			num += GameDB.refine_bonus(id, refine) / 100
		_hero_num.text = str(num)
		_hero_num.add_theme_color_override("font_color", UITheme.ACCENT)
		_hero_unit.text = unit + ("  (with refine +%d)" % refine if refine > 0 else "")
		_hero_unit.add_theme_color_override("font_color", UITheme.TEXT_DIM)
		_hero_num.visible = true
		_hero_unit.visible = true
	else:
		_hero_num.visible = false
		_hero_unit.visible = false


func _show_chips(id: String, refine: int, e: Dictionary, d: Dictionary) -> void:
	for c in _chips.get_children():
		c.queue_free()
	if int(e.get("refine", refine)) > 0:
		_chip("+%d" % int(e.get("refine", refine)), UITheme.GOLD)
	var g := GameDB.grade_letter(int(e.get("grade", 0)))
	if GRADE_RIMS.has(g):
		_chip(g, GRADE_RIMS[g], Color(1, 1, 1, 0.95))
	if int(e.get("uid", 0)) != 0 and PlayerData.is_uid_equipped(int(e.uid)):
		_chip("Equipped", Color(0.471, 0.784, 0.51))
	var tn := String(d.get("type", "etc")).capitalize()
	if String(d.get("type", "")) == "weapon":
		tn = "%s · WLv %d" % [String(d.get("subtype", "Weapon")), int(d.get("weapon_level", 1))]
	_chip(tn)
	if int(d.get("slots", 0)) > 0:
		_chip("%d slots" % int(d.get("slots", 0)))
	if int(d.get("equip_level", 0)) > 0:
		_chip("Req. Lv %d" % int(d.get("equip_level", 0)))
	if int(d.get("weight", 0)) > 0:
		_chip("Weight %s" % GameDB._weight_text(int(d.get("weight", 0))))


func _chip(text: String, ink := Color(0, 0, 0, 0), bg := Color(0, 0, 0, 0)) -> void:
	var p := PanelContainer.new()
	var st := StyleBoxFlat.new()
	var plain := bg.a <= 0.0
	st.bg_color = (Color(1, 1, 1, 0.1) if UITheme.DARK else Color(0.4, 0.44, 0.52, 0.14)) if plain else bg
	st.set_corner_radius_all(9)
	st.content_margin_left = 7.0
	st.content_margin_right = 7.0
	st.content_margin_top = 1.0
	st.content_margin_bottom = 1.0
	p.add_theme_stylebox_override("panel", st)
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", ink if ink.a > 0.0 else (Color(0.76, 0.78, 0.93) if UITheme.DARK else Color(0.29, 0.3, 0.39)))
	p.add_child(l)
	_chips.add_child(p)


## The original client's four slot boxes: compounded cards (icon), free slots (empty) and
## closed slots (gear with fewer slots); enchant stones sit in the closed ones, after the card slots.
static func slot_row(e: Dictionary) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var id := String(e.get("id", ""))
	var n := int(GameDB.item(id).get("slots", 0))
	var cards: Array = e.get("cards", [])
	var st: Array = GameDB.stones(e)
	var boxes := maxi(GameDB.SOCKETS, n + st.size())
	for i in boxes:
		var kind := "open" if i < n else "closed"
		var what := ""
		if i < n:
			if i < cards.size():
				what = String(cards[i])
		elif i - n < st.size():
			what = String(st[i - n])
		row.add_child(_slot_box(kind, what))
	return row


static func _slot_box(kind: String, what: String) -> Control:
	var p := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.93, 0.94, 0.97) if kind == "open" else Color(0.22, 0.24, 0.3)
	st.border_color = Color(0.45, 0.5, 0.62)
	st.set_border_width_all(1)
	st.set_corner_radius_all(3)
	p.add_theme_stylebox_override("panel", st)
	p.custom_minimum_size = Vector2(34, 34)
	if what != "":
		var t := TextureRect.new()
		t.texture = GameDB.icon(what)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.custom_minimum_size = Vector2(30, 30)
		p.add_child(t)
		p.tooltip_text = "%s: %s\nRight-click: its description" % [GameDB.item_name(what), GameDB.bonus_summary(what)]
		# owner 2026-11-09: "right mouse clicking a card fitted into a slot should appear its info as
		# well": the card's (or enchant's) own description in a second window beside this one
		p.mouse_filter = Control.MOUSE_FILTER_STOP
		p.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
				Game.main.ui.show_card_info(what)
				p.accept_event())
	elif kind == "closed":
		var x := Label.new()
		x.text = "×"
		x.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		x.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		x.add_theme_color_override("font_color", Color(0.55, 0.58, 0.66))
		p.add_child(x)
		p.tooltip_text = "Closed slot"
	else:
		p.tooltip_text = "Empty slot"
	return p


## Right-click a skill (Alt+S): its description and the current / next level's numbers.
func show_skill(id: String) -> void:
	var key := "skill|" + id
	if visible and key == _shown_key:
		close()
		_shown_key = ""
		return
	_shown_key = key
	var sk := GameDB.skill(id)
	var lv := PlayerData.skill_level(id)
	var mx := int(sk.get("max", 1))
	set_title("%s  (Lv %d / %d)" % [sk.get("name", id), lv, mx])
	_dii_title.text = String(sk.get("name", id))
	_hero_num.visible = false
	_hero_unit.visible = false
	for c in _chips.get_children():
		c.queue_free()
	_icon.texture = GameDB.skill_icon(id)
	var t := String(sk.get("desc", ""))
	if t == "":
		t = SkillEngine.describe(id)
	if not SkillEngine.is_passive(id):
		for l in ([lv] if lv > 0 else []) + ([lv + 1] if lv < mx else []):
			var cast := SkillEngine.cast_ms(id, l) / 1000.0
			t += "\n[color=#9cf]%s Lv %d:[/color] SP %d · cast %.1fs · delay %.1fs · range %d" % ["Now" if l == lv else "Next", l,
				SkillEngine.sp_cost(id, l), cast, SkillEngine.delay_s(id, l), int(SkillEngine.cast_range(id, 1.0, l) / WorldMap.CELL)]
	if not SkillEngine.is_available(id):
		t += "\n[color=#888]Not available in this build yet.[/color]"
	_text.text = t
	if _slots_box:
		_slots_box.queue_free()
		_slots_box = null
	open()
	reset_size()


## Right-clicking the info window itself closes it too.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		close()
		_shown_key = ""
		accept_event()
