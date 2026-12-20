class_name LobbyUI
extends Control

## Zero-clutter arcade Lobby overlay over the live city camera:
## Bold stylized title, Cash balance, Mute button, huge Emerald PLAY button, and GARAGE button.

signal play_pressed
signal garage_pressed

var _cash_label: Label
var _car_badge: Label
var _mute_btn: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	SaveManager.cash_changed.connect(func(_c): refresh())
	SaveManager.selected_vehicle_changed.connect(func(_v): refresh())
	refresh()


func _build_ui() -> void:
	# Subtle dark gradient vignette at top & bottom so buttons pop cleanly over the live city
	var top_bar := HBoxContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 24
	top_bar.offset_right = -24
	top_bar.offset_top = 18
	top_bar.offset_bottom = 68
	top_bar.alignment = BoxContainer.ALIGNMENT_END
	top_bar.add_theme_constant_override("separation", 12)
	add_child(top_bar)

	var cash_panel := PanelContainer.new()
	cash_panel.add_theme_stylebox_override("panel", _style(Color(0.08, 0.11, 0.16, 0.88), Color("#46e06f"), 2, 12))
	top_bar.add_child(cash_panel)

	_cash_label = _label("$0", 24, Color("#ffdd57"))
	cash_panel.add_child(_cash_label)

	_mute_btn = Button.new()
	_mute_btn.custom_minimum_size = Vector2(96, 44)
	_mute_btn.add_theme_font_size_override("font_size", 18)
	_mute_btn.add_theme_stylebox_override("normal", _style(Color(0.12, 0.16, 0.24, 0.88), Color("#64748b"), 2, 12))
	_mute_btn.pressed.connect(_on_mute_pressed)
	top_bar.add_child(_mute_btn)

	# Center-Top Title Banner
	var title_box := VBoxContainer.new()
	title_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title_box.offset_left = -360
	title_box.offset_right = 360
	title_box.offset_top = 54
	title_box.offset_bottom = 200
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	title_box.add_theme_constant_override("separation", -4)
	title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title_box)

	var title := _label("DRIFTESCAPE", 70, Color("#ffb703"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_box.add_child(title)

	var subtitle := _label("POLICE CHASE", 30, Color("#00f5ff"))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_box.add_child(subtitle)

	_car_badge = _label("SELECTED: STREET COUPE", 18, Color("#e2e8f0"))
	_car_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_box.add_child(_car_badge)

	# Bottom-Center Action Buttons (Huge Emerald PLAY + GARAGE)
	var btn_vbox := VBoxContainer.new()
	btn_vbox.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	btn_vbox.offset_left = -250
	btn_vbox.offset_right = 250
	btn_vbox.offset_top = -175
	btn_vbox.offset_bottom = -28
	btn_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_vbox.add_theme_constant_override("separation", 12)
	add_child(btn_vbox)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 18)
	btn_vbox.add_child(btn_row)

	var play_btn := Button.new()
	play_btn.text = "PLAY"
	play_btn.custom_minimum_size = Vector2(250, 74)
	play_btn.add_theme_font_size_override("font_size", 36)
	play_btn.add_theme_color_override("font_color", Color("#ffffff"))
	play_btn.add_theme_stylebox_override("normal", _style(Color("#10b981"), Color("#a7f3d0"), 3, 18))
	play_btn.add_theme_stylebox_override("hover", _style(Color("#34d399"), Color("#ffffff"), 3, 18))
	play_btn.add_theme_stylebox_override("pressed", _style(Color("#059669"), Color("#a7f3d0"), 3, 18))
	play_btn.pressed.connect(func():
		AudioManager.play_click()
		play_pressed.emit()
	)
	btn_row.add_child(play_btn)

	var garage_btn := Button.new()
	garage_btn.text = "GARAGE"
	garage_btn.custom_minimum_size = Vector2(180, 74)
	garage_btn.add_theme_font_size_override("font_size", 26)
	garage_btn.add_theme_color_override("font_color", Color("#ffdd57"))
	garage_btn.add_theme_stylebox_override("normal", _style(Color(0.11, 0.16, 0.25, 0.92), Color("#ffb703"), 3, 18))
	garage_btn.add_theme_stylebox_override("hover", _style(Color(0.16, 0.23, 0.35, 0.96), Color("#ffe066"), 3, 18))
	garage_btn.pressed.connect(func():
		AudioManager.play_click()
		garage_pressed.emit()
	)
	btn_row.add_child(garage_btn)

	var hint := _label("A / D or ARROWS to Drift   •   SPACE / SHIFT for Nitro Boost", 17, Color(0.86, 0.92, 0.98, 0.9))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn_vbox.add_child(hint)


func refresh() -> void:
	if _cash_label:
		_cash_label.text = "$%s" % GameHUD._format_int(SaveManager.cash)
	if _car_badge:
		var v := VehicleData.get_vehicle(SaveManager.get_active_vehicle_id())
		_car_badge.text = "RIDE: %s  (%s)" % [str(v["name"]).to_upper(), str(v["perk"]).to_upper()]
	if _mute_btn:
		_mute_btn.text = "MUTED" if SaveManager.muted else "SFX ON"


func _on_mute_pressed() -> void:
	AudioManager.toggle_mute()
	AudioManager.play_click()
	refresh()


func _label(txt: String, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.06, 0.09, 0.95))
	return l


func _style(bg: Color, border: Color, bw: int, rad: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(rad)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb
