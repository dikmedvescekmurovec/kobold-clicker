class_name Cloud
extends Node
## The player's account and cloud save, and the leaderboards, against the Worker in
## `backend/leaderboard/` (its README holds the API, the sign-in flow and what the server keeps).
##
## Every upload also feeds the beta's balancing history (the user's, 2026-12-15) with `live`'s numbers and this
## device's random id (`device`); a player not signed in sends only the save's progress numbers, as often
## (`_report`). `Settings.share_stats` off sends neither, and asks the server to keep no history of an upload.
##
## Signing in is optional. `sign_in` opens the browser at the server's sign-in page, where the player
## picks Google or Discord; the game polls until the server hands it a session token, and shows the
## same four letters the page shows (`signing_check`). This device's files are the cloud's `revision`, as
## they were when their hash was `synced`. **The two are compared once a run, as the game loads** (and at a
## sign-in; the user's, 2026-12-14: `_check`): a change here alone is uploaded; a change in the cloud alone
## is downloaded over the files and the main scene reloads (`replaced`); both is a question (`asked`) the
## player answers with `keep_cloud` or `keep_device`. After that `sync` only uploads, and an upload another
## device beat (409) stops them for the run (`_behind`) and asks nothing: the next load does, or the
## settings' Load cloud save (`load_cloud`). The server takes every save at its word: the player is trusted
## not to cheat. A call that fails is a sentence (`problem`) and the next tick tries again.
##
## One lives under the root for the whole run (`NODE`), outliving the reloads a download or a
## transcension makes; the main scene finds it again each time. Off (`path` empty) everywhere but the
## player's own save, as the settings are.

## The account, the board, the sync or `problem` changed: the pages redraw.
signal changed
## The cloud's save was written over this device's files. The main scene must reload without saving.
signal replaced
## A question for the player: `question` says which. Asked only while `calm` says one may be.
signal asked

enum Action { NONE, UPLOAD, DOWNLOAD, ASK }

## Where the Worker answers, with no slash at the end. Shipped builds call this for ever, so the Worker
## is never renamed. `LEADERBOARD_URL` in the environment overrides it (a local `npm run dev`).
const URL := "https://gollux-leaderboard.kobold-clicker.workers.dev"
const NODE := "Cloud"
const SAVE_PATH := "user://cloud.cfg"
## An account made against an overridden URL is kept apart, so testing never touches the real one.
const DEV_PATH := "user://cloud_dev.cfg"
## The anonymous leaderboard's account file from before sign-in: its token is sent once, at the first
## sign-in, so the server hands that name to the account, and the file is then deleted.
const LEGACY_PATHS := ["user://leaderboard.cfg", "user://leaderboard_dev.cfg"]
const TIMEOUT := 10.0
## On the way out of the game, which stands still meanwhile (`_send_at_once`): under the 5 s after which
## Android calls an app hung.
const QUIT_TIMEOUT := 3.0
## The same on the web, where nothing may stand still: counted in frames, since a hidden tab has none.
const QUIT_FRAMES := 600
## How many of the top the board page asks for and shows (the user's, 2026-12-09); the server gives at most 100.
const TOP := 20
## How often the game's tick runs, and uploads at most: an hour played costs about one upload each
## `UPLOAD_EVERY` (the user's, 2026-10-30). Leaving the game and a descent upload at once.
const TICK := 30.0
const UPLOAD_EVERY := 300.0
## A sign-in: how often the game asks whether the player has finished it, and for how long.
const POLL_EVERY := 2.0
const SIGN_IN_SECONDS := 600.0

