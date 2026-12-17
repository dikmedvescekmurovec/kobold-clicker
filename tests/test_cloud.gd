extends "res://tests/harness.gd"
## The game's side of the cloud: what `Cloud` decides without calling anyone, its account file, the
## question it raises, and a sync played against scripted replies (`Cloud.transport`).

const ACCOUNT := "user://test_cloud.cfg"
## The two files a scripted cloud keeps in step, never the player's own.
const INVENTORY := "user://test_cloud_inventory.json"
const MAP := "user://test_cloud_map.json"
const METHODS := {HTTPClient.METHOD_GET: "GET", HTTPClient.METHOD_PUT: "PUT", HTTPClient.METHOD_POST: "POST",
		HTTPClient.METHOD_DELETE: "DELETE"}


func _run() -> void:
	_check(_test_decide() == true, "decide tests ran to the end")
	_check(_test_summary() == true, "summary tests ran to the end")
	_check(_test_score() == true, "score tests ran to the end")
	_check(_test_account() == true, "account tests ran to the end")
	_check(_test_off() == true, "off tests ran to the end")
	_check(await _test_question() == true, "question tests ran to the end")
	_check(await _test_a_first_save_goes_up() == true, "first save tests ran to the end")
	_check(await _test_a_session_gone_forgets_the_account() == true, "signed out tests ran to the end")
	_check(await _test_a_409_is_said_unless_it_is_a_save() == true, "conflict tests ran to the end")
	_check(await _test_a_failed_call_is_on_the_pages_at_once() == true, "failed call tests ran to the end")
	_check(await _test_a_download_is_read_before_it_is_written() == true, "download tests ran to the end")
	_check(await _test_a_blocked_cloud_moves_nothing() == true, "blocked tests ran to the end")
	_check(await _test_the_launch_hash_waits_for_calm() == true, "launch hash tests ran to the end")
	_check(await _test_an_answer_is_a_sync_of_its_own() == true, "answer tests ran to the end")
	_check(await _test_the_cloud_is_checked_once_a_load() == true, "load check tests ran to the end")
	_check(_test_the_clocks_are_no_change() == true, "clock tests ran to the end")
	_check(await _test_an_upload_whose_reply_was_lost() == true, "lost reply tests ran to the end")
	_check(await _test_leaving_holds_off_a_sync() == true, "leaving tests ran to the end")
	_check(await _test_a_load_offline() == true, "offline tests ran to the end")
	_check(await _test_load_cloud() == true, "load cloud tests ran to the end")
	_check(await _test_send_at_once() == true, "send at once tests ran to the end")
	_check(await _test_a_held_download_is_the_ticks_to_finish() == true, "held download tests ran to the end")
	_check(await _test_play_is_reported_for_balancing() == true, "balancing report tests ran to the end")
	_check(await _test_feedback_is_sent() == true, "feedback tests ran to the end")
	_check(await _test_the_feedback_popup() == true, "feedback popup tests ran to the end")
	for path: String in [ACCOUNT, INVENTORY, MAP]:
		SafeFile.remove(path)
	_report("cloud")


func _test_decide() -> bool:
	_check(Cloud.decide(false, false) == Cloud.Action.NONE, "nothing moved, nothing to do")
	_check(Cloud.decide(true, false) == Cloud.Action.UPLOAD, "this device moved on: it goes up")
	_check(Cloud.decide(false, true) == Cloud.Action.DOWNLOAD, "the cloud moved on: it comes down")
	_check(Cloud.decide(true, true) == Cloud.Action.ASK, "both moved on: the player is asked")
	return true


func _test_summary() -> bool:
	var text := JSON.stringify({"level": 12, "play_seconds": 3725.6, "saved_at": 1790000000.5,
			"dungeon_floors": 44, "items": []})
	_check(Cloud.summary_of(text) == {"level": 12, "play_seconds": 3725, "saved_at": 1790000000,
			"dungeon_floors": 44}, "a save's summary is read off its inventory file (%s)" % Cloud.summary_of(text))
	_check(Cloud.summary_of("not json").level == 0, "and a file that is not a save reads as nothing")
	var files := {"inventory": text, "map": "{}"}
	_check(Cloud.hash_of(files) == Cloud.hash_of(files.duplicate()) and Cloud.hash_of(files)
			!= Cloud.hash_of({"inventory": text, "map": "{ }"}), "the hash follows both files, byte for byte")
	_check(CloudQuestion.played(3725) == "1h 2m" and CloudQuestion.played(125) == "2m 5s",
			"time played reads as hours once there are any")
	_check(CloudQuestion.when(0) == "Never", "a save never made says so")
	return true


