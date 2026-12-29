extends Node
## A page on this computer in place of teacuptide.com. It answers what is asked of it with `answer`, or never when that is
## empty, and keeps what it was sent.

var server := TCPServer.new()
var answer := ""
var code := 200
var asked := 0
var sent: Array[String] = []  ## All that each caller wrote, first line and headers included.
var _callers: Array[StreamPeerTCP] = []
var _heard: Array[String] = []


func _init(says := "", with := 200) -> void:
	answer = says
	code = with
	server.listen(0, "127.0.0.1")


func at(page := "newest.json") -> String:
	return "http://127.0.0.1:%d/%s" % [server.get_local_port(), page]


func _process(_dt: float) -> void:
	if server.is_connection_available():
		_callers.append(server.take_connection())
		_heard.append("")
		asked += 1
	for i in _callers.size():
		var caller := _callers[i]
		caller.poll()
		if caller.get_status() != StreamPeerTCP.STATUS_CONNECTED or caller.get_available_bytes() == 0:
			continue
		_heard[i] += (caller.get_data(caller.get_available_bytes())[1] as PackedByteArray).get_string_from_utf8()
		if not _is_whole(_heard[i]):
			continue
		sent.append(_heard[i])
		_heard[i] = ""
		if answer != "":
			caller.put_data(("HTTP/1.1 %d OK\r\nContent-Length: %d\r\nConnection: close\r\n\r\n%s" % [code, answer.to_utf8_buffer().size(), answer]).to_utf8_buffer())


## What was sent as JSON last, or null.
func body() -> Variant:
	return JSON.parse_string(sent[-1].get_slice("\r\n\r\n", 1)) if not sent.is_empty() else null


static func _is_whole(text: String) -> bool:
	var parts := text.split("\r\n\r\n", true, 1)
	if parts.size() < 2:
		return false
	for line in parts[0].split("\r\n"):
		if line.to_lower().begins_with("content-length:"):
			return parts[1].to_utf8_buffer().size() >= int(line.get_slice(":", 1))
	return true
