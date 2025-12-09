extends Node
## Settings manager for persisting game settings
## Handles audio volumes, controls, and other preferences

const SETTINGS_PATH = "user://settings.cfg"

# Audio settings (0.0 to 1.0)
var master_volume: float = 1.0
var bgm_volume: float = 0.7
var sfx_volume: float = 1.0

# Audio bus indices
var _master_bus_idx: int = -1
var _bgm_bus_idx: int = -1
var _sfx_bus_idx: int = -1

signal settings_changed

func _ready() -> void:
	# Get or create audio buses
	_setup_audio_buses()
	
	# Load saved settings
	load_settings()
	
	# Apply loaded settings
	apply_audio_settings()

func _setup_audio_buses() -> void:
	_master_bus_idx = AudioServer.get_bus_index("Master")
	_bgm_bus_idx = AudioServer.get_bus_index("BGM")
	_sfx_bus_idx = AudioServer.get_bus_index("SFX")
	
	# If BGM or SFX buses don't exist, we'll just use Master
	if _bgm_bus_idx == -1:
		push_warning("SettingsManager: BGM audio bus not found, using Master")
		_bgm_bus_idx = _master_bus_idx
	if _sfx_bus_idx == -1:
		push_warning("SettingsManager: SFX audio bus not found, using Master")
		_sfx_bus_idx = _master_bus_idx

func apply_audio_settings() -> void:
	if _master_bus_idx != -1:
		AudioServer.set_bus_volume_db(_master_bus_idx, linear_to_db(master_volume))
	if _bgm_bus_idx != -1 and _bgm_bus_idx != _master_bus_idx:
		AudioServer.set_bus_volume_db(_bgm_bus_idx, linear_to_db(bgm_volume))
	if _sfx_bus_idx != -1 and _sfx_bus_idx != _master_bus_idx:
		AudioServer.set_bus_volume_db(_sfx_bus_idx, linear_to_db(sfx_volume))
	
	# Also update MusicManager if it exists and BGM bus isn't separate
	if _bgm_bus_idx == _master_bus_idx and has_node("/root/MusicManager"):
		var music_mgr = get_node("/root/MusicManager")
		if music_mgr.has_method("set_volume"):
			music_mgr.set_volume(bgm_volume)

func set_master_volume(value: float) -> void:
	master_volume = clamp(value, 0.0, 1.0)
	apply_audio_settings()
	settings_changed.emit()

func set_bgm_volume(value: float) -> void:
	bgm_volume = clamp(value, 0.0, 1.0)
	apply_audio_settings()
	settings_changed.emit()

func set_sfx_volume(value: float) -> void:
	sfx_volume = clamp(value, 0.0, 1.0)
	apply_audio_settings()
	settings_changed.emit()

func save_settings() -> void:
	var config = ConfigFile.new()
	
	config.set_value("audio", "master_volume", master_volume)
	config.set_value("audio", "bgm_volume", bgm_volume)
	config.set_value("audio", "sfx_volume", sfx_volume)
	
	var err = config.save(SETTINGS_PATH)
	if err != OK:
		push_error("SettingsManager: Failed to save settings: ", err)
	else:
		print("Settings saved to: ", SETTINGS_PATH)

func load_settings() -> void:
	var config = ConfigFile.new()
	var err = config.load(SETTINGS_PATH)
	
	if err != OK:
		print("SettingsManager: No settings file found, using defaults")
		return
	
	master_volume = config.get_value("audio", "master_volume", 1.0)
	bgm_volume = config.get_value("audio", "bgm_volume", 0.7)
	sfx_volume = config.get_value("audio", "sfx_volume", 1.0)
	
	print("Settings loaded from: ", SETTINGS_PATH)

func reset_to_defaults() -> void:
	master_volume = 1.0
	bgm_volume = 0.7
	sfx_volume = 1.0
	apply_audio_settings()
	settings_changed.emit()
