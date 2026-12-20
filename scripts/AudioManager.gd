extends Node

## Procedural Web-safe AudioManager: generates crisp synthesized WAV buffers at startup
## so there are zero external audio dependencies and ultra-fast CrazyGames Web load times.

const SAMPLE_RATE := 22050

var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_idx: int = 0

var _engine_player: AudioStreamPlayer
var _drift_player: AudioStreamPlayer
var _siren_player: AudioStreamPlayer

var _snd_cash: AudioStreamWAV
var _snd_crash: AudioStreamWAV
var _snd_wreck: AudioStreamWAV
var _snd_nitro: AudioStreamWAV
var _snd_repair: AudioStreamWAV
var _snd_star: AudioStreamWAV
var _snd_click: AudioStreamWAV
var _snd_busted: AudioStreamWAV

var _siren_phase: float = 0.0
var _active_chasing: bool = false


func _ready() -> void:
	_build_sounds()
	_setup_players()
	apply_mute(SaveManager.muted)


func _setup_players() -> void:
	for i in range(10):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_sfx_players.append(p)

	_engine_player = AudioStreamPlayer.new()
	_engine_player.stream = _gen_engine_loop()
	_engine_player.volume_db = -18.0
	add_child(_engine_player)

	_drift_player = AudioStreamPlayer.new()
	_drift_player.stream = _gen_drift_loop()
	_drift_player.volume_db = -40.0
	add_child(_drift_player)

	_siren_player = AudioStreamPlayer.new()
	_siren_player.stream = _gen_siren_loop()
	_siren_player.volume_db = -40.0
	add_child(_siren_player)


func apply_mute(is_muted: bool) -> void:
	var master_idx := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_mute(master_idx, is_muted)


func toggle_mute() -> bool:
	var new_state := not SaveManager.muted
	SaveManager.set_muted(new_state)
	apply_mute(new_state)
	return new_state


func start_chase_loops() -> void:
	_active_chasing = true
	if not _engine_player.playing:
		_engine_player.play()
	if not _drift_player.playing:
		_drift_player.play()
	if not _siren_player.playing:
		_siren_player.play()


func stop_chase_loops() -> void:
	_active_chasing = false
	_engine_player.stop()
	_drift_player.stop()
	_siren_player.stop()


func update_chase_audio(speed_ratio: float, drift_intensity: float, nitro_active: bool, closest_cop_dist: float, delta: float) -> void:
	if not _active_chasing:
		return

	# Engine pitch & volume
	var target_pitch := lerpf(0.75, 1.85, clampf(speed_ratio, 0.0, 1.35))
	if nitro_active:
		target_pitch += 0.35
	_engine_player.pitch_scale = lerpf(_engine_player.pitch_scale, target_pitch, delta * 8.0)
	_engine_player.volume_db = lerpf(_engine_player.volume_db, -16.0 if not nitro_active else -11.0, delta * 6.0)

	# Tire drift screech
	var drift_db := lerpf(-45.0, -14.0, clampf(drift_intensity, 0.0, 1.0))
	_drift_player.volume_db = lerpf(_drift_player.volume_db, drift_db, delta * 12.0)
	_drift_player.pitch_scale = lerpf(0.9, 1.25, clampf(speed_ratio, 0.0, 1.0))

	# Police siren wail based on nearest cop
	var proximity := clampf(1.0 - (closest_cop_dist / 950.0), 0.0, 1.0)
	var siren_db := lerpf(-50.0, -18.0, proximity)
	_siren_player.volume_db = lerpf(_siren_player.volume_db, siren_db, delta * 6.0)
	_siren_phase += delta * 2.6
	_siren_player.pitch_scale = 0.85 + 0.32 * sin(_siren_phase * TAU)


func play_cash(combo: int = 1) -> void:
	_play_one_shot(_snd_cash, -8.0, clampf(0.95 + float(combo - 1) * 0.06, 0.95, 1.6))


func play_crash(intensity: float = 1.0) -> void:
	_play_one_shot(_snd_crash, lerpf(-14.0, -5.0, clampf(intensity, 0.0, 1.0)), randf_range(0.85, 1.15))


func play_wreck() -> void:
	_play_one_shot(_snd_wreck, -4.0, randf_range(0.9, 1.1))


func play_nitro() -> void:
	_play_one_shot(_snd_nitro, -6.0, 1.0)


func play_repair() -> void:
	_play_one_shot(_snd_repair, -6.0, 1.0)


func play_star_up() -> void:
	_play_one_shot(_snd_star, -5.0, 1.0)


func play_click() -> void:
	_play_one_shot(_snd_click, -10.0, randf_range(0.98, 1.04))


func play_busted() -> void:
	_play_one_shot(_snd_busted, -4.0, 1.0)


