extends Node

## AudioManager provides retro synth sound effects without external copyright assets.
## Respects user SFX setting in SaveManager.

signal sfx_played(sound_name: String)

var _sfx_players: Array[AudioStreamPlayer] = []
var _sounds: Dictionary = {}
var _initialized: bool = false
var _web_audio_unlocked: bool = false
var _stage_sfx_allowlist: PackedStringArray = PackedStringArray()
var _allowlist_owner_id: int = 0

func _ready() -> void:
	if _initialized:
		return
	_initialized = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Create pool of audio players for concurrent sound effects
	for i: int in range(6):
		var player := AudioStreamPlayer.new()
		player.bus = "Master"
		add_child(player)
		_sfx_players.append(player)

	_generate_retro_sounds()
	set_process_input(OS.has_feature("web") and not _web_audio_unlocked)

func _exit_tree() -> void:
	stop_all_sfx()
	_sounds.clear()

func _input(event: InputEvent) -> void:
	if _web_audio_unlocked or not OS.has_feature("web"):
		set_process_input(false)
		return
	var is_gesture := false
	if event is InputEventScreenTouch and event.pressed:
		is_gesture = true
	elif event is InputEventMouseButton and event.pressed:
		is_gesture = true
	elif event is InputEventKey and event.pressed and not event.echo:
		is_gesture = true
	if is_gesture:
		unlock_web_audio()

func unlock_web_audio() -> void:
	if not OS.has_feature("web"):
		return
	_web_audio_unlocked = true
	set_process_input(false)
	if ClassDB.class_exists("JavaScriptBridge"):
		JavaScriptBridge.eval("if (typeof window.__retroRageResumeAudio === 'function') { window.__retroRageResumeAudio(); }", true)

func _generate_retro_sounds() -> void:
	_sounds["click"] = _synth_tone(0.06, 520.0, 380.0, 0.4, "square")
	_sounds["jump"] = _synth_tone(0.14, 260.0, 580.0, 0.35, "square")
	_sounds["land"] = _synth_tone(0.08, 140.0, 90.0, 0.3, "triangle")
	_sounds["coin"] = _synth_coin()
	_sounds["death"] = _synth_death()
	_sounds["unlock"] = _synth_arpeggio([440.0, 554.37, 659.25, 880.0], 0.08)
	_sounds["complete"] = _synth_arpeggio([523.25, 659.25, 783.99, 1046.5], 0.12)
	_sounds["warning"] = _synth_tone(0.12, 220.0, 180.0, 0.4, "saw")
	_sounds["shoot"] = _synth_gunshot()
	_sounds["enemy_hit"] = _synth_tone(0.05, 520.0, 240.0, 0.35, "triangle")
	_sounds["enemy_kill"] = _synth_enemy_defeat()
	_sounds["ammo_pickup"] = _synth_arpeggio([440.0, 659.25, 880.0], 0.05)
	_sounds["player_hit"] = _synth_tone(0.16, 180.0, 90.0, 0.45, "saw")
	_sounds["victory"] = _synth_arpeggio([523.25, 659.25, 783.99, 1046.5, 1318.5], 0.10)
	_sounds["dry_fire"] = _synth_tone(0.04, 820.0, 750.0, 0.25, "triangle")
	_sounds["explosion"] = _synth_explosion()
	_sounds["dragon_roar"] = _synth_dragon_roar()
	_sounds["fireball"] = _synth_fireball()
	_sounds["claw_slash"] = _synth_claw_slash()
	_sounds["nn_double_jump"] = _synth_tone(0.11, 390.0, 780.0, 0.34, "square")
	_sounds["nn_shuriken"] = _synth_nn_shuriken()
	_sounds["nn_shadow_burst"] = _synth_nn_shadow_burst()
	_sounds["nn_checkpoint"] = _synth_arpeggio([523.25, 659.25, 987.77], 0.06)
	_sounds["nn_enemy_shuriken"] = _synth_tone(0.08, 360.0, 170.0, 0.30, "triangle")
	_sounds["col_double_jump"] = _synth_tone(0.12, 320.0, 660.0, 0.32, "triangle")
	_sounds["col_stone_collapse"] = _synth_tone(0.14, 150.0, 58.0, 0.42, "saw")
	_sounds["col_spikes"] = _synth_tone(0.09, 680.0, 190.0, 0.38, "saw")
	_sounds["col_blade_slash"] = _synth_claw_slash()
	_sounds["col_blade_hit"] = _synth_col_blade_hit()
	_sounds["col_gargoyle_flap"] = _synth_col_gargoyle_flap()
	_sounds["col_gargoyle_dive"] = _synth_col_gargoyle_dive()
	_sounds["col_stone_clang"] = _synth_col_stone_clang()