## Where the account is kept; empty is a cloud that is off. Given at `_init`.
var path := ""
## The two files it keeps in the cloud: the player's saves, anywhere but a test.
var inventory_path := Inventory.SAVE_PATH
var map_path := MapSave.SAVE_PATH
var token := ""
## "google" or "discord": what the account was signed in with on this device.
var provider := ""
## The board name, "" until chosen.
var player_name := ""
## The cloud revision this device's files grew from, 0 for none; and their hash as they were then.
var revision := 0
var synced := ""
## When this device last uploaded or downloaded, in unix seconds; 0 for never.
var synced_at := 0.0
## The four letters a sign-in under way shows, "" when none is.
var signing_check := ""
## Two saves that both moved on, waiting for the player to keep one, `{local, cloud, revision}` (each a
## `summary_of`, and the cloud's revision); empty when nothing waits. `sync` holds back while it waits.
var question := {}
## The cloud's save is coming down over this device's: the main scene shows `CloudLoading`.
var loading := false
## The boards the server keeps: Gollux's floors, ice walls broken in every world (`tally.walls`) and
## the deepest tile charted (`Inventory.deepest_level`).
const BOARDS: Array[String] = ["gollux", "walls", "deepest"]
## Each board as last read, by its name: `{top, me}`, `top` its rows best first (`{rank, name, score,
## reached_at}`) and `me` the player's own `{score, rank}` on it. A board not yet read is absent.
var boards := {}
## The player's own row as last read (`/me`): name, floors, rank, providers, save. Empty until read.
var me := {}
## Why the last call failed, for the pages; empty when it did not.
var problem := ""
## The main scene's say on whether a question may be put up or the save replaced now: never mid-fight,
## on the black screen or in a camp. A cloud with none set does neither.
var calm := Callable()
## Set by the main scene over a save it refused (`_refuse_save`), cleared by the next scene that starts:
## nothing goes up and nothing comes down, so a file that cannot be read never replaces the cloud's.
var blocked := false
## How the sign-in page is opened. Tests hand it a Callable that only keeps the address.
var open_url := func(address: String) -> void: OS.shell_open(address)
## How a request is sent, awaited: `(method, route, body, bearer) -> {status, data}`. Tests hand it a
## Callable that answers from a script.
var transport: Callable = _send
## What an upload tells the balancing history beside the save, `() -> Dictionary`: the main scene's
## `_live_stats`. The last answer is kept (`_live_kept`) for the upload that leaves the game after the scene.
var live := Callable()
## This device's random id in the balancing history, made the first time one is sent; never an account's.
var device := ""

var _out := 0
var _syncing := false
## The load's check (`_check`) is still to be made, or waits for calm to act on what it found.
var _owed := true
## The files' hash as a scene found them, before its start-up wrote anything (`launched`), and as that
## start-up left them (`_settled`): until they move on from there the load's check judges this device by
## the first, so the start-up's own writes are not taken for play.
var _launch_hash := ""
var _settled := ""
## The load's check has had its answer from the server.
var _reached := false
## The cloud holds a save this device does not: nothing goes up until one of the two is kept.
var _behind := false
## The `saved_at` of every upload sent since `revision` whose reply never came: one of them may be the
## cloud's next revision, which is then this device's own and no conflict (`_is_ours`). Kept on disk, as
## it is the app being closed that loses a reply.
var _sent: Array[int] = []
## When the last upload went, in engine ticks (ms); a run's first goes whenever it is due.
var _uploaded_ms := -1
## Requests go through `_send_at_once`: the game is being left (`push`).
var _at_once := false
var _live_kept := {}
## The files' hash as last reported while not signed in (`_report`).
var _reported := ""
## The clocks every write of the inventory moves, played or not.
static var _clocks := RegEx.create_from_string("\"(saved_at|play_seconds)\":\\s*[-+.\\w]+")


func _init(account_path := "") -> void:
	path = account_path
	if path.is_empty():
		return
	var saved := ConfigFile.new()
	SafeFile.recover(path)
	if saved.load(path) == OK:
		token = str(saved.get_value("account", "token", ""))
		provider = str(saved.get_value("account", "provider", ""))
		player_name = str(saved.get_value("account", "name", ""))
		revision = int(saved.get_value("sync", "revision", 0))
		synced = str(saved.get_value("sync", "hash", ""))
		synced_at = float(saved.get_value("sync", "at", 0.0))
		_sent.assign(saved.get_value("sync", "sent", []))
		device = str(saved.get_value("stats", "device", ""))


