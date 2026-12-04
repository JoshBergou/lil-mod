extends GameWindow
## Casino de Prontera — table de jeu (mod lil_ro_casino).
## Portage GDScript du casino web « Casino de Prontera » : les 6 jeux.
## Ouvert avec /casino ; l'argent passe par PlayerData.pay() (mise) et
## PlayerData.earn() (gain), comme le reste du jeu. Aucun serveur requis.
##
## Règles fidèles au client web (vérifiées jeu par jeu) :
##   Sept ou rien : moins de 7 x2 (double x3), sept x5, plus de 7 x2 (double x3)
##   Machine      : 3 rouleaux, poids 26/21/16/10/6/4, paire 1-2, barème v5,
##                  cagnotte 2 % de chaque mise (3 couronnes, mise >= 10k)
##   Roulette     : européenne 0-36, plein 35:1, douzaine/colonne 2:1, simples 1:1
##   Blackjack    : sabot 52 (recarté sous 15), naturel 3:2, croupier tire < 17, double
##   Poker vidéo  : Jacks or Better 8/6, une redistribution
##   Hippodrome   : 6 Peco Peco, cotes pari-mutuel 0.92/p (plafond x500), g/p/c/t

const ASSET_DIR := "res://assets/casino/"
const JACK_FILE := "user://casino_jackpot.txt"
const JACK_SEED := 2000000
const BETS: Array[int] = [1000, 5000, 10000, 50000, 100000]
const CHIPS := ["chip_white", "chip_blue", "chip_green", "chip_red", "chip_gold"]
const REDS := [1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36]
const HORSES := [
	["Peco Poring", Color("#b3202c")], ["Peco d'Or", Color("#d4a82a")], ["Grand Peco", Color("#1a1612")],
	["Peco Yggdrasil", Color("#1f4a7a")], ["Peco Royal", Color("#1f7a47")], ["Peco Glast", Color("#5b2f78")],
]

# machine à sous
const SYMS := ["poring", "zeny", "sword", "hat", "gem", "crown"]
const SYM_FILES := ["sym_poring", "sym_zeny", "sym_sword", "sym_hat", "sym_gem", "sym_crown"]
const SYM_NAMES := ["Poring", "Zeny", "Épée", "Chapeau", "Gemme", "Couronne"]
const SLOT_W := [26, 21, 16, 10, 6, 4]
const PAY3 := [5, 8, 15, 45, 150, 400]
const PAY2 := [1, 1, 1, 2, 6, 12]
const JMIN := 10000

var _balance: Label
var _hub: VBoxContainer
var _panels := {}
var _game_min := {
	"hub": Vector2(440, 540), "dice": Vector2(440, 560), "slots": Vector2(500, 700),
	"roulette": Vector2(760, 640), "bj": Vector2(520, 580), "poker": Vector2(660, 640),
	"hippo": Vector2(560, 660),
}


func _init() -> void:
	super("Casino de Prontera", Vector2(440, 540))
	_build_hub()
	_build_dice()
	_build_slots()
	_build_roulette()
	_build_bj()
	_build_poker()
	_build_hippo()
	for k in _panels:
		body.add_child(_panels[k])
	_open_game("hub")


func _ready() -> void:
	for n in get_parent().get_children():
		if n != self and n.get_script() == get_script():
			n.queue_free()
	PlayerData.changed.connect(_refresh_balance)
	_refresh_balance()


# ------------------------------------------------------------------ outils

## Un PNG du pack, chargé sans import Godot (le patcher monte les fichiers bruts).
func _png(asset: String) -> Texture2D:
	var buf := FileAccess.get_file_as_bytes(ASSET_DIR + asset + ".png")
	if buf.is_empty():
		return null
	var img := Image.new()
	if img.load_png_from_buffer(buf) != OK:
		return null
	return ImageTexture.create_from_image(img)


func _picture(asset: String, height: float, parent: Node) -> void:
	var tex := _png(asset)
	if tex == null:
		return
	var tr := TextureRect.new()
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(0, height)
	parent.add_child(tr)


func _short(n: int) -> String:
	return "%dk" % (n / 1000)


func _refresh_balance() -> void:
	for id in _panels:
		var lb: Label = _panels[id].get_meta("balance", null)
		if lb:
			lb.text = "Solde : %d z" % PlayerData.zeny


## Une rangée de jetons de mise ; renvoie le bouton du premier jeton (sélection par défaut).
func _chip_row(parent: Node, values: Array, on_pick: Callable) -> Array[Button]:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var out: Array[Button] = []
	for i in values.size():
		var b := GameWindow.button(_short(values[i]), on_pick.bind(i))
		b.toggle_mode = true
		var chip := _png(CHIPS[i % CHIPS.size()])
		if chip != null:
			b.icon = chip
			b.expand_icon = true
		row.add_child(b)
		out.append(b)
	parent.add_child(row)
	return out


func _pick_in(row: Array[Button], i: int) -> void:
	for j in row.size():
		row[j].button_pressed = j == i


# ------------------------------------------------------------------ hub

func _build_hub() -> void:
	_hub = VBoxContainer.new()
	_hub.add_theme_constant_override("separation", 8)
	_picture("logo", 120.0, _hub)
	var welcome := GameWindow.label("Bienvenue à la table de jeu de Prontera.")
	welcome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hub.add_child(welcome)
	var intro := GameWindow.label("Six tables, un seul croupier. La maison paie en zeny, ici et maintenant.", true)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hub.add_child(intro)
	for g in [["Sept ou rien — dés", "dice"], ["Machine à sous — cagnotte", "slots"],
			["Roulette européenne", "roulette"], ["Blackjack", "bj"],
			["Poker vidéo — Jacks or Better", "poker"], ["Hippodrome — courses de Peco Peco", "hippo"]]:
		_hub.add_child(GameWindow.button(g[0], _open_game.bind(g[1])))
	var note := GameWindow.label("Jouer comporte des risques : la maison garde toujours l'avantage.", true)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hub.add_child(note)
	_panels["hub"] = _hub