func set_stage_sfx_allowlist(allowed: PackedStringArray, owner_id: int = 0) -> void:
	_stage_sfx_allowlist = allowed.duplicate()
	_allowlist_owner_id = owner_id

func clear_stage_sfx_allowlist(owner_id: int = 0) -> void:
	if owner_id != 0 and _allowlist_owner_id != 0 and owner_id != _allowlist_owner_id:
		return
	_stage_sfx_allowlist = PackedStringArray()
	_allowlist_owner_id = 0
	for player: AudioStreamPlayer in _sfx_players:
		player.volume_db = 0.0

func stop_all_sfx() -> void:
	for player: AudioStreamPlayer in _sfx_players:
		if player.playing:
			player.stop()
		player.stream = null
		player.volume_db = 0.0

func is_sfx_playing(sound_name: String) -> bool:
	if not _sounds.has(sound_name):
		return false
	var target_stream: AudioStream = _sounds[sound_name]
	for player: AudioStreamPlayer in _sfx_players:
		if player.playing and player.stream == target_stream:
			return true
	return false

func play_sfx(sound_name: String) -> void:
	if not SaveManager.sfx_enabled:
		return
	if not _sounds.has(sound_name):
		return
	if not _stage_sfx_allowlist.is_empty() and not (sound_name in _stage_sfx_allowlist):
		return

	var target_db: float = 0.0
	if not _stage_sfx_allowlist.is_empty() and sound_name != "dragon_roar":
		target_db = -3.5

	# Keep the final pool slot dedicated when playing dragon_roar so gunshots/fireballs never interrupt it.
	if sound_name == "dragon_roar" and _sfx_players.size() >= 6:
		var roar_player: AudioStreamPlayer = _sfx_players[5]
		roar_player.stream = _sounds[sound_name]
		roar_player.volume_db = 0.0
		roar_player.play()
		sfx_played.emit(sound_name)
		return

	var max_general_slots: int = _sfx_players.size()
	if max_general_slots >= 6 and (not _stage_sfx_allowlist.is_empty() or _sfx_players[5].playing):
		max_general_slots = 5

	for idx: int in range(max_general_slots):
		var player: AudioStreamPlayer = _sfx_players[idx]
		if not player.playing:
			player.stream = _sounds[sound_name]
			player.volume_db = target_db
			player.play()
			sfx_played.emit(sound_name)
			return

	# If general slots are busy, cycle slot 0 cleanly without disturbing slot 5 roar playback.
	if max_general_slots > 0:
		var fallback: AudioStreamPlayer = _sfx_players[0]
		fallback.stream = _sounds[sound_name]
		fallback.volume_db = target_db
		fallback.play()
		sfx_played.emit(sound_name)

