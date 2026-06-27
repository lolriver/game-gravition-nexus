extends Node

# Save Manager Autoload Singleton

const SAVE_PATH = "user://savegame.cfg"
const SECTION_NAME = "score"
const KEY_NAME = "high_score"

func save_high_score(score: int) -> void:
	var config = ConfigFile.new()
	# Load existing file to preserve other possible data
	var _err = config.load(SAVE_PATH)
	
	config.set_value(SECTION_NAME, KEY_NAME, score)
	var save_err = config.save(SAVE_PATH)
	if save_err == OK:
		print("[SaveManager] High score saved successfully: ", score)
	else:
		print("[SaveManager] Error saving high score: ", save_err)

func load_high_score() -> int:
	var config = ConfigFile.new()
	var err = config.load(SAVE_PATH)
	if err == OK:
		var score = config.get_value(SECTION_NAME, KEY_NAME, 0)
		print("[SaveManager] High score loaded: ", score)
		return score
	else:
		print("[SaveManager] No saved high score found, default to 0.")
		return 0
