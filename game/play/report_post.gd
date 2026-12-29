class_name ReportPost
extends Node
## Sends a tester's report about their phone to teacuptide.com, once they have pressed Send it, and says whether it got
## there. Only the words they have just read go, and data/privacy.json says so. The site's half is not in this repository.

const SITE := "https://teacuptide.com/report"
const HEADERS := ["User-Agent: TeacupTide", "Content-Type: application/json"]  ## Instead of Godot's own, which names the kind of phone.
const PATIENCE := 12.0  ## Seconds before it stops waiting.
const SENDING := "Sending..."
const THANKS := "Sent. Thank you!\nWe're grateful for every report. It helps us make %s run better."
const NOT_SENT := "It couldn't be sent just now. Your report is still here, so try again when you have a signal."

static var to := SITE  ## A test sets this. Only an iPhone ever writes to the real one.
var _ask: HTTPRequest


static func thanks() -> String:
	return THANKS % GameName.text()


## `done` is told whether it arrived, always in a later frame. A second press while one is on its way waits for the same answer.
func send(report: String, done: Callable) -> void:
	if _ask:
		return
	_ask = HTTPRequest.new()
	_ask.use_threads = false  # See newer.gd: with a thread the whole game can stop for good.
	_ask.timeout = PATIENCE
	_ask.body_size_limit = 1024
	_ask.max_redirects = 0
	add_child(_ask)
	_ask.request_completed.connect(func(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
		_end(result == HTTPRequest.RESULT_SUCCESS and code == 200, done))
	if to == SITE and OS.get_name() != "iOS" or _ask.request(to, HEADERS, HTTPClient.METHOD_POST, JSON.stringify({"report": report})) != OK:
		_end.call_deferred(false, done)


func _end(arrived: bool, done: Callable) -> void:
	_ask.queue_free()
	_ask = null
	done.call(arrived)