func _test_score() -> bool:
	_check(Cloud.depth_and_floor(44) == Vector2i(3, 14) and Cloud.depth_and_floor(45) == Vector2i(4, 0)
			and Cloud.depth_and_floor(5) == Vector2i(1, 5), "a score is the depth and the floors of it beaten")
	_check(Cloud.score_text(44) == "Depth 3, floor 14", "and says so in words, not as a decimal")
	return true


func _test_account() -> bool:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ACCOUNT))
	var cloud := Cloud.new(ACCOUNT)
	_check(cloud.token.is_empty() and cloud.revision == 0, "a device with no account file has none")
	cloud.token = "t"
	cloud.provider = "discord"
	cloud.player_name = "Kobold"
	cloud.revision = 7
	cloud.synced = "abc"
	cloud.synced_at = 12.5
	cloud._save()
	var again := Cloud.new(ACCOUNT)
	_check([again.token, again.provider, again.player_name, again.revision, again.synced, again.synced_at]
			== ["t", "discord", "Kobold", 7, "abc", 12.5], "the account and where the sync stood come back")
	again._forget()
	_check(Cloud.new(ACCOUNT).token.is_empty() and Cloud.new(ACCOUNT).revision == 0,
			"forgetting the account forgets where the sync stood too")
	cloud.free()
	again.free()
	return true


func _test_off() -> bool:
	var off := Cloud.new()
	_check(not off.enabled() and not off.signed_in(), "a cloud with no account file is off")
	off.token = "t"
	_check(not off.signed_in(), "and stays off whatever it holds")
	off.free()
	return true


func _test_question() -> bool:
	var summary := {"level": 3, "play_seconds": 60, "saved_at": 1790000000, "dungeon_floors": 20}
	var answers: Array = []
	var question := CloudQuestion.new({"local": summary, "cloud": {}}, 1.0)
	question.answered.connect(func(keep_cloud: bool) -> void: answers.append(keep_cloud))
	root.add_child(question)
	await process_frame
	var buttons := question.find_children("*", "Button", true, false)
	var faces := buttons.map(func(made: Button) -> String: return made.text)
	_check(faces == ["Keep this device's", "Keep the cloud's"], "two saves ask with two answers %s" % [faces])
	var labels := question.find_children("*", "Label", true, false).map(func(made: Label) -> String: return made.text)
	_check("Unknown" in labels and "Depth 2, floor 5" in labels, "each side shows what is known of it")
	(buttons[0] as Button).pressed.emit()
	(buttons[1] as Button).pressed.emit()
	question.queue_free()
	_check(answers == [false, true], "the left keeps this device's and the right the cloud's (%s)" % [answers])
	return true


## A signed-in cloud over the two scratch files, calm, answering from `replies` ("GET /me" ->
## `{status, data}`; anything else cannot be reached) and keeping every request in `sent` as
## `[route, body]`, the route with its method.
func _scripted(replies: Dictionary, sent: Array) -> Cloud:
	var cloud := Cloud.new(ACCOUNT)
	cloud.token = "t"
	cloud.revision = 0
	cloud.synced = ""
	cloud.inventory_path = INVENTORY
	cloud.map_path = MAP
	cloud.calm = func() -> bool: return true
	cloud.transport = func(method: int, route: String, body: Variant, _bearer: String) -> Dictionary:
		var asked := "%s %s" % [METHODS[method], route]
		sent.append([asked, body])
		return replies.get(asked, {"status": 0, "data": {}})
	return cloud


## The two scratch files as a device holds them: an inventory at `level`, last written at `saved_at`, and a map.
func _write_saves(level: int, saved_at := 0) -> void:
	for file: Array in [[INVENTORY, JSON.stringify({"version": 1, "level": level, "saved_at": saved_at})], [MAP, "{}"]]:
		var out := FileAccess.open(file[0], FileAccess.WRITE)
		out.store_string(file[1])
		out.close()


func _routes(sent: Array) -> Array:
	return sent.map(func(call: Array) -> String: return call[0])


## A cloud that holds nothing takes this device's save as its first, whatever this device thought it
## had grown from.
func _test_a_first_save_goes_up() -> bool:
	_write_saves(3)
	var sent: Array = []
	var cloud := _scripted({"GET /me": {"status": 200, "data": {"name": "Kobold", "save": null}},
			"PUT /save": {"status": 200, "data": {"revision": 1}}}, sent)
	cloud.revision = 4
	cloud.synced = "of another account"
	await cloud.sync()
	_check(_routes(sent) == ["GET /me", "PUT /save"] and sent[1][1].base_revision == 0,
			"a cloud with no save is sent this device's, as its first (%s)" % [_routes(sent)])
	_check(cloud.revision == 1 and cloud.synced == Cloud.hash_of(cloud.files()) and cloud.player_name == "Kobold",
			"and the device stands at that revision")
	cloud.free()
	return true