func _play_one_shot(stream: AudioStreamWAV, volume_db: float, pitch: float) -> void:
	if stream == null or _sfx_players.is_empty():
		return
	var p := _sfx_players[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % _sfx_players.size()
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()


func _build_sounds() -> void:
	_snd_cash = _gen_tone_sweep(0.14, 780.0, 1320.0, "sine", 0.55)
	_snd_repair = _gen_chord_chime(0.26, [523.25, 659.25, 783.99, 1046.5])
	_snd_crash = _gen_noise_burst(0.22, 0.85, 220.0)
	_snd_wreck = _gen_explosion(0.45)
	_snd_nitro = _gen_whoosh(0.42)
	_snd_star = _gen_chord_chime(0.32, [440.0, 554.37, 659.25, 880.0])
	_snd_click = _gen_tone_sweep(0.055, 640.0, 420.0, "triangle", 0.4)
	_snd_busted = _gen_tone_sweep(0.55, 360.0, 110.0, "saw", 0.55)


func _make_wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v := int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		bytes[i * 2] = v & 0xFF
		bytes[i * 2 + 1] = (v >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav


func _gen_tone_sweep(duration: float, f0: float, f1: float, wave: String, gain: float) -> AudioStreamWAV:
	var count := int(duration * SAMPLE_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var freq := lerpf(f0, f1, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env := (1.0 - t) * minf(t * 25.0, 1.0)
		var s := 0.0
		match wave:
			"sine":
				s = sin(phase)
			"triangle":
				s = asin(sin(phase)) * (2.0 / PI)
			"saw":
				s = fmod(phase / PI, 2.0) - 1.0
		samples[i] = s * env * gain
	return _make_wav(samples)


func _gen_chord_chime(duration: float, freqs: Array) -> AudioStreamWAV:
	var count := int(duration * SAMPLE_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in range(count):
		var t := float(i) / float(count)
		var sec := float(i) / float(SAMPLE_RATE)
		var sum := 0.0
		for idx in range(freqs.size()):
			var start_t := float(idx) * 0.14
			if t >= start_t:
				var local_t := (t - start_t) / maxf(0.01, 1.0 - start_t)
				var env := pow(1.0 - local_t, 1.4)
				sum += sin(TAU * float(freqs[idx]) * sec) * env
		samples[i] = (sum / float(freqs.size())) * 0.75
	return _make_wav(samples)


func _gen_noise_burst(duration: float, gain: float, low_freq: float) -> AudioStreamWAV:
	var count := int(duration * SAMPLE_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var lp := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var env := pow(1.0 - t, 1.7)
		var n := randf_range(-1.0, 1.0)
		lp = lerpf(lp, n, 0.35)
		var punch := sin(TAU * low_freq * (1.0 - t * 0.65) * (float(i) / float(SAMPLE_RATE)))
		samples[i] = (lp * 0.65 + punch * 0.45) * env * gain
	return _make_wav(samples)


func _gen_explosion(duration: float) -> AudioStreamWAV:
	var count := int(duration * SAMPLE_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var lp := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var env := pow(1.0 - t, 1.5)
		var n := randf_range(-1.0, 1.0)
		lp = lerpf(lp, n, 0.22)
		var boom := sin(TAU * lerpf(130.0, 38.0, t) * (float(i) / float(SAMPLE_RATE)))
		samples[i] = clampf((lp * 0.8 + boom * 0.65) * env, -1.0, 1.0)
	return _make_wav(samples)


func _gen_whoosh(duration: float) -> AudioStreamWAV:
	var count := int(duration * SAMPLE_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var lp := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var env := sin(t * PI)
		var n := randf_range(-1.0, 1.0)
		lp = lerpf(lp, n, lerpf(0.08, 0.45, env))
		var whine := sin(TAU * lerpf(260.0, 720.0, t) * (float(i) / float(SAMPLE_RATE))) * 0.25
		samples[i] = (lp * 0.75 + whine) * env * 0.7
	return _make_wav(samples)


func _gen_engine_loop() -> AudioStreamWAV:
	# Seamless loop of 0.2s warm saw-triangle engine rumble
	var freq := 75.0
	var cycles := 15.0
	var count := int((cycles / freq) * SAMPLE_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in range(count):
		var phase := TAU * cycles * float(i) / float(count)
		var s := sin(phase) * 0.55 + sin(phase * 2.0) * 0.30 + sin(phase * 3.0) * 0.15
		samples[i] = s * 0.45
	return _make_wav(samples, true)


func _gen_drift_loop() -> AudioStreamWAV:
	var count := int(0.35 * SAMPLE_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var prev := 0.0
	for i in range(count):
		var n := randf_range(-1.0, 1.0)
		var hp := n - prev * 0.82
		prev = n
		var screech := sin(TAU * 1180.0 * float(i) / float(SAMPLE_RATE)) * 0.22
		samples[i] = clampf((hp * 0.45 + screech) * 0.5, -1.0, 1.0)
	return _make_wav(samples, true)


func _gen_siren_loop() -> AudioStreamWAV:
	var freq := 620.0
	var cycles := 62.0
	var count := int((cycles / freq) * SAMPLE_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in range(count):
		var phase := TAU * cycles * float(i) / float(count)
		samples[i] = (sin(phase) * 0.6 + sin(phase * 2.0) * 0.2) * 0.4
	return _make_wav(samples, true)
