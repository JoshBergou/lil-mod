class_name InventoryWindow
extends GameWindow
## Alt+E inventory: icon grid with Item / Equip / Etc tabs, plus the Dynamic Item
## Info toolbar: a name search, a window-skin selector (the 7 DII town palettes),
## sorting, a compact list view and a weight bar.
## Drag items to storage, the hotbar, the equipment window or onto the ground to drop them.
## Double-click to use or equip; right-click for details.

const COLUMNS := 8
const SORTS := ["game", "type", "name"]
const SORT_LABEL := {"game": "Sort: Game", "type": "Sort: Type", "name": "Sort: Name"}

var _grid: GridContainer
var _list: VBoxContainer
var _footer: Label
var _weight: ProgressBar
var _tab := "usable"
var _tab_buttons := {}
var _search: LineEdit
var _skin_btn: OptionButton
var _sort_btn: Button
var _view_btn: Button
var _sort := "game"
var _view := "grid"


func _init() -> void:
	super("Inventory", Vector2(420, 400))
	var tabs := HBoxContainer.new()
	for t in [["usable", "Item"], ["equip", "Equip"], ["etc", "Etc"]]:
		var b := GameWindow.button(t[1], func(): _set_tab(t[0]))
		b.toggle_mode = true
		_tab_buttons[t[0]] = b
		tabs.add_child(b)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_child(spacer)
	_sort_btn = GameWindow.button(SORT_LABEL[_sort], _cycle_sort)
	tabs.add_child(_sort_btn)
	_view_btn = GameWindow.button("List", _toggle_view)
	tabs.add_child(_view_btn)
	body.add_child(tabs)
	var search_row := HBoxContainer.new()
	search_row.add_theme_constant_override("separation", 6)
	_search = LineEdit.new()
	_search.placeholder_text = "Search..."
	_search.clear_button_enabled = true
	_search.text_changed.connect(func(_t: String): _refresh())
	_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search_row.add_child(_search)
	_skin_btn = OptionButton.new()
	_skin_btn.tooltip_text = "Window skin"
	_skin_btn.custom_minimum_size = Vector2(170, 0)
	for sk in UITheme.SKINS:
		_skin_btn.add_item(String(sk))
	var skin_names: Array = UITheme.SKINS.keys()
	var cur: String = String(Settings.get_value("ui_skin"))
	if not UITheme.SKINS.has(cur):
		cur = UITheme.DEFAULT_SKIN
	_skin_btn.select(skin_names.find(cur))
	_skin_btn.item_selected.connect(_on_skin_selected)
	search_row.add_child(_skin_btn)
	body.add_child(search_row)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(400, 280)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(scroll)
	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", 4)
	_grid.add_theme_constant_override("v_separation", 4)
	scroll.add_child(_grid)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 2)
	_list.visible = false
	scroll.add_child(_list)
	_weight = ProgressBar.new()
	_weight.show_percentage = false
	_weight.custom_minimum_size = Vector2(0, 12)
	var fill := StyleBoxFlat.new()
	fill.bg_color = UITheme.ACCENT
	fill.set_corner_radius_all(4)
	_weight.add_theme_stylebox_override("fill", fill)
	var back := StyleBoxFlat.new()
	back.bg_color = UITheme.SLOT_BG
	back.set_corner_radius_all(4)
	_weight.add_theme_stylebox_override("background", back)
	body.add_child(_weight)
	_footer = GameWindow.label("", true)
	body.add_child(_footer)
	_set_tab("usable")


func _ready() -> void:
	PlayerData.inventory_changed.connect(_refresh)
	PlayerData.changed.connect(func(): if visible: _update_footer())


func _on_skin_selected(idx: int) -> void:
	var skin_names: Array = UITheme.SKINS.keys()
	if idx < 0 or idx >= skin_names.size():
		return
	Settings.set_value("ui_skin", String(skin_names[idx]))


func open() -> void:
	super()
	_refresh()


func open_tab(t: String) -> void:
	open()
	_set_tab(t)


func _set_tab(t: String) -> void:
	_tab = t
	for k in _tab_buttons:
		_tab_buttons[k].button_pressed = k == t
	_refresh()


static func tab_of(id: String) -> String:
	if GameDB.is_equip(id):          # (ammunition stays in Etc, as in RO)
		return "equip"
	return "usable" if GameDB.is_usable(id) else "etc"


func _cycle_sort() -> void:
	_sort = SORTS[(SORTS.find(_sort) + 1) % SORTS.size()]
	_sort_btn.text = SORT_LABEL[_sort]
	_refresh()


func _toggle_view() -> void:
	_view = "list" if _view == "grid" else "grid"
	_view_btn.text = "Grid" if _view == "list" else "List"
	_grid.visible = _view == "grid"
	_list.visible = _view == "list"
	_refresh()


func _visible_entries() -> Array:
	var entries: Array = []
	var needle := _search.text.strip_edges().to_lower()
	for e in PlayerData.inventory:
		if tab_of(String(e.id)) != _tab or PlayerData.is_uid_equipped(int(e.uid)):
			continue
		if needle != "" and not GameDB.item_name(String(e.id)).to_lower().contains(needle):
			continue
		entries.append(e)
	if _sort == "name":
		entries.sort_custom(_by_name)
	elif _sort == "type":
		entries.sort_custom(_by_type)
	return entries


func _by_name(a, b) -> bool:
	return GameDB.item_name(String(a.id)).to_lower() < GameDB.item_name(String(b.id)).to_lower()


func _by_type(a, b) -> bool:
	var ta := String(GameDB.item_type(String(a.id)))
	var tb := String(GameDB.item_type(String(b.id)))
	if ta != tb:
		return ta < tb
	return GameDB.item_name(String(a.id)).to_lower() < GameDB.item_name(String(b.id)).to_lower()


func _refresh() -> void:
	if not visible:
		return
	for c in _grid.get_children():
		c.queue_free()
	for c in _list.get_children():
		c.queue_free()
	var entries := _visible_entries()
	var shown := 0
	for e in entries:
		var corner := ("+%d" % int(e.refine)) if int(e.get("refine", 0)) > 0 else ""
		if int(e.uid) == PlayerData.ammo_uid:
			corner = "E"                 # the stack in the ammo slot
		var amount_text := str(e.amount) if GameDB.is_stackable(String(e.id)) else ""
		var payload := {"kind": "item", "source": "inventory", "id": e.id, "uid": int(e.uid), "amount": int(e.amount), "refine": int(e.get("refine", 0))}
		if _view == "grid":
			_make_slot(_grid).set_payload(payload, amount_text, corner)
		else:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			_list.add_child(row)
			_make_slot(row, 34).set_payload(payload, "", corner)
			var name_label := Label.new()
			name_label.text = GameDB.item_name(String(e.id))
			name_label.add_theme_font_size_override("font_size", 12)
			name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			row.add_child(name_label)
			var info := Label.new()
			info.text = amount_text if amount_text != "" else corner
			info.add_theme_font_size_override("font_size", 12)
			info.add_theme_color_override("font_color", UITheme.TEXT_DIM)
			info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			row.add_child(info)
		shown += 1
	if _view == "grid":
		var fill := maxi(0, COLUMNS * 5 - shown)
		for i in fill + (COLUMNS - (shown + fill) % COLUMNS) % COLUMNS:
			_make_slot(_grid).set_payload({})
	_update_footer()


func _make_slot(parent: Control, size_px := 44) -> ItemSlot:
	var slot := ItemSlot.new(size_px)
	slot.accept = func(d): return d.get("kind") == "item" and d.get("source") in ["storage", "equip"]
	slot.on_drop = _on_drop
	slot.activated.connect(_on_activate)
	slot.right_clicked.connect(func(p): Game.main.ui.item_info.show_item(String(p.id), int(p.get("refine", 0)), p.get("entry", PlayerData.entry(int(p.get("uid", 0))))))
	slot.drag_failed.connect(func(p): Game.main.ui.drop_to_ground(p))
	parent.add_child(slot)
	return slot


func _update_footer() -> void:
	set_title("Inventory  (%d / %d)" % [PlayerData.inventory.size(), PlayerData.MAX_INVENTORY])
	_weight.max_value = maxi(1, PlayerData.max_weight())
	_weight.value = PlayerData.weight()
	_footer.text = "Weight: %d / %d    Zeny: %s" % [PlayerData.weight() / 10, PlayerData.max_weight() / 10, Hud.commas(PlayerData.zeny)]


func _on_activate(p: Dictionary) -> void:
	var id := String(p.id)
	if GameDB.is_usable(id):
		Game.main.player.use_item(id)
	elif GameDB.is_upgrade(id):     # card / enchant stone: pick the gear
		Game.main.ui.compound.ask(id)
	elif GameDB.is_ammo(id):         # arrows: into the ammo slot (again: out of it)
		var err := PlayerData.equip_ammo(int(p.uid))
		var on := PlayerData.ammo_uid == int(p.uid)
		Game.message(err if err != "" else ("%s equipped as ammunition." % GameDB.item_name(id) if on else "%s taken off." % GameDB.item_name(id)), Game.COLOR_WARN if err != "" else Game.COLOR_INFO)
	elif GameDB.is_equip(id):
		var err := PlayerData.equip(int(p.uid))
		Game.message(err if err != "" else "Equipped %s." % GameDB.item_name(id), Game.COLOR_WARN if err != "" else Game.COLOR_INFO)


func _on_drop(d: Dictionary) -> void:
	match d.source:
		"storage":
			Game.main.ui.storage.withdraw_payload(d)
		"equip":
			PlayerData.unequip_slot(String(d.slot))