func _test_a_session_gone_forgets_the_account() -> bool:
	_write_saves(3)
	var sent: Array = []
	var cloud := _scripted({"GET /me": {"status": 401, "data": {"error": "Sign in first"}}}, sent)
	cloud.revision = 2
	await cloud.sync()
	_check(cloud.token.is_empty() and cloud.revision == 0 and not cloud.signed_in(),
			"a session the server no longer knows signs this device out")
	_check(cloud.problem == "You were signed out. Sign in again", "and says so (%s)" % cloud.problem)
	_check(_routes(sent) == ["GET /me"] and FileAccess.file_exists(INVENTORY), "with its files left alone")
	cloud.free()
	return true


## The beta's balancing history: not signed in, a sync reports the save under this device's id, once for a save
## that has not moved; signed in, the upload carries the id and `live`; with sharing off, neither (the user's,
## 2026-12-15).
func _test_play_is_reported_for_balancing() -> bool:
	_write_saves(3)
	var sent: Array = []
	var cloud := _scripted({"POST /stats": {"status": 200, "data": {"kept": true}},
			"PUT /save": {"status": 200, "data": {"revision": 1}}}, sent)
	cloud.token = ""
	cloud.live = func() -> Dictionary: return {"build": "v9"}
	await cloud.sync(true)
	await cloud.sync(true)
	_check(_routes(sent) == ["POST /stats"], "a sync not signed in reports, once a save (%s)" % [_routes(sent)])
	var report: Dictionary = sent[0][1]
	_check(report.device.length() == 32 and report.device == cloud.device and report.live == {"build": "v9"}
			and report.inventory == cloud.files().inventory, "with the save, the live numbers and the device's id")
	_check(cloud.problem.is_empty(), "and never a problem on the pages")
	sent.clear()
	_write_saves(4)
	Settings.share_stats = false
	await cloud.sync(true)
	_check(sent.is_empty(), "sharing off reports nothing")
	cloud.token = "t"
	cloud._owed = false
	await cloud.sync(true)
	_check(_routes(sent) == ["PUT /save"] and sent[0][1].history == false and not sent[0][1].has("device"),
			"and an upload asks for no history (%s)" % [sent])
	Settings.share_stats = true
	sent.clear()
	_write_saves(5)
	await cloud.sync(true)
	_check(sent[0][1].history == true and sent[0][1].device == cloud.device and sent[0][1].live == {"build": "v9"},
			"with sharing on an upload carries the device and the live numbers")
	cloud.free()
	return true


## Feedback goes signed out too, with only the build and platform unless the player shares play statistics.
func _test_feedback_is_sent() -> bool:
	var sent: Array = []
	var cloud := _scripted({"POST /feedback": {"status": 201, "data": {"sent": true}}}, sent)
	cloud.token = ""
	cloud.live = func() -> Dictionary: return {"build": "v9", "platform": "Web", "per_second": 5}
	_check(await cloud.send_feedback("More bosses", {"Bugs": "the map"}) == "", "a message the server keeps is no refusal")
	_check(sent[0][1] == {"text": "More bosses", "topics": {"Bugs": "the map"}, "device": cloud.device,
			"live": {"build": "v9", "platform": "Web", "per_second": 5}}, "with the numbers and device (%s)" % [sent])
	Settings.share_stats = false
	await cloud.send_feedback("Quiet")
	Settings.share_stats = true
	_check(sent[1][1] == {"text": "Quiet", "topics": {}, "live": {"build": "v9", "platform": "Web"}},
			"sharing off sends only the build and platform (%s)" % [sent[1]])
	await cloud.send_feedback("", {}, "yes")
	_check(sent[2][1].enjoying == "yes" and sent[2][1].text == "", "an answer to the question goes alone")
	cloud.transport = func(_method: int, _route: String, _body: Variant, _bearer: String) -> Dictionary:
		return {"status": 429, "data": {"error": "Too many messages"}}
	_check(await cloud.send_feedback("Again") == "Too many messages", "the server's refusal is said")
	cloud.transport = func(_method: int, _route: String, _body: Variant, _bearer: String) -> Dictionary:
		return {"status": 0, "data": {}}
	_check(await cloud.send_feedback("Offline") == "The cloud cannot be reached", "and no answer at all")
	_check(cloud.problem.is_empty(), "never a problem on the cloud's pages")
	cloud.free()
	var off := Cloud.new()
	_check(not (await off.send_feedback("Nowhere")).is_empty(), "a cloud that is off sends nothing")
	off.free()
	return true


