class_name BustedUI
extends Control

## Instant Rematch Busted Screen:
## Shows Distance, Time, Police Wrecked, Cash Earned,
## "Watch Ad for 2x Cash", "Free Supercar Trial", Garage, and 1-click/Spacebar PLAY AGAIN.

signal play_again_pressed
signal garage_pressed
signal watch_ad_2x_pressed
signal watch_ad_trial_pressed

var _reason_lbl: Label
var _dist_lbl: Label
var _time_lbl: Label
var _wrecks_lbl: Label
var _cash_lbl: Label
var _btn_2x: Button
var _btn_trial: Button
var _can_accept_space: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()


func _build_ui() -> void:
	var dimmer := ColorRect.new()
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.08, 0.03, 0.05, 0.78)
	add_child(dimmer)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -290
	panel.offset_right = 290
	panel.offset_top = -255
	panel.offset_bottom = 255
	panel.add_theme_stylebox_override("panel", _style(Color(0.09, 0.12, 0.18, 0.97), Color("#ef4444"), 3, 20))
	add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(vb)

	var title := _label("BUSTED!", 54, Color("#ff2a3c"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)

	_reason_lbl = _label("PINNED BY POLICE!", 18, Color("#fca5a5"))
	_reason_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_reason_lbl)

	# Stats Grid
	var stats_panel := PanelContainer.new()
	stats_panel.add_theme_stylebox_override("panel", _style(Color(0.13, 0.17, 0.25, 0.92), Color("#334155"), 2, 12))
	vb.add_child(stats_panel)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 8)
	stats_panel.add_child(grid)

	grid.add_child(_label("DISTANCE:", 20, Color("#94a3b8")))
	_dist_lbl = _label("0 m", 22, Color("#ffffff"))
	_dist_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_dist_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(_dist_lbl)

	grid.add_child(_label("SURVIVAL TIME:", 20, Color("#94a3b8")))
	_time_lbl = _label("00:00", 22, Color("#ffffff"))
	_time_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	grid.add_child(_time_lbl)

	grid.add_child(_label("POLICE WRECKED:", 20, Color("#94a3b8")))
	_wrecks_lbl = _label("0", 22, Color("#ffb703"))
	_wrecks_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	grid.add_child(_wrecks_lbl)

	grid.add_child(_label("CASH EARNED:", 22, Color("#46e06f")))
	_cash_lbl = _label("+$0", 26, Color("#ffdd57"))
	_cash_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	grid.add_child(_cash_lbl)

	# Rewarded Ad Buttons
	var ad_row := HBoxContainer.new()
	ad_row.add_theme_constant_override("separation", 10)
	vb.add_child(ad_row)

	_btn_2x = Button.new()
	_btn_2x.text = "WATCH AD: 2X CASH"
	_btn_2x.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_2x.custom_minimum_size = Vector2(0, 48)
	_btn_2x.add_theme_font_size_override("font_size", 17)
	_btn_2x.add_theme_stylebox_override("normal", _style(Color("#d97706"), Color("#fde68a"), 2, 12))
	_btn_2x.add_theme_stylebox_override("hover", _style(Color("#f59e0b"), Color("#ffffff"), 2, 12))
	_btn_2x.pressed.connect(func():
		AudioManager.play_click()
		watch_ad_2x_pressed.emit()
	)
	ad_row.add_child(_btn_2x)

	_btn_trial = Button.new()
	_btn_trial.text = "FREE SUPERCAR TRIAL"
	_btn_trial.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_trial.custom_minimum_size = Vector2(0, 48)
	_btn_trial.add_theme_font_size_override("font_size", 17)
	_btn_trial.add_theme_stylebox_override("normal", _style(Color("#7c3aed"), Color("#ddd6fe"), 2, 12))
	_btn_trial.add_theme_stylebox_override("hover", _style(Color("#8b5cf6"), Color("#ffffff"), 2, 12))
	_btn_trial.pressed.connect(func():
		AudioManager.play_click()
		watch_ad_trial_pressed.emit()
	)
	ad_row.add_child(_btn_trial)

	# Instant Rematch & Garage Row
	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 12)
	vb.add_child(action_row)

	var replay_btn := Button.new()
	replay_btn.text = "PLAY AGAIN  [SPACE]"
	replay_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	replay_btn.custom_minimum_size = Vector2(0, 62)
	replay_btn.add_theme_font_size_override("font_size", 24)
	replay_btn.add_theme_stylebox_override("normal", _style(Color("#10b981"), Color("#a7f3d0"), 3, 14))
	replay_btn.add_theme_stylebox_override("hover", _style(Color("#34d399"), Color("#ffffff"), 3, 14))
	replay_btn.pressed.connect(func():
		AudioManager.play_click()
		play_again_pressed.emit()
	)
	action_row.add_child(replay_btn)

	var garage_btn := Button.new()
	garage_btn.text = "GARAGE"
	garage_btn.custom_minimum_size = Vector2(130, 62)
	garage_btn.add_theme_font_size_override("font_size", 20)
	garage_btn.add_theme_stylebox_override("normal", _style(Color(0.15, 0.2, 0.3, 1.0), Color("#ffb703"), 2, 14))
	garage_btn.pressed.connect(func():
		AudioManager.play_click()
		garage_pressed.emit()
	)
	action_row.add_child(garage_btn)


func show_results(reason: String, distance_m: float, time_sec: float, wrecks: int, cash_earned: int) -> void:
	_reason_lbl.text = reason
	_dist_lbl.text = "%d m" % int(distance_m)
	var mins := int(time_sec / 60.0)
	var secs := int(time_sec) % 60
	_time_lbl.text = "%02d:%02d" % [mins, secs]
	_wrecks_lbl.text = str(wrecks)
	_cash_lbl.text = "+$%s" % GameHUD._format_int(cash_earned)
	_btn_2x.disabled = (cash_earned <= 0)
	_btn_2x.text = "WATCH AD: 2X CASH"
	_btn_trial.disabled = false
	visible = true
	_can_accept_space = false
	# Brief 0.45s delay so holding Space for Nitro right as you bust doesn't accidentally skip the summary
	await get_tree().create_timer(0.45).timeout
	_can_accept_space = visible


func mark_2x_claimed(new_total: int) -> void:
	_cash_lbl.text = "+$%s (2X!)" % GameHUD._format_int(new_total)
	_btn_2x.text = "2X CASH CLAIMED!"
	_btn_2x.disabled = true


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not _can_accept_space or CrazyGamesSDK.ad_in_progress:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE or event.keycode == KEY_ENTER:
			_can_accept_space = false
			AudioManager.play_click()
			play_again_pressed.emit()
			get_viewport().set_input_as_handled()


func _label(txt: String, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", 5)
	l.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.08, 0.95))
	return l


func _style(bg: Color, border: Color, bw: int, rad: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(rad)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb
