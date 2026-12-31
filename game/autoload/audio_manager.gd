extends Node
## Music on the Music bus (docs/technical/06-ui-implementation.md#audio): one track at a time, faded
## in and out across screens. A track that ends plays again after a pause (LOOP_GAP): the leitmotifs
## are rendered with their own swell and fade-out, so they are not looped seamlessly.
## Sound effects on the SFX bus: play_sfx(name), several at once (SFX_VOICES players).
## The music can be muted for the session (set_music_muted(), the music frame's button): it goes on
## silently. A spectrum analyser on the Music bus feeds the music frame's visualiser (music_spectrum()).

const FADE_IN: float = 0.6
const FADE_OUT: float = 1.5
const LOOP_GAP: float = 4.0
const SILENT_DB: float = -40.0
## Volume of the music player while muted: inaudible.
const MUTED_DB: float = -80.0
## Sound effects by name: assets/audio/sfx/<file> (sources and licences in CREDITS.md).
const SFX: Dictionary = {
	&"card_draw": "res://assets/audio/sfx/card_draw.wav",
	&"card_play": "res://assets/audio/sfx/card_play.wav",
	&"attack": "res://assets/audio/sfx/attack.wav",
	&"spell": "res://assets/audio/sfx/spell.wav",
	&"spell_attack": "res://assets/audio/sfx/spell_attack.wav",
	&"leader_power": "res://assets/audio/sfx/leader_power.wav",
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
## Muted with the music frame's button, until unmuted or the game closes.
var music_muted: bool = false
## The fade's volume (FADE_IN / FADE_OUT), applied unless muted.
var _fade_db: float = 0.0
var _spectrum: AudioEffectSpectrumAnalyzerInstance


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = AudioStreamPlayer.new()
	_player.name = "MusicPlayer"
	_player.bus = Settings.MUSIC_BUS
	_player.finished.connect(_on_track_finished)
	add_child(_player)
	_add_spectrum_analyser()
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
		_tween.tween_method(_set_fade_db, _fade_db, SILENT_DB, FADE_OUT)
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
	_set_fade_db(SILENT_DB)
	_player.play()
	_kill_tween()
	_tween = create_tween()
	_tween.tween_method(_set_fade_db, SILENT_DB, 0.0, FADE_IN)


func _on_track_finished() -> void:
	if _wanted != null:
		_gap.start(LOOP_GAP)


func _on_gap_done() -> void:
	if _wanted != null and not _player.playing:
		_player.stream = _wanted
		_set_fade_db(0.0)
		_player.play()


## Mutes or unmutes the music; it keeps playing (and looping) silently.
func set_music_muted(muted: bool) -> void:
	music_muted = muted
	_apply_volume()


## The Music bus's spectrum (magnitudes by frequency), for a visualiser; null without one.
func music_spectrum() -> AudioEffectSpectrumAnalyzerInstance:
	return _spectrum


func _set_fade_db(volume_db: float) -> void:
	_fade_db = volume_db
	_apply_volume()


func _apply_volume() -> void:
	_player.volume_db = MUTED_DB if music_muted else _fade_db


## Adds a spectrum analyser at the end of the Music bus (once) and keeps its instance.
func _add_spectrum_analyser() -> void:
	var bus: int = AudioServer.get_bus_index(Settings.MUSIC_BUS)
	if bus < 0:
		return
	var index: int = -1
	for effect: int in AudioServer.get_bus_effect_count(bus):
		if AudioServer.get_bus_effect(bus, effect) is AudioEffectSpectrumAnalyzer:
			index = effect
	if index < 0:
		var analyser := AudioEffectSpectrumAnalyzer.new()
		analyser.fft_size = AudioEffectSpectrumAnalyzer.FFT_SIZE_1024
		AudioServer.add_bus_effect(bus, analyser)
		index = AudioServer.get_bus_effect_count(bus) - 1
	_spectrum = AudioServer.get_bus_effect_instance(bus, index) as AudioEffectSpectrumAnalyzerInstance


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
