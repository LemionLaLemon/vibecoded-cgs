class_name SwitchClickPlayer
extends Node
## Plays the procedural switch click through an AudioStreamGenerator (plan Phase 4 audio). The samples come from
## SwitchClick.clack(). Call play_click(). Playback needs an audio device; headless runs only construct the node.

var _player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback
var _samples: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	var gen: AudioStreamGenerator = AudioStreamGenerator.new()
	gen.mix_rate = SwitchClick.SAMPLE_RATE
	gen.buffer_length = 0.1
	_player = AudioStreamPlayer.new()
	_player.stream = gen
	add_child(_player)
	_samples = SwitchClick.clack(0.025, 180.0, 1)


func sample_count() -> int:
	return _samples.size()


func play_click() -> void:
	_player.play()
	_playback = _player.get_stream_playback() as AudioStreamGeneratorPlayback
	if _playback == null:
		return
	var n: int = mini(_samples.size(), _playback.get_frames_available())
	for i: int in range(n):
		_playback.push_frame(Vector2(_samples[i], _samples[i]))
