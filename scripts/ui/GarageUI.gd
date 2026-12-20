class_name GarageUI
extends Control

## 6-Vehicle Garage modal with live procedural car previews, Speed/Drift/Armor bars,
## Cash unlocks (with CrazyGames happytime), and Rewarded Ad Free Trial.

signal closed
signal trial_requested(vehicle_id: String)

var _cash_label: Label
var _grid: GridContainer
var _cards: Array[Dictionary] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()
	SaveManager.cash_changed.connect(func(_c): refresh())
	SaveManager.vehicle_unlocked.connect(func(_v): refresh())
	SaveManager.selected_vehicle_changed.connect(func(_v): refresh())


func _build_ui() -> void:
	var dimmer := ColorRect.new()
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.04, 0.06, 0.1, 0.82)
	add_child(dimmer)

	var modal := PanelContainer.new()
	modal.set_anchors_preset(Control.PRESET_CENTER)
	modal.offset_left = -520
	modal.offset_right = 520
	modal.offset_top = -310
	modal.offset_bottom = 310
	modal.add_theme_stylebox_override("panel", _style(Color(0.09, 0.12, 0.18, 0.98), Color("#334155"), 3, 18))
	add_child(modal)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	modal.add_child(root)

	# Header
	var header := HBoxContainer.new()
	root.add_child(header)

	var title := _label("GARAGE  •  6 VEHICLES", 30, Color("#ffb703"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	_cash_label = _label("$0", 26, Color("#46e06f"))
	header.add_child(_cash_label)

	var close_btn := Button.new()
	close_btn.text = "BACK"
	close_btn.custom_minimum_size = Vector2(110, 42)
	close_btn.add_theme_font_size_override("font_size", 20)
	close_btn.add_theme_stylebox_override("normal", _style(Color("#334155"), Color("#94a3b8"), 2, 10))
	close_btn.pressed.connect(func():
		AudioManager.play_click()
		visible = false
		closed.emit()
	)
	header.add_child(close_btn)

	# 3x2 Vehicle Grid
	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.add_theme_constant_override("h_separation", 14)
	_grid.add_theme_constant_override("v_separation", 14)
	_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_grid)

	for vdata in VehicleData.PLAYER_VEHICLES:
		_add_vehicle_card(vdata)


func _add_vehicle_card(vdata: Dictionary) -> void:
	var vid: String = vdata["id"]
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _style(Color(0.13, 0.17, 0.25, 0.95), Color("#475569"), 2, 12))
	_grid.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	card.add_child(vb)

	var name_lbl := _label(str(vdata["name"]), 19, Color("#ffffff"))
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(name_lbl)

	# Procedural live car preview canvas
	var preview := Control.new()
	preview.custom_minimum_size = Vector2(280, 68)
	preview.draw.connect(func():
		preview.draw_set_transform(preview.size * 0.5, -0.12, Vector2(1.42, 1.42))
		ProceduralArt.draw_player_vehicle(preview, vdata, 0.0, false)
		preview.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	)
	vb.add_child(preview)

	var perk := _label(str(vdata["perk"]), 14, Color("#00f5ff"))
	perk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(perk)

	vb.add_child(_stat_row("SPEED", int(vdata["speed_stat"]), Color("#38bdf8")))
	vb.add_child(_stat_row("DRIFT", int(vdata["drift_stat"]), Color("#facc15")))
	vb.add_child(_stat_row("ARMOR", int(vdata["armor_stat"]), Color("#4ade80")))

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 6)
	vb.add_child(btn_row)

	var action_btn := Button.new()
	action_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_btn.custom_minimum_size = Vector2(0, 38)
	action_btn.add_theme_font_size_override("font_size", 16)
	action_btn.pressed.connect(func(): _on_vehicle_action(vid))
	btn_row.add_child(action_btn)

	var trial_btn := Button.new()
	trial_btn.text = "TRY (AD)"
	trial_btn.custom_minimum_size = Vector2(88, 38)
	trial_btn.add_theme_font_size_override("font_size", 14)
	trial_btn.add_theme_stylebox_override("normal", _style(Color("#7c3aed"), Color("#c4b5fd"), 2, 8))
	trial_btn.pressed.connect(func():
		AudioManager.play_click()
		trial_requested.emit(vid)
	)
	btn_row.add_child(trial_btn)

	_cards.append({
		"id": vid,
		"vdata": vdata,
		"card": card,
		"action_btn": action_btn,
		"trial_btn": trial_btn,
		"preview": preview,
	})


func _stat_row(stat_name: String, val: int, col: Color) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	var lbl := _label(stat_name, 13, Color("#cbd5e1"))
	lbl.custom_minimum_size = Vector2(54, 0)
	hb.add_child(lbl)

	var bg := ColorRect.new()
	bg.custom_minimum_size = Vector2(180, 9)
	bg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bg.color = Color(0.08, 0.1, 0.15, 1.0)
	hb.add_child(bg)

	var fill := ColorRect.new()
	fill.size = Vector2(180.0 * clampf(float(val) / 100.0, 0.0, 1.0), 9)
	fill.color = col
	bg.add_child(fill)
	return hb


func refresh() -> void:
	if _cash_label:
		_cash_label.text = "$%s" % GameHUD._format_int(SaveManager.cash)

	for c in _cards:
		var vid: String = c["id"]
		var vdata: Dictionary = c["vdata"]
		var card: PanelContainer = c["card"]
		var btn: Button = c["action_btn"]
		var trial_btn: Button = c["trial_btn"]
		var unlocked := SaveManager.is_unlocked(vid)
		var selected := SaveManager.selected_vehicle == vid
		var price := int(vdata["price"])

		if selected:
			card.add_theme_stylebox_override("panel", _style(Color(0.11, 0.22, 0.24, 0.98), Color("#10b981"), 3, 12))
			btn.text = "EQUIPPED"
			btn.disabled = true
			btn.add_theme_stylebox_override("disabled", _style(Color("#059669"), Color("#6ee7b7"), 2, 8))
			trial_btn.visible = false
		elif unlocked:
			card.add_theme_stylebox_override("panel", _style(Color(0.13, 0.17, 0.25, 0.95), Color("#64748b"), 2, 12))
			btn.text = "SELECT"
			btn.disabled = false
			btn.add_theme_stylebox_override("normal", _style(Color("#2563eb"), Color("#93c5fd"), 2, 8))
			trial_btn.visible = false
		else:
			card.add_theme_stylebox_override("panel", _style(Color(0.11, 0.14, 0.2, 0.92), Color("#334155"), 2, 12))
			btn.text = "BUY $%s" % GameHUD._format_int(price)
			var can_buy := SaveManager.cash >= price
			btn.disabled = not can_buy
			btn.add_theme_stylebox_override("normal", _style(Color("#f59e0b"), Color("#fde68a"), 2, 8))
			btn.add_theme_stylebox_override("disabled", _style(Color("#334155"), Color("#475569"), 1, 8))
			trial_btn.visible = true


func _on_vehicle_action(vid: String) -> void:
	AudioManager.play_click()
	if SaveManager.is_unlocked(vid):
		SaveManager.select_vehicle(vid)
	else:
		if SaveManager.unlock_vehicle(vid):
			AudioManager.play_star_up()
			CrazyGamesSDK.happytime()
	refresh()


func _label(txt: String, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", 4)
	l.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.08, 0.95))
	return l


func _style(bg: Color, border: Color, bw: int, rad: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(rad)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb
