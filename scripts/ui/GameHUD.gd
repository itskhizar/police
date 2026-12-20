class_name GameHUD
extends Control

## Arcade In-Game HUD matching the reference screenshot:
## - Top-Left: Glowing $CASH, +840 DRIFT! ticker, golden +x8 COMBO badge
## - Top-Center: TIME: 02:45 pill
## - Top-Right: 5 bold glowing Gold/Red WANTED STARS
## - Bottom-Left: 154 MPH | GEAR 4 Speedometer + Armor bar
## - Bottom-Center: Glowing cyan NITRO BOOST bar (READY!)
## - Bottom-Right: Compact city radar Minimap
## - Mobile: Left/Right half-screen touch steering + Nitro button

var player_ref: PlayerCar
var police_spawner: PoliceSpawner
var pool_manager: PoolManager

var _cash_label: Label
var _drift_label: Label
var _combo_label: Label
var _time_label: Label
var _stars_widget: Control
var _mph_label: Label
var _gear_label: Label
var _hp_fill: ColorRect
var _nitro_fill: ColorRect
var _nitro_status: Label
var _minimap: Minimap
var _mobile_nitro_btn: Button

var _wanted_stars: int = 1
var _star_pulse: float = 0.0
var _touch_left_id: int = -1
var _touch_right_id: int = -1


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_hud()


func setup(player: PlayerCar, spawner: PoliceSpawner, pool: PoolManager) -> void:
	player_ref = player
	police_spawner = spawner
	pool_manager = pool
	if _minimap:
		_minimap.player_ref = player
		_minimap.police_spawner = spawner
		_minimap.pool_manager = pool


func set_wanted_stars(stars: int) -> void:
	_wanted_stars = clampi(stars, 1, 5)
	_star_pulse = 1.0
	if _stars_widget:
		_stars_widget.queue_redraw()


func _build_hud() -> void:
	# --- TOP-LEFT: Cash, Drift Ticker, Combo Badge ---
	var tl := VBoxContainer.new()
	tl.position = Vector2(22, 16)
	tl.add_theme_constant_override("separation", 2)
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tl)

	_cash_label = _make_styled_label("$0", 36, Color("#ffdd57"))
	tl.add_child(_cash_label)

	_drift_label = _make_styled_label("", 22, Color("#fff3b0"))
	_drift_label.visible = false
	tl.add_child(_drift_label)

	_combo_label = _make_styled_label("", 32, Color("#ffbe0b"))
	_combo_label.visible = false
	tl.add_child(_combo_label)

	# --- TOP-CENTER: Survival Timer Pill ---
	var tc_panel := PanelContainer.new()
	tc_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	tc_panel.offset_left = -96
	tc_panel.offset_right = 96
	tc_panel.offset_top = 12
	tc_panel.offset_bottom = 52
	tc_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tc_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.11, 0.14, 0.2, 0.88), Color("#64748b"), 2, 10))
	add_child(tc_panel)

	_time_label = _make_styled_label("TIME: 00:00", 22, Color("#f8fafc"))
	_time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_time_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tc_panel.add_child(_time_label)

	# --- TOP-RIGHT: 5 Glowing Wanted Stars ---
	var tr_box := VBoxContainer.new()
	tr_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tr_box.offset_left = -258
	tr_box.offset_right = -18
	tr_box.offset_top = 14
	tr_box.offset_bottom = 86
	tr_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tr_box)

	_stars_widget = Control.new()
	_stars_widget.custom_minimum_size = Vector2(236, 46)
	_stars_widget.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stars_widget.draw.connect(_draw_wanted_stars)
	tr_box.add_child(_stars_widget)

	var wanted_lbl := _make_styled_label("WANTED", 18, Color("#ff4d5a"))
	wanted_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tr_box.add_child(wanted_lbl)

	# --- BOTTOM-LEFT: Speedometer (MPH | GEAR) + Armor Bar ---
	var bl_panel := PanelContainer.new()
	bl_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	bl_panel.offset_left = 18
	bl_panel.offset_right = 246
	bl_panel.offset_top = -104
	bl_panel.offset_bottom = -16
	bl_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bl_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.1, 0.13, 0.19, 0.88), Color("#475569"), 2, 10))
	add_child(bl_panel)

	var bl_vbox := VBoxContainer.new()
	bl_vbox.add_theme_constant_override("separation", 6)
	bl_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bl_panel.add_child(bl_vbox)

	# Compact Armor bar
	var hp_bg := ColorRect.new()
	hp_bg.custom_minimum_size = Vector2(204, 10)
	hp_bg.color = Color(0.18, 0.21, 0.28, 0.95)
	hp_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bl_vbox.add_child(hp_bg)

	_hp_fill = ColorRect.new()
	_hp_fill.size = Vector2(204, 10)
	_hp_fill.color = Color("#2ec4b6")
	_hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_bg.add_child(_hp_fill)

	var speed_row := HBoxContainer.new()
	speed_row.add_theme_constant_override("separation", 12)
	speed_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bl_vbox.add_child(speed_row)

	_mph_label = _make_styled_label("0 MPH", 32, Color("#ffffff"))
	speed_row.add_child(_mph_label)

	_gear_label = _make_styled_label("GEAR 1", 18, Color("#94a3b8"))
	_gear_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	speed_row.add_child(_gear_label)

	# --- BOTTOM-CENTER: Glowing Electric Cyan NITRO BOOST Bar ---
	var bc_vbox := VBoxContainer.new()
	bc_vbox.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bc_vbox.offset_left = -165
	bc_vbox.offset_right = 165
	bc_vbox.offset_top = -82
	bc_vbox.offset_bottom = -16
	bc_vbox.add_theme_constant_override("separation", 4)
	bc_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bc_vbox)

	var nitro_title := _make_styled_label("NITRO BOOST", 18, Color("#7ae7ff"))
	nitro_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bc_vbox.add_child(nitro_title)

	var nitro_frame := Panel.new()
	nitro_frame.custom_minimum_size = Vector2(330, 34)
	nitro_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nitro_frame.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.14, 0.22, 0.92), Color("#00f5ff"), 2, 12))
	bc_vbox.add_child(nitro_frame)

	_nitro_fill = ColorRect.new()
	_nitro_fill.position = Vector2(3, 3)
	_nitro_fill.size = Vector2(240, 28)
	_nitro_fill.color = Color("#00d4ff")
	_nitro_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nitro_frame.add_child(_nitro_fill)

	_nitro_status = _make_styled_label("READY!", 18, Color("#ffffff"))
	_nitro_status.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_nitro_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nitro_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nitro_frame.add_child(_nitro_status)

	# --- BOTTOM-RIGHT: Compact City Radar Minimap ---
	_minimap = Minimap.new()
	_minimap.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_minimap.offset_left = -176
	_minimap.offset_right = -18
	_minimap.offset_top = -176
	_minimap.offset_bottom = -18
	add_child(_minimap)

	# --- MOBILE NITRO BUTTON (shown on touch devices) ---
	_mobile_nitro_btn = Button.new()
	_mobile_nitro_btn.text = "NITRO"
	_mobile_nitro_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_mobile_nitro_btn.offset_left = -290
	_mobile_nitro_btn.offset_right = -194
	_mobile_nitro_btn.offset_top = -102
	_mobile_nitro_btn.offset_bottom = -22
	_mobile_nitro_btn.add_theme_font_size_override("font_size", 20)
	_mobile_nitro_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.0, 0.65, 0.92, 0.85), Color("#80f8ff"), 2, 40))
	_mobile_nitro_btn.add_theme_stylebox_override("pressed", _make_panel_style(Color(0.0, 0.92, 1.0, 1.0), Color("#ffffff"), 3, 40))
	_mobile_nitro_btn.visible = DisplayServer.is_touchscreen_available()
	_mobile_nitro_btn.button_down.connect(func():
		if player_ref:
			player_ref.touch_nitro = true
	)
	_mobile_nitro_btn.button_up.connect(func():
		if player_ref:
			player_ref.touch_nitro = false
	)
	add_child(_mobile_nitro_btn)