func _ready() -> void:
	if path.is_empty():
		return
	var timer := Timer.new()
	timer.wait_time = TICK
	timer.timeout.connect(sync)
	add_child(timer)
	timer.start()


static func url() -> String:
	return OS.get_environment("LEADERBOARD_URL").trim_suffix("/") if OS.has_environment("LEADERBOARD_URL") \
			else URL


## The account file for the player's own save.
static func save_path() -> String:
	return DEV_PATH if OS.has_environment("LEADERBOARD_URL") else SAVE_PATH


func enabled() -> bool:
	return not path.is_empty() and not url().is_empty()


func signed_in() -> bool:
	return enabled() and not token.is_empty()


## A call is out: the pages grey their buttons.
func busy() -> bool:
	return _out > 0


## A score as the depth reached and the floors of it beaten: 44 is depth 3, floor 14. Gollux is the
## fifteenth, so killing him is the next depth's floor 0.
static func depth_and_floor(floors: int) -> Vector2i:
	var depth: int = Encounter.DUNGEON.enemies
	return Vector2i(floors / depth + 1, floors % depth)


## The same in words. It was "3.14" once, which read as a decimal.
static func score_text(floors: int) -> String:
	var at := depth_and_floor(floors)
	return "Depth %d, floor %d" % [at.x, at.y]


## What to do about two sides that may each have changed since they last agreed.
static func decide(here_changed: bool, cloud_changed: bool) -> Action:
	if here_changed and cloud_changed:
		return Action.ASK
	if cloud_changed:
		return Action.DOWNLOAD
	return Action.UPLOAD if here_changed else Action.NONE


## What the question between two saves shows of one, read from its inventory file: the server's own
## `summary` (src/index.js) worked out here for this device's side.
static func summary_of(inventory_text: String) -> Dictionary:
	var reader := JSON.new()
	var save: Dictionary = reader.data if reader.parse(inventory_text) == OK and reader.data is Dictionary else {}
	return {
		"level": int(save.get("level", 0)),
		"play_seconds": int(save.get("play_seconds", 0)),
		"saved_at": int(save.get("saved_at", 0)),
		"dungeon_floors": int(save.get("dungeon_floors", 0)),
	}


## The two save files as they stand, `{inventory, map}`; empty when there is no inventory to send.
func files() -> Dictionary:
	for file: String in [inventory_path, map_path]:
		SafeFile.recover(file)
	if not FileAccess.file_exists(inventory_path):
		return {}
	return {
		"inventory": FileAccess.get_file_as_string(inventory_path),
		"map": FileAccess.get_file_as_string(map_path) if FileAccess.file_exists(map_path) else "",
	}


## What two saves are compared by: the clocks left out, or a tab merely looked away from (`_keep_run`) is a
## save that moved on, and every change of device a question.
static func hash_of(saved: Dictionary) -> String:
	return _whole_hash({"inventory": _clocks.sub(str(saved.get("inventory", "")), "", true),
			"map": saved.get("map", "")})


## The files byte for byte, as `synced` was kept before 2026-12-14.
static func _whole_hash(saved: Dictionary) -> String:
	return (str(saved.get("inventory", "")) + "\n" + str(saved.get("map", ""))).sha256_text()


## How the cloud stands, for the settings page.
func status_text() -> String:
	if not signed_in():
		return ""
	if not question.is_empty():
		return "Waiting for your answer"
	if _behind:
		return "The cloud has a newer save"
	if synced_at <= 0.0:
		return "Not saved to the cloud yet"
	var ago := int(Time.get_unix_time_from_system() - synced_at)
	if ago < 60:
		return "Saved to the cloud just now"
	if ago < 3600:
		return "Saved to the cloud %d min ago" % (ago / 60)
	return "Saved to the cloud %d h ago" % (ago / 3600)


# ---------------------------------------------------------------------------------------------------
# Signing in and out.

## Starts a sign-in: the browser opens at the server's page, and this polls until the player has
## finished there, the time runs out, or `cancel_sign_in` is pressed. Then the first sync.
func sign_in() -> void:
	if not enabled() or signed_in() or not signing_check.is_empty():
		return
	var started := await _call(HTTPClient.METHOD_POST, "/logins", {}, _legacy_token())
	if started.status != 201:
		return
	var check := str(started.data.get("check", ""))
	var code := str(started.data.get("code", ""))
	signing_check = check
	changed.emit()
	open_url.call(str(started.data.get("url", "")))
	var until := Time.get_ticks_msec() + int(SIGN_IN_SECONDS * 1000.0)
	while signing_check == check and Time.get_ticks_msec() < until:
		await get_tree().create_timer(POLL_EVERY).timeout
		if signing_check != check:
			return
		var polled := await _call(HTTPClient.METHOD_POST, "/logins/poll", {"code": code}, "")
		if polled.status == 200:
			token = str(polled.data.get("token", ""))
			provider = str(polled.data.get("provider", ""))
			signing_check = ""
			# A new account on this device: whatever the cloud holds, this device grew from none of it.
			revision = 0
			synced = ""
			# Nor is it judged by what it held at the launch: nothing agrees with the cloud to compare against.
			_launch_hash = ""
			_settled = ""
			_owed = true
			_reached = false
			_sent.clear()
			_save()
			for legacy: String in LEGACY_PATHS:
				if FileAccess.file_exists(legacy):
					DirAccess.remove_absolute(ProjectSettings.globalize_path(legacy))
			await sync(true)
			return
		if polled.status == 404:
			break
	if signing_check == check:
		signing_check = ""
		problem = "Signing in ran out of time. Try again"
		changed.emit()


func cancel_sign_in() -> void:
	signing_check = ""
	changed.emit()


## This device forgets the account; the save files stay as they are.
func sign_out() -> void:
	if signed_in():
		await _call(HTTPClient.METHOD_DELETE, "/sessions/me")
	_forget()


## The server forgets everything it holds about the player, and this device the account.
func delete_account() -> void:
	if not signed_in():
		return
	var reply := await _call(HTTPClient.METHOD_DELETE, "/me")
	if reply.status == 200:
		_forget()


## The board name. The server checks it and says why it will not have it.
func choose_name(wanted: String) -> void:
	if not signed_in() or busy():
		return
	var reply := await _call(HTTPClient.METHOD_PUT, "/me/name", {"name": wanted.strip_edges()})
	if reply.status == 200:
		_take_me(reply.data)
		_save()
	changed.emit()


## Reads the top of `board` (one of `BOARDS`), and the player's own place on it.
func refresh(board: String = BOARDS[0]) -> void:
	if not enabled():
		return
	var reply := await _call(HTTPClient.METHOD_GET, "/leaderboard?board=%s&limit=%d" % [board, TOP])
	if reply.status == 200:
		boards[board] = {"top": reply.data.get("top") if reply.data.get("top") is Array else [],
				"me": reply.data.get("me") if reply.data.get("me") is Dictionary else {}}
	changed.emit()


# ---------------------------------------------------------------------------------------------------
# Syncing.

## Called by a scene before it writes anything: the files as they stand are what this device holds.
## A start-up rewrites the map and may pay a camp, and without this every change of device would be a
## question rather than a download.
func launched() -> void:
	# A cloud that is off (a test, a headless run) reads nobody's files.
	var saved := files() if enabled() else {}
	_launch_hash = hash_of(saved) if not saved.is_empty() else ""
	# An account file from before the clocks were left out: the same save, hashed the new way.
	if not saved.is_empty() and synced == _whole_hash(saved):
		synced = _launch_hash
		_save()


