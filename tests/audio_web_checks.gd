extends RefCounted
## Inspect Godot's decoded imports, including the actual forward-loop wrap.
const LOOP := 1568000
const PREROLL := 2 # Godot 4.7 AudioStreamPlaybackResampled starts with two zero frames.

func _inspect(suite, id: String, track: AudioStreamWAV, music: bool) -> void:
	var frames := roundi(track.get_length() * track.mix_rate)
	suite._ok(track.stereo and track.mix_rate == 44100, "Stereo 44.1 kHz " + id)
	if music or frames >= 66150:
		suite._ok(track.format == AudioStreamWAV.FORMAT_QOA, "QOA compression " + id)
	var playback := track.instantiate_playback()
	playback.start()
	var buffer := playback.mix_audio(AudioServer.get_mix_rate() / track.mix_rate, frames + 64)
	playback.stop()
	var energy := 0.0
	var peak := 0.0
	for sample: Vector2 in buffer:
		peak = maxf(peak,maxf(absf(sample.x),absf(sample.y)))
		energy += sample.length_squared()
	var rms := sqrt(energy / maxf(1.0,2.0 * buffer.size()))
	suite._ok(rms > 0.01 and peak <= 0.96, "Audible, unclipped decode " + id)
	if not music:
		return
	var complete := frames == LOOP and track.loop_begin == 0 and track.loop_end == LOOP and buffer.size() == LOOP + 64
	suite._ok(complete, "16 bars in perfect sync " + id)
	if not complete:
		return
	var wrap := LOOP + PREROLL
	suite._ok(buffer.slice(PREROLL,64) == buffer.slice(wrap), "Bit-identical repeat at frame 1568000 " + id)
	var delta := (buffer[wrap] - buffer[wrap-1]).abs()
	var step := maxf(delta.x,delta.y)
	# Same outlier test as generate_audio.py on the compressed signal.
	var steeper := 0
	for i in range(PREROLL+1,wrap):
		var diff := (buffer[i] - buffer[i-1]).abs()
		steeper += int(diff.x > step) + int(diff.y > step)
	suite._ok(step < 0.02 and steeper >= LOOP*2*0.005, "Seam below 99.5th percentile step " + id)
	print("QOA · %s  %d frames  RMS %.2f dBFS  peak %.5f  seam %.6f" % [id,frames,linear_to_db(rms),peak,step])

func check(suite) -> void:
	var audio = suite.root.get_node("AudioManager")
	suite._ok(audio._music.playback_type == AudioServer.PLAYBACK_TYPE_STREAM and
		audio._voices.all(func(v): return v.playback_type == AudioServer.PLAYBACK_TYPE_STREAM),
		"Route all audio through the stream mixer for Web effects")
	for i in audio.LAYERS.size():
		_inspect(suite,audio.LAYERS[i],audio._score.get_sync_stream(i),true)
	for id in audio._sounds:
		_inspect(suite,id,audio._sounds[id],false)
	for gesture in [InputEventMouseButton.new(),InputEventKey.new(),InputEventScreenTouch.new()]:
		audio.stop_all()
		audio._awaiting_gesture = true
		audio.start_music()
		audio._input(InputEventMouseMotion.new())
		suite._ok(not audio._music.playing, "Web waits for a gesture")
		if gesture is InputEventMouseButton:
			gesture.button_index = MOUSE_BUTTON_LEFT
		gesture.pressed = true
		audio._input(gesture)
		suite._ok(audio._music.playing and not audio._awaiting_gesture, "Gesture unlock " + gesture.get_class())
		var first = audio._music.get_stream_playback()
		audio._input(gesture)
		audio.start_music()
		suite._ok(first != null and first == audio._music.get_stream_playback(), "Keep one synchronized playback")
	audio.stop_all()