func _synth_tone(duration: float, start_freq: float, end_freq: float, volume: float = 0.5, wave: String = "square") -> AudioStreamWAV:
	var sample_rate: int = 22050
	var total_samples: int = int(duration * sample_rate)
	var data := PackedByteArray()
	data.resize(total_samples)

	var phase: float = 0.0
	for i: int in range(total_samples):
		var t: float = float(i) / float(total_samples)
		var freq: float = lerpf(start_freq, end_freq, t)
		phase += (freq * TAU) / float(sample_rate)
		if phase > TAU:
			phase -= TAU

		var val: float = 0.0
		match wave:
			"square":
				val = 1.0 if phase < PI else -1.0
			"triangle":
				val = (phase / PI) - 1.0 if phase < PI else 1.0 - ((phase - PI) / PI)
			"saw":
				val = (phase / PI) - 1.0
			_:
				val = sin(phase)

		# Decay envelope
		var env: float = (1.0 - t) * volume
		var sample_8bit: int = int(clampf((val * env * 120.0) + 128.0, 0.0, 255.0))
		data[i] = sample_8bit

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.data = data
	return stream

func _synth_coin() -> AudioStreamWAV:
	var sample_rate: int = 22050
	var total_samples: int = int(0.22 * float(sample_rate))
	var data := PackedByteArray()
	data.resize(total_samples)

	var phase: float = 0.0
	for i: int in range(total_samples):
		var t: float = float(i) / float(total_samples)
		var freq: float = 987.77 if t < 0.35 else 1318.51 # B5 then E6
		phase += (freq * TAU) / float(sample_rate)
		if phase > TAU:
			phase -= TAU

		var val: float = 1.0 if phase < PI else -1.0
		var env: float = (1.0 - t) * 0.4
		var sample_8bit: int = int(clampf((val * env * 120.0) + 128.0, 0.0, 255.0))
		data[i] = sample_8bit

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.data = data
	return stream

func _synth_death() -> AudioStreamWAV:
	var sample_rate: int = 22050
	var total_samples: int = int(0.45 * float(sample_rate))
	var data := PackedByteArray()
	data.resize(total_samples)

	var phase: float = 0.0
	for i: int in range(total_samples):
		var t: float = float(i) / float(total_samples)
		var freq: float = lerpf(320.0, 60.0, t * t)
		phase += (freq * TAU) / float(sample_rate)
		if phase > TAU:
			phase -= TAU

		# Mixed noise and harsh square
		var noise: float = randf_range(-0.4, 0.4)
		var val: float = (1.0 if phase < PI else -1.0) * 0.6 + noise
		var env: float = (1.0 - t) * 0.45
		var sample_8bit: int = int(clampf((val * env * 120.0) + 128.0, 0.0, 255.0))
		data[i] = sample_8bit

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.data = data
	return stream

func _synth_arpeggio(notes: Array[float], note_duration: float) -> AudioStreamWAV:
	var sample_rate: int = 22050
	var samples_per_note: int = int(note_duration * float(sample_rate))
	var total_samples: int = samples_per_note * notes.size()
	var data := PackedByteArray()
	data.resize(total_samples)

	for note_idx: int in range(notes.size()):
		var freq: float = notes[note_idx]
		var phase: float = 0.0
		for i: int in range(samples_per_note):
			var global_i: int = (note_idx * samples_per_note) + i
			var t: float = float(i) / float(samples_per_note)
			phase += (freq * TAU) / float(sample_rate)
			if phase > TAU:
				phase -= TAU

			var val: float = 1.0 if phase < PI else -1.0
			var env: float = (1.0 - (t * 0.7)) * 0.35
			var sample_8bit: int = int(clampf((val * env * 120.0) + 128.0, 0.0, 255.0))
			data[global_i] = sample_8bit

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.data = data
	return stream


