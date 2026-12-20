extends Node2D

## Root game controller for DriftEscape: Police Chase.
## Orchestrates LOBBY / PLAYING / BUSTED states, dynamic Camera2D look-ahead & zoom-out,
## infinite city chunks, police escalation, Helicopter Spotlight, HUD, and CrazyGames SDK v3.

enum GameState { LOBBY, PLAYING, BUSTED }

var state: GameState = GameState.LOBBY

var city_manager: CityManager
var pool_manager: PoolManager
var player: PlayerCar
var police_spawner: PoliceSpawner
var chopper: HelicopterSpotlight
var cam: Camera2D

var ui_layer: CanvasLayer
var hud: GameHUD
var lobby_ui: LobbyUI
var garage_ui: GarageUI
var busted_ui: BustedUI

var _run_cash: int = 0
var _run_time: float = 0.0
var _shake_trauma: float = 0.0
var _lobby_cam_angle: float = 0.0
var _cam_look_ahead: Vector2 = Vector2.ZERO
var _garage_return_state: GameState = GameState.LOBBY


func _ready() -> void:
	_build_world()
	_build_ui()
	_wire_signals()
	_enter_lobby()


func _build_world() -> void:
	city_manager = CityManager.new()
	add_child(city_manager)

	pool_manager = PoolManager.new()
	add_child(pool_manager)

	player = PlayerCar.new()
	player.pool_manager = pool_manager
	add_child(player)

	city_manager.pool_manager = pool_manager
	city_manager.player_ref = player

	police_spawner = PoliceSpawner.new()
	police_spawner.player_ref = player
	police_spawner.pool_manager = pool_manager
	police_spawner.city_manager = city_manager
	add_child(police_spawner)

	chopper = HelicopterSpotlight.new()
	chopper.target_player = player
	add_child(chopper)

	cam = Camera2D.new()
	cam.enabled = true
	cam.position_smoothing_enabled = false
	add_child(cam)


func _build_ui() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 10
	add_child(ui_layer)

	hud = GameHUD.new()
	hud.setup(player, police_spawner, pool_manager)
	hud.visible = false
	ui_layer.add_child(hud)

	lobby_ui = LobbyUI.new()
	ui_layer.add_child(lobby_ui)

	garage_ui = GarageUI.new()
	ui_layer.add_child(garage_ui)

	busted_ui = BustedUI.new()
	ui_layer.add_child(busted_ui)


func _wire_signals() -> void:
	# Pickups from pool
	for pk in pool_manager.pickups:
		pk.collected.connect(_on_pickup_collected)

	# Player signals
	player.drift_banked.connect(_on_drift_banked)
	player.nitro_activated.connect(func(): add_shake(0.28))
	player.damaged.connect(func(_r): add_shake(0.32))
	player.barrier_crushed.connect(_on_barrier_crushed)
	player.busted.connect(_on_player_busted)

	# Police signals
	police_spawner.wanted_stars_changed.connect(_on_wanted_stars_changed)
	police_spawner.police_wrecked.connect(_on_police_wrecked)

	# UI signals
	lobby_ui.play_pressed.connect(_start_run)
	lobby_ui.garage_pressed.connect(func(): _open_garage(GameState.LOBBY))

	garage_ui.closed.connect(_on_garage_closed)
	garage_ui.trial_requested.connect(_on_trial_requested)

	busted_ui.play_again_pressed.connect(_start_run)
	busted_ui.garage_pressed.connect(func(): _open_garage(GameState.BUSTED))
	busted_ui.watch_ad_2x_pressed.connect(func(): CrazyGamesSDK.show_rewarded_ad("2x_cash"))
	busted_ui.watch_ad_trial_pressed.connect(func():
		var candidate := SaveManager.get_next_trial_candidate()
		CrazyGamesSDK.show_rewarded_ad("trial:" + candidate)
	)

	SaveManager.selected_vehicle_changed.connect(func(vid):
		if state == GameState.LOBBY:
			player.apply_vehicle(vid)
	)

	CrazyGamesSDK.ad_finished.connect(_on_ad_finished)


func _enter_lobby() -> void:
	state = GameState.LOBBY
	CrazyGamesSDK.gameplay_stop()
	AudioManager.stop_chase_loops()
	police_spawner.reset_all()
	pool_manager.clear_world_objects()
	chopper.set_active(false)

	var start_pos := Vector2(170.0, 170.0)
	player.set_lobby_mode(start_pos, SaveManager.get_active_vehicle_id())
	city_manager.reset_city(start_pos)
	cam.global_position = start_pos
	cam.zoom = Vector2(1.12, 1.12)

	hud.visible = false
	busted_ui.visible = false
	garage_ui.visible = false
	lobby_ui.visible = true
	lobby_ui.refresh()


func _start_run() -> void:
	state = GameState.PLAYING
	_run_cash = 0
	_run_time = 0.0
	_shake_trauma = 0.0
	_cam_look_ahead = Vector2.ZERO

	lobby_ui.visible = false
	garage_ui.visible = false
	busted_ui.visible = false
	hud.visible = true
	hud.set_wanted_stars(1)

	pool_manager.clear_world_objects()
	chopper.set_active(false)

	var start_pos := Vector2(170.0, 170.0)
	player.reset_for_run(start_pos, SaveManager.get_active_vehicle_id())
	city_manager.reset_city(start_pos)
	city_manager.update_chunks(start_pos, true)
	cam.global_position = start_pos
	cam.zoom = Vector2(1.0, 1.0)

	police_spawner.start_chase()
	AudioManager.start_chase_loops()
	CrazyGamesSDK.gameplay_start()


func _open_garage(return_to: GameState) -> void:
	_garage_return_state = return_to
	lobby_ui.visible = false
	busted_ui.visible = false
	garage_ui.refresh()
	garage_ui.visible = true


func _on_garage_closed() -> void:
	if _garage_return_state == GameState.LOBBY:
		lobby_ui.refresh()
		lobby_ui.visible = true
	else:
		busted_ui.visible = true


func _on_trial_requested(vehicle_id: String) -> void:
	CrazyGamesSDK.show_rewarded_ad("trial:" + vehicle_id)


func _on_ad_finished(success: bool, reward_type: String) -> void:
	if not success:
		return
	if reward_type == "2x_cash" and _run_cash > 0:
		SaveManager.add_cash(_run_cash)
		_run_cash *= 2
		busted_ui.mark_2x_claimed(_run_cash)
		AudioManager.play_star_up()
	elif reward_type.begins_with("trial:"):
		var vid := reward_type.substr(6)
		SaveManager.set_trial_vehicle(vid)
		_start_run()


func _process(delta: float) -> void:
	city_manager.update_chunks(player.global_position, state == GameState.PLAYING)

	match state:
		GameState.LOBBY:
			_lobby_cam_angle += delta * 0.48
			var orbit := Vector2(cos(_lobby_cam_angle), sin(_lobby_cam_angle)) * 68.0
			cam.global_position = cam.global_position.lerp(player.global_position + orbit, delta * 4.5)
			cam.zoom = cam.zoom.lerp(Vector2(1.14, 1.14), delta * 3.0)

		GameState.PLAYING:
			_run_time += delta
			var closest_cop := police_spawner.get_closest_cop_distance(player.global_position)
			player.set_closest_cop_distance(closest_cop)

			# Dynamic camera look-ahead in velocity direction + slight zoom-out at high speed / nitro
			var desired_ahead := player.velocity * 0.24
			_cam_look_ahead = _cam_look_ahead.lerp(desired_ahead, clampf(delta * 5.2, 0.0, 1.0))

			var spd_ratio := clampf(player.velocity.length() / 760.0, 0.0, 1.25)
			var target_zoom_f := lerpf(1.02, 0.86, clampf(spd_ratio, 0.0, 1.0))
			if player.nitro_active:
				target_zoom_f = 0.82
			cam.zoom = cam.zoom.lerp(Vector2(target_zoom_f, target_zoom_f), clampf(delta * 3.8, 0.0, 1.0))

			# Screen shake trauma decay
			var shake_offset := Vector2.ZERO
			if _shake_trauma > 0.0:
				_shake_trauma = maxf(0.0, _shake_trauma - delta * 2.4)
				var mag := _shake_trauma * _shake_trauma * 24.0
				shake_offset = Vector2(randf_range(-mag, mag), randf_range(-mag, mag))

			cam.global_position = player.global_position + _cam_look_ahead + shake_offset

			# Update HUD & dynamic chase audio
			hud.update_hud(_run_cash, _run_time, delta)
			AudioManager.update_chase_audio(spd_ratio, player.drift_intensity, player.nitro_active, closest_cop, delta)

		GameState.BUSTED:
			if _shake_trauma > 0.0:
				_shake_trauma = maxf(0.0, _shake_trauma - delta * 2.0)
				var mag := _shake_trauma * _shake_trauma * 26.0
				cam.global_position = player.global_position + Vector2(randf_range(-mag, mag), randf_range(-mag, mag))
			cam.zoom = cam.zoom.lerp(Vector2(1.08, 1.08), delta * 2.5)


