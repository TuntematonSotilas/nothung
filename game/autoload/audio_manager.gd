extends Node
## Music on the Music bus (docs/technical/06-ui-implementation.md#audio): one track at a time, faded
## in and out across screens. A track that ends plays again after a pause (LOOP_GAP): the leitmotifs
## are rendered with their own swell and fade-out, so they are not looped seamlessly.

const FADE_IN: float = 0.6
const FADE_OUT: float = 1.5
const LOOP_GAP: float = 4.0
const SILENT_DB: float = -40.0

var _player: AudioStreamPlayer
var _gap: Timer
var _tween: Tween
var _wanted: AudioStream


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = AudioStreamPlayer.new()
	_player.name = "MusicPlayer"
	_player.bus = Settings.MUSIC_BUS
	_player.finished.connect(_on_track_finished)
	add_child(_player)
	_gap = Timer.new()
	_gap.name = "LoopGap"
	_gap.one_shot = true
	_gap.timeout.connect(_on_gap_done)
	add_child(_gap)


## Plays `stream` (fading out the current one first); the same stream already playing goes on.
## null fades the music out.
func play_music(stream: AudioStream) -> void:
	if stream == _wanted:
		return
	_wanted = stream
	_gap.stop()
	_kill_tween()
	if _player.playing:
		_tween = create_tween()
		_tween.tween_property(_player, "volume_db", SILENT_DB, FADE_OUT)
		_tween.tween_callback(_start_wanted)
	else:
		_start_wanted()


func stop_music() -> void:
	play_music(null)


## The music asked for (still playing, fading in, or waiting for its next loop); null when silent.
func current_music() -> AudioStream:
	return _wanted


func _start_wanted() -> void:
	_player.stop()
	if _wanted == null:
		_player.stream = null
		return
	_player.stream = _wanted
	_player.volume_db = SILENT_DB
	_player.play()
	_kill_tween()
	_tween = create_tween()
	_tween.tween_property(_player, "volume_db", 0.0, FADE_IN)


func _on_track_finished() -> void:
	if _wanted != null:
		_gap.start(LOOP_GAP)


func _on_gap_done() -> void:
	if _wanted != null and not _player.playing:
		_player.stream = _wanted
		_player.volume_db = 0.0
		_player.play()


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
