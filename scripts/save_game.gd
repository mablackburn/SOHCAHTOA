class_name SaveGame
extends Node
## Keeps the player's progress between sessions. It saves by itself: a moment after the survey
## changes, every few seconds besides, and when the window closes.
##
## Each part of the game looks after its own share: anything in `parts` has
## save_state() -> Dictionary and load_state(state). They're loaded in the order they're added.
## Parts read with state.get(name, default), so a save from before an update still loads.
##
## The file holds only what the player did. What the game can work out (which stakes are fixed,
## what's mapped, whether a reading is good) is worked out again on loading, so saves keep up
## with changes to the island and the rules.

const DEFAULT_PATH: String = "user://game.save"
## Goes up only when old saves need converting. A save from a newer game isn't loaded.
const VERSION: int = 1
const GROUP: StringName = &"save_game"
## A game with the farm road and the land over the river mapped, and every tool found, to test from.
const MAPPED_GAME: String = "res://tests/games/farm_and_river.save"

## Seconds from a change in the survey to saving it, and between saves otherwise.
@export var change_delay: float = 0.5
@export var save_every: float = 5.0

## Whether the scene is being reloaded to go straight into a game, so the title page isn't needed.
static var skip_title: bool = false

## Where it saves; empty = never load or save (test runs, so they can't touch a real game).
var path: String = ""
var parts: Dictionary = {}  # name -> Object

var _running: bool = false
var _wait: float = 0.0


func _init() -> void:
	name = "SaveGame"
	process_mode = Node.PROCESS_MODE_ALWAYS  # the journal pauses the game
	add_to_group(GROUP)


## The file this run should use. Runs with testing options or without a window leave the
## player's game alone, unless they name a file: --save-file=<path>.
static func path_for_this_run() -> String:
	var args := OS.get_cmdline_user_args()
	for arg: String in args:
		if arg.begins_with("--save-file="):
			return arg.trim_prefix("--save-file=")
	if not args.is_empty() or DisplayServer.get_name() == "headless":
		return ""
	return DEFAULT_PATH


## Load the saved game. False if there's none. Nothing is saved until begin().
func load_game() -> bool:
	if path.is_empty():
		return false
	var saved := read_file(path)
	if not saved.is_empty():
		for part: String in parts:
			parts[part].load_state(saved.get(part, {}))
		return true
	if FileAccess.file_exists(path):
		# Can't be read (damaged, or from a newer version). Keep it rather than save over it.
		push_warning("The saved game can't be read. Moved it to %s.unreadable" % path)
		DirAccess.rename_absolute(path, path + ".unreadable")
	return false


## The player is playing: keep saving from here on. (Not before, so looking at the title page and
## quitting doesn't leave an empty game behind.)
func begin() -> void:
	if _running or path.is_empty():
		return
	SurveyMap.changed.connect(func() -> void: _wait = minf(_wait, change_delay))
	_wait = save_every
	_running = true


func save_now() -> void:
	if not _running:
		return
	_wait = save_every
	var state := {"version": VERSION}
	for part: String in parts:
		state[part] = parts[part].save_state()
	write_file(path, state)


## Begin again from the start. The game so far is set aside (bring_back()).
func start_over() -> void:
	_set_aside()
	_restart()


## Testing: go on from a copy of a game kept with the project (MAPPED_GAME). The game so far is set aside.
func start_from(from: String) -> void:
	var state := read_file(from)
	if path.is_empty() or state.is_empty():
		push_warning("No game to start from at %s" % from)
		return
	_set_aside()
	write_file(path, state)
	_restart()


## Nothing is ever thrown away: a game set aside before this one is kept too, under the time it is now.
func _set_aside() -> void:
	save_now()
	_running = false
	if not FileAccess.file_exists(path):
		return
	if FileAccess.file_exists(_set_aside_path()):
		DirAccess.rename_absolute(_set_aside_path(), "%s-%d" % [_set_aside_path(), int(Time.get_unix_time_from_system())])
	DirAccess.rename_absolute(path, _set_aside_path())


func has_set_aside() -> bool:
	return not path.is_empty() and FileAccess.file_exists(_set_aside_path())


## Swap this game with the one start_over() set aside.
func bring_back() -> void:
	if not _running or not FileAccess.file_exists(_set_aside_path()):
		return
	save_now()
	_running = false
	DirAccess.rename_absolute(path, path + ".swap")
	DirAccess.rename_absolute(_set_aside_path(), path)
	DirAccess.rename_absolute(path + ".swap", _set_aside_path())
	_restart()


func _set_aside_path() -> String:
	return path + ".before"


## The survey outlives the scene, so clear it first: nobody in the new world should react to
## the old one.
func _restart() -> void:
	skip_title = true
	SurveyMap.new_game()
	get_tree().paused = false
	get_tree().reload_current_scene()


func _process(delta: float) -> void:
	if not _running:
		return
	_wait -= delta
	if _wait <= 0.0:
		save_now()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_now()


## Writes beside the old file first, then swaps them, so stopping halfway never loses a game.
static func write_file(to: String, state: Dictionary) -> bool:
	var file := FileAccess.open(to + ".new", FileAccess.WRITE)
	if file == null:
		push_warning("Couldn't save the game (error %d)" % FileAccess.get_open_error())
		return false
	var written := file.store_var(state)
	file.close()
	return written and DirAccess.rename_absolute(to + ".new", to) == OK


## The saved state, or an empty dictionary if there's none this game can read.
static func read_file(from: String) -> Dictionary:
	var file := FileAccess.open(from, FileAccess.READ)
	if file == null or file.get_length() < 8:
		return {}
	# A cut-short file would be an error to get_var: check its own length first.
	if file.get_32() != file.get_length() - 4:
		return {}
	file.seek(0)
	var state: Variant = file.get_var()
	if not state is Dictionary or int(state.get("version", VERSION + 1)) > VERSION:
		return {}
	return state
