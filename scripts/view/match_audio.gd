class_name MatchAudio
extends Node

## Âm thanh tổng hợp cục bộ; không cần tải asset, không tác động RNG trận đấu.
var m: Match
var last_event := 0
var crowd: AudioStreamPlayer
var whistle: AudioStreamWAV
var cheer: AudioStreamWAV
var kick: AudioStreamWAV
var lift: AudioStreamWAV
var touch: AudioStreamWAV
var swoosh: AudioStreamWAV

func setup(match_: Match) -> void:
	m = match_
	last_event = m.events.size()
	whistle = _sound(0.35, 2100.0, 0.02)
	cheer = _sound(1.8, 100.0, 0.9)
	kick = _sound(0.08, 95.0, 0.15)
	lift = _sound(0.13, 360.0, 0.25)
	touch = _sound(0.07, 180.0, 0.3)
	swoosh = _sound(0.3, 0.0, 1.0)
	crowd = AudioStreamPlayer.new()
	crowd.stream = _sound(2.0, 0.0, 1.0, true)
	crowd.volume_db = -34.0
	add_child(crowd)
	crowd.play()

func _process(_dt: float) -> void:
	if m == null:
		return
	crowd.stream_paused = not Cfg.CONTENT_AUDIO
	while last_event < m.events.size():
		var e: Dictionary = m.events[last_event]
		last_event += 1
		if not Cfg.CONTENT_AUDIO:
			continue
		match String(e["kind"]):
			"goal", "post": _play(cheer, -17.0)
			"foul", "offside", "penalty": _play(whistle, -27.0)
			"shot": _play(kick, -18.0)
			"skill":
				var text := String(e["text"])
				if text.contains("SOMBRERO"):
					_play(lift, -23.0)
				elif text.contains("VƯỢT TUYẾN") or text.contains("TRIVELA"):
					_play(swoosh, -21.0)
				else:
					_play(touch, -22.0)

func _play(stream: AudioStreamWAV, volume: float) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()

func _sound(seconds: float, hz: float, noise: float, loop := false) -> AudioStreamWAV:
	var rate := 22050
	var data := PackedByteArray()
	var count := int(seconds * rate)
	data.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8457
	var filtered := 0.0
	for i in count:
		var t := float(i) / rate
		filtered = lerpf(filtered, rng.randf_range(-1.0, 1.0), 0.14)
		var envelope := 1.0 if loop else minf(1.0, t * 40.0) * pow(1.0 - float(i) / count, 1.5)
		var value := (sin(TAU * hz * t) * (1.0 - noise) + filtered * noise) * envelope * 0.55
		data.encode_s16(i * 2, int(value * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = count
	return wav