# ------------------------------------------------------------------ navigation

func _open_game(id: String) -> void:
	for k in _panels:
		_panels[k].visible = k == id
	if id != "hub":
		set_title("Casino de Prontera — " + _game_title(id))
	else:
		set_title("Casino de Prontera")
	custom_minimum_size = _game_min[id]
	_refresh_balance()


func _game_title(id: String) -> String:
	match id:
		"dice": return "Sept ou rien"
		"slots": return "Machine à sous"
		"roulette": return "Roulette européenne"
		"bj": return "Blackjack"
		"poker": return "Poker vidéo"
		"hippo": return "Hippodrome"
	return id


func _back_button(parent: Node) -> void:
	parent.add_child(GameWindow.button("<- Retour aux jeux", _open_game.bind("hub")))


# ================================================================ Sept ou rien

var _d_bet := 1000
var _d_zone := ""
var _d_bet_buttons: Array[Button] = []
var _d_zone_buttons: Array[Button] = []
var _d_roll: Button
var _d_dice: Label
var _d_result: Label
var _d_history: Label
var _d_hist: Array[int] = []


func _build_dice() -> void:
	var p := VBoxContainer.new()
	p.add_theme_constant_override("separation", 8)
	_balance = GameWindow.label("")
	p.add_child(_balance)
	p.set_meta("balance", _balance)

	var felt := PanelContainer.new()
	var felt_tex := _png("table_felt")
	if felt_tex != null:
		var sb := StyleBoxTexture.new()
		sb.texture = felt_tex
		for side in ["left", "top", "right", "bottom"]:
			sb.set("content_margin_" + side, 14.0)
		felt.add_theme_stylebox_override("panel", sb)
	var play := VBoxContainer.new()
	play.add_theme_constant_override("separation", 8)
	_d_bet_buttons = _chip_row(play, BETS, _d_pick_bet)
	var zones := HBoxContainer.new()
	zones.add_theme_constant_override("separation", 4)
	for key in ZONES:
		var info: Array = ZONES[key]
		var b := GameWindow.button("%s\n%s" % [info[0], info[1]], _d_pick_zone.bind(key))
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(124, 0)
		zones.add_child(b)
		_d_zone_buttons.append(b)
	play.add_child(zones)
	_d_roll = GameWindow.button("Lancer les dés", _d_roll_dice)
	_d_roll.custom_minimum_size = Vector2(0, 48)
	var spin := _png("btn_spin")
	if spin != null:
		_d_roll.icon = spin
		_d_roll.expand_icon = true
	play.add_child(_d_roll)
	felt.add_child(play)
	p.add_child(felt)

	_d_dice = GameWindow.label("Dé 1  +  Dé 2  =  Somme")
	_d_dice.add_theme_font_size_override("font_size", 24)
	_d_dice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(_d_dice)
	_d_result = GameWindow.label("Choisis une mise et une zone, puis lance.", true)
	_result_autowrap(_d_result)
	p.add_child(_d_result)
	_d_history = GameWindow.label("Derniers tirages : —", true)
	_result_autowrap(_d_history)
	p.add_child(_d_history)
	_back_button(p)
	_panels["dice"] = p


const ZONES := {
	"moins": ["Moins de 7", "paie 1:1 · double 2:1"],
	"sept": ["Sept", "paie 4:1"],
	"plus": ["Plus de 7", "paie 1:1 · double 2:1"],
}


func _result_autowrap(l: Label) -> void:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _d_pick_bet(i: int) -> void:
	_d_bet = BETS[i]
	_pick_in(_d_bet_buttons, i)
	_d_result.text = "Mise : %d z." % _d_bet


func _d_pick_zone(key: String) -> void:
	_d_zone = key
	for j in _d_zone_buttons.size():
		_d_zone_buttons[j].button_pressed = String(ZONES.keys()[j]) == key
	_d_result.text = "Pari : %s." % ZONES[key][0]


func _d_roll_dice() -> void:
	if _d_zone == "":
		_d_result.text = "Choisis d'abord une zone : moins de 7, sept ou plus de 7."
		return
	if not PlayerData.pay(_d_bet):
		_d_result.text = "Solde insuffisant : la mise est de %d z." % _d_bet
		return
	var d1 := randi_range(1, 6)
	var d2 := randi_range(1, 6)
	var sum := d1 + d2
	var ret := 0
	var out := "Perdu…"
	if _d_zone == "sept":
		if sum == 7:
			out = "LE SEPT !"
			ret = _d_bet * 5
	elif (_d_zone == "moins" and sum < 7) or (_d_zone == "plus" and sum > 7):
		if d1 == d2:
			out = "Gagné, et en plus un double !"
			ret = _d_bet * 3
		else:
			out = "Gagné !"
			ret = _d_bet * 2
	if ret > 0:
		PlayerData.earn(ret)
	_d_hist.push_front(sum)
	if _d_hist.size() > 12:
		_d_hist.resize(12)
	_d_dice.text = "%d  +  %d   =  %d" % [d1, d2, sum]
	_d_result.text = "%s  %s%d z" % [out, "+" if ret > 0 else "-", ret if ret > 0 else _d_bet]
	var nums: Array[String] = []
	for v in _d_hist:
		nums.append(str(v))
	_d_history.text = "Derniers tirages : " + (" · ".join(nums) if not nums.is_empty() else "—")


# ================================================================ Machine à sous

var _s_bet := 1000
var _s_bet_buttons: Array[Button] = []
var _s_spin: Button
var _s_cells: Array[Control] = []
var _s_reels: Array[int] = [0, 0, 0]
var _s_sym_tex: Array = []
var _s_jack: Label
var _s_result: Label
var _s_jackpot := JACK_SEED
var _s_busy := false