func _synth_gunshot() -> AudioStreamWAV:
	var sample_rate: int = 22050
	var total_samples: int = int(0.14 * float(sample_rate))
	var data := PackedByteArray()
	data.resize(total_samples)

	var phase: float = 0.0
	for i: int in range(total_samples):
		var t: float = float(i) / float(total_samples)
		var freq: float = lerpf(680.0, 75.0, t * t)
		phase += (freq * TAU) / float(sample_rate)
		if phase > TAU:
			phase -= TAU

		var noise: float = randf_range(-0.6, 0.6) * maxf(0.0, 1.0 - (t * 2.5))
		var tone: float = (1.0 if phase < PI else -1.0) * 0.5
		var val: float = tone + noise
		var env: float = (1.0 - t) * (1.0 - t) * 0.55
		var sample_8bit: int = int(clampf((val * env * 120.0) + 128.0, 0.0, 255.0))
		data[i] = sample_8bit

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
	stream.data = data
	return stream

func _synth_enemy_defeat() -> AudioStreamWAV:
	var sample_rate: int = 22050
	var total_samples: int = int(0.24 * float(sample_rate))
	var data := PackedByteArray()
	data.resize(total_samples)

	var phase: float = 0.0
	for i: int in range(total_samples):
		var t: float = float(i) / float(total_samples)
		var freq: float = lerpf(280.0, 50.0, t)
		phase += (freq * TAU) / float(sample_rate)
		if phase > TAU:
			phase -= TAU

		var noise: float = randf_range(-0.5, 0.5)
		var tone: float = 1.0 if phase < PI else -1.0
		var val: float = (tone * 0.4) + (noise * 0.6)
		var env: float = (1.0 - t) * 0.45
		var sample_8bit: int = int(clampf((val * env * 120.0) + 128.0, 0.0, 255.0))
		data[i] = sample_8bit

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.data = data
	return stream

func _synth_explosion() -> AudioStreamWAV:
	var sample_rate: int = 22050
	var total_samples: int = int(0.55 * float(sample_rate))
	var data := PackedByteArray()
	data.resize(total_samples)

	var phase: float = 0.0
	for i: int in range(total_samples):
		var t: float = float(i) / float(total_samples)
		var freq: float = lerpf(260.0, 32.0, t * t)
		phase += (freq * TAU) / float(sample_rate)
		if phase > TAU:
			phase -= TAU

		var noise: float = randf_range(-0.7, 0.7)
		var rumble: float = 1.0 if phase < PI else -1.0
		var val: float = (rumble * 0.45) + (noise * 0.55)
		var env: float = (1.0 - t) * (1.0 - (t * 0.5)) * 0.7
		var sample_8bit: int = int(clampf((val * env * 120.0) + 128.0, 0.0, 255.0))
		data[i] = sample_8bit

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.data = data
	return stream

func _synth_dragon_roar() -> AudioStreamWAV:
	var sample_rate: int = 22050
	var total_samples: int = int(0.68 * float(sample_rate))
	var data := PackedByteArray()
	data.resize(total_samples)

	var phase: float = 0.0
	for i: int in range(total_samples):
		var t: float = float(i) / float(total_samples)
		var freq: float = lerpf(118.0, 36.0, t * 0.85) + sin(t * 38.0) * 8.0
		phase += (freq * TAU) / float(sample_rate)
		if phase > TAU:
			phase -= TAU

		var growl: float = (phase / PI) - 1.0
		var noise: float = randf_range(-0.55, 0.55)
		var attack: float = minf(1.0, t * 9.0)
		var decay: float = 1.0 - (t * t * 0.85)
		var val: float = (growl * 0.55 + noise * 0.45)
		var env: float = attack * decay * 0.78
		var sample_8bit: int = int(clampf((val * env * 120.0) + 128.0, 0.0, 255.0))
		data[i] = sample_8bit

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
	stream.data = data
	return stream

