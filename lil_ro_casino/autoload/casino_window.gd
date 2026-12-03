extends GameWindow
## Casino de Prontera — table de jeu (mod lil_ro_casino).
## Portage GDScript du casino web « Casino de Prontera » : pour l'instant le
## « Sept ou rien » (deux dés à six faces, trois paris), les autres jeux suivent.
## Ouvert avec /casino ; l'argent passe par PlayerData.pay() (mise) et
## PlayerData.earn() (gain), comme le reste du jeu.
##
## Assets (assets/casino/, fournis par le propriétaire) : logo, tapis, jetons,
## bouton, fond — chargés en PNG brut depuis le pack (pas d'import Godot requis).
## Si une image manque, l'UI reste utilisable sans elle.
##
## Règles (identiques au client web) : mise de 1k à 100k, trois zones.
##   Moins de 7 : paie 1:1 (2:1) — gagne x2 (x3 si double)
##   Sept       : paie 4:1 — gagne x5
##   Plus de 7  : paie 1:1 (2:1) — gagne x2 (x3 si double)

const ASSET_DIR := "res://assets/casino/"
const BETS: Array[int] = [1000, 5000, 10000, 50000, 100000]
const CHIPS := ["chip_white", "chip_blue", "chip_green", "chip_red", "chip_gold"]
const ZONES := {
	"moins": ["Moins de 7", "paie 1:1 · double 2:1"],
	"sept": ["Sept", "paie 4:1"],
	"plus": ["Plus de 7", "paie 1:1 · double 2:1"],
}

var _balance: Label
var _bet := 1000
var _zone := ""
var _bet_buttons: Array[Button] = []
var _zone_buttons: Array[Button] = []
var _roll_button: Button
var _dice: Label
var _result: Label
var _history: Label
var _hist: Array[int] = []
var _hub: VBoxContainer
var _table: VBoxContainer


func _init() -> void:
	super("Casino de Prontera", Vector2(420, 520))
	_build_hub()
	_build_table()


func _ready() -> void:
	PlayerData.changed.connect(_refresh_balance)
	_refresh_balance()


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


# ------------------------------------------------------------------ hub

func _build_hub() -> void:
	_hub = VBoxContainer.new()
	_hub.add_theme_constant_override("separation", 8)
	_picture("logo", 120.0, _hub)
	var welcome := GameWindow.label("Bienvenue à la table de jeu de Prontera.")
	welcome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hub.add_child(welcome)
	var intro := GameWindow.label("La maison paie en zeny, ici et maintenant. Bonne chance.", true)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hub.add_child(intro)
	_hub.add_child(GameWindow.button("Sept ou rien — entrer à la table", _show_table))
	for g in ["Roulette", "Machines à sous", "Blackjack", "Poker", "Hippodrome"]:
		var b := GameWindow.button(g + " — bientôt", func(): pass)
		b.disabled = true
		_hub.add_child(b)
	var note := GameWindow.label("Jouer comporte des risques : la maison garde toujours l'avantage.", true)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hub.add_child(note)
	body.add_child(_hub)


# ------------------------------------------------------------------ table

func _build_table() -> void:
	_table = VBoxContainer.new()
	_table.add_theme_constant_override("separation", 8)

	_balance = GameWindow.label("")
	_table.add_child(_balance)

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
	felt.add_child(play)

	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 4)
	for i in BETS.size():
		var b := GameWindow.button(_short(BETS[i]), _pick_bet.bind(i))
		b.toggle_mode = true
		var chip := _png(CHIPS[i])
		if chip != null:
			b.icon = chip
			b.expand_icon = true
		chips.add_child(b)
		_bet_buttons.append(b)
	play.add_child(chips)

	var zones := HBoxContainer.new()
	zones.add_theme_constant_override("separation", 4)
	for key in ZONES:
		var info: Array = ZONES[key]
		var b := GameWindow.button("%s\n%s" % [info[0], info[1]], _pick_zone.bind(key))
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(124, 0)
		zones.add_child(b)
		_zone_buttons.append(b)
	play.add_child(zones)

	_roll_button = GameWindow.button("Lancer les dés", _roll)
	_roll_button.custom_minimum_size = Vector2(0, 48)
	var spin := _png("btn_spin")
	if spin != null:
		_roll_button.icon = spin
		_roll_button.expand_icon = true
	play.add_child(_roll_button)
	_table.add_child(felt)

	_dice = GameWindow.label("Dé 1  +  Dé 2  =  Somme")
	_dice.add_theme_font_size_override("font_size", 24)
	_dice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_table.add_child(_dice)

	_result = GameWindow.label("Choisis une mise et une zone, puis lance.", true)
	_result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_table.add_child(_result)

	_history = GameWindow.label("Derniers tirages : —", true)
	_history.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_table.add_child(_history)

	_table.add_child(GameWindow.button("<- Retour aux jeux", _show_hub))
	body.add_child(_table)


func _short(n: int) -> String:
	return "%dk" % (n / 1000)


func _refresh_balance() -> void:
	if _balance:
		_balance.text = "Solde : %d z" % PlayerData.zeny


func _pick_bet(i: int) -> void:
	_bet = BETS[i]
	for j in _bet_buttons.size():
		_bet_buttons[j].button_pressed = j == i
	_result.text = "Mise : %d z." % _bet


func _pick_zone(key: String) -> void:
	_zone = key
	for j in _zone_buttons.size():
		_zone_buttons[j].button_pressed = String(ZONES.keys()[j]) == key
	_result.text = "Pari : %s." % ZONES[key][0]


func _roll() -> void:
	if _zone == "":
		_result.text = "Choisis d'abord une zone : moins de 7, sept ou plus de 7."
		return
	if not PlayerData.pay(_bet):
		_result.text = "Solde insuffisant : la mise est de %d z." % _bet
		return
	var d1 := randi_range(1, 6)
	var d2 := randi_range(1, 6)
	var sum := d1 + d2
	var ret := 0
	var out := "Perdu…"
	if _zone == "sept":
		if sum == 7:
			out = "LE SEPT !"
			ret = _bet * 5
	elif (_zone == "moins" and sum < 7) or (_zone == "plus" and sum > 7):
		if d1 == d2:
			out = "Gagné, et en plus un double !"
			ret = _bet * 3
		else:
			out = "Gagné !"
			ret = _bet * 2
	if ret > 0:
		PlayerData.earn(ret)
	_hist.push_front(sum)
	if _hist.size() > 12:
		_hist.resize(12)
	_dice.text = "%d  +  %d   =  %d" % [d1, d2, sum]
	if ret > 0:
		_result.text = "%s  +%d z" % [out, ret]
	else:
		_result.text = "%s  -%d z" % [out, _bet]
	var nums: Array[String] = []
	for v in _hist:
		nums.append(str(v))
	_history.text = "Derniers tirages : " + (" · ".join(nums) if not nums.is_empty() else "—")


# ------------------------------------------------------------------ navigation

func _show_hub() -> void:
	set_title("Casino de Prontera")
	_table.visible = false
	_hub.visible = true


func _show_table() -> void:
	set_title("Casino de Prontera — Sept ou rien")
	_hub.visible = false
	_table.visible = true
	_refresh_balance()
	_result.text = "Choisis une mise et une zone, puis lance."