## The load's check while it is owed, and from then on an upload of what changed here, which waits for
## `UPLOAD_EVERY` unless `now`. Safe to call as often as wanted: the timer does.
func sync(now := false) -> void:
	if not signed_in():
		await _report(now)
		return
	if blocked or _syncing or not question.is_empty():
		return
	if _owed:
		# A start-up may stand a camp up, over which nothing may come down: the main scene syncs again as
		# it is struck, and the camp's pay is then part of what the start-up wrote.
		if not _launch_hash.is_empty() and not _calm():
			return
		_syncing = true
		await _check()
	else:
		var saved := files()
		if _behind or saved.is_empty() or hash_of(saved) == synced or (not now and _uploaded_ms >= 0
				and Time.get_ticks_msec() - _uploaded_ms < UPLOAD_EVERY * 1000.0):
			return
		_syncing = true
		await _upload(saved)
	_syncing = false
	changed.emit()


## Compares this device with the cloud (`decide`), once a run. Stays owed while the server cannot be
## reached, but only until something is played: a question then would come up in the middle of a game
## started long ago, so the uploads take over and the next load asks. Once answered, a download or a
## question waits for `calm`.
func _check() -> void:
	var before := hash_of(files())
	if _settled.is_empty():
		_settled = before
	elif not _reached and before != _settled:
		_owed = false
		return
	var reply := await _call(HTTPClient.METHOD_GET, "/me")
	if reply.status != 200:
		return
	_reached = true
	_take_me(reply.data)
	var saved := files()
	var cloud: Variant = reply.data.get("save")
	var cloud_revision := int(cloud.get("revision", 0)) if cloud is Dictionary else 0
	if cloud_revision == 0:
		# The cloud holds nothing (a first sign-in, or a reset elsewhere): this device's save is it.
		_owed = false
		revision = 0
		if not saved.is_empty():
			await _upload(saved)
		return
	if _is_ours(cloud_revision, cloud.get("summary")):
		_adopt(cloud_revision)
	# Played since the start-up, be it while the call was out: that is no longer the save it launched on.
	var here := hash_of(saved)
	if here == _settled and not _launch_hash.is_empty():
		here = _launch_hash
	match decide(not saved.is_empty() and here != synced, cloud_revision != revision):
		Action.NONE:
			_owed = false
		Action.UPLOAD:
			_owed = false
			await _upload(saved)
		Action.DOWNLOAD:
			if _calm():
				_behind = true
				# With no problem to show, the game stopped being calm as it came down: the next tick's.
				_owed = not await _download() and problem.is_empty()
		Action.ASK:
			if _calm():
				_owed = false
				_behind = true
				question = {"local": summary_of(saved.inventory), "cloud": cloud.get("summary", {}),
						"revision": cloud_revision}
				asked.emit()


## Uploads now if this device has changed since it last agreed with the cloud, and nothing else: the
## way out of the game, where nothing may be asked or replaced. Quick to give up.
func push() -> void:
	if not signed_in() and not _syncing:
		_at_once = true
		await _report(true)
		_at_once = false
		return
	if blocked or not signed_in() or _syncing or _behind or not question.is_empty():
		return
	var saved := files()
	if saved.is_empty() or hash_of(saved) == synced:
		return
	_syncing = true
	_at_once = true
	await _upload(saved)
	_at_once = false
	_syncing = false


## Closes `scene` the way quitting would -- its `_exit_tree` banks the run and writes the saves --
## uploads what that wrote, and quits. Lives here because the scene is gone by the time the upload is.
func leave(scene: Node) -> void:
	var tree := get_tree()
	scene.get_parent().remove_child(scene)
	scene.queue_free()
	# A tick's upload on its way carries the save as it was: the last one goes after it.
	var until := Time.get_ticks_msec() + int(QUIT_TIMEOUT * 1000.0)
	while _syncing and Time.get_ticks_msec() < until:
		await tree.process_frame
	await push()
	tree.quit()


## The question answered for the cloud's save: it comes down over this device's files.
func keep_cloud() -> void:
	question = {}
	_syncing = true
	await _download()
	_syncing = false
	changed.emit()


