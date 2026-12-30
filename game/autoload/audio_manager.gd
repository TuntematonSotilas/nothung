extends Node
## Music on the Music bus (docs/technical/06-ui-implementation.md#audio): one track at a time, faded
## in and out across screens. A track that ends plays again after a pause (LOOP_GAP): the leitmotifs
## are rendered with their own swell and fade-out, so they are not looped seamlessly.
## Sound effects on the SFX bus: play_sfx(name), several at once (SFX_VOICES players).

const FADE_IN: float = 0.6
const FADE_OUT: float = 1.5
const LOOP_GAP: float = 4.0
const SILENT_DB: float = -40.0
## Sound effects by name: assets/audio/sfx/<file> (sources and licences in CREDITS.md).
const SFX: Dictionary = {
	&"card_draw": "res://assets/audio/sfx/card_draw.wav",
	&"card_play": "res://assets/audio/sfx/card_play.wav",
	&"attack": "res://assets/audio/sfx/attack.wav",
	&"spell": "res://assets/audio/sfx/spell.wav",
	&"victory": "res://assets/audio/sfx/victory.ogg",
	&"defeat": "res://assets/audio/sfx/defeat.ogg",
}
## Sounds that may overlap (two draws, an attack over a draw…).
const SFX_VOICES: int = 6

var _player: AudioStreamPlayer
var _gap: Timer
var _tween: Tween
var _wanted: AudioStream
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_streams: Dictionary = {}
var _next_voice: int = 0
## The last sound effect asked for (tests).
var last_sfx: StringName = &""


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
	for index: int in SFX_VOICES:
		var voice := AudioStreamPlayer.new()
		voice.name = "SfxPlayer%d" % index
		voice.bus = Settings.SFX_BUS
		add_child(voice)
		_sfx_players.append(voice)


## Plays a sound effect of SFX on a free voice (else the one used longest ago); false if unknown.
func play_sfx(sfx_name: StringName) -> bool:
	if not SFX.has(sfx_name):
		return false
	if not _sfx_streams.has(sfx_name):
		_sfx_streams[sfx_name] = load(SFX[sfx_name])
	var voice: AudioStreamPlayer = null
	for player: AudioStreamPlayer in _sfx_players:
		if not player.playing:
			voice = player
			break
	if voice == null:
		voice = _sfx_players[_next_voice]
		_next_voice = (_next_voice + 1) % _sfx_players.size()
	voice.stream = _sfx_streams[sfx_name]
	voice.play()
	last_sfx = sfx_name
	return true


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