func _build_slots() -> void:
	_s_jackpot = int(FileAccess.get_file_as_string(JACK_FILE)) if FileAccess.file_exists(JACK_FILE) else JACK_SEED
	if _s_jackpot < JACK_SEED:
		_s_jackpot = JACK_SEED
	var p := VBoxContainer.new()
	p.add_theme_constant_override("separation", 8)
	_s_jack = GameWindow.label("")
	_s_jack.add_theme_font_size_override("font_size", 17)
	_s_jack.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(_s_jack)
	var lb := GameWindow.label("")
	p.add_child(lb)
	p.set_meta("balance", lb)
	_s_bet_buttons = _chip_row(p, BETS, _s_pick_bet)

	var frame := _png("slot_frame")
	var cab := PanelContainer.new()
	var cab_sb := StyleBoxTexture.new()
	if frame != null:
		cab_sb.texture = frame
		cab.add_theme_stylebox_override("panel", cab_sb)
	var win := HBoxContainer.new()
	win.add_theme_constant_override("separation", 2)
	for side in ["left", "top", "right", "bottom"]:
		cab_sb.set("content_margin_" + side, 34.0 if frame != null else 8.0)
	for i in 3:
		var cell := _slot_cell()
		win.add_child(cell)
		_s_cells.append(cell)
	cab.add_child(win)
	p.add_child(cab)

	_s_spin = GameWindow.button("Lancer", _s_do_spin)
	_s_spin.custom_minimum_size = Vector2(0, 52)
	var spin := _png("btn_spin")
	if spin != null:
		_s_spin.icon = spin
		_s_spin.expand_icon = true
	p.add_child(_s_spin)
	_s_result = GameWindow.label("Choisis ta mise et lance.", true)
	_result_autowrap(_s_result)
	p.add_child(_s_result)
	var pay := GameWindow.label("Barème (ligne centrale) : 3 Couronnes x400 + cagnotte (mise 10k+) · 3 Gemmes x150 · 3 Chapeaux x45 · 3 Épées x15 · 3 Zeny x8 · 3 Porings x5 · 2 Couronnes x12 · 1 Couronne x3 · 2 Gemmes x6 · 2 Chapeaux x2 · paire Poring/Zeny/Épée : mise rendue", true)
	pay.add_theme_font_size_override("font_size", 11)
	_result_autowrap(pay)
	p.add_child(pay)
	_back_button(p)
	_s_refresh_jack()
	_panels["slots"] = p


func _slot_cell() -> Control:
	var c := PanelContainer.new()
	c.custom_minimum_size = Vector2(120, 110)
	var t := _png(SYM_FILES[0])
	if t != null:
		var tr := TextureRect.new()
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture = t
		tr.name = "tex"
		c.add_child(tr)
	else:
		var l := GameWindow.label(SYM_NAMES[0])
		l.name = "text"
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(l)
	return c


func _slot_show(cell: Control, sym: int) -> void:
	var tr: TextureRect = cell.get_node_or_null("tex")
	if tr:
		if _s_sym_tex.is_empty():
			for f in SYM_FILES:
				_s_sym_tex.append(_png(f))
		tr.texture = _s_sym_tex[sym]
	else:
		(cell.get_node("text") as Label).text = SYM_NAMES[sym]


func _slot_draw() -> int:
	var r := randi() % 83
	var acc := 0
	for i in 6:
		acc += SLOT_W[i]
		if r < acc:
			return i
	return 5


## Barème v5 : brelan (ligne centrale), paire sur les rouleaux 1-2, couronne en premier.
func _slot_rules(s: Array) -> Dictionary:
	if s[0] == s[1] and s[1] == s[2]:
		return {"mult": PAY3[s[0]], "crown3": s[0] == 5}
	if s[0] == s[1]:
		return {"mult": PAY2[s[0]], "crown3": false}
	if s[0] == 5:
		return {"mult": 3, "crown3": false}
	return {"mult": 0, "crown3": false}


func _s_pick_bet(i: int) -> void:
	_s_bet = BETS[i]
	_pick_in(_s_bet_buttons, i)


func _s_do_spin() -> void:
	if _s_busy:
		return
	if not PlayerData.pay(_s_bet):
		_s_result.text = "Solde insuffisant : la mise est de %d z." % _s_bet
		return
	_s_busy = true
	_s_spin.disabled = true
	var bet := _s_bet
	_s_jackpot += bet * 2 / 100
	_s_save_jackpot()
	var s := [_slot_draw(), _slot_draw(), _slot_draw()]
	for step in 10:
		for r in 3:
			if step >= 3 + r * 2:
				continue
			_slot_show(_s_cells[r], randi() % 6)
		await get_tree().create_timer(0.06).timeout
	for r in 3:
		_slot_show(_s_cells[r], s[r])
		await get_tree().create_timer(0.12).timeout
	var rules := _slot_rules(s)
	var ret := bet * int(rules.mult)
	var jp := bool(rules.crown3) and bet >= JMIN
	if jp:
		ret += _s_jackpot
		PlayerData.earn(ret)
		_s_result.text = "JACKPOT !!! +%d z (cagnotte %d z)" % [ret, _s_jackpot]
		_s_jackpot = JACK_SEED
	else:
		if ret > 0:
			PlayerData.earn(ret)
		_s_result.text = "%s  %s%d z" % ["Gagné !" if ret > 0 else "Perdu…", "+" if ret > 0 else "-", ret if ret > 0 else bet]
	_s_save_jackpot()
	_s_busy = false
	_s_spin.disabled = false
	_s_refresh_jack()


func _s_save_jackpot() -> void:
	var f := FileAccess.open(JACK_FILE, FileAccess.WRITE)
	if f:
		f.store_string(str(_s_jackpot))


func _s_refresh_jack() -> void:
	_s_jack.text = "Cagnotte : %d z  (3 couronnes, mise >= %d z)" % [_s_jackpot, JMIN]


# ================================================================ Roulette

const ROUL_CHIPS: Array[int] = [1000, 5000, 10000, 50000, 100000, 500000]
var _r_chip := 1000
var _r_chip_buttons: Array[Button] = []
var _r_bets := {}
var _r_stack: Array = []
var _r_cells := {}
var _r_total: Label
var _r_result: Label
var _r_hist: Label
var _r_histnums: Array[int] = []