## The question answered for this device's save: from here on it grew from the cloud's, so it goes up in
## its place, and an upload that fails is tried again without asking again.
func keep_device() -> void:
	_adopt(int(question.get("revision", revision)))
	question = {}
	_behind = false
	await sync(true)


## The settings' Load cloud save: the cloud's save over this device's, whichever is newer.
func load_cloud() -> void:
	if blocked or not signed_in() or _syncing or not question.is_empty():
		return
	if not _calm():
		problem = "The cloud save cannot be loaded during a fight"
		changed.emit()
		return
	_syncing = true
	await _download()
	_syncing = false
	changed.emit()


## Reset save: the cloud's copy goes too, and this device starts from none of it. Awaited before the
## files are deleted, so the fresh game that follows is the cloud's first save and not a conflict.
func forget_save() -> void:
	if not signed_in():
		return
	var reply := await _call(HTTPClient.METHOD_DELETE, "/save")
	if reply.status == 200:
		_behind = false
		_adopt(0)


## Whether the cloud's save is an upload of this device's own whose reply never came.
## ponytail: only while it is still the newest; one another device has since built on asks at the next
## load. Telling those apart needs the server to keep an id an upload.
func _is_ours(cloud_revision: int, summary: Variant) -> bool:
	return cloud_revision == revision + 1 and summary is Dictionary \
			and int((summary as Dictionary).get("saved_at", 0)) in _sent


## This device's files grew from the cloud's revision `at`, and are to go up after it.
func _adopt(at: int) -> void:
	revision = at
	synced = ""
	_sent.clear()
	_save()


func _upload(saved: Dictionary) -> void:
	var unanswered := _sent.duplicate()
	var stamp: int = summary_of(saved.inventory).saved_at
	if stamp > 0 and stamp not in _sent:
		_sent.append(stamp)
		_save()
	var body := {"base_revision": revision, "inventory": saved.inventory, "map": saved.map,
			"history": Settings.share_stats}
	if Settings.share_stats:
		body.merge({"live": _live(), "device": _device()})
	var reply := await _call(HTTPClient.METHOD_PUT, "/save", body)
	match reply.status:
		200:
			revision = int(reply.data.get("revision", revision))
			synced = hash_of(saved)
			synced_at = Time.get_unix_time_from_system()
			_uploaded_ms = Time.get_ticks_msec()
			_behind = false
			_launch_hash = ""
			_sent.clear()
			_take_me(reply.data)
			_save()
		409:
			# Not a problem to show: the status line says it (`_behind`).
			problem = ""
			_sent.assign(unanswered)
			if _is_ours(int(reply.data.get("revision", 0)), reply.data.get("summary")):
				_adopt(int(reply.data.revision))
				await _upload(saved)
			else:
				_behind = true
				_save()


## Not signed in: the save's progress numbers for the balancing history, under this device's random id and
## no account, at most as often as an upload. Never a `problem` on the pages: the player asked for no cloud.
func _report(now: bool) -> void:
	if blocked or not enabled() or not Settings.share_stats or _syncing:
		return
	var saved := files()
	if saved.is_empty() or hash_of(saved) == _reported or (not now and _uploaded_ms >= 0
			and Time.get_ticks_msec() - _uploaded_ms < UPLOAD_EVERY * 1000.0):
		return
	_syncing = true
	var reply: Dictionary = await transport.call(HTTPClient.METHOD_POST, "/stats",
			{"device": _device(), "inventory": saved.inventory, "live": _live()}, "")
	_syncing = false
	if reply.status == 200:
		_reported = hash_of(saved)
		_uploaded_ms = Time.get_ticks_msec()


