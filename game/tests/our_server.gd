class_name OurServer
extends Node
## A pretend server for friends in the same game as a test, for friends/our_link.gd to talk to over a real line on this
## computer. It keeps notes and rooms by the same rules as the real one, and can be told to break in all the ways a line does.

var port := 0
var notes := {}  ## Name to {owner, text, saved, kind}.
var bells := {}
var phones := {}  ## Code to {owner, all}: who is told of which bells.
var told := []  ## [code, kind, text] of every notification.
var asked: Array[Dictionary] = []  ## Every request: {how, path, headers, body}.
var said: Array[String] = []  ## What went through the rooms.
var clock := func() -> float: return 1.7e9
var refuse := 0  ## Answers everything with this.
var mute := false  ## Takes calls and never answers.
var deaf := false  ## Takes no notice of what is said on an open line, not even of a ping.
var _tcp := TCPServer.new()
var _lines: Array[Line] = []


class Line:
	var tcp: StreamPeerTCP
	var came := PackedByteArray()
	var is_room := false
	var room := ""
	var who := ""  ## As the others see them.
	var name := ""
	var is_in := false


func _init() -> void:
	_tcp.listen(0, "127.0.0.1")
	port = _tcp.get_local_port()


func address() -> String:
	return "http://127.0.0.1:%d" % port


func people() -> Array:
	return _lines.filter(func(l: Line) -> bool: return l.is_in).map(func(l: Line) -> String: return l.who)


## The line to somebody is gone, with a code if the server had time to say one.
func cut(who: String, code := 0) -> void:
	for line in _lines.duplicate():
		if line.who == who:
			_end(line, code)


func _process(_dt: float) -> void:
	while _tcp.is_connection_available():
		var line := Line.new()
		line.tcp = _tcp.take_connection()
		line.tcp.set_no_delay(true)
		_lines.append(line)
	for line in _lines.duplicate():
		if line not in _lines:
			continue
		line.tcp.poll()
		if line.tcp.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			_end(line)
			continue
		var many: int = line.tcp.get_available_bytes()
		if many > 0:
			line.came.append_array(line.tcp.get_data(many)[1])
		if mute:
			continue
		if line.is_room:
			while line in _lines and _read_frame(line):
				pass
		else:
			_read_request(line)


func _end(line: Line, code := 0) -> void:
	_lines.erase(line)
	if code:
		_frame(line, 8, PackedByteArray([code >> 8, code & 255]))
	line.tcp.disconnect_from_host()
	if line.is_in and not _lines.any(func(l: Line) -> bool: return l.is_in and l.room == line.room and l.who == line.who):
		for other in _others(line):
			_send(other, {"e": "left", "id": line.who})


func _others(line: Line) -> Array:
	return _lines.filter(func(l: Line) -> bool: return l != line and l.is_in and l.room == line.room)


# --- Requests -----------------------------------------------------------------------------------------------------


func _read_request(line: Line) -> void:
	var end := -1
	for i in range(3, line.came.size()):
		if line.came[i] == 10 and line.came[i - 1] == 13 and line.came[i - 2] == 10:
			end = i + 1
			break
	if end < 0:
		return
	var top := line.came.slice(0, end).get_string_from_utf8().split("\r\n", false)
	var headers := {}
	for one in top.slice(1):
		headers[one.get_slice(":", 0).to_lower()] = one.substr(one.find(":") + 1).strip_edges()
	var long := int(headers.get("content-length", "0"))
	if line.came.size() < end + long:
		return
	var body := line.came.slice(end, end + long).get_string_from_utf8()
	line.came = line.came.slice(end + long)
	var ask := {"how": top[0].get_slice(" ", 0), "path": top[0].get_slice(" ", 1), "headers": headers, "body": body}
	asked.append(ask)
	var key := str(headers.get("authorization", "")).trim_prefix("Key ")
	if refuse:
		_answer(line, refuse)
	elif key.length() != 64:
		_answer(line, 401)
	elif ask.path.begins_with("/v1/live?room="):
		_open_room(line, ask, key)
	elif ask.path.begins_with("/v1/bells/"):
		_ring(ask.path.get_file(), JSON.parse_string(body), PlayerId.id_for(key))
		_answer(line, 204)
	elif ask.path == "/v1/phone":
		var with: Dictionary = JSON.parse_string(body)
		if with.all.is_empty():
			phones.erase(with.code)
		else:
			phones[with.code] = {"owner": PlayerId.id_for(key), "all": with.all}
		_answer(line, 204)
	else:
		_note(line, ask, PlayerId.id_for(key))


