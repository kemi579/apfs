extends Node
## Процедурные звуковые эффекты (без внешних файлов).

var _clips := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_clips["swing"] = _tone(0.12, 700.0, 0.10, 0.45)
	_clips["hit"] = _tone(0.10, 170.0, 0.20, 0.85)
	_clips["block"] = _tone(0.08, 1250.0, 0.12, 0.5)
	_clips["dash"] = _tone(0.18, 420.0, 0.10, 0.35)
	_clips["bow"] = _tone(0.14, 900.0, 0.10, 0.55)
	_clips["potion"] = _tone(0.30, 520.0, 0.12, 0.2)
	_clips["coin"] = _tone(0.10, 1450.0, 0.09, 0.1)
	_clips["die"] = _tone(0.35, 120.0, 0.18, 0.7)
	_clips["slam"] = _tone(0.30, 85.0, 0.24, 0.9)
	_clips["quest"] = _tone(0.25, 880.0, 0.09, 0.2)
	_clips["select"] = _tone(0.07, 620.0, 0.08, 0.1)
	_clips["gate"] = _tone(0.5, 220.0, 0.16, 0.6)

func play(clip_name: String) -> void:
	if not _clips.has(clip_name):
		return
	var p := AudioStreamPlayer.new()
	p.stream = _clips[clip_name]
	add_child(p)
	p.play()
	p.connect("finished", p.queue_free)

func _tone(duration: float, freq: float, volume: float, noise_amount: float) -> AudioStreamWAV:
	var rate := 22050
	var samples := int(maxf(0.03, duration) * rate)
	var data := PackedByteArray()
	data.resize(samples * 2)
	for i in samples:
		var t := float(i) / float(rate)
		var env := 1.0 - float(i) / float(samples)
		var s := sin(TAU * freq * t) * (1.0 - noise_amount) + (randf() * 2.0 - 1.0) * noise_amount
		var v := int(clampf(s * env * volume, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, v)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav
