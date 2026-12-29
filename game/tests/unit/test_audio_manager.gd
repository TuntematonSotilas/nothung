extends GdUnitTestSuite

## AudioManager: one music at a time on the Music bus, faded; a track that ends plays again after a pause.

const AudioManagerScript: GDScript = preload("res://autoload/audio_manager.gd")
const RHINE: String = "res://assets/audio/music/rhine_motif.ogg"

var _audio: Node


func before_test() -> void:
	_audio = AudioManagerScript.new()
	add_child(_audio)


func after_test() -> void:
	_audio.free()


func _player() -> AudioStreamPlayer:
	return _audio.get_node("MusicPlayer") as AudioStreamPlayer


func test_music_plays_on_the_music_bus() -> void:
	var rhine: AudioStream = load(RHINE)
	_audio.play_music(rhine)
	assert_object(_audio.current_music()).is_same(rhine)
	assert_str(String(_player().bus)).is_equal("Music")
	assert_object(_player().stream).is_same(rhine)
	assert_bool(_player().playing).is_true()


func test_asking_again_for_the_playing_music_does_not_restart_it() -> void:
	var rhine: AudioStream = load(RHINE)
	_audio.play_music(rhine)
	_player().volume_db = -3.0
	_audio.play_music(rhine)
	assert_float(_player().volume_db).is_equal(-3.0)


func test_stopping_fades_the_music_out() -> void:
	_audio.play_music(load(RHINE))
	_audio.stop_music()
	assert_object(_audio.current_music()).is_null()
	await await_millis(int(AudioManagerScript.FADE_OUT * 1000) + 300)
	assert_bool(_player().playing).is_false()


func test_a_finished_track_plays_again_after_a_pause() -> void:
	var rhine: AudioStream = load(RHINE)
	_audio.play_music(rhine)
	_player().stop()
	_player().finished.emit()
	var gap: Timer = _audio.get_node("LoopGap") as Timer
	assert_bool(gap.is_stopped()).is_false()
	assert_float(gap.wait_time).is_equal(AudioManagerScript.LOOP_GAP)
	gap.timeout.emit()
	assert_bool(_player().playing).is_true()
	assert_object(_player().stream).is_same(rhine)


func test_a_stopped_music_does_not_come_back_after_the_pause() -> void:
	_audio.play_music(load(RHINE))
	_player().stop()
	_player().finished.emit()
	_audio.stop_music()
	assert_bool((_audio.get_node("LoopGap") as Timer).is_stopped()).is_true()