func _build_roulette() -> void:
	var p := VBoxContainer.new()
	p.add_theme_constant_override("separation", 6)
	var lb := GameWindow.label("")
	p.add_child(lb)
	p.set_meta("balance", lb)
	_r_chip_buttons = _chip_row(p, ROUL_CHIPS, _r_pick_chip)

	var grid := GridContainer.new()
	grid.columns = 12
	grid.add_theme_constant_override("h_separation", 2)
	grid.add_theme_constant_override("v_separation", 2)
	for row in 3:
		for col in 12:
			var n := col * 3 + row + 1
			var b := _r_cell("s%d" % n, str(n), Color("#c8ccd8") if REDS.has(n) else Color("#8a8fa0"))
			b.custom_minimum_size = Vector2(52, 26)
			grid.add_child(b)
	p.add_child(grid)
	var outside := GridContainer.new()
	outside.columns = 6
	outside.add_theme_constant_override("h_separation", 2)
	outside.add_theme_constant_override("v_separation", 2)
	var zero := _r_cell("s0", "0", Color("#8a8fa0"))
	zero.custom_minimum_size = Vector2(52, 26)
	zero.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outside.add_child(zero)
	for k in ["d1", "d2", "d3"]:
		var b := _r_cell(k, ["1re 12", "2e 12", "3e 12"][["d1", "d2", "d3"].find(k)], Color("#9a8f6a"))
		b.custom_minimum_size = Vector2(100, 26)
		outside.add_child(b)
	for k in ["red", "black", "even", "odd", "low", "high"]:
		var lbl := {"red": "Rouge", "black": "Noir", "even": "Pair", "odd": "Impair", "low": "1-18", "high": "19-36"}[k]
		var b := _r_cell(k, lbl, Color("#c8ccd8"))
		b.custom_minimum_size = Vector2(84, 26)
		outside.add_child(b)
	for k in ["c1", "c2", "c3"]:
		var b := _r_cell(k, "Col. %d" % (["c1", "c2", "c3"].find(k) + 1), Color("#9a8f6a"))
		b.custom_minimum_size = Vector2(84, 26)
		outside.add_child(b)
	p.add_child(outside)

	var acts := HBoxContainer.new()
	acts.add_theme_constant_override("separation", 4)
	acts.add_child(GameWindow.button("Annuler", _r_undo))
	acts.add_child(GameWindow.button("Effacer", _r_clear))
	acts.add_child(GameWindow.button("Lancer la roue", _r_spin))
	acts.add_child(GameWindow.button("Rejouer", _r_repeat))
	p.add_child(acts)
	_r_total = GameWindow.label("Mise totale : 0 z")
	p.add_child(_r_total)
	_r_result = GameWindow.label("Faites vos jeux : choisis un jeton, cliquez le tapis, puis lancez.", true)
	_result_autowrap(_r_result)
	p.add_child(_r_result)
	_r_hist = GameWindow.label("Derniers numéros : —", true)
	_result_autowrap(_r_hist)
	p.add_child(_r_hist)
	var info := GameWindow.label("Plein 35 contre 1 · douzaine et colonne 2 contre 1 · chances simples 1 contre 1. Le zéro fait tout perdre.", true)
	info.add_theme_font_size_override("font_size", 11)
	_result_autowrap(info)
	p.add_child(info)
	_back_button(p)
	_panels["roulette"] = p


func _r_cell(key: String, text: String, color: Color) -> Button:
	var b := GameWindow.button(text, _r_add.bind(key))
	b.add_theme_color_override("font_color", color)
	_r_cells[key] = b
	return b


func _r_pick_chip(i: int) -> void:
	_r_chip = ROUL_CHIPS[i]
	_pick_in(_r_chip_buttons, i)


func _r_add(key: String) -> void:
	if _r_bets.size() >= 12 and not _r_bets.has(key):
		_r_result.text = "Maximum 12 positions différentes par tour."
		return
	_r_bets[key] = int(_r_bets.get(key, 0)) + _r_chip
	_r_stack.append([key, _r_chip])
	_r_show_bets()


func _r_undo() -> void:
	if _r_stack.is_empty():
		return
	var last: Array = _r_stack.pop_back()
	var key: String = last[0]
	_r_bets[key] = int(_r_bets[key]) - int(last[1])
	if int(_r_bets[key]) <= 0:
		_r_bets.erase(key)
	_r_show_bets()


func _r_clear() -> void:
	_r_bets.clear()
	_r_stack.clear()
	_r_show_bets()


func _r_repeat() -> void:
	_r_show_bets()


func _r_show_bets() -> void:
	var t := 0
	for k in _r_bets:
		t += int(_r_bets[k])
	_r_total.text = "Mise totale : %d z" % t


func _r_covers(key: String, n: int) -> bool:
	if key.begins_with("s"):
		return int(key.substr(1)) == n
	match key:
		"red": return REDS.has(n)
		"black": return n > 0 and not REDS.has(n)
		"odd": return n > 0 and n % 2 == 1
		"even": return n > 0 and n % 2 == 0
		"low": return n >= 1 and n <= 18
		"high": return n >= 19
		"d1": return n >= 1 and n <= 12
		"d2": return n >= 13 and n <= 24
		"d3": return n >= 25
		"c1": return n > 0 and (n - 1) % 3 == 0
		"c2": return n > 0 and (n - 1) % 3 == 1
		"c3": return n > 0 and (n - 1) % 3 == 2
	return false


func _r_mult(key: String) -> int:
	if key.begins_with("s"):
		return 36
	return 3 if key in ["d1", "d2", "d3", "c1", "c2", "c3"] else 2