## The player's feedback (`FeedbackPrompt`): the topics tapped, each to the detail typed under it ("" for none), and
## the line at the foot, either may be empty; or, with `enjoying` ("yes" or "better"), the answer to "Are you enjoying
## the game?" alone. Under the account if signed in, with the build and the platform; with `Settings.share_stats` the
## device's id and all of `live` too. Returns the refusal to show, or "" once the server has it. Never `problem`, which
## is the cloud save's: this works signed out and while blocked.
func send_feedback(text: String, topics := {}, enjoying := "") -> String:
	if not enabled():
		return "Feedback cannot be sent from here"
	var numbers := _live()
	var body := {"text": text, "topics": topics, "live": numbers if Settings.share_stats
			else {"build": numbers.get("build", ""), "platform": numbers.get("platform", "")}}
	if not enjoying.is_empty():
		body.enjoying = enjoying
	if Settings.share_stats:
		body.device = _device()
	var reply: Dictionary = await transport.call(HTTPClient.METHOD_POST, "/feedback", body, token)
	if reply.status == 201:
		return ""
	return "The cloud cannot be reached" if reply.status == 0 \
			else str(reply.data.get("error", "The cloud said no (%d)" % reply.status))


func _live() -> Dictionary:
	if live.is_valid():
		_live_kept = live.call()
	return _live_kept


func _device() -> String:
	if device.is_empty():
		device = Crypto.new().generate_random_bytes(16).hex_encode()
		_save()
	return device


## `_fetch` with `loading` up around it. Returns whether the cloud's save is now this device's.
func _download() -> bool:
	loading = true
	var done := await _fetch()
	loading = false
	changed.emit()
	return done


## The cloud's save written over this device's files, and `replaced` for the main scene to reload. Not
## if the game stopped being calm while it came down.
func _fetch() -> bool:
	var reply := await _call(HTTPClient.METHOD_GET, "/save")
	if reply.status != 200 or not _calm():
		return false
	var saved := {"inventory": str(reply.data.get("inventory", "")), "map": str(reply.data.get("map", ""))}
	# Nothing is written that this build could not read back: a reply that is no save would empty the
	# files, and a save from a newer build replace one that plays with one the next start-up refuses.
	if not _reads(saved.inventory, Inventory.VERSION) \
			or not (saved.map.is_empty() or _reads(saved.map, MapSave.VERSION)):
		problem = "The cloud's save cannot be loaded by this version of the game"
		return false
	if not SafeFile.write(inventory_path, saved.inventory):
		return false
	if saved.map.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(map_path))
	elif not SafeFile.write(map_path, saved.map):
		return false
	revision = int(reply.data.get("revision", 0))
	synced = hash_of(saved)
	synced_at = Time.get_unix_time_from_system()
	_sent.clear()
	_owed = false
	_behind = false
	_save()
	replaced.emit()
	return true


## Whether `text` is a save file no newer than `newest`, the version this build writes.
static func _reads(text: String, newest: int) -> bool:
	var reader := JSON.new()
	return reader.parse(text) == OK and reader.data is Dictionary \
			and int((reader.data as Dictionary).get("version", 0)) <= newest


func _calm() -> bool:
	return calm.is_valid() and calm.call()


func _take_me(row: Variant) -> void:
	if not row is Dictionary:
		return
	for key: String in row:
		me[key] = row[key]
	player_name = str(me.get("name")) if me.get("name") != null else ""


## The anonymous leaderboard's token, if this device had one.
func _legacy_token() -> String:
	for legacy: String in LEGACY_PATHS:
		var saved := ConfigFile.new()
		if saved.load(legacy) == OK:
			return str(saved.get_value("account", "token", ""))
	return ""


func _forget() -> void:
	token = ""
	provider = ""
	player_name = ""
	revision = 0
	synced = ""
	synced_at = 0.0
	question = {}
	_behind = false
	_sent.clear()
	me = {}
	_save()
	changed.emit()