func _synth_fireball() -> AudioStreamWAV:
	var sample_rate: int = 22050
	var total_samples: int = int(0.15 * float(sample_rate))
	var data := PackedByteArray()
	data.resize(total_samples)

	var phase: float = 0.0
	var smooth_noise: float = 0.0
	for i: int in range(total_samples):
		var t: float = float(i) / float(total_samples)
		var freq: float = lerpf(310.0, 125.0, t * 0.9)
		phase += (freq * TAU) / float(sample_rate)
		if phase > TAU:
			phase -= TAU

		# Soft triangle pulse + crisp short combustion whoosh (non-vocal, distinct from gunshot & roar)
		var tri: float = (phase / PI) - 1.0 if phase < PI else 1.0 - ((phase - PI) / PI)
		smooth_noise = lerpf(smooth_noise, randf_range(-0.75, 0.75), 0.36)
		var attack: float = minf(1.0, t * 24.0)
		var decay: float = (1.0 - t) * (1.0 - t * 0.65)
		var val: float = clampf(tri * 0.38 + smooth_noise * 0.62, -1.0, 1.0)
		var sample_8bit: int = int(clampf((val * attack * decay * 0.42 * 120.0) + 128.0, 0.0, 255.0))
		data[i] = sample_8bit

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
	stream.data = data
	return stream

func _synth_claw_slash() -> AudioStreamWAV:
	var sample_rate: int = 22050
	var total_samples: int = int(0.24 * float(sample_rate))
	var data := PackedByteArray()
	data.resize(total_samples)

	var phase: float = 0.0
	for i: int in range(total_samples):
		var t: float = float(i) / float(total_samples)
		var freq: float = lerpf(420.0, 52.0, sqrt(t))
		phase += (freq * TAU) / float(sample_rate)
		if phase > TAU:
			phase -= TAU

		var rend: float = (phase / PI) - 1.0
		var noise: float = randf_range(-0.65, 0.65)
		var env: float = (1.0 - t * 0.85) * 0.62
		var val: float = rend * 0.45 + noise * 0.55
		var sample_8bit: int = int(clampf((val * env * 120.0) + 128.0, 0.0, 255.0))
		data[i] = sample_8bit

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.data = data
	return stream

func _synth_nn_shuriken() -> AudioStreamWAV:
	var sample_rate: int = 22050
	var total_samples: int = int(0.09 * float(sample_rate))
	var data := PackedByteArray()
	data.resize(total_samples)

	var phase: float = 0.0
	for i: int in range(total_samples):
		var t: float = float(i) / float(total_samples)
		var freq: float = lerpf(980.0, 420.0, t)
		phase += (freq * TAU) / float(sample_rate)
		if phase > TAU:
			phase -= TAU

		var noise: float = randf_range(-0.45, 0.45) * (1.0 - t)
		var tri: float = (phase / PI) - 1.0 if phase < PI else 1.0 - ((phase - PI) / PI)
		var val: float = tri * 0.52 + noise * 0.48
		var env: float = (1.0 - t) * 0.44
		data[i] = int(clampf((val * env * 120.0) + 128.0, 0.0, 255.0))

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
	stream.data = data
	return stream

func _synth_nn_shadow_burst() -> AudioStreamWAV:
	var sample_rate: int = 22050
	var total_samples: int = int(0.26 * float(sample_rate))
	var data := PackedByteArray()
	data.resize(total_samples)

	var phase: float = 0.0
	for i: int in range(total_samples):
		var t: float = float(i) / float(total_samples)
		var freq: float = lerpf(560.0, 120.0, sqrt(t))
		phase += (freq * TAU) / float(sample_rate)
		if phase > TAU:
			phase -= TAU

		var saw: float = (phase / PI) - 1.0
		var noise: float = randf_range(-0.55, 0.55) * (1.0 - t * 0.7)
		var attack: float = minf(1.0, t * 18.0)
		var decay: float = (1.0 - t) * (1.0 - t * 0.4)
		var val: float = saw * 0.58 + noise * 0.42
		data[i] = int(clampf((val * attack * decay * 0.58 * 120.0) + 128.0, 0.0, 255.0))

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
	stream.data = data
	return stream