func _r_spin() -> void:
	var total := 0
	for k in _r_bets:
		total += int(_r_bets[k])
	if total == 0:
		_r_result.text = "Pose au moins un jeton sur le tapis."
		return
	if not PlayerData.pay(total):
		_r_result.text = "Solde insuffisant : la mise totale est de %d z." % total
		return
	var n := randi() % 37
	var ret := 0
	for k in _r_bets:
		if _r_covers(k, n):
			ret += int(_r_bets[k]) * _r_mult(k)
	if ret > 0:
		PlayerData.earn(ret)
	_r_histnums.push_front(n)
	if _r_histnums.size() > 10:
		_r_histnums.resize(10)
	var nums: Array[String] = []
	for v in _r_histnums:
		nums.append(("R" if REDS.has(v) else ("V" if v == 0 else "N")) + str(v))
	_r_hist.text = "Derniers numéros : " + " · ".join(nums)
	var col := "VERT" if n == 0 else ("ROUGE" if REDS.has(n) else "NOIR")
	if ret > 0:
		_r_result.text = "%d %s — gagné : +%d z" % [n, col, ret]
	else:
		_r_result.text = "%d %s — perdu : -%d z" % [n, col, total]


# ================================================================ Blackjack

const BJ_BETS: Array[int] = [1000, 5000, 10000, 50000, 100000]
var _j_bet := 1000
var _j_bet_buttons: Array[Button] = []
var _j_shoe: Array[int] = []
var _j_ph: Array[int] = []
var _j_dh: Array[int] = []
var _j_stake := 0
var _j_in := false
var _j_deal: Button
var _j_hit: Button
var _j_double: Button
var _j_stay: Button
var _j_cards: Label
var _j_dealer: Label
var _j_result: Label


func _build_bj() -> void:
	var p := VBoxContainer.new()
	p.add_theme_constant_override("separation", 8)
	var lb := GameWindow.label("")
	p.add_child(lb)
	p.set_meta("balance", lb)
	_j_bet_buttons = _chip_row(p, BJ_BETS, _j_pick_bet)
	_j_dealer = GameWindow.label("Croupier : —")
	_j_dealer.add_theme_font_size_override("font_size", 18)
	p.add_child(_j_dealer)
	_j_cards = GameWindow.label("Vous : —")
	_j_cards.add_theme_font_size_override("font_size", 18)
	p.add_child(_j_cards)
	var acts := HBoxContainer.new()
	acts.add_theme_constant_override("separation", 4)
	_j_deal = GameWindow.button("Distribuer", _j_deal_hand)
	_j_hit = GameWindow.button("Tirer", _j_hit_card)
	_j_double = GameWindow.button("Doubler", _j_double_down)
	_j_stay = GameWindow.button("Rester", _j_stay_hand)
	for b in [_j_deal, _j_hit, _j_double, _j_stay]:
		b.custom_minimum_size = Vector2(0, 40)
		acts.add_child(b)
	p.add_child(acts)
	_j_result = GameWindow.label("Naturel 3:2 · le croupier tire jusqu'à 17 · doubler sur 2 cartes.", true)
	_result_autowrap(_j_result)
	p.add_child(_j_result)
	_back_button(p)
	_panels["bj"] = p
	_j_buttons()


func _j_buttons() -> void:
	_j_deal.disabled = _j_in
	_j_hit.disabled = not _j_in
	_j_double.disabled = not _j_in or _j_ph.size() != 2
	_j_stay.disabled = not _j_in


func _j_pick_bet(i: int) -> void:
	_j_bet = BJ_BETS[i]
	_pick_in(_j_bet_buttons, i)


func _j_card(c: int) -> String:
	var r := (c - 1) % 13 + 1
	var s := int((c - 1) / 13.0)
	var lbl := ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"][r - 1]
	return lbl + ["S", "H", "D", "C"][s]


func _j_val(cards: Array) -> int:
	var v := 0
	var aces := 0
	for c in cards:
		var r := (c - 1) % 13 + 1
		v += 11 if r == 1 else mini(r, 10)
		if r == 1:
			aces += 1
	while v > 21 and aces > 0:
		v -= 10
		aces -= 1
	return v


func _j_take() -> int:
	if _j_shoe.size() < 15:
		var cards: Array[int] = []
		for s in 4:
			for r in 13:
				cards.append(r + 1 + s * 13)
		for i in range(51, 0, -1):
			var j := randi() % (i + 1)
			var t := cards[i]
			cards[i] = cards[j]
			cards[j] = t
		_j_shoe = cards
	return _j_shoe.pop_front()


func _j_txt(cards: Array, hide_last := false) -> String:
	var out: Array[String] = []
	for i in cards.size():
		out.append("??" if hide_last and i == 1 else _j_card(cards[i]))
	return "(" + str(_j_val(cards) if not hide_last else _j_val([cards[0]])) + ") " + " ".join(out)


func _j_deal_hand() -> void:
	if _j_in:
		return
	if not PlayerData.pay(_j_bet):
		_j_result.text = "Solde insuffisant : la mise est de %d z." % _j_bet
		return
	_j_stake = _j_bet
	_j_in = true
	_j_ph = [_j_take(), _j_take()]
	_j_dh = [_j_take(), _j_take()]
	if _j_val(_j_ph) == 21:
		var ret := _j_stake * 5 / 2 if _j_val(_j_dh) != 21 else _j_stake
		PlayerData.earn(ret)
		_j_finish("BLACKJACK ! +%d z" % ret if ret != _j_stake else "Double blackjack : mise rendue")
		return
	if _j_val(_j_dh) == 21:
		_j_finish("Blackjack du croupier : -%d z" % _j_stake)
		return
	_j_show(true)
	_j_result.text = "Tirer, doubler ou rester ?"
	_j_buttons()


func _j_hit_card() -> void:
	if not _j_in:
		return
	_j_ph.append(_j_take())
	if _j_val(_j_ph) > 21:
		_j_finish("Dépassé : -%d z" % _j_stake)
		return
	if _j_val(_j_ph) == 21:
		_j_stay_hand()
		return
	_j_show(true)
	_j_buttons()