func _input(event: InputEvent) -> void:
	if not visible or player_ref == null or not player_ref.active:
		return
	# Mobile left/right half-screen touch steering
	if event is InputEventScreenTouch:
		var ev := event as InputEventScreenTouch
		var half_w := get_viewport_rect().size.x * 0.5
		if ev.pressed:
			# Ignore touches directly over the mobile nitro button
			if _mobile_nitro_btn.visible and _mobile_nitro_btn.get_global_rect().has_point(ev.position):
				return
			if ev.position.x < half_w:
				_touch_left_id = ev.index
			else:
				_touch_right_id = ev.index
		else:
			if ev.index == _touch_left_id:
				_touch_left_id = -1
			if ev.index == _touch_right_id:
				_touch_right_id = -1
		_sync_touch_steer()


func _sync_touch_steer() -> void:
	if player_ref == null:
		return
	var steer := 0.0
	if _touch_left_id != -1:
		steer -= 1.0
	if _touch_right_id != -1:
		steer += 1.0
	player_ref.touch_steer = steer


func update_hud(run_cash: int, elapsed_time: float, delta: float) -> void:
	if not visible or player_ref == null:
		return

	_cash_label.text = "$%s" % _format_int(run_cash)

	var mins := int(elapsed_time / 60.0)
	var secs := int(elapsed_time) % 60
	_time_label.text = "TIME: %02d:%02d" % [mins, secs]

	# Live drift ticker
	if player_ref.live_drift_score >= 25.0:
		_drift_label.visible = true
		_drift_label.text = "+%d DRIFT!" % int(player_ref.live_drift_score)
	else:
		_drift_label.visible = false

	# Combo badge
	if player_ref.combo >= 2:
		_combo_label.visible = true
		_combo_label.text = "+x%d COMBO" % player_ref.combo
	else:
		_combo_label.visible = false

	# Speedometer & Gear
	_mph_label.text = "%d MPH" % player_ref.current_mph
	_gear_label.text = "GEAR %d" % player_ref.current_gear

	# Armor bar
	var hp_r := player_ref.get_hp_ratio()
	_hp_fill.size.x = 204.0 * hp_r
	if hp_r > 0.55:
		_hp_fill.color = Color("#2ec4b6")
	elif hp_r > 0.28:
		_hp_fill.color = Color("#ffb703")
	else:
		_hp_fill.color = Color("#ff2a3c")

	# Nitro Boost bar
	var n_ratio := clampf(player_ref.nitro / 100.0, 0.0, 1.0)
	_nitro_fill.size.x = 324.0 * n_ratio
	if player_ref.nitro_active:
		_nitro_fill.color = Color("#80ffff")
		_nitro_status.text = "BOOSTING!"
	elif player_ref.nitro >= 25.0:
		_nitro_fill.color = Color("#00d4ff")
		_nitro_status.text = "READY!"
	else:
		_nitro_fill.color = Color("#0e5a78")
		_nitro_status.text = "DRIFT TO CHARGE"

	if _star_pulse > 0.0:
		_star_pulse = maxf(0.0, _star_pulse - delta * 2.2)
		_stars_widget.queue_redraw()


func _draw_wanted_stars() -> void:
	var spacing := 46.0
	var start_x := 26.0
	var cy := 23.0
	for i in range(5):
		var lit := (i < _wanted_stars)
		var pulse_r := 2.5 * _star_pulse if (i == _wanted_stars - 1) else 0.0
		var fill := Color("#ffd166") if lit else Color(0.18, 0.14, 0.16, 0.72)
		var border := Color("#ff2a3c") if lit else Color("#8f242e")
		ProceduralArt.draw_star(_stars_widget, Vector2(start_x + float(i) * spacing, cy), 19.0 + pulse_r, 8.5 + pulse_r * 0.4, fill, border, 2.4)


func _make_styled_label(text_str: String, font_size: int, color: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text_str
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_constant_override("outline_size", 5)
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.06, 0.09, 0.95))
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return lbl


func _make_panel_style(bg: Color, border: Color, border_w: int, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


static func _format_int(val: int) -> String:
	var s := str(val)
	var out := ""
	var count := 0
	for i in range(s.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = "," + out
		out = s[i] + out
		count += 1
	return out
