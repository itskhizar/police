extends Node

## CrazyGames SDK v3 integration via JavaScriptBridge for Godot 4 Web exports.
## Handles gameplayStart/Stop, happytime, midgame ads (every 3 runs), rewarded ads,
## AudioServer auto-mute during ads, and JS scroll-lock for Space/Arrow keys.

signal ad_started
signal ad_finished(success: bool, reward_type: String)

var is_web: bool = false
var sdk_ready: bool = false
var ad_in_progress: bool = false

var _was_muted_before_ad: bool = false
var _pending_reward_type: String = ""
var _js_ad_started_cb: JavaScriptObject
var _js_ad_finished_cb: JavaScriptObject
var _js_ad_error_cb: JavaScriptObject


func _ready() -> void:
	is_web = OS.has_feature("web")
	if is_web:
		_init_web_sdk()
	else:
		sdk_ready = true


func _init_web_sdk() -> void:
	# Install scroll-lock for Space and Arrow keys
	JavaScriptBridge.eval("""
		(function() {
			if (!window.__driftEscapeScrollLock) {
				window.__driftEscapeScrollLock = true;
				window.addEventListener('keydown', function(e) {
					if (['Space', 'ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight'].indexOf(e.code) > -1) {
						e.preventDefault();
					}
				}, { passive: false });
			}
			if (window.CrazyGames && window.CrazyGames.SDK && !window.__driftEscapeCGInit) {
				window.__driftEscapeCGInit = true;
				try {
					window.CrazyGames.SDK.init();
				} catch (err) {
					console.warn('CrazyGames SDK init warning:', err);
				}
			}
		})();
	""", true)

	_js_ad_started_cb = JavaScriptBridge.create_callback(_on_js_ad_started)
	_js_ad_finished_cb = JavaScriptBridge.create_callback(_on_js_ad_finished)
	_js_ad_error_cb = JavaScriptBridge.create_callback(_on_js_ad_error)
	sdk_ready = true


func gameplay_start() -> void:
	if not is_web:
		return
	JavaScriptBridge.eval("""
		if (window.CrazyGames && window.CrazyGames.SDK && window.CrazyGames.SDK.game) {
			try { window.CrazyGames.SDK.game.gameplayStart(); } catch (e) {}
		}
	""", true)


func gameplay_stop() -> void:
	if not is_web:
		return
	JavaScriptBridge.eval("""
		if (window.CrazyGames && window.CrazyGames.SDK && window.CrazyGames.SDK.game) {
			try { window.CrazyGames.SDK.game.gameplayStop(); } catch (e) {}
		}
	""", true)


func happytime() -> void:
	if not is_web:
		return
	JavaScriptBridge.eval("""
		if (window.CrazyGames && window.CrazyGames.SDK && window.CrazyGames.SDK.game) {
			try { window.CrazyGames.SDK.game.happytime(); } catch (e) {}
		}
	""", true)


func should_show_midgame_ad(run_count: int) -> bool:
	return run_count > 0 and (run_count % 3 == 0)


func show_midgame_ad() -> void:
	if ad_in_progress:
		return
	_pending_reward_type = "midgame"
	if not is_web:
		# Desktop/Editor fallback: immediately complete
		ad_finished.emit(true, "midgame")
		return

	_begin_ad_audio_mute()
	var window := JavaScriptBridge.get_interface("window")
	if window == null or window.CrazyGames == null or window.CrazyGames.SDK == null:
		_end_ad_audio_mute()
		ad_finished.emit(false, "midgame")
		return

	var callbacks: Variant = JavaScriptBridge.create_object("Object")
	callbacks.adStarted = _js_ad_started_cb
	callbacks.adFinished = _js_ad_finished_cb
	callbacks.adError = _js_ad_error_cb
	window.CrazyGames.SDK.ad.requestAd("midgame", callbacks)


func show_rewarded_ad(reward_type: String) -> void:
	if ad_in_progress:
		return
	_pending_reward_type = reward_type
	if not is_web:
		# Desktop/Editor fallback: simulate brief rewarded completion
		ad_in_progress = true
		ad_started.emit()
		await get_tree().create_timer(0.2).timeout
		ad_in_progress = false
		ad_finished.emit(true, reward_type)
		return

	_begin_ad_audio_mute()
	var window := JavaScriptBridge.get_interface("window")
	if window == null or window.CrazyGames == null or window.CrazyGames.SDK == null:
		_end_ad_audio_mute()
		# Fallback grant in offline/non-CG web preview so UI stays responsive
		ad_finished.emit(true, reward_type)
		return

	var callbacks: Variant = JavaScriptBridge.create_object("Object")
	callbacks.adStarted = _js_ad_started_cb
	callbacks.adFinished = _js_ad_finished_cb
	callbacks.adError = _js_ad_error_cb
	window.CrazyGames.SDK.ad.requestAd("rewarded", callbacks)


func _begin_ad_audio_mute() -> void:
	ad_in_progress = true
	var master_idx := AudioServer.get_bus_index("Master")
	_was_muted_before_ad = AudioServer.is_bus_mute(master_idx)
	AudioServer.set_bus_mute(master_idx, true)
	ad_started.emit()


func _end_ad_audio_mute() -> void:
	ad_in_progress = false
	var master_idx := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_mute(master_idx, _was_muted_before_ad or SaveManager.muted)


func _on_js_ad_started(_args) -> void:
	if not ad_in_progress:
		_begin_ad_audio_mute()


func _on_js_ad_finished(_args) -> void:
	_end_ad_audio_mute()
	var r := _pending_reward_type
	_pending_reward_type = ""
	ad_finished.emit(true, r)


func _on_js_ad_error(_args) -> void:
	_end_ad_audio_mute()
	var r := _pending_reward_type
	_pending_reward_type = ""
	ad_finished.emit(false, r)