func _j_double_down() -> void:
	if not _j_in or _j_ph.size() != 2:
		return
	if not PlayerData.pay(_j_stake):
		_j_result.text = "Solde insuffisant pour doubler."
		return
	_j_stake *= 2
	_j_ph.append(_j_take())
	if _j_val(_j_ph) > 21:
		_j_finish("Dépassé : -%d z" % _j_stake)
		return
	_j_stay_hand()


func _j_stay_hand() -> void:
	if not _j_in:
		return
	while _j_val(_j_dh) < 17:
		_j_dh.append(_j_take())
	var pv := _j_val(_j_ph)
	var dv := _j_val(_j_dh)
	if dv > 21 or dv < pv:
		PlayerData.earn(_j_stake * 2)
		_j_finish("Gagné : +%d z" % _j_stake)
	elif dv == pv:
		PlayerData.earn(_j_stake)
		_j_finish("Égalité : mise rendue")
	else:
		_j_finish("Le croupier gagne : -%d z" % _j_stake)


func _j_finish(msg: String) -> void:
	_j_in = false
	_j_show(false)
	_j_result.text = msg
	_j_buttons()


func _j_show(hide: bool) -> void:
	_j_dealer.text = "Croupier : " + _j_txt(_j_dh, hide)
	_j_cards.text = "Vous : " + _j_txt(_j_ph)


# ================================================================ Poker vidéo

const PK_BETS: Array[int] = [1000, 5000, 10000, 50000, 100000, 500000]
const PK_PAYS := [
	["Rien", 0], ["Paire de Valets ou mieux", 1], ["Double paire", 2], ["Brelan", 3],
	["Quinte", 4], ["Couleur", 6], ["Full", 8], ["Carré", 25], ["Quinte flush", 50], ["Quinte flush royale", 800],
]
var _p_bet := 1000
var _p_bet_buttons: Array[Button] = []
var _p_hand: Array[int] = []
var _p_next: Array[int] = []
var _p_stake := 0
var _p_in := false
var _p_cards: Array[Button] = []
var _p_holds: Array[bool] = []
var _p_deal: Button
var _p_draw: Button
var _p_result: Label


func _build_poker() -> void:
	var p := VBoxContainer.new()
	p.add_theme_constant_override("separation", 8)
	var lb := GameWindow.label("")
	p.add_child(lb)
	p.set_meta("balance", lb)
	_p_bet_buttons = _chip_row(p, PK_BETS, _p_pick_bet)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	for i in 5:
		var b := GameWindow.button("—", _p_toggle_hold.bind(i))
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(92, 64)
		row.add_child(b)
		_p_cards.append(b)
		_p_holds.append(false)
	p.add_child(row)
	var acts := HBoxContainer.new()
	acts.add_theme_constant_override("separation", 4)
	_p_deal = GameWindow.button("Distribuer", _p_deal_hand)
	_p_draw = GameWindow.button("Garder & tirer", _p_draw_cards)
	for b in [_p_deal, _p_draw]:
		b.custom_minimum_size = Vector2(0, 40)
		acts.add_child(b)
	p.add_child(acts)
	_p_result = GameWindow.label("Clique une carte pour la garder, puis tire. Valets ou mieux paient.", true)
	_result_autowrap(_p_result)
	p.add_child(_p_result)
	var pays: Array[String] = []
	for i in range(1, PK_PAYS.size()):
		pays.append("%s x%d" % [PK_PAYS[i][0], PK_PAYS[i][1]])
	var pt := GameWindow.label(" · ".join(pays), true)
	pt.add_theme_font_size_override("font_size", 11)
	_result_autowrap(pt)
	p.add_child(pt)
	_back_button(p)
	_panels["poker"] = p
	_p_buttons()


func _p_buttons() -> void:
	_p_deal.disabled = _p_in
	_p_draw.disabled = not _p_in


func _p_pick_bet(i: int) -> void:
	_p_bet = PK_BETS[i]
	_pick_in(_p_bet_buttons, i)


func _p_toggle_hold(i: int) -> void:
	if _p_in:
		_p_holds[i] = not _p_holds[i]
		_p_cards[i].button_pressed = _p_holds[i]


func _p_card(c: int) -> String:
	var r := (c - 1) % 13 + 1
	var s := int((c - 1) / 13.0)
	var lbl := ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"][r - 1]
	return lbl + ["S", "H", "D", "C"][s]


func _p_show_hand() -> void:
	for i in 5:
		_p_cards[i].text = _p_card(_p_hand[i]) + ("\nGARDEE" if _p_holds[i] else "")


func _p_deal_hand() -> void:
	if _p_in:
		return
	if not PlayerData.pay(_p_bet):
		_p_result.text = "Solde insuffisant : la mise est de %d z." % _p_bet
		return
	_p_stake = _p_bet
	_p_in = true
	var deck: Array[int] = []
	for i in 52:
		deck.append(i + 1)
	for i in range(51, 0, -1):
		var j := randi() % (i + 1)
		var t := deck[i]
		deck[i] = deck[j]
		deck[j] = t
	_p_hand = deck.slice(0, 5)
	_p_next = deck.slice(5, 10)
	_p_holds = [false, false, false, false, false]
	_p_show_hand()
	_p_result.text = "Garde tes cartes, puis tire."
	_p_buttons()


func _p_draw_cards() -> void:
	if not _p_in:
		return
	var k := 0
	for i in 5:
		if not _p_holds[i]:
			_p_hand[i] = _p_next[k]
			k += 1
	var rank := _p_eval(_p_hand)
	var ret := _p_stake * int(PK_PAYS[rank][1])
	if ret > 0:
		PlayerData.earn(ret)
	_p_in = false
	_p_holds = [false, false, false, false, false]
	for i in 5:
		_p_cards[i].button_pressed = false
	_p_show_hand()
	_p_result.text = "%s : %s%d z" % [PK_PAYS[rank][0], "+" if ret > 0 else "-", ret if ret > 0 else _p_stake]
	_p_buttons()


## Rang 0-9, identique au script serveur S_VPEval (Jacks or Better 8/6).
func _p_eval(h: Array) -> int:
	if h.size() != 5:
		return 0
	var cnt := [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
	var sc := [0, 0, 0, 0]
	for c in h:
		cnt[(c - 1) % 13 + 1] += 1
		sc[int((c - 1) / 13.0)] += 1
	var pairs := 0
	var t := false
	var q := false
	var jb := false
	for r in range(1, 14):
		if cnt[r] == 2:
			pairs += 1
			if r == 1 or r >= 11:
				jb = true
		elif cnt[r] == 3:
			t = true
		elif cnt[r] == 4:
			q = true
	var fl := false
	for x in sc:
		fl = fl or x == 5
	var st := false
	var roy := false
	for a in range(1, 10):
		var run := true
		for k in 5:
			run = run and cnt[a + k] == 1
		st = st or run
	var roy_run := true
	for r in [1, 10, 11, 12, 13]:
		roy_run = roy_run and cnt[r] == 1
	if roy_run:
		st = true
		roy = true
	if st and fl and roy:
		return 9
	if st and fl:
		return 8
	if q:
		return 7
	if t and pairs:
		return 6
	if fl:
		return 5
	if st:
		return 4
	if t:
		return 3
	if pairs == 2:
		return 2
	if pairs == 1 and jb:
		return 1
	return 0


# ================================================================ Hippodrome

const HP_STAKES: Array[int] = [100, 1000, 5000, 10000, 50000, 100000]
const HP_TYPES := [
	["g", "Gagnant", 1], ["p", "Placé (top 3)", 1], ["c", "Couplé (2 ordre)", 2], ["t", "Tiercé (3 ordre)", 3],
]
const HP_MARGIN := 0.92
const HP_MINMULT := 1.1
const HP_MAXMULT := 500.0
var _h_type := 0
var _h_stake := 100
var _h_stake_buttons: Array[Button] = []
var _h_type_buttons: Array[Button] = []
var _h_picks: Array[int] = []
var _h_ticket: Array = []
var _h_w: Array = []
var _h_odds := {}
var _h_horse_buttons: Array[Button] = []
var _h_bars: Array[ProgressBar] = []
var _h_ticket_label: Label
var _h_result: Label
var _h_add: Button
var _h_go: Button
var _h_busy := false


func _build_hippo() -> void:
	var p := VBoxContainer.new()
	p.add_theme_constant_override("separation", 6)
	var lb := GameWindow.label("")
	p.add_child(lb)
	p.set_meta("balance", lb)
	var types := HBoxContainer.new()
	types.add_theme_constant_override("separation", 4)
	for i in HP_TYPES.size():
		var b := GameWindow.button(HP_TYPES[i][1], _h_pick_type.bind(i))
		b.toggle_mode = true
		b.button_pressed = i == 0
		types.add_child(b)
		_h_type_buttons.append(b)
	p.add_child(types)
	_h_stake_buttons = _chip_row(p, HP_STAKES, _h_pick_stake)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	for i in 6:
		var b := GameWindow.button("%d. %s" % [i + 1, HORSES[i][0]], _h_pick_horse.bind(i))
		b.custom_minimum_size = Vector2(0, 30)
		box.add_child(b)
		_h_horse_buttons.append(b)
	p.add_child(box)
	_h_add = GameWindow.button("Ajouter au ticket", _h_add_bet)
	p.add_child(_h_add)
	_h_ticket_label = GameWindow.label("Ticket vide.", true)
	_result_autowrap(_h_ticket_label)
	p.add_child(_h_ticket_label)
	var acts := HBoxContainer.new()
	acts.add_theme_constant_override("separation", 4)
	acts.add_child(GameWindow.button("Vider le ticket", _h_clear))
	_h_go = GameWindow.button("Lancer la course !", _h_race)
	acts.add_child(_h_go)
	p.add_child(acts)
	for i in 6:
		var bar := ProgressBar.new()
		bar.min_value = 0.0
		bar.max_value = 1.0
		bar.custom_minimum_size = Vector2(0, 22)
		var fill := StyleBoxFlat.new()
		fill.bg_color = HORSES[i][1]
		bar.add_theme_stylebox_override("fill", fill)
		bar.visible = false
		p.add_child(bar)
		_h_bars.append(bar)
	_h_result = GameWindow.label("Pari mutuel : les cotes dépendent des probabilités de chaque monture. Choisis un type, des chevaux, une mise.", true)
	_result_autowrap(_h_result)
	p.add_child(_h_result)
	_back_button(p)
	_panels["hippo"] = p
	_h_new_race()


func _h_new_race() -> void:
	_h_w.clear()
	for i in 6:
		_h_w.append(0.45 + pow(randf(), 1.4) * 1.6)
	_h_odds = _hp_table(_h_w)
	_h_picks.clear()
	_h_ticket.clear()
	_h_show_ticket()
	for i in 6:
		var g: Variant = _h_odds["g"][i]
		var txt := "%d. %s  —  gagnant %s" % [i + 1, HORSES[i][0], ("x" + _h_fmt_mult(g)) if g != null else "—"]
		_h_horse_buttons[i].text = txt
	_h_result.text = "Nouvelle course : faites vos jeux."


func _h_fmt_mult(m: Variant) -> String:
	if m == null:
		return "—"
	var x := float(m)
	return ("%0.1f" % x).replace(".0", "") if x >= 10 else "%0.1f" % x


func _hp_mult(prob: float) -> Variant:
	var x := floor(HP_MARGIN / prob * 10.0) / 10.0
	if x < HP_MINMULT:
		return null
	return minf(x, HP_MAXMULT)


## Table des cotes pari-mutuel, identique au serveur web (marge 0.92).
func _hp_table(w: Array) -> Dictionary:
	var s := 0.0
	for x in w:
		s += x
	var pl := []
	for i in 6:
		pl.append(0.0)
	var cp := {}
	var tr := {}
	for a in 6:
		for b in 6:
			if a == b:
				continue
			var p2 := w[a] / s * w[b] / (s - w[a])
			var k2 := "%d-%d" % [a, b]
			cp[k2] = float(cp.get(k2, 0.0)) + p2
			for c in 6:
				if c == a or c == b:
					continue
				var p3 := p2 * w[c] / (s - w[a] - w[b])
				pl[a] += p3
				pl[b] += p3
				pl[c] += p3
				var k3 := "%d-%d-%d" % [a, b, c]
				tr[k3] = float(tr.get(k3, 0.0)) + p3
	var t := {"g": [], "p": [], "c": {}, "t": {}}
	for i in 6:
		t["g"].append(_hp_mult(w[i] / s))
		t["p"].append(_hp_mult(pl[i]))
	for k in cp:
		t["c"][k] = _hp_mult(cp[k])
	for k in tr:
		t["t"][k] = _hp_mult(tr[k])
	return t


func _h_pick_type(i: int) -> void:
	_h_type = i
	_pick_in(_h_type_buttons, i)
	_h_picks.clear()


func _h_pick_stake(i: int) -> void:
	_h_stake = HP_STAKES[i]
	_pick_in(_h_stake_buttons, i)


func _h_pick_horse(i: int) -> void:
	if _h_busy:
		return
	var need: int = HP_TYPES[_h_type][2]
	if i in _h_picks:
		_h_picks.erase(i)
		return
	if _h_picks.size() >= need:
		_h_picks.pop_front()
	_h_picks.append(i)


func _h_add_bet() -> void:
	if _h_busy:
		return
	var need: int = HP_TYPES[_h_type][2]
	if _h_picks.size() != need:
		_h_result.text = "Ce pari demande %d monture(s) : clique-les dans l'ordre d'arrivée." % need
		return
	var m := _hp_line_mult(_h_type, _h_picks)
	if m == null:
		_h_result.text = "Pari indisponible : la cote serait trop basse. Choisis une autre combinaison."
		return
	var total := _h_stake
	for l in _h_ticket:
		total += int(l.s)
	if total > 5000000:
		_h_result.text = "Mise totale trop élevée (max 5 000 000 z)."
		return
	_h_ticket.append({"t": _h_type, "h": _h_picks.duplicate(), "s": _h_stake, "m": m})
	_h_picks.clear()
	_h_show_ticket()


func _hp_line_mult(t: int, h: Array) -> Variant:
	match t:
		0: return _h_odds["g"][h[0]]
		1: return _h_odds["p"][h[0]]
		2: return _h_odds["c"].get("%d-%d" % [h[0], h[1]], null)
		3: return _h_odds["t"].get("%d-%d-%d" % [h[0], h[1], h[2]], null)
	return null


func _h_clear() -> void:
	if _h_busy:
		return
	_h_ticket.clear()
	_h_show_ticket()


func _h_show_ticket() -> void:
	if _h_ticket.is_empty():
		_h_ticket_label.text = "Ticket vide."
		return
	var total := 0
	var lines: Array[String] = []
	for l in _h_ticket:
		total += int(l.s)
		var names: Array[String] = []
		for i in l.h:
			names.append(HORSES[i][0])
		lines.append("%s : %s — %d z (x%s)" % [HP_TYPES[l.t][1], " / ".join(names), l.s, _h_fmt_mult(l.m)])
	_h_ticket_label.text = "Ticket (%d z) :\n" % total + "\n".join(lines)


func _h_wins(l: Dictionary, order: Array) -> bool:
	match int(l.t):
		0: return order[0] == int(l.h[0])
		1: return int(l.h[0]) in [order[0], order[1], order[2]]
		2: return order[0] == int(l.h[0]) and order[1] == int(l.h[1])
		3: return order[0] == int(l.h[0]) and order[1] == int(l.h[1]) and order[2] == int(l.h[2])
	return false


## Ordre d'arrivée par Plackett-Luce : exactement la loi des cotes du tableau.
func _hp_order(w: Array) -> Array:
	var pool: Array = []
	for i in w.size():
		pool.append([i, w[i]])
	var order: Array = []
	while not pool.is_empty():
		var tot := 0.0
		for x in pool:
			tot += x[1]
		var r := randf() * tot
		var idx := 0
		for i in pool.size():
			r -= pool[i][1]
			if r <= 0.0:
				idx = i
				break
		order.append(pool[idx][0])
		pool.remove_at(idx)
	return order


func _h_race() -> void:
	if _h_busy:
		return
	var total := 0
	for l in _h_ticket:
		total += int(l.s)
	if total == 0:
		_h_result.text = "Le départ se fait sans pari (exhibition) : ajoute au moins une ligne au ticket."
		return
	if not PlayerData.pay(total):
		_h_result.text = "Solde insuffisant : le ticket coûte %d z." % total
		return
	_h_busy = true
	_h_add.disabled = true
	_h_go.disabled = true
	for b in _h_bars:
		b.visible = true
	var order := _hp_order(_h_w)
	for i in 6:
		_h_bars[i].value = 0.0
	for step in range(1, 41):
		for i in 6:
			var rank := order.find(i)
			var finish := 1.4 + rank * 0.5
			_h_bars[i].value = clampf((step * 0.09) / finish, 0.0, 1.0)
		await get_tree().create_timer(0.05).timeout
	var gains := 0
	for l in _h_ticket:
		if _h_wins(l, order):
			gains += int(floor(float(l.s) * float(l.m)))
	if gains > 0:
		PlayerData.earn(gains)
	var podium: Array[String] = []
	for i in 3:
		podium.append(HORSES[order[i]][0])
	for b in _h_bars:
		b.visible = false
	_h_busy = false
	_h_add.disabled = false
	_h_go.disabled = false
	_h_new_race()
	_h_result.text = "Arrivée : %s.  %s" % [" - ".join(podium), ("Ticket gagnant : +%d z" % gains) if gains > 0 else ("Ticket perdant : -%d z" % total)]