func _synth_col_blade_hit() -> AudioStreamWAV:
	var sample_rate: int = 22050
	var total_samples: int = int(0.16 * float(sample_rate))
	var data := PackedByteArray()
	data.resize(total_samples)

	var phase: float = 0.0
	var metallic_phase: float = 0.0
	for i: int in range(total_samples):
		var t: float = float(i) / float(total_samples)
		var freq: float = lerpf(740.0, 140.0, sqrt(t))
		var metal_freq: float = lerpf(1620.0, 920.0, t)
		phase += (freq * TAU) / float(sample_rate)
		metallic_phase += (metal_freq * TAU) / float(sample_rate)
		if phase > TAU:
			phase -= TAU
		if metallic_phase > TAU:
			metallic_phase -= TAU

		var crunch: float = ((phase / PI) - 1.0) * 0.50 + randf_range(-0.48, 0.48) * (1.0 - t)
		var clang: float = sin(metallic_phase) * 0.42 * (1.0 - t * 0.65)
		var env: float = minf(1.0, t * 24.0) * pow(1.0 - t, 1.15) * 0.72
		data[i] = int(clampf(((crunch + clang) * env * 120.0) + 128.0, 0.0, 255.0))

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
	stream.data = data
	return stream


func _synth_col_gargoyle_flap() -> AudioStreamWAV:
	var sample_rate: int = 22050
	var total_samples: int = int(0.16 * float(sample_rate))
	var data := PackedByteArray()
	data.resize(total_samples)
	var phase: float = 0.0
	for i: int in range(total_samples):
		var t: float = float(i) / float(total_samples)
		var freq: float = lerpf(160.0, 290.0, sin(t * PI))
		phase += (freq * TAU) / float(sample_rate)
		if phase > TAU:
			phase -= TAU
		var whoosh: float = randf_range(-0.6, 0.6) * sin(t * PI)
		var tone: float = sin(phase) * 0.45
		var env: float = sin(t * PI) * 0.52
		data[i] = int(clampf(((whoosh + tone) * env * 120.0) + 128.0, 0.0, 255.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
	stream.data = data
	return stream


func _synth_col_gargoyle_dive() -> AudioStreamWAV:
	var sample_rate: int = 22050
	var total_samples: int = int(0.22 * float(sample_rate))
	var data := PackedByteArray()
	data.resize(total_samples)
	var phase: float = 0.0
	for i: int in range(total_samples):
		var t: float = float(i) / float(total_samples)
		var freq: float = lerpf(820.0, 220.0, t)
		phase += (freq * TAU) / float(sample_rate)
		if phase > TAU:
			phase -= TAU
		var saw: float = (phase / PI) - 1.0
		var noise: float = randf_range(-0.4, 0.4) * (1.0 - t)
		var env: float = minf(1.0, t * 18.0) * (1.0 - t * 0.85) * 0.55
		data[i] = int(clampf(((saw * 0.65 + noise * 0.35) * env * 120.0) + 128.0, 0.0, 255.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
	stream.data = data
	return stream


func _synth_col_stone_clang() -> AudioStreamWAV:
	var sample_rate: int = 22050
	var total_samples: int = int(0.14 * float(sample_rate))
	var data := PackedByteArray()
	data.resize(total_samples)
	var p1: float = 0.0
	var p2: float = 0.0
	for i: int in range(total_samples):
		var t: float = float(i) / float(total_samples)
		p1 += (940.0 * TAU) / float(sample_rate)
		p2 += (1490.0 * TAU) / float(sample_rate)
		if p1 > TAU:
			p1 -= TAU
		if p2 > TAU:
			p2 -= TAU
		var clang: float = sin(p1) * 0.55 + sin(p2) * 0.45
		var spark: float = randf_range(-0.35, 0.35) * maxf(0.0, 1.0 - t * 4.5)
		var env: float = pow(1.0 - t, 1.8) * 0.65
		data[i] = int(clampf(((clang + spark) * env * 120.0) + 128.0, 0.0, 255.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
	stream.data = data
	return stream