## A tap alone may be sent, and opens a line under its topic; Send greys everything until the reply; a refusal keeps
## it all, a send thanks; Cancel keeps a draft for the run.
func _test_the_feedback_popup() -> bool:
	var sent: Array = []
	var cloud := _scripted({}, sent)
	var answer: Array = [{"status": 0, "data": {}}]
	cloud.transport = func(_method: int, _route: String, body: Variant, _bearer: String) -> Dictionary:
		sent.append(body)
		await process_frame
		return answer[0]
	FeedbackPrompt.draft = {"topics": {}, "text": ""}
	var prompt := FeedbackPrompt.new(cloud, 1.0)
	root.add_child(prompt)
	_check(prompt._go.disabled and not prompt._details.any(func(detail: LineEdit) -> bool: return detail.visible),
			"Send is grey with nothing tapped or typed, and no topic's line is open")
	prompt._topics[0].pressed.emit()
	_check(not prompt._go.disabled and prompt._topics[0].theme_type_variation == "SmallGoButton"
			and prompt._details[0].visible and not prompt._details[1].visible,
			"a tap is enough: the topic turns green and its own line opens under it")
	prompt._topics[1].pressed.emit()
	prompt._topics[1].pressed.emit()
	_check(not prompt._details[1].visible and prompt.picked().size() == 1, "a second tap closes it again")
	prompt._details[0].text = " the ice wall "
	prompt._field.text = "  Love the kobold  "
	prompt._go.pressed.emit()
	_check(prompt._go.disabled and prompt._cancel_button.disabled and prompt._topics[1].disabled,
			"everything waits on the reply")
	await process_frame
	await process_frame
	_check(sent.size() == 1 and sent[0].text == "Love the kobold"
			and sent[0].topics == {FeedbackPrompt.TOPICS[0]: "the ice wall"},
			"the topics with their lines and the line at the foot go, trimmed (%s)" % [sent])
	_check(prompt._refusal.visible and prompt._refusal.text == "The cloud cannot be reached"
			and prompt._field.text == "  Love the kobold  " and prompt.picked().has(FeedbackPrompt.TOPICS[0])
			and not prompt._go.disabled, "a refusal keeps it all")
	answer[0] = {"status": 201, "data": {"sent": true}}
	prompt._go.pressed.emit()
	await process_frame
	await process_frame
	_check(prompt._field == null and _labels(prompt).has(FeedbackPrompt.THANKS), "a send is thanked")
	_check(FeedbackPrompt.draft == {"topics": {}, "text": ""}, "and leaves no draft")
	prompt.free()
	prompt = FeedbackPrompt.new(cloud, 1.0)
	root.add_child(prompt)
	prompt._topics[5].pressed.emit()
	prompt._details[5].text = "crash"
	prompt._field.text = "Half a thought"
	prompt._cancel_button.pressed.emit()
	_check(FeedbackPrompt.draft == {"topics": {FeedbackPrompt.TOPICS[5]: "crash"}, "text": "Half a thought"},
			"Cancel keeps a draft for the run (%s)" % [FeedbackPrompt.draft])
	prompt.free()
	prompt = FeedbackPrompt.new(cloud, 1.0)
	root.add_child(prompt)
	_check(prompt._field.text == "Half a thought" and prompt.picked() == {FeedbackPrompt.TOPICS[5]: "crash"}
			and prompt._details[5].visible, "which the next popup opens on, its topic's line open")
	prompt.free()
	FeedbackPrompt.draft = {"topics": {}, "text": ""}
	cloud.free()
	return true


func _labels(holder: Node) -> Array:
	return holder.find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text)


## A name that is taken is a 409 the player must be told; a save another device beat is one they need not.
func _test_a_409_is_said_unless_it_is_a_save() -> bool:
	_write_saves(3)
	var sent: Array = []
	var cloud := _scripted({"PUT /me/name": {"status": 409, "data": {"error": "That name is taken"}},
			"GET /me": {"status": 200, "data": {"save": {"revision": 2, "summary": {}}}},
			"PUT /save": {"status": 409, "data": {"error": "The cloud has a newer save", "revision": 3}}}, sent)
	await cloud.choose_name("Gollux")
	_check(cloud.problem == "That name is taken" and cloud.player_name.is_empty(),
			"a name that is taken says so (%s)" % cloud.problem)
	cloud.revision = 2
	cloud.synced = "as it was"
	await cloud.sync()
	_check(_routes(sent).slice(1) == ["GET /me", "PUT /save"] and cloud.problem.is_empty(),
			"a save another device beat to the cloud is no problem to show (%s)" % cloud.problem)
	_check(cloud.revision == 2 and cloud.synced == "as it was", "and the next load still has it to ask about")
	cloud.free()
	return true


## The pages hear of a call as it comes back, not only as it goes out.
func _test_a_failed_call_is_on_the_pages_at_once() -> bool:
	var sent: Array = []
	var cloud := _scripted({}, sent)
	var heard: Array = []
	cloud.changed.connect(func() -> void: heard.append([cloud.busy(), cloud.problem]))
	await cloud.delete_account()
	_check(_routes(sent) == ["DELETE /me"] and cloud.signed_in(),
			"an account the server could not be asked to delete stays")
	_check(not heard.is_empty() and heard[-1] == [false, "The cloud cannot be reached"],
			"and the pages are told the call is back, and why it failed (%s)" % [heard])
	cloud.free()
	return true


## Whatever a 200 carried is not written until it reads as a save this build can load.
func _test_a_download_is_read_before_it_is_written() -> bool:
	_write_saves(3)
	var sent: Array = []
	var replies := {"GET /me": {"status": 200, "data": {"save": {"revision": 5, "summary": {}}}}}
	var cloud := _scripted(replies, sent)
	cloud.revision = 2
	cloud.synced = Cloud.hash_of(cloud.files())
	var replaced: Array = []
	cloud.replaced.connect(func() -> void: replaced.append(true))
	var held := Cloud.hash_of(cloud.files())
	var newer := JSON.stringify({"version": Inventory.VERSION + 1, "level": 9})
	for carried: Dictionary in [{}, {"revision": 5, "inventory": "<html>", "map": ""},
			{"revision": 5, "inventory": newer, "map": ""},
			{"revision": 5, "inventory": JSON.stringify({"version": 1}), "map": "not a map"}]:
		replies["GET /save"] = {"status": 200, "data": carried}
		cloud._owed = true
		await cloud.sync()
		_check(Cloud.hash_of(cloud.files()) == held and cloud.revision == 2 and replaced.is_empty(),
				"a reply that is no save this build reads is not written (%s)" % [carried])
		_check(not cloud.problem.is_empty(), "and the pages say the cloud's save cannot be loaded")
	replies["GET /save"] = {"status": 200, "data": {"revision": 5,
			"inventory": JSON.stringify({"version": 1, "level": 9}), "map": ""}}
	cloud._owed = true
	await cloud.sync()
	_check(replaced.size() == 1 and cloud.revision == 5 and Cloud.summary_of(cloud.files().inventory).level == 9
			and not FileAccess.file_exists(MAP), "one that reads comes down, a save with no map taking the map away")
	cloud.free()
	return true


## Over a save the main scene refused, nothing goes up and nothing comes down.
func _test_a_blocked_cloud_moves_nothing() -> bool:
	_write_saves(3)
	var sent: Array = []
	var cloud := _scripted({"GET /me": {"status": 200, "data": {"save": null}}}, sent)
	cloud.blocked = true
	await cloud.sync(true)
	await cloud.push()
	_check(sent.is_empty(), "a blocked cloud calls nobody (%s)" % [_routes(sent)])
	cloud.blocked = false
	await cloud.push()
	_check(_routes(sent) == ["PUT /save"], "and unblocked, the way out uploads")
	cloud.free()
	return true


## A change of device is a download, not a question, even when the start-up stood a camp up before its
## first sync: the launch's hash is not spent on a sync that could not act.
func _test_the_launch_hash_waits_for_calm() -> bool:
	_write_saves(3)
	var sent: Array = []
	var cloud := _scripted({"GET /me": {"status": 200, "data": {"save": {"revision": 3, "summary": {}}}},
			"GET /save": {"status": 200, "data": {"revision": 3,
				"inventory": JSON.stringify({"version": 1, "level": 9}), "map": ""}}}, sent)
	cloud.revision = 2
	cloud.synced = Cloud.hash_of(cloud.files())
	var calm := [false]
	cloud.calm = func() -> bool: return calm[0]
	cloud.launched()
	# The start-up's own writes: the map, a camp's pay.
	_write_saves(4)
	await cloud.sync(true)
	_check(sent.is_empty() and cloud.question.is_empty(), "under a camp the first sync waits (%s)" % [_routes(sent)])
	calm[0] = true
	await cloud.sync(true)
	_check(_routes(sent) == ["GET /me", "GET /save"] and cloud.question.is_empty() and cloud.revision == 3,
			"and once the camp is struck the other device's save comes down, unasked (%s)" % [_routes(sent)])
	# Played since the start-up, the same launch is judged by that play: both sides moved on.
	_write_saves(3)
	cloud.revision = 2
	cloud.synced = Cloud.hash_of(cloud.files())
	cloud.launched()
	cloud._owed = true
	cloud._settled = "as the start-up left it"
	cloud._reached = true
	sent.clear()
	_write_saves(5)
	await cloud.sync(true)
	_check(_routes(sent) == ["GET /me"] and not cloud.question.is_empty(), "play is never written over unasked")
	cloud.free()
	return true


## A tick in the middle of an answer waits for it rather than asking again.
func _test_an_answer_is_a_sync_of_its_own() -> bool:
	_write_saves(3)
	var sent: Array = []
	var cloud := _scripted({}, sent)
	cloud.revision = 2
	var based: Array = []
	cloud.transport = func(_method: int, route: String, body: Variant, _bearer: String) -> Dictionary:
		sent.append(route)
		based.append(body.base_revision if body is Dictionary else -1)
		if route == "/save":
			await process_frame
			return {"status": 200, "data": {"revision": 7}}
		return {"status": 200, "data": {"save": {"revision": 6, "summary": {}}}}
	cloud.question = {"local": {}, "cloud": {}, "revision": 6}
	cloud._owed = false
	cloud._behind = true
	var heard: Array = []
	cloud.changed.connect(func() -> void: heard.append(cloud.busy()))
	cloud.keep_device()
	await cloud.sync()
	_check(sent == ["/save"] and cloud.question.is_empty(),
			"a tick while the answer is going up asks nothing (%s)" % [sent])
	for i in 3:
		await process_frame
	_check(cloud.revision == 7 and cloud.synced == Cloud.hash_of(cloud.files()), "the answer lands")
	_check(not heard.is_empty() and heard[-1] == false, "and the pages are told when it has")
	_check(based == [6], "grown from the save it stands in for (%s)" % [based])
	cloud.free()
	return true


## The cloud is read as the game loads and never again in the run: a tick uploads a changed save when due,
## and an upload another device beat stops the uploads and asks nothing (the user's, 2026-12-14).
func _test_the_cloud_is_checked_once_a_load() -> bool:
	_write_saves(3)
	var sent: Array = []
	var replies := {"GET /me": {"status": 200, "data": {"save": {"revision": 2, "summary": {}}}},
			"PUT /save": {"status": 200, "data": {"revision": 3}}}
	var cloud := _scripted(replies, sent)
	cloud.revision = 2
	cloud.synced = Cloud.hash_of(cloud.files())
	await cloud.sync(true)
	_check(_routes(sent) == ["GET /me"], "the load reads the cloud (%s)" % [_routes(sent)])
	sent.clear()
	await cloud.sync(true)
	_check(sent.is_empty(), "and over an unchanged save nothing calls again (%s)" % [_routes(sent)])
	_write_saves(4)
	await cloud.sync()
	_check(_routes(sent) == ["PUT /save"] and cloud.revision == 3, "a changed one goes up (%s)" % [_routes(sent)])
	_write_saves(5)
	sent.clear()
	await cloud.sync()
	_check(sent.is_empty(), "and the next change waits for UPLOAD_EVERY (%s)" % [_routes(sent)])
	replies["PUT /save"] = {"status": 409, "data": {"error": "The cloud has a newer save", "revision": 4}}
	await cloud.sync(true)
	_check(_routes(sent) == ["PUT /save"] and cloud.question.is_empty(),
			"an upload another device beat asks nothing (%s)" % [_routes(sent)])
	_check(cloud.status_text() == "The cloud has a newer save", "the settings say so (%s)" % cloud.status_text())
	sent.clear()
	await cloud.sync(true)
	await cloud.push()
	_check(sent.is_empty(), "and nothing more goes up in this run (%s)" % [_routes(sent)])
	cloud.free()
	return true


## A save written again with nothing played -- a web tab looked away from -- is the same save, also in
## the file the game really writes; and an account file kept the old way still reads as in step.
func _test_the_clocks_are_no_change() -> bool:
	var hero := Inventory.new()
	var hashes: Array = []
	for at in 2:
		hero.play_seconds = 100.0 + at
		InventorySave.write(hero, INVENTORY, 1790000000.0 + at)
		hashes.append(Cloud.hash_of({"inventory": FileAccess.get_file_as_string(INVENTORY), "map": "{}"}))
	_check(hashes[0] == hashes[1], "two clocks are no change")
	hero.gold += 1.0
	InventorySave.write(hero, INVENTORY, 1790000002.0)
	_check(Cloud.hash_of({"inventory": FileAccess.get_file_as_string(INVENTORY), "map": "{}"}) != hashes[0],
			"and a gold piece is")
	var cloud := _scripted({}, [])
	cloud.synced = Cloud._whole_hash(cloud.files())
	cloud.launched()
	_check(cloud.synced == Cloud.hash_of(cloud.files()), "a hash from before the clocks were left out is carried over")
	cloud.free()
	return true


## An upload that landed with its reply lost is this device's own save, not another's: neither the next
## upload nor the next start of the game takes it for a conflict.
func _test_an_upload_whose_reply_was_lost() -> bool:
	var landed := {"revision": 3, "summary": {"level": 4, "saved_at": 1790000004}}
	for restarted: bool in [false, true]:
		_write_saves(4, 1790000004)
		var sent: Array = []
		var replies := {"GET /me": {"status": 200, "data": {"save": landed}}}
		var cloud := _scripted(replies, sent)
		cloud.revision = 2
		cloud.synced = "as it was"
		cloud._owed = false
		await cloud.push()
		_check(_routes(sent) == ["PUT /save"] and cloud.revision == 2, "the reply is lost")
		if restarted:
			cloud.free()
			cloud = _scripted(replies, sent)
			_check(cloud._sent == [1790000004], "what was sent outlives the app (%s)" % [cloud._sent])
			cloud.revision = 2
			cloud.synced = "as it was"
		_write_saves(5, 1790000005)
		# A server that takes only what grew from its newest, 3.
		var scripted := cloud.transport
		cloud.transport = func(method: int, route: String, body: Variant, bearer: String) -> Dictionary:
			await scripted.call(method, route, body, bearer)
			if method == HTTPClient.METHOD_GET:
				return replies["GET /me"]
			return {"status": 200, "data": {"revision": 4}} if body.base_revision == 3 \
					else {"status": 409, "data": landed}
		await cloud.sync(true)
		_check(cloud.question.is_empty() and not cloud._behind and cloud.revision == 4
				and cloud.synced == Cloud.hash_of(cloud.files()) and cloud._sent.is_empty(),
				"its own upload is built on, unasked (restarted %s, %s)" % [restarted, _routes(sent)])
		cloud.free()
	# The same revision from another device is a conflict as ever.
	_write_saves(5, 1790000005)
	var other := _scripted({"GET /me": {"status": 200, "data": {"save": {"revision": 3,
			"summary": {"saved_at": 1790000009}}}}}, [])
	other.revision = 2
	other._sent = [1790000004]
	await other.sync(true)
	_check(not other.question.is_empty(), "and another device's is still asked about")
	other.free()
	return true


## The upload on the way out is a sync like any other: coming back in the middle of it reads nothing.
func _test_leaving_holds_off_a_sync() -> bool:
	_write_saves(3)
	var sent: Array = []
	var cloud := _scripted({}, sent)
	cloud.revision = 2
	cloud.transport = func(_method: int, route: String, _body: Variant, _bearer: String) -> Dictionary:
		sent.append(route)
		await process_frame
		return {"status": 200, "data": {"revision": 3}}
	cloud.push()
	await cloud.sync(true)
	_check(sent == ["/save"], "a sync waits for the upload that is out (%s)" % [sent])
	for i in 3:
		await process_frame
	_check(cloud.revision == 3 and not cloud._syncing and not cloud._at_once, "which lands")
	cloud.free()
	return true


## A game started offline is checked when the server is first reached, as the save it launched on; but not
## once it has been played, when a question would come out of nowhere.
func _test_a_load_offline() -> bool:
	for played: bool in [false, true]:
		_write_saves(3)
		var sent: Array = []
		var replies := {}
		var cloud := _scripted(replies, sent)
		cloud.revision = 2
		cloud.synced = Cloud.hash_of(cloud.files())
		cloud.launched()
		_write_saves(4)
		await cloud.sync(true)
		replies["GET /me"] = {"status": 200, "data": {"save": {"revision": 3, "summary": {}}}}
		replies["GET /save"] = {"status": 200, "data": {"revision": 3,
				"inventory": JSON.stringify({"version": 1, "level": 9}), "map": ""}}
		if played:
			_write_saves(5)
		await cloud.sync()
		await cloud.sync()
		_check(cloud.question.is_empty(), "nothing is asked (played %s)" % played)
		_check(_routes(sent) == (["GET /me", "PUT /save"] if played else ["GET /me", "GET /me", "GET /save"]),
				"played %s: %s" % [played, _routes(sent)])
		cloud.free()
	return true


