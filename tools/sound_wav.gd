## Saves the music (src/audio/music.gd) and the effects (src/audio/sfx.gd) as WAV files, so they can be heard without
## running the game, and prints what each measures: its length, its peak and RMS level, its last and first samples
## (a loop runs from the one into the other), the biggest step inside, and how long it took to make, whole and as the
## game makes it (Sound.WORK_USEC a frame).
## A loop is written once (set the player to repeat to hear its seam), and the fight's loops once more with their
## dense layer over them (_low: below 30% of his life). Each effect is a file in sfx/.
## godot --headless --path . --script res://tools/sound_wav.gd -- <out dir>     (the repo keeps them in docs/sound/)
extends SceneTree

const Music := preload("res://src/audio/music.gd")
const Sfx := preload("res://src/audio/sfx.gd")
const Sound := preload("res://src/audio/sound.gd")
const SoundTest := preload("res://tools/sound_test.gd")


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		print("sound_wav: name a folder: godot --headless --path . --script res://tools/sound_wav.gd -- <out dir>")
		quit(1)
		return
	var dir: String = args[0]
	DirAccess.make_dir_recursive_absolute(dir.path_join("sfx"))
	var total_usec := 0
	var bytes := 0
	var made := {}
	for name in Music.MAKE_ORDER:
		var t0 := Time.get_ticks_usec()
		var s := Music.make(name)
		var took := Time.get_ticks_usec() - t0
		total_usec += took
		bytes += s.data.size()
		made[name] = s
		var l: Dictionary = SoundTest.level(s)
		var loop := Music.LOOPS.has(name)
		print("music: %s (%s): %.3f s, %d samples at %d Hz, %d bytes, peak %.3f (%.1f dB), RMS %.1f dB, last %.4f -> first %.4f (seam step %.4f; biggest step inside %.4f), made in %.1f ms" % [
			name, "loop" if loop else "sting", float(l.samples) / Music.RATE, l.samples, Music.RATE, s.data.size(), l.peak,
			linear_to_db(l.peak), l.rms_db, l.last, l.first, absf(l.first - l.last), l.biggest_step, took / 1000.0])
		if not Music.TIGHT.values().has(name):
			_save(dir.path_join(name + ".wav"), s.data, Music.RATE)
	for loop in Music.TIGHT:
		_save(dir.path_join(loop + "_low.wav"), _mixed(made[loop].data, made[Music.TIGHT[loop]].data), Music.RATE)
	print("music: all %d made in %.1f ms, %d bytes of samples (%.1f MB as the game holds them)" % [made.size(), total_usec / 1000.0, bytes, bytes / 1048576.0])
	# as the game makes them: a frame at a time
	var frames := 0
	var longest := 0
	for name in Music.MAKE_ORDER:
		var m = Music.maker(name)
		var done := false
		while not done:
			var t0 := Time.get_ticks_usec()
			done = m.work(t0 + Sound.WORK_USEC)
			longest = maxi(longest, Time.get_ticks_usec() - t0)
			frames += 1
		if m.stream.data != made[name].data:
			print("music: %s made a frame at a time is NOT the same bytes" % name)
	print("music: made %.0f ms a frame, all of it takes %d frames (%.1f s at 60 fps); the longest frame's share was %.2f ms" % [
		Sound.WORK_USEC / 1000.0, frames, frames / 60.0, longest / 1000.0])
	var sfx_usec := 0
	var sfx_bytes := 0
	var lines := []
	for name in Sfx.SOUNDS:
		var t0 := Time.get_ticks_usec()
		var s := Sfx.make(name)
		sfx_usec += Time.get_ticks_usec() - t0
		sfx_bytes += s.data.size()
		var l: Dictionary = SoundTest.level(s)
		lines.append("%s %.2fs peak %.2f RMS %.0fdB" % [name, float(l.samples) / Sfx.RATE, l.peak, l.rms_db])
		_save(dir.path_join("sfx").path_join(name + ".wav"), s.data, Sfx.RATE)
	print("sfx: " + ", ".join(lines))
	print("sfx: all %d made in %.1f ms, %d bytes at %d Hz" % [Sfx.SOUNDS.size(), sfx_usec / 1000.0, sfx_bytes, Sfx.RATE])
	print("sound_wav: written to %s" % dir)
	quit(0)


## Two 16-bit samples of one length added (and held under full scale).
func _mixed(a: PackedByteArray, b: PackedByteArray) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(a.size())
	for i in a.size() / 2:
		out.encode_s16(i * 2, clampi(a.decode_s16(i * 2) + b.decode_s16(i * 2), -32767, 32767))
	return out


func _save(path: String, data: PackedByteArray, rate: int) -> void:
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = rate
	s.stereo = false
	s.data = data
	s.save_to_wav(path)