func add_shake(amount: float) -> void:
	_shake_trauma = minf(1.0, _shake_trauma + amount)


func _on_pickup_collected(_pk: Pickup, kind: String, value: int) -> void:
	if state != GameState.PLAYING:
		return
	if kind == "repair":
		player.repair(float(value))
		AudioManager.play_repair()
		pool_manager.spawn_floating_text(player.global_position + Vector2(0, -34), "REPAIRED!", Color("#38bdf8"), 24, 1.0)
	else:
		var gained := value * player.combo
		_run_cash += gained
		player.combo_timer = maxf(player.combo_timer, 3.2)
		AudioManager.play_cash(player.combo)
		pool_manager.spawn_floating_text(player.global_position + Vector2(0, -32), "+$%d" % gained, Color("#46e06f"), 22, 0.85)


func _on_drift_banked(points: int, combo_mult: int) -> void:
	if state != GameState.PLAYING:
		return
	var gained := int(roundf(float(points) * 0.45 * float(combo_mult)))
	_run_cash += gained
	AudioManager.play_cash(combo_mult)
	pool_manager.spawn_floating_text(player.global_position + Vector2(0, -44), "+%d DRIFT!" % points, Color("#ffdd57"), 26, 1.05)


func _on_barrier_crushed(pos: Vector2) -> void:
	if state != GameState.PLAYING:
		return
	_run_cash += 150
	add_shake(0.24)
	pool_manager.spawn_floating_text(pos + Vector2(0, -24), "CRUSHED! +$150", Color("#ffb703"), 22, 0.9)


func _on_wanted_stars_changed(stars: int) -> void:
	hud.set_wanted_stars(stars)
	chopper.set_active(stars >= 3)
	if stars == 3:
		pool_manager.spawn_floating_text(player.global_position + Vector2(0, -56), "3 STARS! CHOPPER INBOUND!", Color("#ff4d5a"), 28, 1.4)
	elif stars == 4:
		pool_manager.spawn_floating_text(player.global_position + Vector2(0, -56), "4 STARS! SWAT VANS!", Color("#ff4d5a"), 28, 1.4)
	elif stars == 5:
		pool_manager.spawn_floating_text(player.global_position + Vector2(0, -56), "5 STARS! MILITARY & ROADBLOCKS!", Color("#ff2a3c"), 30, 1.5)


func _on_police_wrecked(pos: Vector2, total_cash: int, wreck_combo: int, _unit_name: String) -> void:
	if state != GameState.PLAYING:
		return
	var gained := total_cash * maxi(1, mini(player.combo, 3))
	_run_cash += gained
	player.combo = mini(10, player.combo + 1)
	player.combo_timer = 4.0
	add_shake(0.55)
	var msg := "POLICE WRECKED! +$%d" % gained
	if wreck_combo >= 2:
		msg = "WRECK COMBO x%d! +$%d" % [wreck_combo, gained]
	pool_manager.spawn_floating_text(pos + Vector2(0, -28), msg, Color("#ff7b00"), 27, 1.2)


func _on_player_busted(reason: String) -> void:
	if state != GameState.PLAYING:
		return
	state = GameState.BUSTED
	add_shake(0.85)
	police_spawner.stop_chase()
	AudioManager.stop_chase_loops()
	AudioManager.play_busted()
	CrazyGamesSDK.gameplay_stop()

	# Save earnings & record run
	SaveManager.add_cash(_run_cash)
	SaveManager.record_run(_run_time, player.distance_traveled, police_spawner.wrecks_count)
	SaveManager.consume_trial_vehicle()

	hud.visible = false
	busted_ui.show_results(reason, player.distance_traveled, _run_time, police_spawner.wrecks_count, _run_cash)

	# Midgame Ad every 3 runs
	if CrazyGamesSDK.should_show_midgame_ad(SaveManager.total_runs):
		CrazyGamesSDK.show_midgame_ad()