## The settings' button: the cloud's save over this device's whatever either holds, never in a fight, with
## `loading` up from the call to the reload.
func _test_load_cloud() -> bool:
	_write_saves(8)
	var sent: Array = []
	var cloud := _scripted({"GET /save": {"status": 200, "data": {"revision": 4,
			"inventory": JSON.stringify({"version": 1, "level": 6}), "map": "{}"}}}, sent)
	cloud._owed = false
	cloud._behind = true
	var calm := [false]
	cloud.calm = func() -> bool: return calm[0]
	await cloud.load_cloud()
	_check(sent.is_empty() and not cloud.problem.is_empty(), "not in a fight, and it says so")
	calm[0] = true
	var seen: Array = []
	cloud.changed.connect(func() -> void: seen.append(cloud.loading))
	cloud.replaced.connect(func() -> void: seen.append("replaced"))
	await cloud.load_cloud()
	_check(_routes(sent) == ["GET /save"] and Cloud.summary_of(cloud.files().inventory).level == 6
			and cloud.revision == 4 and not cloud._behind, "the cloud's save is this device's")
	_check(seen[0] == true and seen[seen.find("replaced") - 1] == true and seen[-1] == false,
			"loading until it is applied (%s)" % [seen])
	cloud.free()
	return true


## The request that cannot wait for a frame, against a server that answers in this process: sent, read and
## back with none drawn; and one nobody answers gives up.
func _test_send_at_once() -> bool:
	var server := TCPServer.new()
	_check(server.listen(0, "127.0.0.1") == OK, "a server to answer")
	var heard: Array = []
	var answering := Thread.new()
	answering.start(func() -> String:
		var until := Time.get_ticks_msec() + 5000
		while not server.is_connection_available() and Time.get_ticks_msec() < until:
			OS.delay_msec(5)
		var peer := server.take_connection()
		if peer == null:
			return ""
		var text := ""
		while not text.ends_with("{\"a\":1}") and Time.get_ticks_msec() < until:
			peer.poll()
			text += peer.get_utf8_string(peer.get_available_bytes()) if peer.get_available_bytes() > 0 else ""
			OS.delay_msec(5)
		var reply := "{\"revision\":7}"
		peer.put_data(("HTTP/1.1 200 OK\r\nContent-Length: %d\r\n\r\n%s" % [reply.length(), reply]).to_utf8_buffer())
		OS.delay_msec(100)
		return text)
	OS.set_environment("LEADERBOARD_URL", "http://127.0.0.1:%d" % server.get_local_port())
	var cloud := Cloud.new(ACCOUNT)
	root.add_child(cloud)
	cloud._at_once = true
	var frame := Engine.get_process_frames()
	var reply: Dictionary = await cloud._send(HTTPClient.METHOD_PUT, "/save", {"a": 1}, "secret")
	_check(Engine.get_process_frames() == frame, "no frame went by")
	heard.append(answering.wait_to_finish())
	_check(reply.status == 200 and int(reply.data.get("revision", 0)) == 7, "the reply is read (%s)" % [reply])
	_check("PUT /save HTTP/1.1" in heard[0] and "Authorization: Bearer secret" in heard[0], "the request is whole")
	server.stop()
	reply = await cloud._send(HTTPClient.METHOD_PUT, "/save", {"a": 1}, "secret")
	_check(reply.status == 0, "and nobody there is no reply (%s)" % [reply])
	OS.unset_environment("LEADERBOARD_URL")
	cloud.free()
	return true


## A newer save found mid-fight waits for calm, and the tick keeps syncing until it is down.
func _test_a_held_download_is_the_ticks_to_finish() -> bool:
	_write_saves(3)
	var sent: Array = []
	var cloud := _scripted({"GET /me": {"status": 200, "data": {"save": {"revision": 3, "summary": {}}}},
			"GET /save": {"status": 200, "data": {"revision": 3,
				"inventory": JSON.stringify({"version": 1, "level": 9}), "map": ""}}}, sent)
	cloud.revision = 2
	cloud.synced = Cloud.hash_of(cloud.files())
	var calm := [false]
	cloud.calm = func() -> bool: return calm[0]
	await cloud.sync(true)
	_check(_routes(sent) == ["GET /me"] and cloud.revision == 2, "mid-fight the newer save waits")
	calm[0] = true
	await cloud.sync()
	_check(_routes(sent) == ["GET /me", "GET /me", "GET /save"] and cloud.revision == 3,
			"and the next calm tick brings it down (%s)" % [_routes(sent)])
	sent.clear()
	await cloud.sync()
	_check(sent.is_empty(), "after which a tick calls nobody (%s)" % [_routes(sent)])
	cloud.free()
	return true