## One request, awaited: `{status, data}`, status 0 where nothing came back. Sets `problem` from the
## server's own sentence, and says so going in and coming out (`changed`), so a call that failed is on
## the pages at once. A 401 on a signed-in call is a session the server no longer knows (signed out or
## deleted elsewhere): this device forgets the account, and its files stay.
func _call(method: HTTPClient.Method, route: String, body: Variant = null, bearer: Variant = null) -> Dictionary:
	_out += 1
	problem = ""
	changed.emit()
	var reply: Dictionary = await transport.call(method, route, body, token if bearer == null else str(bearer))
	_out -= 1
	var status: int = reply.status
	if status == 0:
		problem = "The cloud cannot be reached"
	elif status >= 400:
		problem = str(reply.data.get("error", "The cloud said no (%d)" % status))
	if status == 401 and bearer == null and signed_in():
		_forget()
		problem = "You were signed out. Sign in again"
	changed.emit()
	return reply


## The request itself, over HTTP: what `transport` is anywhere but a test.
func _send(method: HTTPClient.Method, route: String, body: Variant, bearer: String) -> Dictionary:
	var headers := PackedStringArray(["Content-Type: application/json"])
	if not bearer.is_empty():
		headers.append("Authorization: Bearer " + bearer)
	if _at_once:
		return await _send_at_once(method, route, headers, "" if body == null else JSON.stringify(body))
	var request := HTTPRequest.new()
	request.timeout = TIMEOUT
	add_child(request)
	var status := 0
	var data := {}
	if request.request(url() + route, headers, method, "" if body == null else JSON.stringify(body)) == OK:
		var reply: Array = await request.request_completed
		if reply[0] == HTTPRequest.RESULT_SUCCESS:
			status = reply[1]
			data = _read(reply[3])
	request.queue_free()
	return {"status": status, "data": data}


## A request sent before this returns to the engine, for a game whose frames are about to stop: an
## `HTTPRequest` sends nothing until the next frame, and a paused phone or a hidden tab has none. Everywhere
## but the web the reply is waited for here too, the game standing still for `QUIT_TIMEOUT` at most; the web
## cannot wait, so there the request is on its way and the reply is read once frames come again.
func _send_at_once(method: HTTPClient.Method, route: String, headers: PackedStringArray,
		body: String) -> Dictionary:
	var web := OS.has_feature("web")
	var client := HTTPClient.new()
	var address := url()
	var port := address.get_slice(":", address.get_slice_count(":") - 1)
	if port.is_valid_int():
		address = address.trim_suffix(":" + port)
	if client.connect_to_host(address, int(port) if port.is_valid_int() else -1) != OK:
		return {"status": 0, "data": {}}
	var until := Time.get_ticks_msec() + int(QUIT_TIMEOUT * 1000.0)
	var frames := 0
	var asked_for := false
	var status := 0
	var read := PackedByteArray()
	while frames < QUIT_FRAMES if web else Time.get_ticks_msec() < until:
		client.poll()
		match client.get_status():
			HTTPClient.STATUS_RESOLVING, HTTPClient.STATUS_CONNECTING, HTTPClient.STATUS_REQUESTING:
				pass
			HTTPClient.STATUS_CONNECTED when not asked_for:
				if client.request(method, route, headers, body) != OK:
					break
				asked_for = true
			HTTPClient.STATUS_BODY:
				status = client.get_response_code()
				read.append_array(client.read_response_body_chunk())
			# The reply read to its end, or a connection that failed.
			_:
				break
		if not web:
			OS.delay_msec(5)
		elif asked_for:
			frames += 1
			await get_tree().process_frame
	return {"status": status, "data": _read(read)}


static func _read(reply: PackedByteArray) -> Dictionary:
	var reader := JSON.new()
	return reader.data if reader.parse(reply.get_string_from_utf8()) == OK and reader.data is Dictionary else {}


func _save() -> void:
	if path.is_empty():
		return
	var saved := ConfigFile.new()
	saved.set_value("account", "token", token)
	saved.set_value("account", "provider", provider)
	saved.set_value("account", "name", player_name)
	saved.set_value("sync", "revision", revision)
	saved.set_value("sync", "hash", synced)
	saved.set_value("sync", "at", synced_at)
	saved.set_value("sync", "sent", _sent)
	saved.set_value("stats", "device", device)
	SafeFile.write(path, saved.encode_to_text())
