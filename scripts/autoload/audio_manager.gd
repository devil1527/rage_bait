extends Node

## AudioManager provides retro synth sound effects without external copyright assets.
## Respects user SFX setting in SaveManager.

var _sfx_players: Array[AudioStreamPlayer] = []
var _sounds: Dictionary = {}
var _initialized: bool = false
var _web_audio_unlocked: bool = false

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
	_sounds["fire_breath"] = _synth_fire_breath()
	_sounds["claw_slash"] = _synth_claw_slash()

func play_sfx(sound_name: String) -> void:
	if not SaveManager.sfx_enabled:
		return
	if not _sounds.has(sound_name):
		return

	for player: AudioStreamPlayer in _sfx_players:
		if not player.playing:
			player.stream = _sounds[sound_name]
			player.play()
			return

	# If all busy, use the first one
	_sfx_players[0].stream = _sounds[sound_name]
	_sfx_players[0].play()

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
		var env: float = attack * decay * 0.60
		var sample_8bit: int = int(clampf((val * env * 120.0) + 128.0, 0.0, 255.0))
		data[i] = sample_8bit

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.data = data
	return stream

func _synth_fire_breath() -> AudioStreamWAV:
	var sample_rate: int = 22050
	var total_samples: int = int(0.52 * float(sample_rate))
	var data := PackedByteArray()
	data.resize(total_samples)

	var phase: float = 0.0
	var smooth_noise: float = 0.0
	for i: int in range(total_samples):
		var t: float = float(i) / float(total_samples)
		var freq: float = lerpf(165.0, 95.0, t)
		phase += (freq * TAU) / float(sample_rate)
		if phase > TAU:
			phase -= TAU

		smooth_noise = lerpf(smooth_noise, randf_range(-0.85, 0.85), 0.32)
		var roar_body: float = (phase / PI) - 1.0
		var crackle: float = 0.25 if randf() > 0.94 else 0.0
		var attack: float = minf(1.0, t * 14.0)
		var release: float = minf(1.0, (1.0 - t) * 5.0)
		var val: float = clampf(smooth_noise * 0.68 + roar_body * 0.22 + crackle, -1.0, 1.0)
		var sample_8bit: int = int(clampf((val * attack * release * 0.52 * 120.0) + 128.0, 0.0, 255.0))
		data[i] = sample_8bit

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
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