## A bell that comes again with the same number has rung already.
func _ring(name_: String, bell: Dictionary, owner_: String) -> void:
	var is_new: bool = bells.get(name_, {}).get("n") != bell.n
	bells[name_] = bell
	for code: String in phones:
		for one: Dictionary in phones[code].all:
			if is_new and phones[code].owner != owner_ and one.to == bell.to:
				told.append([code, one.kind, one.text])


func _note(line: Line, ask: Dictionary, owner_: String) -> void:
	var name: String = ask.path.get_file()
	var there: Variant = notes.get(name)
	if ask.how == "GET":
		_answer(line, 200 if there else 404, there.text if there else "", "Saved: %d\r\n" % there.saved if there else "")
	elif there and there.owner != owner_:
		# Whoever lives there may take a note from a place by their own door, as the real one has it.
		var door: String = ask.headers.get("door", "")
		var gate: Variant = notes.get(OurLink.note_name("home-" + door.get_slice("-", 1)))
		var may: bool = ask.how == "DELETE" and door.begins_with("door-") and OurLink.note_name(door) == name and gate != null and gate.owner == owner_
		if may:
			notes.erase(name)
		_answer(line, 204 if may else 403)
	elif ask.how == "DELETE":
		_answer(line, 204 if notes.erase(name) or bells.erase(name) else 404)
	else:
		notes[name] = {"owner": owner_, "text": ask.body, "saved": int(clock.call()), "kind": ask.headers.get("kind", "")}
		_answer(line, 204)


## Godot takes an answer with no headers at all for none.
func _answer(line: Line, code: int, body := "", more := "") -> void:
	var bytes := body.to_utf8_buffer()
	line.tcp.put_data(("HTTP/1.1 %d Said\r\nServer: pretend\r\n%s%s\r\n" % [code, more, "" if code == 204 else "Content-Length: %d\r\n" % bytes.size()]).to_utf8_buffer() + bytes)


# --- Rooms --------------------------------------------------------------------------------------------------------


func _open_room(line: Line, ask: Dictionary, key: String) -> void:
	var sum := HashingContext.new()
	sum.start(HashingContext.HASH_SHA1)
	sum.update((str(ask.headers["sec-websocket-key"]) + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11").to_utf8_buffer())
	line.tcp.put_data(("HTTP/1.1 101 Said\r\nServer: pretend\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: %s\r\n\r\n" % Marshalls.raw_to_base64(sum.finish())).to_utf8_buffer())
	line.is_room = true
	line.room = ask.path.get_slice("=", 1)
	line.who = ("friend " + PlayerId.id_for(key)).sha256_text().left(24)


## Whether there was a whole one.
func _read_frame(line: Line) -> bool:
	var b := line.came
	if b.size() < 6:
		return false
	var long := b[1] & 127
	var at := 2
	if long == 126:
		long = b[2] << 8 | b[3]
		at = 4
	elif long == 127:
		if b.size() < 14:
			return false
		long = b[6] << 24 | b[7] << 16 | b[8] << 8 | b[9]
		at = 10
	if b.size() < at + 4 + long:
		return false
	var text := b.slice(at + 4, at + 4 + long)
	for i in long:
		text[i] ^= b[at + i % 4]
	line.came = b.slice(at + 4 + long)
	if b[0] & 15 == 8:
		_end(line, 1000)
	elif not deaf:
		_heard(line, text.get_string_from_utf8())
	return true


func _heard(line: Line, text: String) -> void:
	if text == "ping":
		_frame(line, 1, "pong".to_utf8_buffer())
		return
	var m: Dictionary = JSON.parse_string(text)
	if m.has("hello"):
		line.name = m.hello.name
		for before in _others(line):
			if before.who == line.who:
				before.is_in = false
				_end(before, 4001)
		if _others(line).size() >= 8:
			_send(line, {"e": "full"})
			_end(line, 1000)
			return
		line.is_in = true
		for other in _others(line):
			_send(other, {"e": "joined", "id": line.who, "name": line.name})
			_send(line, {"e": "joined", "id": other.who, "name": other.name})
	elif line.is_in:
		said.append(m.text)
		for other in _others(line):
			if m.to in ["", other.who]:
				_send(other, {"e": "heard", "from": line.who, "text": m.text})


func _send(line: Line, e: Dictionary) -> void:
	_frame(line, 1, JSON.stringify(e).to_utf8_buffer())


func _frame(line: Line, kind: int, what: PackedByteArray) -> void:
	var long := what.size()
	var top := PackedByteArray([128 | kind])
	if long < 126:
		top.append(long)
	elif long < 65536:
		top.append_array([126, long >> 8, long & 255])
	else:
		top.append_array([127, 0, 0, 0, 0, long >> 24, long >> 16 & 255, long >> 8 & 255, long & 255])
	line.tcp.put_data(top + what)
