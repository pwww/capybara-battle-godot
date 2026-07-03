extends Node
## AudioManager ── 全域音訊(autoload)
## 跨場景持久的 BGM 播放器 + SFX 播放池;Music / SFX 兩條 bus,
## 音量讀寫 GameState.settings。BGM 相同曲目不重播,切歌淡入淡出。

const SFX_FILES := {
	"correct": "res://audio/sfx/correct.mp3",
	"wrong": "res://audio/sfx/wrong.mp3",
	"flip": "res://audio/sfx/card_flip.mp3",
	"hit": "res://audio/sfx/hit.mp3",
	"victory": "res://audio/sfx/victory.mp3",
}
const MUSIC_DB := -10.0       # 音樂基準音量(再乘上使用者設定)
const SFX_POOL := 6
const FADE := 0.6

var _music: AudioStreamPlayer
var _music_path := ""
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_cache: Dictionary = {}   # path -> AudioStream
var _next_sfx := 0
var _bus_music := -1
var _bus_sfx := -1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # 暫停時音訊照常
	_ensure_buses()
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	_music.volume_db = MUSIC_DB
	add_child(_music)
	for i in SFX_POOL:
		var pl := AudioStreamPlayer.new()
		pl.bus = "SFX"
		add_child(pl)
		_sfx_pool.append(pl)
	apply_volumes()

## 確保 Master 之外有 Music / SFX 兩條 bus(沒有就建立)
func _ensure_buses() -> void:
	_bus_music = AudioServer.get_bus_index("Music")
	if _bus_music == -1:
		AudioServer.add_bus()
		_bus_music = AudioServer.bus_count - 1
		AudioServer.set_bus_name(_bus_music, "Music")
		AudioServer.set_bus_send(_bus_music, "Master")
	_bus_sfx = AudioServer.get_bus_index("SFX")
	if _bus_sfx == -1:
		AudioServer.add_bus()
		_bus_sfx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(_bus_sfx, "SFX")
		AudioServer.set_bus_send(_bus_sfx, "Master")

# ── 音量 ──

func _apply_bus(bus_idx: int, linear: float) -> void:
	if bus_idx < 0:
		return
	AudioServer.set_bus_mute(bus_idx, linear <= 0.001)
	AudioServer.set_bus_volume_db(bus_idx, linear_to_db(maxf(linear, 0.0001)))

func apply_volumes() -> void:
	_apply_bus(AudioServer.get_bus_index("Master"), GameState.get_volume("vol_master"))
	_apply_bus(_bus_music, GameState.get_volume("vol_music"))
	_apply_bus(_bus_sfx, GameState.get_volume("vol_sfx"))

func set_volume(key: String, v: float) -> void:
	GameState.set_volume(key, v)
	apply_volumes()

## 拖曳中即時試聽(不寫檔);放開後再呼叫 GameState.save()
func preview_volume(key: String, v: float) -> void:
	GameState.settings[key] = clampf(v, 0.0, 1.0)
	apply_volumes()

# ── 音樂 ──

func play_music(path: String, fade: float = FADE) -> void:
	if path == _music_path and _music.playing:
		return
	if not ResourceLoader.exists(path):
		return
	var s: AudioStream = load(path)
	if s is AudioStreamMP3:
		s.loop = true
	elif s is AudioStreamOggVorbis:
		s.loop = true
	_music_path = path
	if _music.playing and fade > 0.0:
		var t := create_tween()
		t.tween_property(_music, "volume_db", -40.0, fade * 0.5)
		t.tween_callback(func() -> void:
			_music.stream = s
			_music.play())
		t.tween_property(_music, "volume_db", MUSIC_DB, fade * 0.5)
	else:
		_music.stream = s
		_music.volume_db = MUSIC_DB
		_music.play()

func stop_music(fade: float = FADE) -> void:
	_music_path = ""
	if not _music.playing:
		return
	if fade > 0.0:
		var t := create_tween()
		t.tween_property(_music, "volume_db", -40.0, fade)
		t.tween_callback(_music.stop)
	else:
		_music.stop()

# ── 音效 ──

func play_sfx(key_or_path: String) -> void:
	var path := String(SFX_FILES.get(key_or_path, key_or_path))
	if not _sfx_cache.has(path):
		if not ResourceLoader.exists(path):
			return
		_sfx_cache[path] = load(path)
	var pl := _sfx_pool[_next_sfx]
	_next_sfx = (_next_sfx + 1) % _sfx_pool.size()
	pl.stream = _sfx_cache[path]
	pl.play()
